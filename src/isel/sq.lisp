;;;; sq.lisp - SUBLEQ as a host: an emitter of cells and the operations built of the one instruction.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SUBLEQ (src/isa/subleq) has one instruction and no register: a host
;;;; operation is a sequence of "subleq a b c" over cells. This file gives
;;;; those sequences for a 64-bit model (sq64: a cell is a 64-bit word, its
;;;; arithmetic mod 2^64, the branch on a result <= 0 as signed), in the
;;;; form of an emitter: (sq-op a b [c]) appends one instruction, an operand
;;;; a cell's address, a label or (:+ label k). Labels are resolved by
;;;; SQ-LINK. The methods are [MK2011]'s, section 4 (docs/refs.md):
;;;;
;;;;  - 4.1-4.2: a move is a clear and an add through the zero cell Z; a cell
;;;;    read or written at an address held in a cell (a pointer) is an
;;;;    instruction whose operand the code writes first (self-modifying
;;;;    operands: SQ-DEREF-ADD, SQ-DEREF-STORE, SQ-JUMP-IND);
;;;;  - 4.5: a product by doubling, a quotient by doubling and subtracting,
;;;;    one bit of the multiplier or the dividend a pass;
;;;;  - 4.6: a branch on a test made of "<= 0" tests. A zero test needs
;;;;    three: x = 0 exactly when x <= 0, -x <= 0 and x - 1 <= 0 (for x <= 0,
;;;;    -x <= 0 holds at 0 and at -2^63 alone, and x - 1 <= 0 fails at -2^63
;;;;    alone, where it wraps to 2^63 - 1); x < 0 is x <= 0 and not 0;
;;;;  - the bitwise operations, the shifts and the truncations go one bit at a
;;;;    time from the top: the sign of a cell is its top bit, and a doubling
;;;;    moves the next bit there ([ESO-SUBLEQ], "Bitwise Operators": a bit
;;;;    of each operand tested, the answer built a bit at a time; here by
;;;;    the sign of a fixed-width cell). An unsigned compare is the signed compare of both
;;;;    values plus -2^63, which flips their top bits.
;;;;
;;;; Every operation leaves Z at 0 and writes only its result and its own
;;;; temporaries. The cost of an operation is its count of cells (static)
;;;; and of instructions run (dynamic): SUBLEQ has no timing. AOT lowering via
;;;; aot.lisp counts the cells of each bitcode instruction (*CS-STATS*).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(sq-reset sq-op sq-label sq-here sq-cell sq-const sq-temp sq-temps-free sq-link
            sq-clr sq-add sq-sub sq-mov sq-neg sq-jmp sq-jle sq-jz sq-jnz sq-jneg sq-dbl
            sq-loop sq-loop-cell sq-extract sq-lowbits sq-sext sq-shr-s sq-lts sq-ltu sq-eq sq-bitwise
            sq-mul sq-divu sq-divs sq-deref-add sq-deref-store sq-load sq-store sq-jump-ind sq-bool
            sq-shl-var sq-shr-var *sq-z* *sq-one*
            cbc-sq-program *cs-stats* *cs-refused* +cs-mem+ +cs-stop+ +cs-stack+))

  (defvar *sq-code* nil "the operands emitted, in order (the first *SQ-N*)")
  (defvar *sq-n* 0)
  (defvar *sq-org* 0 "the address of the first cell emitted")
  (defvar *sq-labels* nil "label -> address")
  (defvar *sq-data* nil "the data cells, last first: (label . initial value)")
  (defvar *sq-consts* nil "value -> its constant cell's label")
  (defvar *sq-pool* nil "the temporaries, a list of labels")
  (defvar *sq-pool-next* 0)
  (defvar *sq-z* nil "the zero cell")
  (defvar *sq-one* nil "the cell of 1")

  (defun sq-reset (org)
    (setq *sq-code* (make-array 4096) *sq-n* 0
          *sq-org* org *sq-labels* (make-hash-table :test 'eq) *sq-data* nil
          *sq-consts* (make-hash-table) *sq-pool* nil
          *sq-pool-next* 0)
    (setq *sq-z* (sq-cell 0) *sq-one* (sq-const 1)))

  (defun sq-here () (+ *sq-org* *sq-n*))
  (defun sq-push (x)
    (when (= *sq-n* (length *sq-code*))
      (let ((new (make-array (* 2 *sq-n*))))
        (dotimes (i *sq-n*) (setf (aref new i) (aref *sq-code* i)))
        (setq *sq-code* new)))
    (setf (aref *sq-code* *sq-n*) x)
    (incf *sq-n*))
  (defun sq-label (&optional (name "L")) (make-symbol name))
  (defun sq-mark (l) (setf (gethash l *sq-labels*) (sq-here)) l)

  (defun sq-op (a b &optional c)
    "one instruction A B C, C the next one when omitted -> its address"
    (let ((at (sq-here)))
      (sq-push a) (sq-push b) (sq-push (or c (+ at 3)))
      at))

  (defun sq-cell (init)
    "a fresh data cell holding INIT -> its label"
    (let ((l (sq-label "D")))
      (push (cons l init) *sq-data*)
      l))

  (defun sq-const (n)
    "the cell of the constant N mod 2^64 (never written)"
    (let ((k (wrap 64 n)))
      (or (gethash k *sq-consts*) (setf (gethash k *sq-consts*) (sq-cell (sext 64 k))))))

  (defun sq-temp ()
    "a temporary of the pool (SQ-TEMPS-FREE gives them all back)"
    ;; *SQ-POOL*: the temporaries, a list, first made first
    (when (= *sq-pool-next* (length *sq-pool*))
      (setq *sq-pool* (append *sq-pool* (list (sq-cell 0)))))
    (prog1 (nth *sq-pool-next* *sq-pool*) (incf *sq-pool-next*)))
  (defun sq-temps-free () (setq *sq-pool-next* 0))

  (defun sq-link ()
    "-> the cells from *SQ-ORG*, code then data, every label resolved"
    (let ((at (sq-here)))
      (dolist (d (reverse *sq-data*))
        (setf (gethash (car d) *sq-labels*) at)
        (incf at)))
    (flet ((val (x)
             (cond ((integerp x) x)
                   ((and (consp x) (eq (first x) :+)) (+ (gethash (second x) *sq-labels*) (third x)))
                   (t (or (gethash x *sq-labels*) (error "sq-link: no label ~S" x))))))
      (append (loop for i below *sq-n* collect (val (aref *sq-code* i))) (mapcar #'cdr (reverse *sq-data*)))))

  ;;; ---- moves and branches ([MK2011] 4.1, 4.6) ---------------------------------------------

  (defun sq-clr (x) (sq-op x x))
  (defun sq-sub (x y) "x -= y" (sq-op y x))
  (defun sq-add (x y) "x += y (x = y doubles)" (sq-op y *sq-z*) (sq-op *sq-z* x) (sq-op *sq-z* *sq-z*))
  (defun sq-mov (x y) "x := y" (unless (eq x y) (sq-clr x) (sq-add x y)))
  (defun sq-neg (x y) "x := -y" (sq-clr x) (sq-sub x y))
  (defun sq-dbl (x) (sq-add x x))
  (defun sq-jmp (l) (sq-op *sq-z* *sq-z* l))
  (defun sq-jle (x l) "to L when x <= 0, as signed" (sq-op *sq-z* x l))

  (defun sq-jz (x l)
    "to L when x = 0: x <= 0, -x <= 0 and x - 1 <= 0 (the header)"
    (let ((a (sq-label)) (b (sq-label)) (no (sq-label)) (tm (sq-temp)))
      (sq-jle x a) (sq-jmp no)
      (sq-mark a) (sq-neg tm x) (sq-jle tm b) (sq-jmp no)
      (sq-mark b) (sq-mov tm x) (sq-sub tm *sq-one*) (sq-jle tm l)
      (sq-mark no)))
  (defun sq-jnz (x l) (let ((no (sq-label))) (sq-jz x no) (sq-jmp l) (sq-mark no)))
  (defun sq-jneg (x l) "to L when x < 0" (let ((no (sq-label))) (sq-jz x no) (sq-jle x l) (sq-mark no)))

  (defun sq-bool (dst test)
    "DST := 1 when the jumps TEST emits (a function of the label to jump to) go there, else 0"
    (let ((yes (sq-label)) (end (sq-label)))
      (sq-clr dst) (funcall test yes) (sq-jmp end)
      (sq-mark yes) (sq-add dst *sq-one*)
      (sq-mark end)))

  (defun sq-loop-cell (n body)
    "BODY (a function) N times, N a cell read once (none when N <= 0)"
    (let ((c (sq-temp)) (top (sq-label)) (end (sq-label)))
      (sq-mov c n) (sq-jle c end)
      (sq-mark top) (funcall body)
      ;; the count loop of src/isa/subleq/idiom.lisp when BODY is empty
      (sq-op *sq-one* c end) (sq-jmp top)
      (sq-mark end)))
  (defun sq-loop (n body) (when (> n 0) (sq-loop-cell (sq-const n) body)))

  ;;; ---- one bit at a time --------------------------------------------------------------------

  (defun sq-top-bit (x bit)
    "BIT := the top bit of X, then X doubled"
    (let ((yes (sq-label)) (end (sq-label)))
      (sq-clr bit) (sq-jneg x yes) (sq-jmp end)
      (sq-mark yes) (sq-add bit *sq-one*)
      (sq-mark end)
      (sq-dbl x)))

  (defun sq-extract (dst x skip take)
    "DST := TAKE bits of X below its SKIP top bits, as an unsigned number"
    (let ((tm (sq-temp)) (bit (sq-temp)))
      (sq-mov tm x)
      (sq-loop skip (lambda () (sq-dbl tm)))
      (sq-clr dst)
      (sq-loop take (lambda () (sq-dbl dst) (sq-top-bit tm bit) (sq-add dst bit)))))

  (defun sq-lowbits (dst x k) (if (>= k 64) (sq-mov dst x) (sq-extract dst x (- 64 k) k)))

  (defun sq-sext (dst x k)
    "DST := the low K bits of X as signed: less 2^K when bit K-1 is set"
    (let ((tm (sq-temp)) (no (sq-label)))
      (sq-lowbits dst x k)
      (sq-mov tm dst) (sq-sub tm (sq-const (ash 1 (1- k))))
      (sq-jneg tm no)
      (sq-sub dst (sq-const (ash 1 k)))
      (sq-mark no)))

  (defun sq-shr-s (dst x k)
    "DST := X >> K, arithmetic: for X < 0, -1 - ((-1 - X) >> K)"
    (let ((neg (sq-label)) (end (sq-label)) (tm (sq-temp)))
      (sq-jneg x neg)
      (sq-extract dst x 0 (- 64 k)) (sq-jmp end)
      (sq-mark neg)
      (sq-neg tm x) (sq-sub tm *sq-one*)
      (sq-extract dst tm 0 (- 64 k))
      (sq-neg tm dst) (sq-sub tm *sq-one*) (sq-mov dst tm)
      (sq-mark end)))

  (defun sq-shl-var (dst x c)
    "DST := X << C, C a cell in [0, 63]"
    (sq-mov dst x) (sq-loop-cell c (lambda () (sq-dbl dst))))

  (defun sq-shr-var (dst x c signed)
    "DST := X >> C, C a cell in [0, 63]: the top 64 - C bits, one at a time"
    (let ((n (sq-temp)) (tm (sq-temp)) (bit (sq-temp)) (neg (sq-label)) (start (sq-label)) (end (sq-label)))
      (sq-mov n (sq-const 64)) (sq-sub n c)
      (sq-mov tm x)
      (when signed
        (sq-jneg x neg) (sq-jmp start)
        (sq-mark neg) (sq-neg tm x) (sq-sub tm *sq-one*))
      (sq-mark start)
      (sq-clr dst)
      (sq-loop-cell n (lambda () (sq-dbl dst) (sq-top-bit tm bit) (sq-add dst bit)))
      (when signed
        (sq-jneg x (setq neg (sq-label))) (sq-jmp end)
        (sq-mark neg) (sq-neg tm dst) (sq-sub tm *sq-one*) (sq-mov dst tm))
      (sq-mark end)))

  ;;; ---- compares -------------------------------------------------------------------------------

  (defun sq-lts (dst a b)
    "DST := 1 when A < B as signed: the signs first, then A - B (no overflow for equal signs)"
    (let ((an (sq-label)) (diff (sq-label)) (one (sq-label)) (zero (sq-label)) (end (sq-label)) (tm (sq-temp)))
      (sq-jneg a an)
      (sq-jneg b zero) (sq-jmp diff)
      (sq-mark an) (sq-jneg b diff) (sq-jmp one)
      (sq-mark diff) (sq-mov tm a) (sq-sub tm b) (sq-jneg tm one)
      (sq-mark zero) (sq-clr dst) (sq-jmp end)
      (sq-mark one) (sq-clr dst) (sq-add dst *sq-one*)
      (sq-mark end)))

  (defun sq-ltu (dst a b)
    "DST := 1 when A < B as unsigned: both plus -2^63, compared as signed"
    (let ((ta (sq-temp)) (tb (sq-temp)) (m (sq-const (- (ash 1 63)))))
      (sq-mov ta a) (sq-add ta m) (sq-mov tb b) (sq-add tb m)
      (sq-lts dst ta tb)))

  (defun sq-eq (dst a b)
    (let ((tm (sq-temp)))
      (sq-mov tm a) (sq-sub tm b)
      (sq-bool dst (lambda (yes) (sq-jz tm yes)))))

  ;;; ---- bitwise, product, quotient ([MK2011] 4.5) ----------------------------------------------

  (defun sq-bitwise (dst a b op)
    "DST := A OP B (:and :or :xor), 64 bits from the top"
    (let ((ta (sq-temp)) (tb (sq-temp)) (ba (sq-temp)) (bb (sq-temp)))
      (sq-mov ta a) (sq-mov tb b) (sq-clr dst)
      (sq-loop 64 (lambda ()
                    (let ((skip (sq-label)))
                      (sq-dbl dst) (sq-top-bit ta ba) (sq-top-bit tb bb)
                      (sq-add ba bb)       ; 0, 1 or 2
                      (ecase op
                        (:or (sq-jle ba skip))
                        (:and (sq-sub ba *sq-one*) (sq-jle ba skip))
                        (:xor (sq-sub ba *sq-one*) (sq-jnz ba skip)))
                      (sq-add dst *sq-one*)
                      (sq-mark skip))))))

  (defun sq-mul (dst a b)
    "DST := A * B mod 2^64: B's bits from the top, DST doubled each pass, A added for a 1"
    (let ((tb (sq-temp)) (bit (sq-temp)) (ta (sq-temp)) (tm (sq-temp)))
      (sq-mov ta a) (sq-mov tb b) (sq-clr tm)
      (sq-loop 64 (lambda ()
                    (let ((skip (sq-label)))
                      (sq-dbl tm) (sq-top-bit tb bit) (sq-jle bit skip) (sq-add tm ta)
                      (sq-mark skip))))
      (sq-mov dst tm)))

  (defun sq-divu (q r a b)
    "Q, R := A / B, A mod B unsigned (B /= 0): restoring division, a bit of A a pass. R < B < 2^64
     before a pass; when R's top bit is set, 2R + bit is 2^64 or more, more than B: subtract"
    (let ((ta (sq-temp)) (tb (sq-temp)) (tq (sq-temp)) (tr (sq-temp)) (bit (sq-temp)) (lt (sq-temp)))
      (sq-mov ta a) (sq-mov tb b) (sq-clr tq) (sq-clr tr)
      (sq-loop 64 (lambda ()
                    (let ((big (sq-label)) (take (sq-label)) (skip (sq-label)))
                      (sq-jneg tr big)
                      (sq-dbl tr) (sq-top-bit ta bit) (sq-add tr bit) (sq-dbl tq)
                      (sq-ltu lt tr tb) (sq-jnz lt skip) (sq-jmp take)
                      ;; the top bit was set: 2R + bit >= 2^64 > B, so subtract
                      (sq-mark big)
                      (sq-dbl tr) (sq-top-bit ta bit) (sq-add tr bit) (sq-dbl tq)
                      (sq-mark take)
                      (sq-sub tr tb) (sq-add tq *sq-one*)
                      (sq-mark skip))))
      (when q (sq-mov q tq))
      (when r (sq-mov r tr))))

  (defun sq-divs (q r a b)
    "Q, R := A / B truncated, A rem B, signed: the magnitudes divided, the signs put back"
    (let ((ma (sq-temp)) (mb (sq-temp)) (tq (sq-temp)) (tr (sq-temp)) (sa (sq-temp)) (sb (sq-temp)))
      (flet ((mag (m s x)
               (let ((neg (sq-label)) (end (sq-label)))
                 (sq-mov m x) (sq-clr s) (sq-jneg x neg) (sq-jmp end)
                 (sq-mark neg) (sq-neg m x) (sq-add s *sq-one*)
                 (sq-mark end))))
        (mag ma sa a) (mag mb sb b))
      (sq-divu tq tr ma mb)
      (let ((keep (sq-label)) (rkeep (sq-label)) (tm (sq-temp)))
        (sq-mov tm sa) (sq-sub tm sb) (sq-jz tm keep)
        (sq-neg tm tq) (sq-mov tq tm)
        (sq-mark keep)
        (sq-jz sa rkeep)
        (sq-neg tm tr) (sq-mov tr tm)
        (sq-mark rkeep))
      (when q (sq-mov q tq))
      (when r (sq-mov r tr))))

  ;;; ---- pointers ([MK2011] 4.2) -------------------------------------------------------------------

  (defun sq-patch (operand a)
    "the code cell OPERAND := the value of cell A"
    (let ((tm (sq-temp)))
      (sq-clr operand) (sq-neg tm a) (sq-sub operand tm)))

  (defun sq-deref-add (dst a)
    "DST += Mem[Mem[A]]: an instruction whose A operand the code writes first"
    (let ((x (sq-label "X")))
      (sq-patch x a)
      (sq-mark x) (sq-op 0 *sq-z*)
      (sq-sub dst *sq-z*) (sq-clr *sq-z*)))

  (defun sq-deref-store (a v)
    "Mem[Mem[A]] := V: a clear and a subtract of -V, their operands written first"
    (let ((y1 (sq-label "Y")) (y2 (sq-label "Y")) (tv (sq-temp)))
      (sq-patch y1 a) (sq-patch `(:+ ,y1 1) a) (sq-patch `(:+ ,y2 1) a)
      (sq-neg tv v)
      (sq-mark y1) (sq-op 0 0)
      (sq-mark y2) (sq-op tv 0)))

  (defun sq-load (dst addr n)
    "DST := the N bytes at the cells from Mem[ADDR], little-endian (a byte a cell)"
    (let ((a (sq-temp)) (tm (sq-temp)))
      (sq-clr tm)
      (loop for i from (1- n) downto 0
            do (sq-loop (if (= i (1- n)) 0 8) (lambda () (sq-dbl tm)))
               (sq-mov a addr) (unless (= i 0) (sq-add a (sq-const i)))
               (sq-deref-add tm a))
      (sq-mov dst tm)))

  (defun sq-store (addr v n)
    "the N low bytes of V to the cells from Mem[ADDR], little-endian"
    (let ((a (sq-temp)) (byte (sq-temp)))
      (dotimes (i n)
        (sq-extract byte v (- 64 (* 8 (1+ i))) 8)
        (sq-mov a addr) (unless (= i 0) (sq-add a (sq-const i)))
        (sq-deref-store a byte))))

  (defun sq-jump-ind (x table)
    "to the address in cell (X + TABLE), TABLE a constant: a jump whose C the code writes first"
    (let ((a (sq-temp)) (j (sq-label "J")))
      (sq-mov a x) (sq-add a (sq-const table))
      (sq-clr `(:+ ,j 2)) (sq-deref-add `(:+ ,j 2) a)
      (sq-mark j) (sq-op *sq-z* *sq-z* 0)))

  ;;; ---- static-bytecode AOT host adapter (shared compiler in src/isel/aot.lisp) --------------

  (defconstant +cs-mem+ #x100000)
  (defconstant +cs-stop+ #x8000)
  (defconstant +cs-stack+ #x80000)

  (defvar *cs-regs* nil "register number -> its cell")
  (defvar *cs-pc-labels* nil "bitcode address -> the label of its code")
  (defvar *cs-stats* nil "instruction name -> (count cells)")
  (defvar *cs-refused* nil "(address why) of words that did not lower, last first")

  (defun cs-reg (n)
    (or (gethash n *cs-regs*) (setf (gethash n *cs-regs*) (sq-cell (if (= n 255) +cs-stack+ 0)))))
  (defun cs-pc-label (pc)
    (or (gethash pc *cs-pc-labels*) (setf (gethash pc *cs-pc-labels*) (sq-label "P"))))

  (defun cs-sys (k)
    "The system call K: 0 exit, 2 write to model output ('a -1'), else -38 (ENOSYS)"
    (let ((r0 (cs-reg 0)) (r1 (cs-reg 1)) (r2 (cs-reg 2)))
      (cond ((= k 0) (sq-op *sq-z* *sq-z* -1))
            ((= k 2)
             (let ((a (sq-temp)) (b (sq-temp)))
               (sq-mov a r1)
               (sq-loop-cell r2 (lambda ()
                                  (sq-clr b) (sq-deref-add b a) (sq-op b -1)
                                  (sq-add a *sq-one*)))
               (sq-mov r0 r2)))
            (t (sq-mov r0 (sq-const -38))))))

  (defun sq-cell-aot-host ()
    "Host descriptor plist binding SUBLEQ cell operations to src/isel/aot.lisp"
    (list :name "SUBLEQ" :direct-into nil :remark-on-trap nil
          :const #'sq-const :reg #'cs-reg :temp #'sq-temp :temps-free #'sq-temps-free
          :label #'sq-label :mark #'sq-mark :pc-label #'cs-pc-label
          :pos #'sq-here :mark-rollback (lambda () *sq-n*) :rollback (lambda (n) (setq *sq-n* n))
          :trap (lambda () (sq-op *sq-z* *sq-z* -2))
          :halt (lambda () (sq-op *sq-z* *sq-z* -1))
          :sys #'cs-sys
          :mov #'sq-mov :neg #'sq-neg
          :add (lambda (d a b) (sq-mov d a) (sq-add d b))
          :sub (lambda (d a b) (sq-mov d a) (sq-sub d b))
          :mul #'sq-mul
          :divrem (lambda (d op signed a b)
                    (let ((q (if (eq op 'truncate) d nil)) (r (if (eq op 'rem) d nil)))
                      (if signed (sq-divs q r a b) (sq-divu q r a b))))
          :zext #'sq-lowbits :sext #'sq-sext
          :bitwise (lambda (d op a b) (sq-bitwise d a b op))
          :shl-const (lambda (d c n) (sq-mov d c) (sq-loop n (lambda () (sq-dbl d))))
          :shr-const (lambda (d c n signed)
                       (if signed (sq-shr-s d c n) (sq-extract d c 0 (max 0 (- 64 n)))))
          :shl-var #'sq-shl-var :shr-var #'sq-shr-var
          :load #'sq-load :store #'sq-store
          :jmp #'sq-jmp :jump-ind (lambda (x) (sq-jump-ind x (- +cs-mem+ +cs-stop+)))
          :bool #'sq-bool
          :test-cmp (lambda (op signed ca cb no)
                      (let ((tm (sq-temp)))
                        (ecase op
                          (= (sq-mov tm ca) (sq-sub tm cb) (sq-jnz tm no))
                          (/= (sq-mov tm ca) (sq-sub tm cb) (sq-jz tm no))
                          (< (if signed (sq-lts tm ca cb) (sq-ltu tm ca cb)) (sq-jz tm no))
                          (<= (if signed (sq-lts tm cb ca) (sq-ltu tm cb ca)) (sq-jnz tm no)))))))

  (defun cbc-sq-program (image base entry &key (arg 0))
    "The cells of a SUBLEQ program (sq64, from cell 0) that runs the bitcode IMAGE (64-bit words
     from address BASE) from address ENTRY, r0 ARG, until the entry returns or calls exit"
    (let* ((end (+ base (* 8 (length image))))
           (table-size (- end +cs-stop+))
           (*cs-regs* (make-hash-table)) (*cs-pc-labels* (make-hash-table)))
      (sq-reset (+ +cs-mem+ table-size))
      (let ((start (sq-here)))
        (sq-mov (cs-reg 255) (sq-const +cs-stack+))
        (sq-mov (cs-reg 254) (sq-const +cs-stop+))
        (sq-mov (cs-reg 0) (sq-const arg))
        (sq-jmp (cs-pc-label entry))
        (sq-mark (cs-pc-label +cs-stop+))
        (sq-op *sq-z* *sq-z* -1)
        (multiple-value-bind (stats refused)
            (cell-aot-lower-image (sq-cell-aot-host) image base :skip-unknown-words t)
          (setq *cs-stats* stats *cs-refused* refused))
        (let* ((code (sq-link))
               (mem (make-array +cs-mem+ :initial-element 0)))
          (setf (aref mem 0) 0 (aref mem 1) 0 (aref mem 2) start)
          (loop for w across image for i from 0
                do (dotimes (b 8) (setf (aref mem (+ base (* 8 i) b)) (ldb (byte 8 (* 8 b)) w))))
          (let ((table (make-array table-size :initial-element (gethash (cs-pc-label +cs-stop+) *sq-labels*))))
            (maphash (lambda (pc l)
                       (when (and (>= pc +cs-stop+) (< pc end))
                         (setf (aref table (- pc +cs-stop+)) (gethash l *sq-labels*))))
                     *cs-pc-labels*)
            (append (coerce mem 'list) (coerce table 'list) code)))))))
