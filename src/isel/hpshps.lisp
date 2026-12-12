;;;; hpshps.lisp - Saturn guests on a Saturn host (each model on itself, the HP 71's code on the HP 48's CPU), covered and verified.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The pairs of src/isa/saturn with itself, as c12c12.lisp is the CDC
;;;; 160's: the guest side reads each instruction's semantics as the value
;;;; of one working register (HPS-INSN-RESULT), the host side (hps.lisp)
;;;; the host model's semantics as tiles, the tree cover and the e-graph
;;;; cover the one with the other, and VERIFY-HPS runs the guest instruction
;;;; (its interpreter function) and the plan (the host tiles' bodies) on
;;;; random state and compares what they write.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(hps-hps-tilings verify-hps print-hps-hps))

  (defun hps-hps-tilings (guest host)
    "for each instruction of model GUEST with one result: (name cost plan target), cost and plan nil when the
     tiles of model HOST cover none"
    (let ((h (hps-host host)) (out nil))
      (with-isel-host (h)
        (dolist (insn (isa-insn-list guest) (nreverse out))
          (multiple-value-bind (key e) (hps-insn-result insn)
            (when key
              (let* ((k (second key))
                     (target (list :rf 'isa.saturn::w k))
                     (kind (nth k *hps-kinds*))
                     (leaves (mapcar (lambda (f) (cons (first f) (third f))) (insn-fields insn))))
                (multiple-value-bind (cost plan)
                    (one-write-result insn
                                      (lambda (i) (list (list (guest-assumptions i) (list (cons target (simp e))) nil)))
                                      (hps-strategy kind leaves))
                  (push (list (insn-name insn) cost plan target) out)))))))))

  (defun hps-strategy (kind leaves)
    "the tree cover and the e-graph's, the cheaper"
    (lambda (tg x assume guards-fn)
      (declare (ignore tg assume guards-fn))
      (multiple-value-bind (tc tp) (cover x kind leaves (make-hash-table :test 'equal))
        (multiple-value-bind (ec ep) (let ((*field-widths* leaves)) (eg-tile (static-split x) kind))
          (if (and ec (or (null tc) (< ec tc))) (values ec ep) (values tc tp))))))

  (defun verify-hps (guest host name plan target samples)
    "how many of SAMPLES random runs of GUEST's instruction NAME agree with PLAN on HOST's tiles"
    (let ((insn (find-insn guest name)))
      (values (verify-plans insn (list (cons target plan)) samples :assume (guest-assumptions insn)
                            :host (hps-host host)))))

  (defun print-hps-hps (guest host &optional (samples 0))
    "every plan of model GUEST on model HOST, verified on SAMPLES random inputs"
    (let ((ts (hps-hps-tilings guest host)) (*print-pretty* nil))
      (format t "~(~A -> ~A~): ~D ~(~A~) tiles (prices: the generic CPU model)~%"
              guest host (length (hps-tiles host)) host)
      (dolist (x ts)
        (when (second x)
          (format t "~(~A~) [~D]~{ ~(~A~)~}~@[ verified ~A~]~%" (first x) (second x) (plan-ssa (third x))
                  (and (> samples 0)
                       (format nil "~D/~D" (verify-hps guest host (first x) (third x) (fourth x) samples) samples)))))
      (format t "~(~A~): ~D instructions with one result, ~D covered~%" guest (length ts) (count-if #'second ts))
      (format t "not covered:~{ ~(~A~)~}~%" (mapcar #'first (remove-if #'second ts)))
      (format t "~D others: no result to cover (the Carry, P, the mode, memory, the stack, two places)~%"
              (count-if-not (lambda (i) (find (insn-name i) ts :key #'first)) (isa-insn-list guest))))))
