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
;;;; text with its data. The Uxn host is used by cbcuxn.lisp (the C bitcode
;;;; to Uxn).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(ux-reset ux-line ux-comment ux-call ux-label ux-mark ux-jmp ux-jz ux-jnz ux-const ux-temp
            ux-temps-free ux-cell ux-text ux-size-guess *ux-runtime*))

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
      "	&zero $8 &acc $8 &y $8 &ny $8 &rem $8 &x $8")))
