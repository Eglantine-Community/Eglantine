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

  (defun fp-fma-repair-1 (expr &optional lane-w)
    "a guest's binary32 or binary64 fused multiply-add (if NAN-TEST NAN-ARM (ffma FMT MODE A B C)),
     optionally wrapped in (wrap W ...), whose float mode declares :nan-rule :snan-first and a default
     NaN, as the host's exact FMA repaired (the header); LANE-W nil for scalar (HOST-EXACT-FMT-INST),
     32 or 64 for a lane (HOST-EXACT-LANE-INST with signed lane compares); nil otherwise"
    (let* ((isa *prove-isa*)
           (rule (and isa (float-mode-key isa :nan-rule))))
      (when (and (eq rule :snan-first) (consp expr) (eq (car expr) 'if) (= (length expr) 4))
        (destructuring-bind (test nan raw-tail) (cdr expr)
          (declare (ignore nan))
          (let* ((wrapped (and (consp raw-tail) (eq (car raw-tail) 'wrap) (= (length raw-tail) 3)
                               (integerp (second raw-tail))))
                 (wrap-w (and wrapped (second raw-tail)))
                 (tail (if wrapped (third raw-tail) raw-tail)))
            (when (and (consp tail) (eq (car tail) 'ffma) (= (length tail) 6)
                       (member (second tail) '(:f32 :f64)) (keywordp (third tail)))
              (destructuring-bind (fmt mode a b c) (cdr tail)
                (let ((w (if (eq fmt :f32) 32 64)))
                  (when (and (or (null lane-w) (= lane-w w))
                             (or (null wrap-w) (= wrap-w w)))
                    (let* ((order (mapcar (lambda (k) (ecase k (:addend c) (:first a) (:second b)))
                                          (or (float-mode-key isa :fma-nan-order) '(:first :second :addend))))
                           (q (float-mode-default-nan isa fmt))
                           (if-nan (reduce (lambda (v rest) `(if (fnan-p ,fmt ,v) (fnan-p ,fmt ,v) ,rest))
                                           (butlast order) :from-end t
                                           :initial-value `(fnan-p ,fmt ,(car (last order)))))
                           (if-t-nan (reduce (lambda (v rest) `(if (fnan-p ,fmt ,v) t ,rest))
                                             (butlast order) :from-end t
                                             :initial-value `(fnan-p ,fmt ,(car (last order)))))
                           (or-nan `(or ,@(mapcar (lambda (v) `(fnan-p ,fmt ,v)) order))))
                      (when (and q (member (simp test) (mapcar #'simp (list if-nan if-t-nan or-nan)) :test #'equal))
                        (multiple-value-bind (x ind)
                            (if lane-w
                                (host-exact-lane-inst 'ffma fmt mode (list a b c))
                                (host-exact-fmt-inst tail))
                          (when x
                            (destructuring-bind (mag inf quiet) (fp-fmt-bits fmt)
                              (flet ((gt (m k) (if lane-w `(> (sext ,lane-w ,m) (sext ,lane-w ,k)) `(> ,m ,k))))
                                (flet ((nanb (v) (gt `(logand ,v ,mag) inf))
                                       (snanb (v)
                                         `(if ,(gt `(logand ,v ,mag) inf)
                                              ,(if lane-w
                                                   `(> (sext ,lane-w ,(logior inf quiet)) (sext ,lane-w (logand ,v ,mag)))
                                                   `(< (logand ,v ,mag) ,(logior inf quiet)))
                                              nil))
                                       (qnanb (v) (gt `(logand ,v ,mag) (1- (logior inf quiet))))
                                       (infb (v) `(= (logand ,v ,mag) ,inf))
                                       (zerob (v) `(= (logand ,v ,mag) 0)))
                                  (let* ((first-nan (reduce (lambda (v rest) `(if ,(nanb v) (logior ,v ,quiet) ,rest))
                                                            (butlast order) :from-end t
                                                            :initial-value `(logior ,(car (last order)) ,quiet)))
                                         (pick (reduce (lambda (v rest) `(if ,(snanb v) (logior ,v ,quiet) ,rest))
                                                       order :from-end t :initial-value first-nan))
                                         (pick (if (float-mode-key isa :fma-qnan-addend-invalid)
                                                   `(if ,(qnanb c)
                                                        (if (if ,(infb a) ,(zerob b) nil)
                                                            ,q
                                                            (if (if ,(zerob a) ,(infb b) nil) ,q ,pick))
                                                        ,pick)
                                                   pick))
                                         ;; a lane's signed compares are left as they are: SIMP drops the SEXT of a value below the sign bit
                                         (res `(if ,(reduce (lambda (v rest) `(if ,(nanb v) t ,rest))
                                                            (butlast order) :from-end t
                                                            :initial-value (nanb (car (last order))))
                                                   ,pick
                                                   (if (= ,x ,ind) ,q ,x))))
                                    (list (if lane-w res (simp res))))))))))))))))))))

  (defun fp-mode-fma-alternatives (expr)
    "scalar fused multiply-add NaN repair from the guest's float mode (FP-FMA-REPAIR-1)"
    (fp-fma-repair-1 expr))

  (defun fp-lane-mode-fma-alternatives (expr w)
    "FP-MODE-FMA-ALTERNATIVES for a lane of W bits (32 or 64)"
    (fp-fma-repair-1 expr w)))
