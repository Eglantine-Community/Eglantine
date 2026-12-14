;;;; grvrules.lisp - unit tests for grvrules.lisp: nested UB stripping, algebraic/nested rule proofs, counterexample rejection, and float contraction legality.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun grtr-say (label ok)
  (format t "~A: ~D~%" label ok))

;; 1. Verify all 56 rules in grv.lisp prove cleanly
(grtr-say "grv-prove-rules count 56" (if (= (grv-prove-rules) 56) 1 0))

;; 2. Verify grv-strip-all-undef strips nested undefined-behavior guards and preserves order of assumptions
(multiple-value-bind (def assume)
    (grv-strip-all-undef '(if (>= b 32) (undefined-behavior)
                              (if (= c 0) (undefined-behavior) (wrap 32 (+ a b)))))
  (grtr-say "grv-strip-all-undef nested"
            (if (and (equal def '(wrap 32 (+ a b)))
                     (equal assume '(and (not (>= b 32)) (not (= c 0)))))
                1 0)))

;; 3. Verify grv-prove-rule and grv-prove-nested-rule prove valid derived identities
(let ((valid-rules
        '(("sub" (a a) (:const 0))
          ("and" (a a) 0)
          ("or" (a a) 0)
          ("xor" (a a) (:const 0))
          ("sdiv" (_ 1) 0)
          ("srem" (_ 1) (:const 0))
          ("urem" (_ 1) (:const 0))
          ("not" (("not" a)) a)
          ("bnot" (("bnot" a)) a)
          ("bnot" (("eq" a b)) (:node "ne" a b))
          ("bnot" (("ult" a b)) (:node "ule" b a))
          ("shl" (("shl" a 1) 2) (:node "shl" a (:const 3)))
          ("select" (("bnot" p) a b) (:node "select" p b a)))))
  (grtr-say "valid algebraic & nested rules proved"
            (if (every #'grv-prove-rule valid-rules) 1 0)))

;; 4. Verify unsound identities and UB-introducing rewrites are refuted (not :proved)
(let ((bad-sub (car (op-prove-plan-eq '(wrap 32 (- a b)) '(wrap 32 (- b a)) '((a . 32) (b . 32)) nil)))
      (bad-ub (car (prove-same '(b2i (/= b 0)) 1 :fields '((a . 32) (b . 32)) :assume nil)))
      (bad-signed (car (op-prove-plan-eq '(b2i (< (sext 32 a) (sext 32 b))) '(b2i (< a b))
                                         '((a . 32) (b . 32)) nil))))
  (grtr-say "unsound identities refuted"
            (if (and (not (eq bad-sub :proved))
                     (not (eq bad-ub :proved))
                     (not (eq bad-signed :proved)))
                1 0)))

;; 5. Verify grv-prove-float-rule validates valid :unsafe contractions and grv-eval-rule-expr detects NaN/sign mismatches
(let* ((f32-ok (grv-prove-float-rule '("fadd" (("fmul" a b) c) (:node "fmad" a b c) :unsafe)))
       (f64-ok (grv-prove-float-rule '("fsub64" (("fmul64" a b) c)
                                        (:node "fmad64" a b (:node "xor64" c (:const #x8000000000000000)))
                                        :unsafe)))
       (env '((a . #x7FC00000) (b . #x3F800000) (c . #x40000000)))
       (nan-lhs (grv-eval-rule-expr '("fadd" ("fmul" a b) c) env t))
       (bad-rhs (grv-eval-rule-expr 'c env t)))
  (grtr-say "float contraction rules verified"
            (if (and f32-ok f64-ok (grv-f32-nan-p nan-lhs) (not (grv-f32-nan-p bad-rhs))) 1 0)))
