;;;; stokepin.lisp - STOKE's chains: the tests pin them, and what the solve picks when they are not pinned
;;;; (src/isel/port.lisp's ISEL-STOKE-CHAINS, core's PASSPLAN-LOOP-COUNT, src/core/passplan.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
(in-package :isel)
(setq *print-pretty* nil)

;; 1. Every test's options pin the chains (tests/CMakeLists.txt): their outputs are the same on every machine. This
;; test fails when the pin is not there
(let ((v (%setting "isel-stoke-chains")))
  (unless (equal v "8")
    (error "the tests' options do not pin STOKE's chains (--set isel-stoke-chains=8): ~S" v)))
(multiple-value-bind (n why) (isel-stoke-chains)
  (format t "pinned: ~D (~A)~%" n why))

;; 2. A pin that is not a count is an error that names it and the range
(dolist (v '("0" "257" "8x" "-1" "16"))
  (multiple-value-bind (n why) (passplan-items-check v +stk-chains+ "isel-stoke-chains" "the chains of a STOKE search")
    (format t "pin ~S: ~A~%" v (or why n))))

;; 3. Not pinned: with no calibration, or outside a pass's budget, the option's default
(defun sp-items (pin prices spent)
  (passplan-loop-items pin prices spent :default *isel-stoke-nchains* :hi +stk-chains+
                       :setting "isel-stoke-chains" :what "the chains of a STOKE search"))
(dolist (c (list (list nil nil 1000) (list nil (list :step 1) nil)))
  (multiple-value-bind (n why) (sp-items (first c) (second c) (third c))
    (format t "unpinned: ~D (~A)~%" n why)))

;; 4. The solve: a chain loop's table (as %LOOP-PRICES gives one: one thread 5000 a chain, the workers 50000 then
;; 900 a chain, a GPU slot 400000 then a chain alone 600000 or 10 each, in its own memory) and the effort spent.
;; Its count against every count's least price, tried
(defparameter *gd-prices*
  (list :step 100 :fixed-in 0 :item-in 0 :item-out 0 :xfer-kib '(0 0 0 0 0 0 0 0)
        :domains (list (list :avail 1 :mem 0 :kind 0 :slot 0 :launch 0 :per 5000 :lat 0)
                       (list :avail 1 :mem 0 :kind 1 :slot 0 :launch 50000 :per 900 :lat 0)
                       (list :avail 1 :mem 1 :kind 2 :slot 3 :launch 400000 :per 10 :lat 600000))))
(defun gd-least (n)
  (min (* 5000 n) (+ 50000 (* 900 n)) (+ 400000 (max 600000 (* 10 n)))))
(defun gd-tried (budget)
  (let ((best 1))
    (loop for n from 1 to +stk-chains+ do (when (<= (gd-least n) budget) (setq best n)))
    best))
(dolist (spent '(1 9 50 100 600 1000 9999 10000 10001 20000))
  (multiple-value-bind (n why) (sp-items nil *gd-prices* spent)
    (unless (= n (gd-tried (* spent 100)))
      (error "spent ~D: the solve gives ~D chains, trying every count ~D" spent n (gd-tried (* spent 100))))
    (format t "spent ~D: ~D (~A)~%" spent n why)))
