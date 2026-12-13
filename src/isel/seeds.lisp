;;;; seeds.lisp - a guest's seeds derived from its description: the fields of a mode register its FP rules read.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A seed (front.lisp: SLOT POS WIDTH VALUE) is a field of a state slot that a pair plans at one value: the
;;;; instruction reads the field, the plan has it folded, and the recompiled code tests it, running the
;;;; interpreter where it differs (src/rec/gen.lisp, SEEDED-EMIT). A pair file used to name its seeds (the
;;;; PowerPC's FPSCR[RN], the SPU's FPSCR rounding modes). Here a guest's seeds come from its description,
;;;; with no list:
;;;;
;;;;   - the description's functions with an expansion (a symbol's :EXPANSION: A64's FP rules,
;;;;     src/isa/a64/fp.lisp) take a mode register's value as an argument: an instruction calls them with
;;;;     (reg R), R a single register of the ISA that is no flags register (A64's FPCR);
;;;;   - the expansion reads that argument by fields, (bit-field c POS WIDTH) or (bit-at c POS): each is a
;;;;     seed of R (RMode 22-23, FZ 24, DN 25, AHP 26, FZ16 19 where the model has half precision);
;;;;   - its value is the field's in R's reset value (the state's initial value: FPCR 0, round to nearest
;;;;     even, no flush, NaNs propagated), the mode a host's float tiles are made under (x86: MXCSR's reset
;;;;     value, x86vec.lisp).
;;;;
;;;; GUEST-SEEDS is GUEST-PLANS's default (autopair.lisp): every pair of the guest plans under the same seeds.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(guest-seeds))

  (defvar *guest-seeds-memo* nil "((isa . seeds) ...): GUEST-SEEDS's answers")

  (defun seed-mode-register (isa x)
    "the name (in :isel) of the single register of ISA that X, a canonical form, reads whole, when it is no
     flags register; else nil"
    (when (and (consp x) (eq (car x) :rf) (symbolp (second x)) (null (cddr x)))
      (let ((f (find-if (lambda (f) (core::same-name-p (core::rf-name f) (second x))) (core::find-regs isa nil))))
        (and f (null (core::rf-count f)) (not (core::rf-scratch f)) (not (eq (core::rf-role f) :flags))
             (guest-slot-sym (core::rf-name f))))))

  (defun seed-walk (x env fn)
    "call FN on each form of X, a canonical body, with ENV ((var . value) ...) the values its LETs bind to
     the variables in scope (a variable bound to a variable, the latter's)"
    (cond ((atom x) nil)
          ((eq (car x) 'quote) nil)
          ((and (member (car x) '(let let*)) (consp (cdr x)) (listp (second x)))
           (let ((inner env))
             (dolist (b (second x))
               (when (consp b)
                 (let ((v (second b)))
                   (seed-walk v (if (eq (car x) 'let*) inner env) fn)
                   (push (cons (first b) (if (and (symbolp v) (assoc v (if (eq (car x) 'let*) inner env)))
                                             (cdr (assoc v (if (eq (car x) 'let*) inner env)))
                                             v))
                         inner))))
             (dolist (y (cddr x)) (seed-walk y inner fn))))
          ;; a form, or a list of them (a COND's clause: its test is its head)
          (t (when (symbolp (car x)) (funcall fn x env))
             (dolist (y (if (consp (car x)) x (cdr x))) (seed-walk y env fn)))))

  (defun seed-value (x env)
    "X, a symbol of ENV, as its value; any other form as it is"
    (if (and (symbolp x) (assoc x env)) (cdr (assoc x env)) x))

  (defun seed-expansion-calls (isa body)
    "(fn register nargs) for each call in BODY, a canonical body, of a function with an expansion whose first
     argument after the state is a mode register of ISA"
    (let ((out nil))
      (seed-walk body nil
                 (lambda (x env)
                   (when (and (symbolp (car x)) (get (car x) :expansion) (consp (cdr x)) (consp (cddr x)))
                     (let ((r (seed-mode-register isa (seed-value (third x) env))))
                       (when r (pushnew (list (car x) r (length (cdddr x))) out :test #'equal))))))
      out))

  (defun seed-fields-read (body mark)
    "(pos width) of each field of MARK that BODY reads: (bit-field MARK pos width), (bit-at MARK pos)"
    (let ((out nil))
      (seed-walk body nil
                 (lambda (x env)
                   (when (and (member (car x) '(bit-field bit-at)) (consp (cdr x))
                              (eq (seed-value (second x) env) mark) (integerp (third x)))
                     (let ((w (if (eq (car x) 'bit-at) 1 (fourth x))))
                       (when (integerp w) (pushnew (list (third x) w) out :test #'equal))))))
      out))

  (defun seed-reset-value (isa reg)
    "the reset value of ISA's single register REG (in :isel): its state slot's initial value, 0 when the
     description gives none"
    (let* ((f (find-if (lambda (f) (core::same-name-p (core::rf-name f) reg)) (core::find-regs isa nil)))
           (acc (and f (core::rf-slot f)))
           (st (let ((info (find-isa isa))) (and info (core::isa-state info))))
           (make (and st (find-symbol (format nil "MAKE-~A" (symbol-name st)) (symbol-package st)))))
      (or (and acc make (fboundp make) (fboundp acc)
               (let ((v (funcall acc (funcall make)))) (and (integerp v) v)))
          0)))

  (defun guest-seeds (isa)
    "ISA's seeds, ((slot pos width value) ...): each field of a mode register that the expansions of its
     functions read (the header), at its reset value; nil for an ISA with none"
    (let ((hit (assoc isa *guest-seeds-memo*)))
      (if hit
          (cdr hit)
          (let ((calls nil) (seeds nil))
            (let ((*canon-expand-calls* nil))
              (dolist (insn (isa-insn-list isa))
                (dolist (c (seed-expansion-calls isa (cons 'progn (insn-canon insn))))
                  (pushnew c calls :test #'equal))))
            (dolist (c calls)
              (destructuring-bind (fn reg nargs) c
                (let* ((mark (make-symbol "MODE"))
                       (args (loop for k below nargs collect (make-symbol (format nil "A~D" k))))
                       (body (let ((*isa-context* isa) (*canon-expand-calls* t))
                               (canon (macroexpand-1 (list* (get fn :expansion) mark args)))))
                       (reset (seed-reset-value isa reg)))
                  (dolist (fw (seed-fields-read body mark))
                    (let ((s (list reg (first fw) (second fw) (ldb (byte (second fw) (first fw)) reset))))
                      (pushnew s seeds :test #'equal))))))
            (let ((sorted (sort seeds (lambda (a b) (or (string< (symbol-name (first a)) (symbol-name (first b)))
                                                        (and (string= (symbol-name (first a)) (symbol-name (first b)))
                                                             (< (second a) (second b))))))))
              (push (cons isa sorted) *guest-seeds-memo*)
              sorted))))))
