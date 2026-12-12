;;;; f8f8.lisp - F8 guests on an F8 host (each chip set on itself and on the other), covered, then run as host code.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The pairs of src/isa/f8 with itself, as c12c12.lisp is the CDC 160's:
;;;; the guest side reads each instruction's semantics as an expression to
;;;; cover (F8-INSN-RESULT: A), the host side (f8.lisp) the host model's
;;;; semantics as tiles, and the tree cover and the e-graph cover the one
;;;; with the other. F8-PLAN-CODE lists a plan's tiles in the order they
;;;; run (each leaves its result in A, the next one's operand), with its
;;;; field values: the host program, which F8-ASSEMBLE puts into bytes.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(f8-f8-tilings f8-plan-code))

  (defun f8-strategy (leaves)
    "the tree cover and the e-graph's, the cheaper; LEAVES ((field . width) ...)"
    (lambda (tg x assume guards-fn)
      (declare (ignore tg assume guards-fn))
      (multiple-value-bind (tc tp) (cover x :a leaves (make-hash-table :test 'equal))
        (multiple-value-bind (ec ep) (let ((*field-widths* leaves)) (eg-tile (static-split x) :a))
          (if (and ec (or (null tc) (< ec tc))) (values ec ep) (values tc tp))))))

  (defun f8-f8-tilings (guest host)
    "for each instruction of model GUEST with a result in A: (name cost
     plan), cost and plan nil when the tiles of model HOST cover none"
    (let ((h (f8-host host)) (out nil))
      (with-isel-host (h)
        (dolist (insn (isa-insn-list guest) (nreverse out))
          (multiple-value-bind (key e) (f8-insn-result insn)
            (when key
              (let ((leaves (mapcar (lambda (f) (cons (first f) (third f))) (insn-fields insn))))
                (multiple-value-bind (cost plan)
                    (one-write-result insn
                                      (lambda (i) (list (list (guest-assumptions i)
                                                              (list (cons '(:gpr 0) (simp e))) nil)))
                                      (f8-strategy leaves))
                  (push (list (insn-name insn) cost plan) out)))))))))

  (defun f8-plan-code (plan)
    "the tiles of PLAN in the order they run: ((op operand ...) ...), an
     operand a field's leaf (a guest field or a constant). An operand of
     kind :a is the plan before it, whose result is in A"
    (if (eq (car plan) :leaf)
        nil
        (let ((code nil) (vals nil))
          (loop for k in (fourth plan) for sp in (nthcdr 4 plan)
                do (if (eq k :a)
                       (setq code (append code (f8-plan-code sp)))
                       (push (second sp) vals)))
          (append code (list (cons (second plan) (nreverse vals))))))))
