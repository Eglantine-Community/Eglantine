;;;; workiso.lisp - WORKER-MAP with :failed and :limit (ctil --workers 3).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Item 5 fails with an error and item 7 runs past the limit of 2 s: each
;;;; has :failed's result, with its reason, and the map goes on. The other
;;;; items give their results in item order, with their output, whichever
;;;; worker took them, and also those a failed worker had done before.

(in-package :core)

(defun item (i)
  (format t "item ~D~%" i)
  (when (= i 5)
    (error "no plan for ~D" i))
  (when (= i 7)
    (let ((end (+ (get-internal-real-time) (* 30 internal-time-units-per-second))))
      (loop while (< (get-internal-real-time) end))))
  (* i i))

(defun reason (message)
  "the start of MESSAGE that a golden file may hold (an error's text names its file and line after)"
  (cond ((search "time limit" message) "past its time limit")
        ((search "no plan for" message) "an error")
        (t message)))

(format t "~S~%"
        (worker-map #'item '(1 2 3 4 5 6 7 8 9 10)
                    :what "the test's search" :limit 2
                    :failed (lambda (i message) (list :failed i (reason message)))))
