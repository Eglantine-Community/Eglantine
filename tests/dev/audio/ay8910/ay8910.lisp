;;;; ay8910.lisp - unit tests for shared AY-3-8910 / YM2149 PSG (src/dev/audio/ay8910).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.ay8910)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun wr (r v) (ay-write-addr r) (ay-write-data v))
(defun rd (r) (ay-write-addr r) (ay-read-data))

(defun run-tests ()
  (ay-reset)
  ;; Register masking & readback
  (wr 1 #xFF) (chk "r1-mask" (rd 1) #x0F)
  (wr 6 #xFF) (chk "r6-mask" (rd 6) #x1F)
  ;; Port A input pins vs output latch
  (wr 7 #x3E) ; Port A input (bit 6=0), Tone A enabled (bit 0=0)
  (ay-set-port-a #xA5)
  (chk "porta-in" (rd 14) #xA5)
  (wr 7 #x7E) ; Port A output (bit 6=1)
  (wr 14 #x5A)
  (chk "porta-out" (rd 14) #x5A)
  ;; Channel A square wave flips sign at period 2
  (wr 0 2) (wr 1 0) (wr 7 #x3E) (wr 8 #x0F)
  (let ((s0 (ay-sample)))
    (ay-step) (ay-step)
    (let ((s1 (ay-sample)))
      (chk "tone-flip" (if (= s0 (- s1)) 1 0) 1)
      (chk "tone-amp" (if (> (abs s1) 2000) 1 0) 1)))
  ;; Envelope decay shape 0 (15 -> 0 and hold)
  (wr 11 1) (wr 12 0) (wr 8 #x10) (wr 13 #x00)
  (dotimes (i 20) (ay-step))
  (chk "env-zero" (ay-sample) 0)
  (format t "dev_ay8910: ~D failures~%" *fails*))

(run-tests)
