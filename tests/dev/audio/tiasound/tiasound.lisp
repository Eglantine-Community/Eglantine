;;;; tiasound.lisp - standalone unit tests for Atari TIA 2-channel polynomial audio chip.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.tiasound)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~D want ~D~%" name got want)))

(defun run-tests ()
  (tiasound-reset)
  (chk "silent" (tiasound-sample) 0)

  ;; Ch0: pure tone (AUDC0=4), AUDF0=3 (period 4), AUDV0=10
  (tiasound-write 0 4)
  (tiasound-write 2 3)
  (tiasound-write 4 10)
  (let ((pos 0) (neg 0))
    (dotimes (i 64)
      (tiasound-step 1)
      (let ((s (tiasound-sample-ch 0)))
        (when (> s 0) (setq pos (+ pos 1)))
        (when (< s 0) (setq neg (+ neg 1)))))
    (chk "ch0-pos" (if (> pos 20) 1 0) 1)
    (chk "ch0-neg" (if (> neg 20) 1 0) 1))

  ;; Ch1: 9-bit white noise poly (AUDC1=8), AUDF1=1, AUDV1=12
  (tiasound-write 1 8)
  (tiasound-write 3 1)
  (tiasound-write 5 12)
  (let ((pos 0) (neg 0) (transitions 0) (prev (tiasound-sample-ch 1)))
    (dotimes (i 256)
      (tiasound-step 1)
      (let ((s (tiasound-sample-ch 1)))
        (when (> s 0) (setq pos (+ pos 1)))
        (when (< s 0) (setq neg (+ neg 1)))
        (when (/= s prev) (setq transitions (+ transitions 1) prev s))))
    (chk "ch1-pos" (if (> pos 30) 1 0) 1)
    (chk "ch1-neg" (if (> neg 30) 1 0) 1)
    (chk "ch1-poly" (if (> transitions 20) 1 0) 1))

  ;; DC mode (AUDC0=0) -> constant positive output +7680 at max volume 15
  (tiasound-write 0 0)
  (tiasound-write 4 15)
  (tiasound-step 8)
  (chk "dc-max" (tiasound-sample-ch 0) 7680)
  (chk "writes" (if (>= *tia-writes* 8) 1 0) 1)

  (format t "dev_tiasound: ~D failures~%" *fails*)
  (when (> *fails* 0) (error "dev_tiasound failed")))

(run-tests)
