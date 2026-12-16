;;;; fnprove.lisp - a guest's leaf function as one unit: its effect from the description, proved equal to a meaning.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A function found in guest code (by its words, src/core/sigmatch.lisp, or
;;;; by its symbol) can be replaced as a whole when its effect is known and
;;;; equal to a declared meaning (docs/plan.md, Track 1: proved macro
;;;; rewrites). This file does the straight-line case: a leaf function whose
;;;; words run in order to its return. Nothing here names an ISA or an ABI:
;;;; what an instruction does is its description's (GUEST-WRITES, the symexec
;;;; of its semantics, as src/rec/devirt.lisp reads it), and which registers
;;;; are arguments, results, the link and the callee-saved ones is the ABI's
;;;; (src/core/abi.lisp).
;;;;
;;;;   (fn-effect ISA WORDS :decode DECODE [:org ORG :max N])
;;;;     -> (values EFFECT nil) or (values nil WHY)
;;;;
;;;; runs WORDS (the instruction words from the function's entry at ORG;
;;;; DECODE, the ISA's DEFINE-DECODER, a word -> its instruction's index)
;;;; symbolically: each register is an expression of the registers' values at
;;;; the entry, (:reg n), and of memory. Each instruction's writes are its
;;;; GUEST-WRITES with the word's field values, each register it reads the
;;;; value the instructions before it left there and the pc the word's
;;;; address. EFFECT is (:insns K :regs ((n . e) ...) :others ((place . e)
;;;; ...) :stores ((bits address value) ...) :next E): the registers written,
;;;; the other places written, the stores in order, and the next pc of the
;;;; K-th word, the first that writes it. Refused, WHY naming the word: a
;;;; word no instruction decodes; an instruction whose writes the
;;;; description does not give (:unknown) or that may raise; an effect other
;;;; than a store; a read of memory after a store (memory order is not
;;;; modelled yet); an ISA with delay slots (DEFCONTROL :delay, MIPS: not
;;;; yet); field arithmetic whose result could be wider than 1023 bits
;;;; (FN-FOLD names the shift count or width: ctil's integers at transpile
;;;; time are 1024 bits); no next-pc write in MAX words.
;;;;
;;;;   (fn-prove ISA ABI WORDS MEANING :decode DECODE [:org ORG])
;;;;     -> (values VERDICT ROWS)
;;;;
;;;; MEANING is (:args (NAME ...) :results (E ...) [:stores ((BITS A V) ...)]):
;;;; each NAME the ABI's next integer argument register's value at the entry,
;;;; each E the value of the ABI's next integer result register, written in
;;;; core's vocabulary (memory read in the guest's own form, its address as
;;;; the description computes it). ROWS are (WHAT RESULT) for each check, by
;;;; PROVE-SAME (prove.lisp): the next pc is the link register's value at
;;;; the entry (the function returns); each result is its meaning; the stack
;;;; pointer and every callee-saved register written hold their entry value;
;;;; the stores are the meaning's, one for one; a flag or a register of
;;;; another file written is the caller's to keep (as a scratch register is)
;;;; unless the ABI's :callee-saved-bits names it, whose bits then hold their
;;;; entry value; no other place is written.
;;;; VERDICT is :proved when every row is, else the first row's verdict that
;;;; is not (:refuted, with its counterexample, :unknown or :unsupported), or
;;;; :refused with FN-EFFECT's reason.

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

  (defun fn-subst (x fields pc-form pc regs others)
    "X, an expression of one instruction's symexec, with its FIELDS' values, the pc's place PC-FORM as the
     word's address PC, each register (:reg n) the value REGS gives it and each other place OTHERS gives one"
    (cond ((and (symbolp x) (assoc x fields)) (cdr (assoc x fields)))
          ((atom x) x)
          ((eq (car x) 'quote) x)
          ((equal x pc-form) pc)
          ((eq (car x) :reg)
           (let ((n (fn-subst (second x) fields pc-form pc regs others)))
             (if (integerp n)
                 (let ((v (assoc n regs))) (if v (cdr v) (list :reg n)))
                 (list :reg n))))
          ((assoc x others :test #'equal) (cdr (assoc x others :test #'equal)))
          (t (cons (fn-subst (car x) fields pc-form pc regs others)
                   (fn-subst (cdr x) fields pc-form pc regs others)))))

;; the operations FN-FOLD computes when every operand is an integer: core's integer vocabulary
  (defparameter *fn-fold-ops*
    '("+" "-" "*" "LOGAND" "LOGIOR" "LOGXOR" "LOGNOT" "ASH" "INTEGER-LENGTH" "FLOOR" "CEILING" "MOD" "REM"
      "ONES" "WRAP" "SEXT" "ROTL" "ROTR" "MIN" "MAX" "ABS" "LOGCOUNT" "LDB" "LOGBITP" "BSWAP" "CLZ"))

  (defconstant +fn-fold-bits+ 1023
    "the widest integer FN-FOLD computes: ctil's at transpile time are 1024-bit two's complement
     (tools/btil/src/lisp.h), an operation past that an error (builtin.c, CHK-OVF)")

  (defvar *fn-fold-refused* nil "why FN-FOLD left an operation of integers uncomputed, or nil")

  (defun fn-fold-past (y)
    "why Y, an operation of integers, could give an integer wider than +FN-FOLD-BITS+ (its shift count or
     width named), or nil"
    (let ((name (symbol-name (car y))) (args (cdr y)))
      (flet ((len (v) (if (integerp v) (integer-length v) 0))
             (past (n what) (and (> n +fn-fold-bits+)
                                 (format nil "(~(~A~) ...) ~A: up to ~D bits, past the ~D that are computed"
                                         (car y) what n +fn-fold-bits+))))
        (cond ((string= name "ASH")
               (and (integerp (second args)) (> (second args) 0)
                    (past (+ (len (first args)) (second args)) (format nil "by ~D" (second args)))))
              ((string= name "ONES")
               (past (+ (or (first args) 0) (or (second args) 0)) (format nil "of ~D bits" (first args))))
              ((string= name "LDB")
               (past (max (second (first args)) (third (first args)))
                     (format nil "of ~D bits at ~D" (second (first args)) (third (first args)))))
              ((member name '("WRAP" "SEXT" "ROTL" "ROTR" "BSWAP" "CLZ") :test #'string=)
               (past (first args) (format nil "of width ~D" (first args))))
              ((string= name "*")
               (past (reduce #'+ (mapcar #'len args)) "of a product"))
              ((member name '("+" "-") :test #'string=)
               (past (+ (reduce #'max (mapcar #'len args) :initial-value 0) (length args)) "of a sum"))
              (t nil)))))

  (defun fn-fold (x)
    "X with each operation of *FN-FOLD-OPS* whose operands are integers (LDB's byte specifier of integers)
     computed: the fields' values make most of a description's field arithmetic constant. A shift count or a
     width that could give an integer past +FN-FOLD-BITS+ is not computed: *FN-FOLD-REFUSED* says which"
    (if (or (atom x) (eq (car x) 'quote))
        x
        (let ((y (cons (car x) (mapcar #'fn-fold (cdr x)))))
          (if (and (symbolp (car y)) (member (symbol-name (car y)) *fn-fold-ops* :test #'string=)
                   (every (lambda (a) (or (integerp a)
                                          (and (consp a) (eq (car a) 'byte) (every #'integerp (cdr a)))))
                          (cdr y)))
              (let ((past (fn-fold-past y)))
                (if past
                    (progn (setq *fn-fold-refused* past) y)
                    (let ((v (eval y))) (if (integerp v) v y))))
              y))))

  (defun fn-effect (isa words &key decode (org 0) (max 64))
    "the effect of the leaf function WORDS of ISA from its entry at ORG (the header), or (values nil why)"
    (let* ((control (find-control isa nil))
           (pc-form (getf control :pc)) (npc-form (getf control :npc))
           (bytes (or (getf control :insn-bytes) 4))
           (insns (isa-insns (find-isa isa)))
           (regs nil) (others nil) (stores nil))
      (when (and (integerp (getf control :delay)) (> (getf control :delay) 0))
        (return-from fn-effect
          (values nil (format nil "~(~A~) has delay slots (DEFCONTROL :delay ~D): not yet" isa (getf control :delay)))))
      (loop for w in words for k from 0 for pc = (+ org (* k bytes))
            do (when (>= k max)
                 (return-from fn-effect (values nil (format nil "no return in ~D words" max))))
               (let* ((ix (funcall decode w))
                      (insn (find ix insns :key #'insn-index)))
                 (unless insn
                   (return-from fn-effect (values nil (format nil "word ~D (~8,'0X): no instruction" k w))))
                 (let* ((fields (mapcar (lambda (f) (cons (first f) (ldb (byte (third f) (second f)) w))) (insn-fields insn)))
                        (ws (guest-writes insn fields))
                        (seen nil) (new-regs nil) (new-others nil) (new-stores nil) (next nil))
                   (flet ((why (text)
                            (return-from fn-effect
                              (values nil (format nil "word ~D (~8,'0X, ~(~A~)): ~A" k w (insn-name insn) text))))
                          (sub (e) (let* ((*fn-fold-refused* nil)
                                          (v (fn-fold (fn-subst e fields pc-form pc regs others))))
                                     (when *fn-fold-refused*
                                       (return-from fn-effect
                                         (values nil (format nil "word ~D (~8,'0X, ~(~A~)): ~A"
                                                             k w (insn-name insn) *fn-fold-refused*))))
                                     (simp v))))
                     (dolist (x ws)
                       ;; a branch or a call: an effect on the pc's or the next pc's place
                       (when (and (consp (car x)) (eq (car (car x)) :effect)
                                  (or (and (consp pc-form) (eq (second (car x)) (car pc-form)))
                                      (and (consp npc-form) (eq (second (car x)) (car npc-form)))))
                         (why "it writes the pc (a branch or a call): not a straight-line leaf"))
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
                                      ((and (eq (car key) :place) (equal (second key) npc-form))
                                       (setq next (sub (cdr x))))
                                      ((eq (car key) :place)
                                       (push (cons (second key) (sub (cdr x))) new-others))
                                      (t (push (cons (sub key) (sub (cdr x))) new-others)))))))
                     ;; the instruction's writes all read the state before it
                     (dolist (r new-regs) (setq regs (cons r (remove (car r) regs :key #'car))))
                     (dolist (o new-others) (setq others (cons o (remove (car o) others :key #'car :test #'equal))))
                     (setq stores (append stores new-stores))
                     (when next
                       (return-from fn-effect
                         (values (list :insns (+ k 1) :regs (sort (copy-list regs) #'< :key #'car)
                                       :others (reverse others) :stores stores :next next)
                                 nil)))))))
      (values nil (format nil "no return in its ~D words" (length words)))))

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

  (defun fn-prove (isa abi-name words meaning &key decode (org 0))
    "(values verdict rows): is the leaf function WORDS of ISA under the ABI ABI-NAME equal to MEANING? (the header)"
    (multiple-value-bind (eff why) (fn-effect isa words :decode decode :org org)
      (unless eff
        (return-from fn-prove (values (list :refused why) nil)))
      (let* ((num (lambda (name) (abi-reg-number abi-name name)))
             (args (getf meaning :args))
             (env (loop for a in args for r in (abi-args abi-name :int)
                        collect (cons a (list :reg (funcall num r)))))
             (width (or (abi abi-name :word-bits) 64))
             (regs (getf eff :regs))
             (rows nil))
        (when (> (length args) (length (abi-args abi-name :int)))
          (return-from fn-prove
            (values (list :refused (format nil "~D arguments, the ABI ~(~A~) passes ~D in registers"
                                           (length args) abi-name (length (abi-args abi-name :int))))
                    nil)))
        (when (> (length (getf meaning :results)) (length (abi-results abi-name :int)))
          (return-from fn-prove
            (values (list :refused (format nil "~D results, the ABI ~(~A~) returns ~D in registers"
                                           (length (getf meaning :results)) abi-name (length (abi-results abi-name :int))))
                    nil)))
        (flet ((value (n) (let ((v (assoc n regs))) (if v (cdr v) (list :reg n))))
               (row (what a b) (push (list what (prove-same a b :reg-width width :isa isa)) rows)))
          (row "returns" (getf eff :next) (list :reg (funcall num (abi abi-name :link))))
          (loop for e in (getf meaning :results) for r in (abi-results abi-name :int)
                do (row (format nil "~(~A~)" r) (value (funcall num r)) (sublis env e)))
          (dolist (r (cons (abi abi-name :sp) (abi abi-name :callee-saved)))
            (let ((n (funcall num r)))
              (when (assoc n regs)
                (row (format nil "~(~A~) kept" r) (value n) (list :reg n)))))
          (let ((got (getf eff :stores)) (want (getf meaning :stores)))
            (if (/= (length got) (length want))
                (push (list "stores" (list :refuted (format nil "~D stores, the meaning has ~D" (length got) (length want))))
                      rows)
                (loop for g in got for m in want for i from 0
                      do (if (/= (first g) (first m))
                             (push (list (format nil "store ~D" i)
                                         (list :refuted (format nil "~D bits, the meaning's ~D" (first g) (first m))))
                                   rows)
                             (progn (row (format nil "store ~D's address" i) (second g) (sublis env (second m)))
                                    (row (format nil "store ~D's value" i) (third g) (sublis env (third m))))))))
          ;; the other places: a flag or a register of another file is the caller's to keep unless the ABI's
          ;; :callee-saved-bits names it (as a scratch register is); anything else, no meaning declares
          (dolist (o (getf eff :others))
            (let ((kept (fn-kept abi-name (car o))))
              (cond ((null kept))
                    ((eq kept :none)
                     (push (list (format nil "~S" (car o)) (list :refuted "a place the meaning does not declare")) rows))
                    (t (dolist (b kept)
                         (row (format nil "~S kept" (car o))
                              (list 'ldb (list 'byte (second b) (first b)) (cdr o))
                              (list 'ldb (list 'byte (second b) (first b)) (car o)))))))))
        (setq rows (reverse rows))
        (let ((bad (find-if-not (lambda (r) (eq (first (second r)) :proved)) rows)))
          (values (if bad (cons (first (second bad)) (cons (first bad) (rest (second bad)))) (list :proved))
                  rows))))))
