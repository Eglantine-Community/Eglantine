;;;; cbcuxn.lisp - the C bitcode lowered to Uxn: each instruction's semantics compiled to readable Uxntal.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; tools/xcc lowers C to the C bitcode (src/isa/cbc); this file lowers the
;;;; bitcode to Uxntal text for Varvara (src/sys/varvara), which
;;;; src/isa/uxn/asm.lisp assembles to a ROM. As cbcsq.lisp does for SUBLEQ,
;;;; nothing here knows what an add32 or an ld16 is: each word is decoded by
;;;; cbc's own encodings, its writes come from its definsn through symexec
;;;; (GUEST-WRITES), and CU-VALUE compiles those expressions, the core
;;;; vocabulary (docs/lisp.md), to calls of uxn.lisp's routines on 64-bit
;;;; cells. An operation it does not know (the floats, the atomics, hcall) is
;;;; refused with its name: the word's code is a trap, and the program's
;;;; header lists the refusals.
;;;;
;;;; The memory (64 KiB, the bitcode's addresses taken mod 2^16):
;;;;   #0000-#00ff  the runtime's zero page (uxn.lisp)
;;;;   #0100        the reset vector: r255 (the stack) := #10000, r254 (the
;;;;                return address, xcc's convention) := the stop address,
;;;;                r0 := the argument, then the entry's code
;;;;   BASE         the bitcode's image (xcc --base BASE, #0200 here), its
;;;;                bytes as they are, and its zeroed data (+cc-bss+); then
;;;;                the code, a block for each code word (xcc's first
;;;;                +cc-code-words+), the runtime, the jump table and the
;;;;                cells
;;;;   to #ffff     the bitcode's stack, down from #10000
;;;; The stop address is BASE - 8: the entry's return jumps there, to the
;;;; halt. The jump table holds, for each word from the stop address, its
;;;; code's address (a jr or a callr goes through it, CU-JUMP-IND).
;;;; An address outside the image, the stack meeting the code, and a jump
;;;; to an address that is not a word's are not checked. CBC-UXN-ROM refuses
;;;; a ROM that leaves the stack less than +CU-STACK-ROOM+ bytes.
;;;;
;;;; Values: as cbcsq.lisp's (its header): a cell holds a value mod 2^64,
;;;; and CU-VALUE gives with the cell the range of the integer it means, (:u
;;;; w) or (:s w).
;;;;
;;;; The system calls: sys 2 (write) writes its bytes to Console/write, or to
;;;; Console/error for descriptor 2, and gives the count; sys 0 (exit) halts
;;;; with the exit status r0's low 7 bits (System/state #80 | status);
;;;; another gives -38 (ENOSYS). The entry's return halts with status 0. A
;;;; division by zero leaves rd, as the definsn does; its trap is not raised.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(cbc-uxn-tal cbc-uxn-rom *cu-stats* *cu-refused* +cu-stack-room+))

  (defconstant +cu-stack-room+ #x1000)

  (defvar *cu-regs* nil "register number -> its cell")
  (defvar *cu-fields* nil "field name -> its value, for the instruction being lowered")
  (defvar *cu-pc* 0)
  (defvar *cu-stats* nil "instruction name -> (count lines)")
  (defvar *cu-refused* nil "(address why) of the words that did not lower, last first")

  (defun cu-sym (s) (intern (string s) :isa.cbc))
  (defun cu-reg (n)
    (or (gethash n *cu-regs*) (setf (gethash n *cu-regs*) (ux-cell (format nil "r~D" n) 0))))
  (defun cu-pc-label (pc) (format nil "p~(~4,'0X~)" (logand pc #xffff)))

  (defun cu-decode (word)
    "the cbc instruction of WORD and its fields ((name . value) ...)"
    (let ((best nil))
      (dolist (i (isa-insn-list (cu-sym 'cbc)))
        (when (and (= (logand word (insn-mask i)) (insn-match i))
                   (or (null best) (> (logcount (insn-mask i)) (logcount (insn-mask best)))))
          (setq best i)))
      (and best
           (values best (mapcar (lambda (f) (cons (first f) (ldb (byte (third f) (second f)) word)))
                                (insn-fields best))))))

  (defun cu-refuse (x why) (throw 'cu-refused (format nil "~A: ~S" why x)))

  (defun cu-width (k) (second k))
  (defun cu-fits-signed (k) (if (eq (first k) :u) (< (cu-width k) 64) (<= (cu-width k) 64)))
  (defun cu-kind-of (n) (if (>= n 0) (list :u (max 1 (integer-length n))) (list :s (1+ (integer-length n)))))

  (defun cu-static (x)
    "X's value when it is known while lowering (the pc, a field, a constant), else nil"
    (cond ((integerp x) x)
          ((and (symbolp x) (assoc x *cu-fields*)) (cdr (assoc x *cu-fields*)))
          ((and (symbolp x) (boundp x) (constantp x) (integerp (symbol-value x))) (symbol-value x))
          ((equal x `(,(cu-sym 'cbc-pc) cpu)) *cu-pc*)
          ((equal x `(,(cu-sym 'cbc-npc) cpu)) (+ *cu-pc* 8))
          ((atom x) nil)
          (t (let ((args (mapcar #'cu-static (rest x))))
               (and (every #'integerp args)
                    (case (first x)
                      (+ (apply #'+ args)) (- (apply #'- args)) (* (apply #'* args))
                      (wrap (wrap (first args) (second args))) (sext (sext (first args) (second args)))
                      (logand (apply #'logand args)) (logior (apply #'logior args))
                      (ash (ash (first args) (second args)))
                      (t nil)))))))

  (defun cu-low-mask (x)
    "K when X is the constant 2^K - 1 (K > 0), else nil"
    (let ((m (cu-static x))) (and m (> m 0) (= m (1- (ash 1 (integer-length m)))) (integer-length m))))

  (defun cu-value (x &optional into)
    "-> a cell holding X, and X's range. INTO, when given, is the cell the last operation writes (none
     of X's operands is read after that write); the result may still be another cell"
    (let ((k (cu-static x)))
      (when k (return-from cu-value (values (ux-const k) (cu-kind-of k)))))
    (when (and (consp x) (eq (first x) :reg))
      (let ((n (cu-static (second x))))
        (unless n (cu-refuse x "a register not known while lowering"))
        (return-from cu-value (values (cu-reg n) '(:u 64)))))
    (unless (consp x) (cu-refuse x "an unknown leaf"))
    (let ((d (or into (ux-temp))))
      (flet ((arg (y &optional i) (multiple-value-list (cu-value y i))))
        (case (first x)
          (wrap
           (let ((w (cu-static (second x))))
             ;; the operand straight into D: the routines read their operands before they write
             (destructuring-bind (c k) (arg (third x) d)
               (cond ((and (eq (first k) :u) (<= (cu-width k) w) (<= w 64)) (values c k))
                     ((>= w 64) (values c '(:u 64)))
                     (t (ux-call "zext-64" c w d) (values d (list :u w)))))))
          (sext
           (let ((w (cu-static (second x))))
             (destructuring-bind (c k) (arg (third x) d)
               (cond ((or (and (eq (first k) :s) (<= (cu-width k) w)) (and (eq (first k) :u) (< (cu-width k) w)))
                      (values c k))
                     ((>= w 64) (values c '(:s 64)))
                     (t (ux-call "sext-64" c w d) (values d (list :s w)))))))
          ((+ -)
           (if (null (cddr x))
               (destructuring-bind (c k) (arg (second x))
                 (ux-call "neg-64" c d) (values d (list :s (1+ (cu-width k)))))
               (let* ((parts (mapcar #'arg (rest x)))
                      ;; with more than two operands the first sums are a temporary's: INTO may be one
                      (acc (if (cddr parts) (ux-temp) d))
                      (op (if (eq (first x) '+) "add-64" "sub-64")))
                 (ux-call op (first (first parts)) (first (second parts)) (if (cddr parts) acc d))
                 (loop for (p . more) on (cddr parts)
                       do (ux-call op acc (first p) (if more acc d)))
                 (let ((w (1+ (reduce #'max (mapcar (lambda (p) (+ (cu-width (second p)) (if (eq (first (second p)) :u) 1 0))) parts)))))
                   (values d (if (and (eq (first x) '+) (every (lambda (p) (eq (first (second p)) :u)) parts))
                                 (list :u (1- w)) (list :s w)))))))
          (*
           (destructuring-bind ((ca ka) (cb kb)) (mapcar #'arg (rest x))
             (ux-call "mul-64" ca cb d)
             (values d (list (if (and (eq (first ka) :u) (eq (first kb) :u)) :u :s) (+ (cu-width ka) (cu-width kb))))))
          ((truncate rem)
           (destructuring-bind ((ca ka) (cb kb)) (mapcar #'arg (rest x))
             (cond ((and (eq (first ka) :u) (eq (first kb) :u) (<= (cu-width ka) 64) (<= (cu-width kb) 64))
                    (ux-call (if (eq (first x) 'truncate) "divu-64" "remu-64") ca cb d) (values d ka))
                   ((and (cu-fits-signed ka) (cu-fits-signed kb))
                    (ux-call (if (eq (first x) 'truncate) "divs-64" "rems-64") ca cb d)
                    (values d (list :s (1+ (max (cu-width ka) (cu-width kb))))))
                   (t (cu-refuse x "a quotient of values of mixed ranges")))))
          ((logand logior logxor)
           (let ((bits (and (eq (first x) 'logand) (or (cu-low-mask (second x)) (cu-low-mask (third x))))))
             (if (and bits (null (cdddr x)))
                 (destructuring-bind (c k) (arg (if (cu-static (second x)) (third x) (second x)))
                   (if (>= bits 64) (ux-call "mov-64" c d) (ux-call "zext-64" c bits d))
                   (values d (list :u (min bits (if (eq (first k) :u) (cu-width k) 64)))))
                 (let* ((parts (mapcar #'arg (rest x)))
                        (op (ecase (first x) (logand "and-64") (logior "or-64") (logxor "xor-64"))))
                   (ux-call op (first (first parts)) (first (second parts)) d)
                   (dolist (p (cddr parts)) (ux-call op d (first p) d))
                   (values d (if (every (lambda (p) (eq (first (second p)) :u)) parts)
                                 (list :u (reduce #'max (mapcar (lambda (p) (cu-width (second p))) parts)))
                                 '(:s 64)))))))
          (ash
           (destructuring-bind (c k) (arg (second x))
             (let ((n (cu-static (third x))))
               (cond ((and n (>= n 0))
                      (ux-call "shl-64" c (min n 255) d)
                      (values d (list (first k) (+ (cu-width k) n))))
                     (n (when (> (cu-width k) 64) (cu-refuse x "a shift right of a value wider than 64 bits"))
                        (ux-call (if (eq (first k) :u) "shr-64" "sar-64") c (min (- n) 255) d)
                        (values d k))
                     ((and (consp (third x)) (eq (first (third x)) '-) (null (cddr (third x))))
                      (when (> (cu-width k) 64) (cu-refuse x "a shift right of a value wider than 64 bits"))
                      (ux-call (if (eq (first k) :s) "sarv-64" "shrv-64") c (cu-value (second (third x))) d)
                      (values d k))
                     (t (ux-call "shlv-64" c (cu-value (third x)) d) (values d (list (first k) 128)))))))
          (bswap
           (let ((inner (third x)))
             (unless (and (consp inner) (eq (first inner) 'mem-read))
               (cu-refuse x "a byte swap that is not of a load"))
             (ux-call "load-64" (cu-value (third inner)) (floor (cu-static (second x)) 8) d)
             (values d (list :u (cu-static (second x))))))
          (mem-read
           (unless (= (cu-static (second x)) 8) (cu-refuse x "a big-endian load"))
           (ux-call "load-64" (cu-value (third x)) 1 d)
           (values d '(:u 8)))
          (if
           (let ((no (ux-label)) (end (ux-label)))
             (cu-test (second x) no)
             (multiple-value-bind (c k) (cu-value (third x))
               (ux-call "mov-64" c d)
               (ux-jmp end)
               (ux-mark no)
               (multiple-value-bind (c2 k2) (cu-value (fourth x))
                 (ux-call "mov-64" c2 d)
                 (ux-mark end)
                 (values d (if (and (eq (first k) :u) (eq (first k2) :u))
                               (list :u (max (cu-width k) (cu-width k2)))
                               (list :s (1+ (max (cu-width k) (cu-width k2))))))))))
          ((= /= < <=)
           (cu-flag x)
           (ux-line "	;~A setb-64" d)
           (values d '(:u 1)))
          (t (cu-refuse x "an operation Uxn's lowering does not have"))))))

  (defun cu-flag (x)
    "the byte of compare X on the stack: 1 when it holds, else 0"
    (multiple-value-bind (ca ka) (cu-value (second x))
      (multiple-value-bind (cb kb) (cu-value (third x))
        (flet ((lt (a b)
                 (cond ((and (cu-fits-signed ka) (cu-fits-signed kb)) (ux-call "lts-64" a b))
                       ((and (eq (first ka) :u) (eq (first kb) :u) (<= (cu-width ka) 64) (<= (cu-width kb) 64))
                        (ux-call "ltu-64" a b))
                       (t (cu-refuse x "a compare of values of mixed ranges")))))
          (ecase (first x)
            (= (ux-call "eq-64" ca cb))
            (/= (ux-call "eq-64" ca cb) (ux-line "	#01 EOR"))
            (< (lt ca cb))
            (<= (lt cb ca) (ux-line "	#01 EOR")))))))

  (defun cu-test (x no)
    "jump to NO when test X is false; fall through when it holds"
    (unless (and (consp x) (member (first x) '(= /= < <= not)))
      (cu-refuse x "a test that is not a compare"))
    (if (eq (first x) 'not)
        (let ((yes (ux-label))) (cu-test (second x) yes) (ux-jmp no) (ux-mark yes))
        (progn (cu-flag x) (ux-jz no))))

  (defun cu-jump (target)
    "to the code of TARGET, a pc expression: a static address's label, or through the table"
    (let ((to (cu-static target)))
      (if to
          (ux-jmp (cu-pc-label (wrap 64 to)))
          (ux-line "	;~A !jumpi" (cu-value target)))))

  (defun cu-insn-text (name fields)
    (format nil "#~(~4,'0X~) ~(~A~)~{ ~(~A~)=~D~}" (logand *cu-pc* #xffff) name
            (loop for (f . v) in fields collect f collect v)))

  (defun cu-lower-insn (word)
    "the code of the bitcode instruction WORD at *CU-PC*"
    (multiple-value-bind (insn fields) (cu-decode word)
      (unless insn (cu-refuse word "no instruction"))
      (let* ((name (insn-name insn)) (*cu-fields* fields) (start (length *ux-lines*))
             (npc-place `(:place (,(cu-sym 'cbc-npc) cpu))))
        (ux-temps-free)
        (ux-comment (cu-insn-text name fields))
        (when *cu-trace* (ux-line "	#~(~4,'0X~) .Console/error #01 ADD DEO2 #0a .Console/error DEO" (logand *cu-pc* #xffff)))
        (cond
          ((string= name "SYS") (cu-sys (cu-static (sext 32 (cdr (assoc (cu-sym 'imm) fields))))))
          ((string= name "HALT") (ux-jmp "stop"))
          (t
           (let* ((writes (reverse (guest-writes insn nil)))
                  (regs (remove-if-not (lambda (w) (and (consp (car w)) (eq (first (car w)) :reg))) writes))
                  (stores (remove-if-not (lambda (w) (equal (car w) '(:effect mem-write))) writes))
                  (npc (cdr (assoc npc-place writes :test #'equal)))
                  (other (remove-if (lambda (w) (or (member w regs) (member w stores) (equal (car w) npc-place)
                                                    (member (car w) `((:effect raise) (:effect ,(cu-sym 'cbc-pc)))
                                                            :test #'equal)))
                                    writes))
                  (cond-npc (and npc (consp npc) (eq (first npc) 'if)
                                 (equal (fourth npc) `(,(cu-sym 'cbc-npc) cpu))))
                  (jump-cell nil)
                  (vals nil))
             (when other (cu-refuse (car (first other)) (format nil "~A writes a place Uxn's lowering does not have" name)))
             (dolist (s stores)
               (destructuring-bind (op n addr v) (cdr s)
                 (declare (ignore op))
                 (ux-call "store-64" (cu-value addr) (cu-value (if (and (consp v) (eq (first v) 'bswap)) (third v) v))
                          (floor (cu-static n) 8))))
             ;; a computed jump's address before the writes: they may change its register
             (when (and npc (not cond-npc) (not (cu-static npc)))
               (setq jump-cell (ux-temp))
               (let ((c (cu-value npc jump-cell))) (unless (equal c jump-cell) (ux-call "mov-64" c jump-cell))))
             (if (and (= (length regs) 1) (null stores) (null cond-npc))
                 ;; one write: its value straight into the register
                 (let* ((r (cu-reg (cu-static (second (car (first regs))))))
                        (c (cu-value (cdr (first regs)) r)))
                   (unless (equal c r) (ux-call "mov-64" c r)))
                 (progn
                   ;; every value first, then the writes: they read the old registers
                   (dolist (r regs)
                     (let* ((tm (ux-temp)) (c (cu-value (cdr r) tm)))
                       (unless (equal c tm) (ux-call "mov-64" c tm))
                       (push (cons (cu-static (second (car r))) tm) vals)))
                   (when cond-npc
                     (let ((to (cu-static (third npc))) (no (ux-label)))
                       (unless to (cu-refuse npc "a conditional jump to a computed address"))
                       (cu-test (second npc) no)
                       (dolist (v vals) (ux-call "mov-64" (cdr v) (cu-reg (car v))))
                       (ux-jmp (cu-pc-label (wrap 64 to)))
                       (ux-mark no)))
                   (dolist (v vals) (ux-call "mov-64" (cdr v) (cu-reg (car v))))))
             (when (and npc (not cond-npc))
               (if jump-cell (ux-line "	;~A !jumpi" jump-cell) (cu-jump npc))))))
        (let ((e (or (assoc name *cu-stats* :test #'string=) (car (push (list name 0 0) *cu-stats*)))))
          (incf (second e)) (incf (third e) (- (length *ux-lines*) start))))))

  (defun cu-sys (k)
    "the system call K (the header)"
    (cond ((= k 0) (ux-line "	;~A !exit" (cu-reg 0)))
          ((= k 2) (cu-reg 1) (cu-reg 2) (ux-line "	sys-write") (ux-call "mov-64" (cu-reg 2) (cu-reg 0)))
          (t (ux-call "mov-64" (ux-const -38) (cu-reg 0)))))

  (defun cu-machine-text (base)
    "the routines of the machine: the halts, the write, the jump through the table"
    (list "( -- the machine: src/isel/cbcuxn.lisp -- )"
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

  (defvar *cu-trace* nil "true: each word's code writes its address to Console/error first")

  (defun cbc-uxn-tal (image base entry &key (arg 0) (name "the program") trace
                                             (code-words (length image)) (bss 0))
    "the Uxntal text of a Varvara ROM that runs the bitcode IMAGE (64-bit words from address BASE,
     the first CODE-WORDS of them code, BSS zeroed bytes after them) from address ENTRY, r0 ARG,
     until the entry returns or calls exit. TRACE: each word's code writes its address in hex to
     Console/error when it runs"
    (unless (and (>= base #x200) (< (+ base (* 8 (length image)) bss) #x10000) (= (mod base 8) 0))
      (error "cbcuxn: the image of ~D words at #~X does not fit Uxn's memory from #0200 (xcc --base #x200)"
             (length image) base))
    (let ((*cu-regs* (make-hash-table)) (*cu-trace* trace) (code nil))
      (setq *cu-stats* nil *cu-refused* nil)
      (ux-reset)
      ;; the code of every code word (xcc puts them first): a word never reached costs only its code
      (loop for w across image for pc from base by 8 for i below code-words
            do (let ((*cu-pc* pc) (n *ux-lines*))
                 (ux-mark (cu-pc-label pc))
                 (let ((r (catch 'cu-refused (cu-lower-insn w) t)))
                   (unless (eq r t)
                     ;; a word that does not lower traps when it runs: its partial code is taken back
                     (push (list pc r) *cu-refused*)
                     (setq *ux-lines* n)
                     (ux-mark (cu-pc-label pc))
                     (ux-line "	!trap")))))
      (setq code (reverse *ux-lines*) *ux-lines* nil)
      (let* ((r255 (cu-reg 255)) (r254 (cu-reg 254)) (r0 (cu-reg 0))
             (stop (- base 8))
             (head
               (append
                (list (format nil "( ~A: made by src/isel/cbcuxn.lisp from the C bitcode of xcc: do not edit )" name)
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
    "the ROM of TEXT (CBC-UXN-TAL's), refused when the bitcode's stack would have less than
     +CU-STACK-ROOM+ bytes above it"
    (let* ((rom (isa.uxn:uxn-assemble text)) (end (+ #x100 (length rom))))
      (when (> end (- #x10000 +cu-stack-room+))
        (error "cbcuxn: the ROM ends at #~X: the stack would have ~D bytes, fewer than ~D"
               end (- #x10000 end) +cu-stack-room+))
      rom)))
