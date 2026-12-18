;;;; effort.lisp - a check over budget refuses one form. A clock stop must fail the run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)

(defun probe-checks (budget limit)
  (let ((*auto-pair-budget* budget) (*auto-pair-limit* limit))
    (auto-pair-checks 'probe-isa '((probe :candidate))
                      (lambda (entry)
                        (dotimes (i 3) (effort-check))
                        (when limit (loop (effort-check)))
                        (list (first entry) (cdr entry) nil nil)))))

(unless (equal (probe-checks 2 nil) '((probe nil ("past the effort budget of 2 check steps") nil)))
  (error "missing effort refusal"))
(unless (equal (probe-checks 3 nil) '((probe (:candidate) nil nil)))
  (error "a check within budget lost its candidate"))

(probe-checks nil 1)
(error "the clock stop returned a result")
