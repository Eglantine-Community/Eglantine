;;;; uxn.lisp - Uxn as a host: an emitter of Uxntal text and the 64-bit operations as Uxntal routines.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Uxn (src/isa/uxn) has 8- and 16-bit operations on two stacks and 64 KiB
;;;; of memory. A 64-bit host value is a cell: 8 bytes in memory, big-endian
;;;; as Uxn's shorts are. Each operation on cells is a routine of the runtime
;;;; below, called with the cells' addresses on the working stack, for
;;;; example `;a ;b ;d add-64` for d := a + b mod 2^64. A routine first reads
;;;; its operands into cells of the zero page, so the destination may be an
;;;; operand. The routines are written from the definitions of the operations
;;;; ([UXNTAL7] for the opcodes, docs/refs.md), a byte at a time:
;;;;
;;;;  - a sum: the bytes from the low one, each sum of two bytes and the carry
;;;;    a short, its high byte the next carry; a difference: the sum with the
;;;;    complement and a carry in of 1;
;;;;  - a product: the bytes of the schoolbook product whose weight is below
;;;;    2^64, each partial product a MUL2 of two bytes;
;;;;  - a quotient: restoring division, a bit of the dividend a pass, the
;;;;    remainder and the dividend shifted as one 128-bit number and the
;;;;    quotient's bits put into the dividend's low bit ([MK2011] 4.5's
;;;;    method); signed: the magnitudes divided, the signs put back;
;;;;  - a shift: by whole bytes, then by the bits left, each byte the high or
;;;;    the low byte of a SFT2 of two neighbouring bytes;
;;;;  - a compare: the bytes from the high one; signed: both top bits
;;;;    flipped, then the unsigned compare;
;;;;  - a load and a store: the bytes of memory little-endian, at the low 16
;;;;    bits of an address cell (the bitcode's memory is Uxn's memory).
;;;;
;;;; The emitter (UX-*) collects Uxntal lines; UX-TEXT gives the program's
;;;; text with its data. Static-bytecode AOT lowering uses src/isel/aot.lisp.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(ux-reset ux-line ux-comment ux-call ux-label ux-mark ux-jmp ux-jz ux-jnz ux-const ux-temp
            ux-temps-free ux-cell ux-text ux-size-guess *ux-runtime*
            cbc-uxn-tal cbc-uxn-rom *cu-stats* *cu-refused* +cu-stack-room+))

  (defvar *ux-lines* nil "the code's lines, last first")
  (defvar *ux-cells* nil "the data cells, last first: (label . initial value)")
  (defvar *ux-consts* nil "value mod 2^64 -> its cell's label")
  (defvar *ux-pool* nil "the temporaries' labels, first made first")
  (defvar *ux-pool-next* 0)
  (defvar *ux-labels* 0)

  (defun ux-reset ()
    (setq *ux-lines* nil *ux-cells* nil *ux-consts* (make-hash-table) *ux-pool* nil *ux-pool-next* 0
          *ux-labels* 0))

  (defun ux-line (fmt &rest args) (push (apply #'format nil fmt args) *ux-lines*) nil)
  (defun ux-comment (text)
    "TEXT as a Uxntal comment line: its parentheses changed to brackets"
    (ux-line "	( ~A )" (substitute #\] #\) (substitute #\[ #\( text))))

  (defun ux-operand (x)
    (cond ((stringp x) (format nil ";~A" x))
          ((integerp x) (format nil "#~(~2,'0X~)" (logand x #xff)))
          (t (error "ux-operand: ~S" x))))
  (defun ux-call (routine &rest operands)
    "a call of ROUTINE with OPERANDS: a cell's label (its address) or a byte"
    (ux-line "	~{~A ~}~A" (mapcar #'ux-operand operands) routine))

  (defun ux-label (&optional (prefix "L")) (format nil "~A~D" prefix (incf *ux-labels*)))
  (defun ux-mark (l) (ux-line "@~A" l))
  (defun ux-jmp (l) (ux-line "	!~A" l))
  (defun ux-jz (l) "to L when the byte on the stack is 0" (ux-line "	#00 EQU ?~A" l))
  (defun ux-jnz (l) "to L when the byte on the stack is not 0" (ux-line "	?~A" l))

  (defun ux-cell (label init)
    "a cell LABEL holding INIT -> LABEL"
    (push (cons label (wrap 64 init)) *ux-cells*)
    label)
  (defun ux-const (n)
    "the cell of the constant N mod 2^64 (never written)"
    (let ((k (wrap 64 n)))
      (or (gethash k *ux-consts*)
          (setf (gethash k *ux-consts*) (ux-cell (format nil "k~(~X~)" k) k)))))
  (defun ux-temp ()
    "a temporary cell of the pool (UX-TEMPS-FREE gives them all back)"
    (when (= *ux-pool-next* (length *ux-pool*))
      (setq *ux-pool* (append *ux-pool* (list (ux-cell (format nil "t~D" (length *ux-pool*)) 0)))))
    (prog1 (nth *ux-pool-next* *ux-pool*) (incf *ux-pool-next*)))
  (defun ux-temps-free () (setq *ux-pool-next* 0))

  (defun ux-cell-text (c)
    (let ((v (cdr c)))
      (format nil "@~A ~{~(~4,'0X~)~^ ~}" (car c)
              (loop for s from 48 downto 0 by 16 collect (ldb (byte 16 s) v)))))

  (defun ux-text (head)
    "the program: HEAD's lines, the code, the runtime, the cells (the constants, the registers, the
     temporaries in the order made)"
    (format nil "~{~A~%~}~{~A~%~}~%~A~%( the cells: 8 bytes each, big-endian )~%~{~A~%~}"
            head (reverse *ux-lines*) *ux-runtime* (mapcar #'ux-cell-text (reverse *ux-cells*))))

  (defparameter *ux-runtime* "( the runtime: 64-bit cells, a routine's operands their addresses; src/isel/uxn.lisp )

( -- moves between a cell and the zero page's cells -- )
@ld-zp ( a* z -- ) .rt/z STZ .rt/p STZ2
	#08 &l #01 SUB
		DUP #00 SWP .rt/p LDZ2 ADD2 LDA
		OVR .rt/z LDZ ADD STZ
		DUP ?&l
	POP JMP2r
@st-zp ( z d* -- ) .rt/p STZ2 .rt/z STZ
	#08 &l #01 SUB
		DUP .rt/z LDZ ADD LDZ
		OVR #00 SWP .rt/p LDZ2 ADD2 STA
		DUP ?&l
	POP JMP2r
@ld-xy ( a* b* -- ) .rt/y ld-zp .rt/x !ld-zp
@zero-z ( z -- )
	#08 &l #01 SUB
		OVR OVR ADD #00 SWP STZ
		DUP ?&l
	POP2 JMP2r
@not-z ( s d -- ) .rt/zn STZ .rt/zs STZ
	#08 &l #01 SUB
		DUP .rt/zs LDZ ADD LDZ #ff EOR
		OVR .rt/zn LDZ ADD STZ
		DUP ?&l
	POP JMP2r

( -- sums, differences, negation: zero-page cells p q d -- )
@add-z ( p q d -- ) .rt/zd STZ .rt/zb STZ .rt/za STZ #00 .rt/cy STZ
@add-zc ( -- ) #08 .rt/i STZ
	&l .rt/i LDZ #01 SUB .rt/i STZ
		#00 .rt/i LDZ .rt/za LDZ ADD LDZ
		#00 .rt/i LDZ .rt/zb LDZ ADD LDZ ADD2
		#00 .rt/cy LDZ ADD2
		SWP .rt/cy STZ
		.rt/i LDZ .rt/zd LDZ ADD STZ
		.rt/i LDZ ?&l
	JMP2r
@sub-z ( p q d -- ) .rt/zd STZ .rt/ny not-z .rt/za STZ .rt/ny .rt/zb STZ #01 .rt/cy STZ !add-zc
@neg-z ( z -- ) DUP DUP not-z DUP .rt/za STZ .rt/zd STZ .rt/zero .rt/zb STZ #01 .rt/cy STZ !add-zc

( -- the bitwise operations -- )
@and-z ( p q d -- ) .rt/zd STZ .rt/zb STZ .rt/za STZ
	#08 &l #01 SUB
		DUP .rt/za LDZ ADD LDZ OVR .rt/zb LDZ ADD LDZ AND
		OVR .rt/zd LDZ ADD STZ
		DUP ?&l
	POP JMP2r
@or-z ( p q d -- ) .rt/zd STZ .rt/zb STZ .rt/za STZ
	#08 &l #01 SUB
		DUP .rt/za LDZ ADD LDZ OVR .rt/zb LDZ ADD LDZ ORA
		OVR .rt/zd LDZ ADD STZ
		DUP ?&l
	POP JMP2r
@xor-z ( p q d -- ) .rt/zd STZ .rt/zb STZ .rt/za STZ
	#08 &l #01 SUB
		DUP .rt/za LDZ ADD LDZ OVR .rt/zb LDZ ADD LDZ EOR
		OVR .rt/zd LDZ ADD STZ
		DUP ?&l
	POP JMP2r

( -- the product of x and y into acc, mod 2^64 -- )
@mul-xy ( -- )
	.rt/acc zero-z
	#08 .rt/ia STZ
	&a .rt/ia LDZ #01 SUB .rt/ia STZ
		#00 .rt/cy STZ
		#08 .rt/ib STZ
		&b .rt/ib LDZ #01 SUB .rt/ib STZ
			.rt/ia LDZ .rt/ib LDZ ADD #07 SUB .rt/pos STZ
			#00 .rt/ia LDZ .rt/x ADD LDZ
			#00 .rt/ib LDZ .rt/y ADD LDZ MUL2
			#00 .rt/pos LDZ .rt/acc ADD LDZ ADD2
			#00 .rt/cy LDZ ADD2
			SWP .rt/cy STZ
			.rt/pos LDZ .rt/acc ADD STZ
			.rt/ib LDZ #07 .rt/ia LDZ SUB GTH ?&b
		.rt/ia LDZ ?&a
	JMP2r

( -- quotients: x / y into x, x mod y into rem (rem and x are one 128-bit number) -- )
@shl1-rx ( -- ) #00 .rt/cy STZ #10 .rt/i STZ
	&l .rt/i LDZ #01 SUB .rt/i STZ
		.rt/i LDZ .rt/rem ADD LDZ DUP #07 SFT .rt/t STZ
		#10 SFT .rt/cy LDZ ORA
		.rt/i LDZ .rt/rem ADD STZ
		.rt/t LDZ .rt/cy STZ
		.rt/i LDZ ?&l
	JMP2r
@divu-xy ( -- )
	.rt/rem zero-z
	#40 .rt/n STZ
	&l shl1-rx
		.rt/rem .rt/y ltu-z ?&skip
		.rt/rem .rt/y .rt/rem sub-z
		.rt/x #07 ADD LDZk #01 ORA SWP STZ
		&skip
		.rt/n LDZ #01 SUB DUP .rt/n STZ ?&l
	JMP2r
@divs-xy ( -- )
	.rt/x LDZ #80 AND .rt/sa STZ .rt/y LDZ #80 AND .rt/sb STZ
	.rt/sa LDZ #00 EQU ?&a .rt/x neg-z &a
	.rt/sb LDZ #00 EQU ?&b .rt/y neg-z &b
	divu-xy
	.rt/sa LDZ .rt/sb LDZ EQU ?&q .rt/x neg-z &q
	.rt/sa LDZ #00 EQU ?&r .rt/rem neg-z &r
	JMP2r

( -- shifts of x by n bits: left, right with fill's bytes -- )
@shl-x ( n -- ) DUP #03 SFT .rt/sq STZ #07 AND .rt/sr STZ
	#00 .rt/i STZ
	&b .rt/i LDZ .rt/sq LDZ ADD
		DUP #08 LTH ?&in
		POP #00 !&put
		&in .rt/x ADD LDZ
		&put .rt/i LDZ .rt/x ADD STZ
		.rt/i LDZ INC DUP .rt/i STZ #08 NEQ ?&b
	.rt/sr LDZ #00 EQU ?&done
	#00 .rt/i STZ
	&t .rt/i LDZ .rt/x ADD LDZ
		.rt/i LDZ #07 EQU ?&last
		.rt/i LDZ INC .rt/x ADD LDZ !&sh
		&last #00
		&sh .rt/sr LDZ #40 SFT SFT2 POP
		.rt/i LDZ .rt/x ADD STZ
		.rt/i LDZ INC DUP .rt/i STZ #08 NEQ ?&t
	&done JMP2r
@shr-x ( n -- ) DUP #03 SFT .rt/sq STZ #07 AND .rt/sr STZ
	#08 .rt/i STZ
	&b .rt/i LDZ #01 SUB DUP .rt/i STZ
		DUP .rt/sq LDZ LTH ?&fill
		.rt/sq LDZ SUB .rt/x ADD LDZ !&put
		&fill POP .rt/fl LDZ
		&put .rt/i LDZ .rt/x ADD STZ
		.rt/i LDZ ?&b
	.rt/sr LDZ #00 EQU ?&done
	#08 .rt/i STZ
	&t .rt/i LDZ #01 SUB DUP .rt/i STZ
		?&mid
		.rt/fl LDZ !&lo
		&mid .rt/i LDZ #01 SUB .rt/x ADD LDZ
		&lo .rt/i LDZ .rt/x ADD LDZ
		.rt/sr LDZ SFT2 NIP
		.rt/i LDZ .rt/x ADD STZ
		.rt/i LDZ ?&t
	&done JMP2r
@set-fl ( -- ) .rt/x LDZ #80 AND #00 NEQ #00 SWP SUB .rt/fl STZ JMP2r

( -- compares of zero-page cells: a byte, 1 or 0 -- )
@ltu-z ( p q -- f ) .rt/zq STZ .rt/zp STZ #00 .rt/i STZ
	&l .rt/i LDZ .rt/zp LDZ ADD LDZ
		.rt/i LDZ .rt/zq LDZ ADD LDZ
		NEQk ?&ne POP2
		.rt/i LDZ INC DUP .rt/i STZ #08 NEQ ?&l
	#00 JMP2r
	&ne LTH JMP2r
@eq-z ( p q -- f ) .rt/zq STZ .rt/zp STZ
	#08 &l #01 SUB
		DUP .rt/zp LDZ ADD LDZ OVR .rt/zq LDZ ADD LDZ NEQ ?&ne
		DUP ?&l
	POP #01 JMP2r
	&ne POP #00 JMP2r
@flip-z ( z -- ) LDZk #80 EOR SWP STZ JMP2r

( -- the operations on cells, for the generated code -- )
@mov-64 ( a* d* -- ) STH2 .rt/x ld-zp .rt/x STH2r !st-zp
@add-64 ( a* b* d* -- ) STH2 ld-xy .rt/x .rt/y .rt/acc add-z .rt/acc STH2r !st-zp
@sub-64 ( a* b* d* -- ) STH2 ld-xy .rt/x .rt/y .rt/acc sub-z .rt/acc STH2r !st-zp
@neg-64 ( a* d* -- ) STH2 .rt/x ld-zp .rt/x neg-z .rt/x STH2r !st-zp
@and-64 ( a* b* d* -- ) STH2 ld-xy .rt/x .rt/y .rt/acc and-z .rt/acc STH2r !st-zp
@or-64 ( a* b* d* -- ) STH2 ld-xy .rt/x .rt/y .rt/acc or-z .rt/acc STH2r !st-zp
@xor-64 ( a* b* d* -- ) STH2 ld-xy .rt/x .rt/y .rt/acc xor-z .rt/acc STH2r !st-zp
@mul-64 ( a* b* d* -- ) STH2 ld-xy mul-xy .rt/acc STH2r !st-zp
@divu-64 ( a* b* d* -- ) STH2 ld-xy divu-xy .rt/x STH2r !st-zp
@remu-64 ( a* b* d* -- ) STH2 ld-xy divu-xy .rt/rem STH2r !st-zp
@divs-64 ( a* b* d* -- ) STH2 ld-xy divs-xy .rt/x STH2r !st-zp
@rems-64 ( a* b* d* -- ) STH2 ld-xy divs-xy .rt/rem STH2r !st-zp
@shl-64 ( a* n d* -- ) STH2 STH .rt/x ld-zp STHr shl-x .rt/x STH2r !st-zp
@shr-64 ( a* n d* -- ) STH2 STH .rt/x ld-zp #00 .rt/fl STZ STHr shr-x .rt/x STH2r !st-zp
@sar-64 ( a* n d* -- ) STH2 STH .rt/x ld-zp set-fl STHr shr-x .rt/x STH2r !st-zp
@shlv-64 ( a* c* d* -- ) STH2 #0007 ADD2 LDA STH2r !shl-64
@shrv-64 ( a* c* d* -- ) STH2 #0007 ADD2 LDA STH2r !shr-64
@sarv-64 ( a* c* d* -- ) STH2 #0007 ADD2 LDA STH2r !sar-64
@zext-64 ( a* k d* -- ) STH2 #40 SWP SUB STH .rt/x ld-zp
	STHkr shl-x #00 .rt/fl STZ STHr shr-x .rt/x STH2r !st-zp
@sext-64 ( a* k d* -- ) STH2 #40 SWP SUB STH .rt/x ld-zp
	STHkr shl-x set-fl STHr shr-x .rt/x STH2r !st-zp
@eq-64 ( a* b* -- f ) ld-xy .rt/x .rt/y !eq-z
@ltu-64 ( a* b* -- f ) ld-xy .rt/x .rt/y !ltu-z
@lts-64 ( a* b* -- f ) ld-xy .rt/x flip-z .rt/y flip-z .rt/x .rt/y !ltu-z
@setb-64 ( f d* -- ) STH2 .rt/x zero-z .rt/x #07 ADD STZ .rt/x STH2r !st-zp
@load-64 ( a* n d* -- ) STH2 .rt/n STZ #0006 ADD2 LDA2 .rt/p2 STZ2
	.rt/acc zero-z
	#00 .rt/i STZ
	&l #00 .rt/i LDZ .rt/p2 LDZ2 ADD2 LDA
		#07 .rt/i LDZ SUB .rt/acc ADD STZ
		.rt/i LDZ INC DUP .rt/i STZ .rt/n LDZ NEQ ?&l
	.rt/acc STH2r !st-zp
@store-64 ( a* v* n -- ) .rt/n STZ .rt/pv STZ2 #0006 ADD2 LDA2 .rt/p2 STZ2
	#00 .rt/i STZ
	&l #00 #07 .rt/i LDZ SUB .rt/pv LDZ2 ADD2 LDA
		#00 .rt/i LDZ .rt/p2 LDZ2 ADD2 STA
		.rt/i LDZ INC DUP .rt/i STZ .rt/n LDZ NEQ ?&l
	JMP2r
")

  (defun ux-zero-page ()
    "the runtime's zero page"
    '("|0000 @rt ( the runtime's zero page )"
      "	&p $2 &p2 $2 &pv $2 &z $1 &zs $1 &zn $1 &za $1 &zb $1 &zd $1 &zp $1 &zq $1"
      "	&i $1 &ia $1 &ib $1 &pos $1 &cy $1 &t $1 &n $1 &sq $1 &sr $1 &fl $1 &sa $1 &sb $1 &cnt $2 &port $1"
      "	&zero $8 &acc $8 &y $8 &ny $8 &rem $8 &x $8"))

  ;;; ---- static-bytecode AOT host adapter (shared compiler in src/isel/aot.lisp) --------------

  (defconstant +cu-stack-room+ #x1000)

  (defvar *cu-regs* nil "register number -> its cell")
  (defvar *cu-stats* nil "instruction name -> (count lines)")
  (defvar *cu-refused* nil "(address why) of words that did not lower, last first")
  (defvar *cu-trace* nil "true: each word's code writes its address to Console/error first")

  (defun cu-reg (n)
    (or (gethash n *cu-regs*) (setf (gethash n *cu-regs*) (ux-cell (format nil "r~D" n) 0))))
  (defun cu-pc-label (pc) (format nil "p~(~4,'0X~)" (logand pc #xffff)))

  (defun cu-emit-flag (op signed ca cb)
    (ecase op
      (= (ux-call "eq-64" ca cb))
      (/= (ux-call "eq-64" ca cb) (ux-line "	#01 EOR"))
      (< (ux-call (if signed "lts-64" "ltu-64") ca cb))
      (<= (ux-call (if signed "lts-64" "ltu-64") cb ca) (ux-line "	#01 EOR"))))

  (defun cu-sys (k)
    "The system call K: 0 exit, 2 write to Console/write or Console/error, else -38 (ENOSYS)"
    (cond ((= k 0) (ux-line "	;~A !exit" (cu-reg 0)))
          ((= k 2) (cu-reg 1) (cu-reg 2) (ux-line "	sys-write") (ux-call "mov-64" (cu-reg 2) (cu-reg 0)))
          (t (ux-call "mov-64" (ux-const -38) (cu-reg 0)))))

  (defun cu-machine-text (base)
    "The routines of the machine: halts, write, and indirect jump through the table"
    (list "( -- the machine: src/isel/uxn.lisp -- )"
          "@stop ( -- ) #80 .System/state DEO BRK"
          "@exit ( c* -- ) #0007 ADD2 LDA #7f AND #80 ORA .System/state DEO BRK"
          "@trap ( -- ) ;trap/msg"
          "	&l LDAk DUP ?{ POP POP2 #ff .System/state DEO BRK } .Console/error DEO INC2 !&l"
          "	&msg \"cbcuxn: 20 \"a 20 \"word 20 \"that 20 \"did 20 \"not 20 \"lower 20 \"ran 0a 00"
          (format nil "@jumpi ( a* -- ) #0006 ADD2 LDA2 #~(~4,'0X~) SUB2 #02 SFT2 #fffe AND2 ;table ADD2 LDA2 JMP2"
                  (- base 8))
          "@sys-write ( -- )"
          "	;r2 #0006 ADD2 LDA2 .rt/cnt STZ2"
          "	;r1 #0006 ADD2 LDA2 .rt/p STZ2"
          "	;r0 #0007 ADD2 LDA #02 EQU #18 ADD .rt/port STZ"
          "	&l .rt/cnt LDZ2 ORA ?&go JMP2r"
          "	&go .rt/p LDZ2 LDA .rt/port LDZ DEO"
          "	.rt/p LDZ2 INC2 .rt/p STZ2 .rt/cnt LDZ2 #0001 SUB2 .rt/cnt STZ2 !&l"))

  (defun ux-cell-aot-host ()
    "Host descriptor plist binding Uxn cell operations to src/isel/aot.lisp"
    (list :name "Uxn" :direct-into t :remark-on-trap t
          :const #'ux-const :reg #'cu-reg :temp #'ux-temp :temps-free #'ux-temps-free
          :label #'ux-label :mark #'ux-mark :pc-label #'cu-pc-label
          :pos (lambda () (length *ux-lines*))
          :mark-rollback (lambda () *ux-lines*)
          :rollback (lambda (saved) (setq *ux-lines* saved))
          :trap (lambda () (ux-line "	!trap"))
          :halt (lambda () (ux-jmp "stop"))
          :sys #'cu-sys
          :before-insn (lambda (name fields pc)
                         (ux-comment (format nil "#~(~4,'0X~) ~(~A~)~{ ~(~A~)=~D~}" (logand pc #xffff) name
                                             (loop for (f . v) in fields collect f collect v)))
                         (when *cu-trace*
                           (ux-line "	#~(~4,'0X~) .Console/error #01 ADD DEO2 #0a .Console/error DEO"
                                    (logand pc #xffff))))
          :mov (lambda (d c) (ux-call "mov-64" c d))
          :neg (lambda (d c) (ux-call "neg-64" c d))
          :add (lambda (d a b) (ux-call "add-64" a b d))
          :sub (lambda (d a b) (ux-call "sub-64" a b d))
          :mul (lambda (d a b) (ux-call "mul-64" a b d))
          :divrem (lambda (d op signed a b)
                    (ux-call (if signed
                                 (if (eq op 'truncate) "divs-64" "rems-64")
                                 (if (eq op 'truncate) "divu-64" "remu-64"))
                             a b d))
          :zext (lambda (d c w) (ux-call "zext-64" c w d))
          :sext (lambda (d c w) (ux-call "sext-64" c w d))
          :bitwise (lambda (d op a b)
                     (ux-call (ecase op (:and "and-64") (:or "or-64") (:xor "xor-64")) a b d))
          :shl-const (lambda (d c n) (ux-call "shl-64" c (min n 255) d))
          :shr-const (lambda (d c n signed) (ux-call (if signed "sar-64" "shr-64") c (min n 255) d))
          :shl-var (lambda (d c s) (ux-call "shlv-64" c s d))
          :shr-var (lambda (d c s signed) (ux-call (if signed "sarv-64" "shrv-64") c s d))
          :load (lambda (d addr n) (ux-call "load-64" addr n d))
          :store (lambda (addr v n) (ux-call "store-64" addr v n))
          :jmp #'ux-jmp
          :jump-ind (lambda (c) (ux-line "	;~A !jumpi" c))
          :test-cmp (lambda (op signed ca cb no) (cu-emit-flag op signed ca cb) (ux-jz no))
          :cmp-val (lambda (d op signed ca cb) (cu-emit-flag op signed ca cb) (ux-line "	;~A setb-64" d))))

  (defun cbc-uxn-tal (image base entry &key (arg 0) (name "the program") trace
                                             (code-words (length image)) (bss 0))
    "The Uxntal text of a Varvara ROM that runs the bitcode IMAGE (64-bit words from address BASE,
     the first CODE-WORDS of them code, BSS zeroed bytes after them) from address ENTRY, r0 ARG,
     until the entry returns or calls exit."
    (unless (and (>= base #x200) (< (+ base (* 8 (length image)) bss) #x10000) (= (mod base 8) 0))
      (error "cbcuxn: the image of ~D words at #~X does not fit Uxn's memory from #0200 (xcc --base #x200)"
             (length image) base))
    (let ((*cu-regs* (make-hash-table)) (*cu-trace* trace) (code nil))
      (ux-reset)
      (multiple-value-bind (stats refused)
          (cell-aot-lower-image (ux-cell-aot-host) image base :code-words code-words)
        (setq *cu-stats* stats *cu-refused* refused))
      (setq code (reverse *ux-lines*) *ux-lines* nil)
      (let* ((r255 (cu-reg 255)) (r254 (cu-reg 254)) (r0 (cu-reg 0))
             (stop (- base 8))
             (head
               (append
                (list (format nil "( ~A: made by src/isel/aot.lisp + src/isel/uxn.lisp from xcc: do not edit )" name)
                      (format nil "( ~D words from #~(~4,'0X~), the entry #~(~4,'0X~); ~D refused )"
                              (length image) base entry (length *cu-refused*)))
                (loop for (pc why) in (reverse *cu-refused*)
                      collect (format nil "( refused at #~(~4,'0X~): ~A )" pc
                                      (substitute #\] #\) (substitute #\[ #\( why))))
                (list ""
                      "|00 @System &vector $2 &expansion $2 &wst $1 &rst $1 &metadata $2 &r $2 &g $2 &b $2 &debug $1 &state $1"
                      "|10 @Console &vector $2 &read $1 &pad $4 &type $1 &write $1 &error $1"
                      "")
                (ux-zero-page)
                (list ""
                      "|0100 @reset"
                      (format nil "	;~A ;~A mov-64" (ux-const #x10000) r255)
                      (format nil "	;~A ;~A mov-64" (ux-const stop) r254)
                      (format nil "	;~A ;~A mov-64" (ux-const arg) r0)
                      (format nil "	!~A" (cu-pc-label entry))
                      ""
                      (format nil "|~(~4,'0X~) @image ( the bitcode's memory: its words' bytes, little-endian )" base))
                (loop for i from 0 below (length image) by 4
                      collect (format nil "	~{~A~^  ~}"
                                      (loop for j from i below (min (length image) (+ i 4))
                                            collect (let ((w (aref image j)))
                                                      (format nil "~{~(~2,'0X~2,'0X~)~^ ~}"
                                                              (loop for b from 0 below 8 by 2
                                                                    collect (ldb (byte 8 (* 8 b)) w)
                                                                    collect (ldb (byte 8 (* 8 (1+ b))) w)))))))
                (list (format nil "	$~(~X~) ( the zeroed data: ~D bytes )" (max bss 1) bss)
                      "" "( the code: a block for each word, its instruction in a comment )")
                code
                (list "")
                (cu-machine-text base)
                (list ""
                      "@table ( the code of each word from the stop address: a jr or a callr goes through it )"
                      "	=stop")
                (loop for pc from base below (+ base (* 8 code-words)) by 8
                      collect (format nil "	=~A" (cu-pc-label pc)))
                (list "	( the data words: a jump there traps )")
                (loop repeat (- (length image) code-words) collect "	=trap"))))
        (ux-text head))))

  (defun cbc-uxn-rom (text)
    "The ROM of TEXT (CBC-UXN-TAL's), refused when the bitcode's stack would have less than
     +CU-STACK-ROOM+ bytes above it"
    (let* ((rom (isa.uxn:uxn-assemble text)) (end (+ #x100 (length rom))))
      (when (> end (- #x10000 +cu-stack-room+))
        (error "cbcuxn: the ROM ends at #~X: the stack would have ~D bytes, fewer than ~D"
               end (- #x10000 end) +cu-stack-room+))
      rom)))
