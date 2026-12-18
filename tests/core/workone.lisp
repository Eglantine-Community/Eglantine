;;;; workone.lisp - the same refusal and ordered output with one worker and two.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :core)

(defun run-items (n)
  (let ((*workers* n))
    (with-output-to-string (*standard-output*)
      (format t "~S~%"
              (worker-map (lambda (i)
                            (format t "item ~D~%" i)
                            (when (= i 2) (error "no plan"))
                            (* i i))
                          '(1 2 3)
                          :failed (lambda (i message)
                                    (unless (search "no plan" message) (error "~A" message))
                                    (list :failed i)))))))

(let ((one (run-items 1)))
  (unless (string= one (run-items 2)) (error "worker output differs"))
  (write-string one))
