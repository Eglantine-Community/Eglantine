;;;; stokeworkers.lisp - STOKE's chains the same with any count of workers (ISEL-STOKE-CHAINS, core's
;;;; PASSPLAN-LOOP-COUNT): searches in a WORKER-MAP, each inside a pass's budget after some effort of its own, its
;;;; chains pinned (this test's options) and then the solve's on one table (a calibration's): the same answers,
;;;; and the same output, with --workers 1 and with more (isel_stokeworkers, isel_stokeworkers_w4)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)
(setq *print-pretty* nil)

(defparameter *sw-prices*
  (list :step 100 :fixed-in 0 :item-in 0 :item-out 0 :xfer-kib '(0 0 0 0 0 0 0 0)
        :domains (list (list :avail 1 :mem 0 :kind 0 :slot 0 :launch 0 :per 5000 :lat 0)
                       (list :avail 1 :mem 0 :kind 1 :slot 0 :launch 50000 :per 900 :lat 0))))

(defun sw-search (k pinned)
  "search K: K * 40 steps of effort in its pass, then a STOKE search of its chains -> (chains hits)"
  (with-effort (1000000)
    (dotimes (i (* k 40)) (effort-check))
    (let* ((n (if pinned
                  (values (isel-stoke-chains))
                  (values (passplan-loop-items nil *sw-prices* (effort-spent) :default 8 :hi +stk-chains+
                                               :setting "isel-stoke-chains" :what "STOKE's chains"))))
           (tests (loop for i from 1 to 12 collect (cons (list i (* 3 i)) (logand #xFFFF (+ i (* 3 i))))))
           (raw (%stoke-search 16 2 tests nil 6 300 n 1 (+ #x570CE000 k) nil nil nil :cpu)))
      (list n (mapcar #'first (first raw))))))

(let ((items (loop for k from 1 to 6 collect k)))
  (dolist (pinned '(t nil))
    (loop for r in (worker-map (lambda (k) (sw-search k pinned)) items) for k in items
          do (format t "~A search ~D: ~D chains, hits ~S~%" (if pinned "pinned" "solved") k (first r) (second r)))))
