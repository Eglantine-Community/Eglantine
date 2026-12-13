;;;; sn76489.lisp - unit tests for shared TI SN76489 / SN76496 PSG (src/dev/audio/sn76489).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.sn76489)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (sn-reset)
  ;; Silent after reset
  (chk "reset-silent" (sn-sample) 0)
  ;; Latch channel 0 tone = #x123 (lo 3, hi #x12), volume = 0 (loudest = 2048)
  (sn-write #x83)
  (sn-write #x12)
  (sn-write #x90)
  (chk "tone0-val" (aref *sn-tone* 0) #x123)
  (chk "vol0-val" (aref *sn-vol* 0) 0)
  (chk "sample-pos" (sn-sample) 2048)
  ;; Period 2 flips sign after 2 steps
  (sn-write #x82) (sn-write #x00)
  (sn-step) (sn-step)
  (let ((s1 (sn-sample)))
    (sn-step) (sn-step)
    (chk "square-flip" (if (= s1 (- (sn-sample))) 1 0) 1))
  ;; Noise channel white noise latch resets LFSR and clocks
  (sn-write #xE4) (sn-write #xF0)
  (let ((seen 0))
    (dotimes (i 256)
      (sn-step)
      (when (/= (sn-sample) 0) (setq seen (+ seen 1))))
    (chk "noise-active" (if (> seen 0) 1 0) 1))
  (format t "dev_sn76489: ~D failures~%" *fails*))

(run-tests)
