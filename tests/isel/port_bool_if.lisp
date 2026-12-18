;;;; port_bool_if.lisp - self-checking regression test for boolean IF subterms in port search (#2549).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun port-bool-if-assert (ok label)
  "Signal an error when OK is nil, naming LABEL."
  (unless ok
    (error "port_bool_if: assertion failed: ~A" label)))

(let* ((top '(ash (sext 8 (:reg r0)) (- 7 (wrap 6 (:reg r1)))))
       (or-if `(if (= ,top 0) (= ,top 0) (= ,top -1)))
       (and-if `(if (= ,top 0) (= ,top -1) nil))
       (nested-if `(if (= ,top 0) (= ,top 0) (if (= ,top 1) (= ,top 1) (= ,top -1))))
       (expr `(b2i (not ,or-if)))
       (int-if `(if (= ,top 0) 1 0))
       (host (list :name :empty
                   :tiles (lambda () nil)
                   :leaf-p (lambda (e k ls) (declare (ignore e k ls)) nil)
                   :cost (lambda (op k) (declare (ignore op k)) 1)
                   :operand (lambda (k x) (declare (ignore k)) x))))
  (port-bool-if-assert (bool-expr-p or-if) "expanded OR as (if p p q) is boolean")
  (port-bool-if-assert (bool-expr-p and-if) "expanded AND as (if p q nil) is boolean")
  (port-bool-if-assert (bool-expr-p nested-if) "nested boolean IF is boolean")
  (port-bool-if-assert (bool-expr-p '(if (= (:reg r0) 0) 1)) "2-arg IF is boolean")
  (port-bool-if-assert (bool-expr-p '(when (= (:reg r0) 0) 1)) "WHEN is boolean")
  (port-bool-if-assert (bool-expr-p '(cond ((= (:reg r0) 0) 1))) "COND without T clause is boolean")
  (port-bool-if-assert (not (bool-expr-p int-if)) "integer-valued IF is not boolean")
  (port-bool-if-assert (not (bool-expr-p expr)) "B2I wrapping boolean IF is not boolean")
  (port-bool-if-assert (not (bool-expr-p top)) "integer shift expression is not boolean")
  ;; Under --workers 1 (no worker isolation), PORT-IMPROVE-COVER -> PORT-TRY-SUBTERM-SYNTH
  ;; must skip the boolean IF subterm rather than evaluating (wrap 16 or-if) -> LDB on T.
  (let ((*isel-superopt-enabled* t))
    (with-isel-host (host)
      (multiple-value-bind (c p)
          (port-improve-cover expr :i64 16 nil nil :reg-width 32 :allow-stoke nil)
        (port-bool-if-assert (and (null c) (null p))
                             "empty host leaves B2I(NOT(or-if)) uncovered without error"))
      (multiple-value-bind (c p)
          (port-improve-cover or-if :i64 16 nil nil :reg-width 32 :allow-stoke t)
        (port-bool-if-assert (and (null c) (null p))
                             "top-level boolean IF is skipped by snippet DB and STOKE"))))
  (format t "port_bool_if ok~%"))
