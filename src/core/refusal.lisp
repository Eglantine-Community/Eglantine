;;;; refusal.lisp - the reason a searched instruction is refused, of its variants' and dropped cases' reasons.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A pair that searches each variant of an instruction (isel's auto pairs) keeps the variants that
;;;; hold and gives one reason for the rest. A variant whose check says "unsatisfiable guard" is under
;;;; a guard no field value satisfies: what is left of an instruction whose every real way fell.

(in-package :core)

(defun refusal-reason (why kept trivial-p)
  "the refusal text of an instruction of WHY (its variants' and its dropped cases' reasons, in that order)
   and KEPT (its variants kept): the first reason, under \"trivial: \" when each kept variant is TRIVIAL-P,
   \"partial: \" when some other is kept. Where a variant is under an unsatisfiable guard, the reason is a
   dropped case's (the guard noted after it), else that no covering reaches a case a field value takes:
   the cover excluded each branch of its static choices with no cover, and only one no field value takes
   is left. A guard built wrong is refused so too: the unsatisfiable guard stays in the text"
  (let* ((real (find-if (lambda (r) (string/= r "unsatisfiable guard")) why))
         (reason (cond ((not (member "unsatisfiable guard" why :test #'string=)) (first why))
                       (real (format nil "~A (and a variant under an unsatisfiable guard)" real))
                       (t "no covering of a case a field value reaches (the variant left is under an unsatisfiable guard)"))))
    (cond ((not kept) reason)
          ((every trivial-p kept) (format nil "trivial: ~A" reason))
          (t (format nil "partial: ~A" reason)))))
