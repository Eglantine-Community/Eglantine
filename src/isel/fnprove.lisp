;;;; fnprove.lisp - a guest's leaf function as one unit: its effect from the description, proved equal to a meaning.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A function found in guest code (by its words, src/core/sigmatch.lisp, or
;;;; by its symbol) can be replaced as a whole when its effect is known and
;;;; equal to a declared meaning (docs/plan.md, Track 1: proved macro
;;;; rewrites). This file does leaf functions: their forward branches as
;;;; paths, and one loop by induction on its passes. Nothing here names an
;;;; ISA or an ABI: what an instruction does is its description's
;;;; (GUEST-WRITES under the state view, *SX-STATE-VIEW*, as src/rec/devirt.lisp
;;;; and the A64 control goals read it), and which registers are arguments,
;;;; results, the link and the callee-saved ones is the ABI's
;;;; (src/core/abi.lisp).
;;;;
;;;; Running. FN-WALK runs the words from the function's entry at ORG (DECODE,
;;;; the ISA's DEFINE-DECODER, a word -> its instruction's index), each
;;;; register an expression of the registers' values at the entry, (:reg n),
;;;; and of memory. Each instruction's writes are its GUEST-WRITES with the
;;;; word's field values (FN-STEP), each register or other place it reads the
;;;; value the instructions before it left there, the pc the word's address,
;;;; the field arithmetic computed (FN-FOLD). Its next pc gives the control:
;;;; the next word; a jump forward; a conditional branch forward, whose two
;;;; targets are two paths, each with its condition; or an address the
;;;; function does not give (a return through a register), which ends the
;;;; path. Refused, naming the word: a word no instruction decodes; a write
;;;; the description does not give (:unknown) or that may raise; an effect
;;;; other than a store; a read of memory after a store (memory order is not
;;;; modelled yet); a call (a jump that writes the link register); a branch
;;;; back but the one loop's; an ISA with delay slots (DEFCONTROL :delay,
;;;; MIPS: not yet); field arithmetic whose result could be wider than 1023
;;;; bits (FN-FOLD names the shift count or width: ctil's integers at
;;;; transpile time are 1024 bits); more than 16 paths or 256 steps.
;;;;
;;;; The loop. A branch back to an earlier word H, from the word B, with no
;;;; other branch in H .. B, is a loop; the meaning declares it:
;;;;
;;;;   :loop (:pass K :at ((REG E) ...) :stores ((BITS A V) ...) :exit X)
;;;;
;;;; REG an ABI register name, E its value at H after K passes (K a variable),
;;;; the stores one pass makes, and X: the pass K is the last when X holds.
;;;; Proved by induction, each row under the path's conditions: at the first
;;;; arrival at H each REG is E with K = 0 (loop entry); one pass from H with
;;;; each REG at E(K), for every K, gives E(K + 1), the declared stores, and
;;;; goes back exactly when X(K) does not hold (loop step, stores, goes on).
;;;; Any other place a pass writes is a leaf of its own at H, which no pass
;;;; may read before it writes it (else refused: the place carries a value
;;;; from pass to pass, and :at must name it). After the loop the path goes on
;;;; from B's next word with each REG at E(K + 1), K now the last pass, X(K)
;;;; one of its conditions; the meaning's results may name K. A loop that
;;;; both reads and stores memory is refused: each pass's reads would have to
;;;; be apart from the earlier passes' stores (not yet).
;;;;
;;;;   (fn-prove ISA ABI WORDS MEANING :decode DECODE [:org ORG])
;;;;     -> (values VERDICT ROWS)
;;;;
;;;; MEANING is (:args (NAME ...) :results (E ...) [:stores ((BITS A V) ...)]
;;;; [:loop ...]): each NAME the ABI's next integer argument register's value
;;;; at the entry, each E the value of the ABI's next integer result register,
;;;; written in core's vocabulary (memory read in the guest's own form, its
;;;; address as the description computes it). ROWS are (WHAT RESULT) for each
;;;; check, by PROVE-SAME (prove.lisp), on each path under its conditions
;;;; ("path N: " before each when there are several): the loop's rows; the
;;;; next pc is the link register's value at the entry (the function returns);
;;;; each result is its meaning; the stack pointer and every callee-saved
;;;; register written hold their entry value; the stores outside the loop are
;;;; the meaning's, one for one; a flag or a register of another file written
;;;; is the caller's to keep (as a scratch register is) unless the ABI's
;;;; :callee-saved-bits names it, whose bits then hold their entry value; no
;;;; other place is written. VERDICT is :proved when every row is, else the
;;;; first row's verdict that is not (:refuted, with its counterexample,
;;;; :unknown or :unsupported), or :refused with FN-WALK's reason.
;;;;
;;;;   (fn-effect ISA ABI WORDS :decode DECODE [:org ORG])
;;;;     -> (values (:regs ... :others ... :stores ... :next E) nil) or (values nil why)
;;;;
;;;; is the one path of a function with no branch.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(fn-effect fn-prove))

  (defun fn-mem-read-p (x)
    "is X a read of guest memory, (WMEM-READ n a) or (MEM-READ n a)?"
    (and (consp x) (symbolp (car x)) (member (symbol-name (car x)) '("WMEM-READ" "MEM-READ") :test #'string=)))

  (defun fn-reads-memory-p (x)
    (cond ((atom x) nil) ((fn-mem-read-p x) t) (t (or (fn-reads-memory-p (car x)) (fn-reads-memory-p (cdr x))))))

  (defun fn-store-p (key)
    "is the write KEY a store, (:effect WMEM-WRITE) or (:effect MEM-WRITE)?"
    (and (consp key) (eq (car key) :effect) (symbolp (second key))
         (member (symbol-name (second key)) '("WMEM-WRITE" "MEM-WRITE") :test #'string=)))

  (defun fn-subst (x fields pc bytes regs others)
    "X, an expression of one instruction's symexec under the state view (*SX-STATE-VIEW*), with its FIELDS'
     values, the pc (the symbol PC) the word's address PC and the next pc ((:slot npc)) the next word's, each
     register (:reg n) the value REGS gives it and each other place the value OTHERS gives it"
    (cond ((and (symbolp x) (assoc x fields)) (cdr (assoc x fields)))
          ((eq x 'pc) pc)
          ((atom x) x)
          ((eq (car x) 'quote) x)
          ((equal x '(:slot npc)) (+ pc bytes))
          ((eq (car x) :reg)
           (let ((n (fn-subst (second x) fields pc bytes regs others)))
             (if (integerp n)
                 (let ((v (assoc n regs))) (if v (cdr v) (list :reg n)))
                 (list :reg n))))
          ((assoc x others :test #'equal) (cdr (assoc x others :test #'equal)))
          (t (cons (fn-subst (car x) fields pc bytes regs others)
                   (fn-subst (cdr x) fields pc bytes regs others)))))

  ;; the operations FN-FOLD computes when every operand is an integer: core's integer vocabulary
  (defparameter *fn-fold-ops*
    '("+" "-" "*" "LOGAND" "LOGIOR" "LOGXOR" "LOGNOT" "ASH" "INTEGER-LENGTH" "FLOOR" "CEILING" "MOD" "REM"
      "ONES" "WRAP" "SEXT" "ROTL" "ROTR" "MIN" "MAX" "ABS" "LOGCOUNT" "LDB" "LOGBITP" "BSWAP" "CLZ"))

  (defconstant +fn-fold-bits+ 1023
    "the widest integer FN-FOLD computes: ctil's at transpile time are 1024-bit two's complement
     (tools/btil/src/lisp.h), an operation past that an error (builtin.c, CHK-OVF)")

  (defconstant +fn-fold-mask-bits+ 510
    "the widest mask ctil makes at transpile time (builtin.c's LOW-MASK: a byte size past 510 is an error), so
     the widest WRAP, SEXT, LDB, ROTL, ROTR, BSWAP and CLZ that FN-FOLD computes")

  (defvar *fn-fold-refused* nil "why FN-FOLD left an operation of integers uncomputed, or nil")

  (defun fn-fold-past (y)
    "why computing Y, an operation of integers, could stop ctil (a result wider than +FN-FOLD-BITS+, a mask
     wider than +FN-FOLD-MASK-BITS+, a division by zero), its shift count or width named; or nil"
    (let ((name (symbol-name (car y))) (args (cdr y)))
      (flet ((len (v) (if (integerp v) (integer-length v) 0))
             (past (n what) (and (> n +fn-fold-bits+)
                                 (format nil "(~(~A~) ...) ~A: up to ~D bits, past the ~D that are computed"
                                         (car y) what n +fn-fold-bits+)))
             (wide (n what) (and (integerp n) (> n +fn-fold-mask-bits+)
                                 (format nil "(~(~A~) ...) ~A: a mask past the ~D bits that are made"
                                         (car y) what +fn-fold-mask-bits+))))
        (cond ((string= name "ASH")
               (and (integerp (second args)) (> (second args) 0)
                    (past (+ (len (first args)) (second args)) (format nil "by ~D" (second args)))))
              ((string= name "ONES")
               (past (+ (or (first args) 0) (or (second args) 0)) (format nil "of ~D bits" (first args))))
              ((string= name "LDB")
               (or (wide (second (first args)) (format nil "of ~D bits" (second (first args))))
                   (past (third (first args)) (format nil "at ~D" (third (first args))))))
              ((member name '("WRAP" "SEXT" "ROTL" "ROTR" "BSWAP" "CLZ") :test #'string=)
               (wide (first args) (format nil "of width ~D" (first args))))
              ;; the bounds below are ucas's exact ranges over operands of integer-length a, b, ... (x in -2^a ..
              ;; 2^a - 1, every point; PR #2157): a product of any number of factors, the sum of their lengths
              ;; plus one ((-2^a)(-2^b) is 2^(a + b)); a sum or a difference of n operands, the longest plus
              ;; integer-length (n - 1), at least one (a negation's too); a magnitude or a quotient, the
              ;; dividend's plus one (-2^a's magnitude, and its quotient by -1, is 2^a)
              ((string= name "*")
               (past (+ (reduce #'+ (mapcar #'len args)) 1) "of a product"))
              ((member name '("+" "-") :test #'string=)
               (past (+ (reduce #'max (mapcar #'len args) :initial-value 0) (max 1 (integer-length (- (length args) 1))))
                     "of a sum"))
              ((string= name "ABS") (past (+ (len (first args)) 1) "of a magnitude"))
              ((member name '("FLOOR" "CEILING" "MOD" "REM") :test #'string=)
               (if (eql (second args) 0)
                   (format nil "(~(~A~) ...) by zero" (car y))
                   (past (+ (len (first args)) 1) "of a quotient")))
              ((string= name "LOGBITP")
               (and (integerp (first args)) (or (< (first args) 0) (> (first args) +fn-fold-bits+))
                    (format nil "(logbitp ~D ...): no bit of the ~D that are computed" (first args) +fn-fold-bits+)))
              (t nil)))))

  (defun fn-fold (x)
    "X with each operation of *FN-FOLD-OPS* whose operands are integers (LDB's byte specifier of integers)
     computed: the fields' values make most of a description's field arithmetic constant. An operation that
     could stop ctil (FN-FOLD-PAST) is not computed: *FN-FOLD-REFUSED* says which. ONES is computed as
     (ash (lognot (ash -1 n)) pos), whose steps are no wider than its result, and a right shift by more
     than +FN-FOLD-BITS+ as the sign it leaves (ctil's ASH takes no count past 32 bits)"
    (if (or (atom x) (eq (car x) 'quote))
        x
        (let ((y (cons (car x) (mapcar #'fn-fold (cdr x)))))
          (if (and (symbolp (car y)) (member (symbol-name (car y)) *fn-fold-ops* :test #'string=)
                   (every (lambda (a) (or (integerp a)
                                          (and (consp a) (eq (car a) 'byte) (every #'integerp (cdr a)))))
                          (cdr y)))
              (let ((past (fn-fold-past y)) (name (symbol-name (car y))))
                (cond (past (setq *fn-fold-refused* past) y)
                      ((and (string= name "ONES") (<= 1 (length (cdr y)) 2) (>= (second y) 0)
                            (or (null (cddr y)) (>= (third y) 0)))
                       (ash (lognot (ash -1 (second y))) (or (third y) 0)))
                      ((and (string= name "ASH") (< (third y) (- +fn-fold-bits+)))
                       (if (< (second y) 0) -1 0))
                      (t (let ((v (eval y))) (if (integerp v) v y)))))
              y))))

  (defun fn-step (isa w pc regs others stores &key decode)
    "the instruction W at PC of ISA run on REGS and OTHERS (alists: register number or place -> value), after the
     STORES so far -> (values regs others new-stores next why): NEXT the next pc it writes (nil: none), WHY a
     refusal naming the word"
    (let* ((control (find-control isa nil))
           (bytes (or (getf control :insn-bytes) 4))
           (insn (find (funcall decode w) (isa-insns (find-isa isa)) :key #'insn-index)))
      (unless insn
        (return-from fn-step (values nil nil nil nil (format nil "~8,'0X at ~X: no instruction" w pc))))
      (let* ((fields (mapcar (lambda (f) (cons (first f) (ldb (byte (third f) (second f)) w))) (insn-fields insn)))
             (ws (let ((*sx-state-view* t)) (guest-writes insn fields)))
             (seen nil) (new-regs nil) (new-others nil) (new-stores nil) (next nil))
        (flet ((why (text)
                 (return-from fn-step
                   (values nil nil nil nil (format nil "~8,'0X at ~X (~(~A~)): ~A" w pc (insn-name insn) text))))
               (sub (e) (let* ((*fn-fold-refused* nil) (v (fn-fold (fn-subst e fields pc bytes regs others))))
                          (when *fn-fold-refused*
                            (return-from fn-step
                              (values nil nil nil nil
                                      (format nil "~8,'0X at ~X (~(~A~)): ~A" w pc (insn-name insn) *fn-fold-refused*))))
                          (simp v))))
          (dolist (x ws)
            (when (eq (cdr x) :unknown)
              (why (format nil "its write of ~S is not described" (car x))))
            (when (and stores (fn-reads-memory-p (cdr x)))
              (why "a read of memory after a store (memory order is not modelled yet)")))
          ;; latest first: a place written twice keeps its latest write; the stores in order
          (dolist (x ws)
            (let ((key (car x)))
              (cond ((fn-store-p key)
                     (let ((s (cdr x)))
                       (push (list (second s) (sub (third s)) (sub (fourth s))) new-stores)))
                    ((and (consp key) (eq (car key) :effect))
                     (why (format nil "an effect, ~(~A~), other than a store" (second key))))
                    ((member key seen :test #'equal))
                    (t
                     (push key seen)
                     (cond ((eq (car key) :reg)
                            (let ((n (sub (second key))))
                              (unless (integerp n) (why (format nil "a register write to ~S" key)))
                              (push (cons n (sub (cdr x))) new-regs)))
                           ((equal key '(:place (:slot npc))) (setq next (sub (cdr x))))
                           ((eq (car key) :place) (push (cons (second key) (sub (cdr x))) new-others))
                           (t (push (cons (sub key) (sub (cdr x))) new-others)))))))
          ;; the instruction's writes all read the state before it
          (dolist (r new-regs) (setq regs (cons r (remove (car r) regs :key #'car))))
          (dolist (o new-others) (setq others (cons o (remove (car o) others :key #'car :test #'equal))))
          (values regs others new-stores next nil)))))

  (defun fn-target (next pc bytes)
    "NEXT, an instruction's next pc at PC, as control: (:fall), (:jump target), (:cond test taken not-taken),
     or (:leave next) (an address the function does not give: a return, through a register)"
    (cond ((null next) (list :fall))
          ((integerp next) (if (= next (+ pc bytes)) (list :fall) (list :jump next)))
          ((and (consp next) (eq (car next) 'if) (= (length next) 4) (integerp (third next)) (integerp (fourth next)))
           (list :cond (second next) (third next) (fourth next)))
          (t (list :leave next))))

  (defun fn-loop-of (isa abi-name words org decode)
    "the one loop of WORDS: (values header back-edge) as word indices, (values nil nil) when there is none,
     or (values nil nil why): a call (a jump that writes ABI-NAME's link register), or a branch back whose loop
     is not one straight run of words"
    (let* ((bytes (or (getf (find-control isa nil) :insn-bytes) 4)) (back nil) (n (length words))
           (lr (abi-reg-number abi-name (abi abi-name :link))))
      (loop for w in words for k from 0 for pc = (+ org (* k bytes))
            do (multiple-value-bind (r o st next why) (fn-step isa w pc nil nil nil :decode decode)
                 (declare (ignore o st))
                 (when why (return-from fn-loop-of (values nil nil why)))
                 (let ((c (fn-target next pc bytes)))
                   (when (and (eq (first c) :jump) (assoc lr r))
                     (return-from fn-loop-of
                       (values nil nil (format nil "~8,'0X at ~X: a call to ~X (it writes the link register): not a leaf"
                                               w pc (second c)))))
                   (dolist (to (case (first c) (:jump (list (second c))) (:cond (cddr c))))
                     (when (<= to pc)
                       (when back
                         (return-from fn-loop-of (values nil nil (format nil "a second branch back, at ~X: not yet" pc))))
                       (unless (and (>= to org) (zerop (mod (- to org) bytes)))
                         (return-from fn-loop-of (values nil nil (format nil "a branch back to ~X, no word's start" to))))
                       (setq back (cons (floor (- to org) bytes) k))))
                   )))
      (when back
        ;; the loop's words run straight: no other branch in them
        (loop for k from (car back) below (cdr back) for pc = (+ org (* k bytes))
              do (multiple-value-bind (r o st next) (fn-step isa (nth k words) pc nil nil nil :decode decode)
                   (declare (ignore r o st))
                   (unless (eq (first (fn-target next pc bytes)) :fall)
                     (return-from fn-loop-of
                       (values nil nil (format nil "a branch at ~X inside the loop of ~X to ~X: not yet"
                                               pc (+ org (* bytes (car back))) (+ org (* bytes (cdr back))))))))))
      (when (and back (>= (cdr back) n)) (setq back nil))
      (if back (values (car back) (cdr back)) (values nil nil))))

  (defun fn-tree-has (x leaf)
    (cond ((equal x leaf) t) ((atom x) nil) (t (or (fn-tree-has (car x) leaf) (fn-tree-has (cdr x) leaf)))))

  (defun fn-slots (isa &rest xs)
    "the (:slot name) leaves of XS with their widths: the ISA's state fields', 64 for the ones this file makes"
    (let ((names nil) (fields (mapcar (lambda (f) (cons (first f) (second f))) (state-fields isa))))
      (labels ((walk (x) (cond ((atom x))
                               ((and (eq (car x) :slot) (symbolp (second x))) (pushnew (second x) names))
                               (t (walk (car x)) (walk (cdr x))))))
        (dolist (x xs) (walk x)))
      (mapcar (lambda (n) (cons n (let ((f (assoc n fields))) (if (and f (integerp (cdr f))) (cdr f) 64)))) names)))

  (defun fn-walk (isa abi-name words meaning &key decode (org 0) (max 256) (paths-max 16))
    "the paths of the leaf function WORDS from its entry (the header): (values paths why), each path a plist
     (:conds (test ...) :regs alist :others alist :stores list :next e :rows loop-rows :pass leaf)"
    (let* ((bytes (or (getf (find-control isa nil) :insn-bytes) 4))
           (n (length words)) (done nil)
           (env (loop for a in (getf meaning :args) for r in (abi-args abi-name :int)
                      collect (cons a (list :reg (abi-reg-number abi-name r)))))
           (loop-spec (getf meaning :loop))
           (pass (list :slot 'fn-pass))
           (width (or (abi abi-name :word-bits) 64)))
      (multiple-value-bind (head back why) (fn-loop-of isa abi-name words org decode)
        (when why (return-from fn-walk (values nil why)))
        (when (and head (null loop-spec))
          (return-from fn-walk (values nil (format nil "a loop from ~X to ~X, and the meaning declares none"
                                                   (+ org (* bytes head)) (+ org (* bytes back))))))
        (labels ((at-k (e k) (sublis (cons (cons (getf loop-spec :pass) k) env) e))
                 (prove (a b conds)
                   (prove-same a b :reg-width width :isa isa :assume (and conds (cons 'and conds))
                                   :slots (fn-slots isa a b conds)))
                 (run-loop (regs others stores conds)
                   ;; the loop by induction on the passes done, K (the header)
                   (let* ((at (mapcar (lambda (x) (cons (abi-reg-number abi-name (first x)) (second x)))
                                      (getf loop-spec :at)))
                          (names (mapcar (lambda (x) (cons (abi-reg-number abi-name (first x)) (first x)))
                                         (getf loop-spec :at)))
                          (k1 (list 'wrap width (list '+ pass 1)))
                          (rows nil) (carry nil))
                     (dolist (a at)
                       (push (list (format nil "loop entry ~(~A~)" (cdr (assoc (car a) names)))
                                   (prove (or (cdr (assoc (car a) regs)) (list :reg (car a))) (at-k (cdr a) 0) conds))
                             rows))
                     ;; the header after K passes: the :at registers their meaning, every other place the body
                     ;; writes a leaf of its own, which no pass may read before writing it
                     (multiple-value-bind (r1 o1) (run-body regs others stores)
                       (dolist (x r1)
                         (unless (or (assoc (car x) at) (equal (cdr x) (cdr (assoc (car x) regs))))
                           (push (cons (car x) (list :slot (intern (format nil "FN-CARRY-R~D" (car x)) :isel))) carry)))
                       (loop for x in o1 for i from 0
                             unless (equal (cdr x) (cdr (assoc (car x) others :test #'equal)))
                               do (push (cons (car x) (list :slot (intern (format nil "FN-CARRY-P~D" i) :isel))) carry)))
                     (let ((hregs (append (mapcar (lambda (a) (cons (car a) (at-k (cdr a) pass))) at)
                                          (remove-if-not #'integerp carry :key #'car)
                                          (remove-if (lambda (x) (or (assoc (car x) at) (assoc (car x) carry))) regs)))
                           (hothers (append (remove-if #'integerp carry :key #'car)
                                            (remove-if (lambda (x) (assoc (car x) carry :test #'equal)) others))))
                       (multiple-value-bind (r2 o2 st2 cont why) (run-body hregs hothers stores)
                         (when why (return-from fn-walk (values nil why)))
                         (let ((outs (append (mapcar (lambda (a) (cdr (assoc (car a) r2))) at) st2 (list cont))))
                           (dolist (c carry)
                             (when (fn-tree-has outs (cdr c))
                               (return-from fn-walk
                                 (values nil (format nil "~S carries a value from one pass to the next; the loop's :at does not name it"
                                                     (if (integerp (car c)) (list :reg (car c)) (car c))))))))
                         (when (and st2 (some #'fn-reads-memory-p (append (mapcar #'cdr r2) (mapcar #'cdr o2) st2 (list cont))))
                           (return-from fn-walk
                             (values nil "a loop that reads and stores memory (each pass's reads apart from the earlier passes' stores): not yet")))
                         (dolist (a at)
                           (push (list (format nil "loop step ~(~A~)" (cdr (assoc (car a) names)))
                                       (prove (or (cdr (assoc (car a) r2)) (list :reg (car a))) (at-k (cdr a) k1) conds))
                                 rows))
                         (let ((want (getf loop-spec :stores)))
                           (if (/= (length st2) (length want))
                               (push (list "loop stores" (list :refuted (format nil "~D stores a pass, the meaning has ~D"
                                                                                (length st2) (length want))))
                                     rows)
                               (loop for g in st2 for m in want for i from 0
                                     do (if (/= (first g) (first m))
                                            (push (list (format nil "loop store ~D" i)
                                                        (list :refuted (format nil "~D bits, the meaning's ~D" (first g) (first m))))
                                                  rows)
                                            (progn (push (list (format nil "loop store ~D's address" i)
                                                               (prove (second g) (at-k (second m) pass) conds)) rows)
                                                   (push (list (format nil "loop store ~D's value" i)
                                                               (prove (third g) (at-k (third m) pass) conds)) rows))))))
                         (push (list "loop goes on unless its exit holds"
                                     (prove (list 'b2i cont) (list 'b2i (list 'not (at-k (getf loop-spec :exit) pass))) conds))
                               rows)
                         ;; after the loop: the pass K the last, the :at registers at K + 1
                         (values (append (mapcar (lambda (a) (cons (car a) (at-k (cdr a) k1))) at)
                                         (remove-if (lambda (x) (assoc (car x) at)) r2))
                                 o2
                                 (append conds (list (at-k (getf loop-spec :exit) pass)))
                                 (reverse rows)
                                 st2)))))
                 (run-body (regs others stores)
                   ;; the loop's words once, from the header: (values regs others stores continue why)
                   (let ((st nil) (cont nil))
                     (loop for k from head to back for pc = (+ org (* k bytes))
                           do (multiple-value-bind (r o s next why) (fn-step isa (nth k words) pc regs others (append stores st)
                                                                             :decode decode)
                                (when why (return-from run-body (values nil nil nil nil why)))
                                (setq regs r others o st (append st s))
                                (when (= k back)
                                  (let ((c (fn-target next pc bytes)) (hpc (+ org (* bytes head))))
                                    (setq cont (cond ((and (eq (first c) :cond) (eql (third c) hpc)) (second c))
                                                     ((and (eq (first c) :cond) (eql (fourth c) hpc)) (list 'not (second c)))
                                                     (t (return-from run-body
                                                          (values nil nil nil nil (format nil "the loop's branch back at ~X is not conditional" pc))))))))))
                     (values regs others st cont nil))))
          ;; a path: (index regs others stores conds rows steps stored), STORED when its loop stored (a read
          ;; after it is then a read after a store)
          (let ((todo (list (list 0 nil nil nil nil nil 0 nil))))
            (loop while todo
                  do (destructuring-bind (k regs others stores conds rows steps stored) (pop todo)
                       (loop
                         (when (>= steps max) (return-from fn-walk (values nil (format nil "no return in ~D steps" max))))
                         (when (or (< k 0) (>= k n))
                           (return-from fn-walk (values nil (format nil "a path runs to ~X, past the words" (+ org (* k bytes))))))
                         (if (and head (= k head))
                             (multiple-value-bind (r o c lrows lst) (run-loop regs others stores conds)
                               (when lst (setq stored t))
                               (setq regs r others o conds c rows (append rows lrows) k (+ back 1) steps (+ steps 1)))
                             (let ((pc (+ org (* k bytes))))
                               (multiple-value-bind (r o st next why) (fn-step isa (nth k words) pc regs others
                                                                                 (if stored (cons :loop stores) stores)
                                                                                 :decode decode)
                                 (when why (return-from fn-walk (values nil why)))
                                 (let ((c (fn-target next pc bytes))
                                       (called (let ((lr (abi-reg-number abi-name (abi abi-name :link))))
                                                 (not (eq (assoc lr r) (assoc lr regs))))))
                                   (setq regs r others o stores (append stores st) steps (+ steps 1))
                                   (flet ((index (to)
                                            (unless (and (> to pc) (zerop (mod (- to org) bytes)))
                                              (return-from fn-walk (values nil (format nil "a branch at ~X to ~X: not a forward one to a word" pc to))))
                                            (floor (- to org) bytes)))
                                     (ecase (first c)
                                       (:fall (setq k (+ k 1)))
                                       (:jump
                                        ;; a jump that writes the link register is a call
                                        (when called
                                          (return-from fn-walk
                                            (values nil (format nil "~8,'0X at ~X: a call to ~X (it writes the link register): not a leaf"
                                                                (nth k words) pc (second c)))))
                                        (setq k (index (second c))))
                                       (:cond
                                        (when (>= (length done) paths-max)
                                          (return-from fn-walk (values nil (format nil "more than ~D paths" paths-max))))
                                        (push (list (index (fourth c)) regs others stores (append conds (list (list 'not (second c)))) rows steps stored)
                                              todo)
                                        (setq conds (append conds (list (second c))) k (index (third c))))
                                       (:leave
                                        (push (list :conds conds :regs regs :others others :stores stores :next (second c) :rows rows)
                                              done)
                                        (return)))))))))))
            (values (reverse done) nil))))))

  (defun fn-kept (abi-name place)
    "what ABI ABI-NAME keeps of PLACE across a call: nil (the caller's to keep: a flag or a register of
     another file that :callee-saved-bits does not name), ((lsb width) ...) (the bits it names), or :none
     (PLACE is no flag or register: the ABI says nothing of it)"
    (let ((file (cond ((and (consp place) (eq (car place) :flag) (symbolp (second place))) (second place))
                      ((and (consp place) (eq (car place) :rf) (symbolp (second place))) (second place))))
          (n (and (consp place) (eq (car place) :rf) (third place))))
      (if (null file)
          :none
          (loop for (f first last lsb width) in (abi abi-name :callee-saved-bits)
                when (and (string= (symbol-name f) (symbol-name file))
                          (or (null n) (and (integerp n) (<= first n last))))
                  collect (list lsb width)))))

  (defun fn-effect (isa abi-name words &key decode (org 0) (max 256))
    "the effect of the straight-line leaf function WORDS of ISA under the ABI ABI-NAME from its entry at ORG
     (the header), or (values nil why)"
    (multiple-value-bind (paths why) (fn-walk isa abi-name words nil :decode decode :org org :max max)
      (cond (why (values nil why))
            ((cdr paths) (values nil (format nil "~D paths (it branches): FN-PROVE takes them" (length paths))))
            (t (let ((p (first paths)))
                 (values (list :regs (sort (copy-list (getf p :regs)) #'< :key #'car) :others (getf p :others)
                               :stores (getf p :stores) :next (getf p :next))
                         nil))))))

  (defun fn-prove (isa abi-name words meaning &key decode (org 0))
    "(values verdict rows): is the leaf function WORDS of ISA under the ABI ABI-NAME equal to MEANING? (the header)"
    (let ((args (getf meaning :args)) (results (getf meaning :results)))
      (when (> (length args) (length (abi-args abi-name :int)))
        (return-from fn-prove
          (values (list :refused (format nil "~D arguments, the ABI ~(~A~) passes ~D in registers"
                                         (length args) abi-name (length (abi-args abi-name :int))))
                  nil)))
      (when (> (length results) (length (abi-results abi-name :int)))
        (return-from fn-prove
          (values (list :refused (format nil "~D results, the ABI ~(~A~) returns ~D in registers"
                                         (length results) abi-name (length (abi-results abi-name :int))))
                  nil)))
      (multiple-value-bind (paths why) (fn-walk isa abi-name words meaning :decode decode :org org)
        (unless paths
          (return-from fn-prove (values (list :refused why) nil)))
        (let* ((num (lambda (name) (abi-reg-number abi-name name)))
               ;; the arguments, and the loop's pass: after the loop, the last pass
               (env (append (loop for a in args for r in (abi-args abi-name :int)
                                  collect (cons a (list :reg (funcall num r))))
                            (let ((k (getf (getf meaning :loop) :pass))) (and k (list (cons k (list :slot 'fn-pass)))))))
               (width (or (abi abi-name :word-bits) 64))
               (rows nil))
          (loop for p in paths for i from 1
                do (let* ((conds (getf p :conds))
                          (assume (and conds (cons 'and conds)))
                          (pre (if (cdr paths) (format nil "path ~D: " i) ""))
                          (regs (getf p :regs)))
                     (flet ((value (n) (let ((v (assoc n regs))) (if v (cdr v) (list :reg n))))
                            (row (what a b)
                              (push (list (concatenate 'string pre what)
                                          (prove-same a b :reg-width width :isa isa :assume assume
                                                          :slots (fn-slots isa a b assume)))
                                    rows))
                            (fail (what why) (push (list (concatenate 'string pre what) (list :refuted why)) rows)))
                       (dolist (r (getf p :rows)) (push (list (concatenate 'string pre (first r)) (second r)) rows))
                       (row "returns" (getf p :next) (list :reg (funcall num (abi abi-name :link))))
                       (loop for e in results for r in (abi-results abi-name :int)
                             do (row (format nil "~(~A~)" r) (value (funcall num r)) (sublis env e)))
                       (dolist (r (cons (abi abi-name :sp) (abi abi-name :callee-saved)))
                         (let ((n (funcall num r)))
                           (when (assoc n regs)
                             (row (format nil "~(~A~) kept" r) (value n) (list :reg n)))))
                       (let ((got (getf p :stores)) (want (getf meaning :stores)))
                         (if (/= (length got) (length want))
                             (fail "stores" (format nil "~D stores, the meaning has ~D" (length got) (length want)))
                             (loop for g in got for m in want for j from 0
                                   do (if (/= (first g) (first m))
                                          (fail (format nil "store ~D" j) (format nil "~D bits, the meaning's ~D" (first g) (first m)))
                                          (progn (row (format nil "store ~D's address" j) (second g) (sublis env (second m)))
                                                 (row (format nil "store ~D's value" j) (third g) (sublis env (third m))))))))
                       ;; the other places: a flag or a register of another file is the caller's to keep unless the
                       ;; ABI's :callee-saved-bits names it (as a scratch register is); anything else, no meaning declares
                       (dolist (o (getf p :others))
                         (let ((kept (fn-kept abi-name (car o))))
                           (cond ((null kept))
                                 ((eq kept :none) (fail (format nil "~S" (car o)) "a place the meaning does not declare"))
                                 (t (dolist (b kept)
                                      (row (format nil "~S kept" (car o))
                                           (list 'ldb (list 'byte (second b) (first b)) (cdr o))
                                           (list 'ldb (list 'byte (second b) (first b)) (car o)))))))))))
          (setq rows (reverse rows))
          (let ((bad (find-if-not (lambda (r) (eq (first (second r)) :proved)) rows)))
            (values (if bad (cons (first (second bad)) (cons (first bad) (rest (second bad)))) (list :proved))
                    rows)))))))
