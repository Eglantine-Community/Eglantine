;;;; ffnan.lisp - a guest's fused multiply-add NaN rule on a host's exact FMA tile, from its float mode.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; fnan.lisp repairs a guest's one- and two-operand operations. A fused multiply-add A*B + C has three
;;;; NaN operands, and a guest orders them its own way: A64's FPMulAdd (FPProcessNaNs3) takes the addend
;;;; first, then the factors (:fma-nan-order (:addend :first :second)), the first signalling NaN, else the
;;;; first quiet one (:nan-rule :snan-first), and a quiet NaN addend with infinity times zero gives the
;;;; default NaN (:fma-qnan-addend-invalid). Each is declared in the guest's float mode (DEFFLOAT-MODE).
;;;;
;;;; The value, with X the host's exact FMA (its NaN rule whatever it is, IND its invalid NaN):
;;;;   - where an operand is a NaN: the guest's NaN, chosen by bit tests on the operands in the declared
;;;;     order (and the default NaN for the declared addend case), no reading of X;
;;;;   - else X, but the guest's default NaN where X is IND (an invalid operation: no NaN operand, so IND
;;;;     can come from nothing else).
;;;; The guest's own NaN arm is not matched form for form: the plan is proved against the guest's semantics
;;;; (prove.lisp), and a rule that does not hold is refuted there.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun fp-mode-fma-alternatives (expr)
    "a guest's fused multiply-add (if NAN-TEST NAN-ARM (ffma FMT MODE A B C)) whose float mode declares
     :nan-rule :snan-first and a default NaN, as the host's exact FMA repaired (the header); nil otherwise"
    (let* ((isa *prove-isa*)
           (rule (and isa (float-mode-key isa :nan-rule))))
      (when (and (eq rule :snan-first) (consp expr) (eq (car expr) 'if) (= (length expr) 4))
        (destructuring-bind (test nan tail) (cdr expr)
          (declare (ignore nan))
          (when (and (consp tail) (eq (car tail) 'ffma) (= (length tail) 6) (eq (second tail) :f64)
                     (keywordp (third tail)))
            (destructuring-bind (fmt mode a b c) (cdr tail)
              (declare (ignore mode))
              (let* ((order (mapcar (lambda (k) (ecase k (:addend c) (:first a) (:second b)))
                                    (or (float-mode-key isa :fma-nan-order) '(:first :second :addend))))
                     (q (float-mode-default-nan isa fmt))
                     (any-nan (reduce (lambda (v rest) `(if (fnan-p ,fmt ,v) (fnan-p ,fmt ,v) ,rest)) (butlast order)
                                      :from-end t :initial-value `(fnan-p ,fmt ,(car (last order))))))
                (when (and q (equal (simp test) (simp any-nan)))
                  (multiple-value-bind (x ind) (host-exact-fp-inst tail (third tail))
                    (when x
                      (destructuring-bind (mag inf quiet) (fp-fmt-bits fmt)
                        (flet ((nanb (v) `(> (logand ,v ,mag) ,inf))
                               (snanb (v) `(if (> (logand ,v ,mag) ,inf) (< (logand ,v ,mag) ,(logior inf quiet)) nil))
                               (infb (v) `(= (logand ,v ,mag) ,inf))
                               (zerob (v) `(= (logand ,v ,mag) 0)))
                          (let* ((first-nan (reduce (lambda (v rest) `(if ,(nanb v) (logior ,v ,quiet) ,rest))
                                                    (butlast order) :from-end t
                                                    :initial-value `(logior ,(car (last order)) ,quiet)))
                                 (pick (reduce (lambda (v rest) `(if ,(snanb v) (logior ,v ,quiet) ,rest))
                                               order :from-end t :initial-value first-nan))
                                 (pick (if (float-mode-key isa :fma-qnan-addend-invalid)
                                           `(if (if ,(nanb c) (not ,(snanb c)) nil)
                                                (if (if ,(infb a) ,(zerob b) nil) ,q (if (if ,(zerob a) ,(infb b) nil) ,q ,pick))
                                                ,pick)
                                           pick)))
                            (list (simp `(if ,(reduce (lambda (v rest) `(if ,(nanb v) t ,rest)) order
                                                      :from-end t :initial-value nil)
                                             ,pick
                                             (if (= ,x ,ind) ,q ,x))))))))))))))))))
