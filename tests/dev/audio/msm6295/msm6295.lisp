;;;; msm6295.lisp - unit tests for shared OKI MSM6295 4-ch ADPCM (src/dev/audio/msm6295).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.msm6295)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (msm-reset)
  ;; Build synthetic 64-byte ADPCM ROM at flat guest address 1000h:
  ;; Phrase 1 header at offset 8: start = 000010h, end = 000017h (8 bytes = 16 nibbles)
  (dotimes (i 64) (mem-write 8 (+ #x1000 i) 0))
  (mem-write 8 (+ #x1000 10) #x10) ; start lo = 10h
  (mem-write 8 (+ #x1000 13) #x17) ; end lo = 17h
  ;; Positive ramp nibbles (7, 7, 7, 7) then negative nibbles (F, F, F, F)
  (dotimes (i 4) (mem-write 8 (+ #x1010 i) #x77))
  (dotimes (i 4) (mem-write 8 (+ #x1014 i) #xFF))
  (msm-set-rom #x1000 64)
  (chk "idle-status" (msm-read-status) 0)
  ;; Trigger Phrase 1 on Channel 0 at 0 dB (vol = 0)
  (msm-write #x81)
  (msm-write #x10)
  (chk "ch0-active" (msm-read-status) 1)
  (let ((s1 (msm-step))
        (s2 (msm-step))
        (s3 (msm-step)))
    (chk "pos-ramp" (if (and (> s1 0) (> s2 s1) (> s3 s2)) 1 0) 1))
  ;; Step past remaining 13 nibbles -> channel auto-stops
  (dotimes (i 14) (msm-step))
  (chk "auto-stop" (msm-read-status) 0)
  ;; Trigger Channel 2 and explicitly stop it (bit 5 = 20h)
  (msm-write #x81) (msm-write #x40)
  (chk "ch2-active" (msm-read-status) 4)
  (msm-write #x20)
  (chk "ch2-stopped" (msm-read-status) 0)
  (format t "dev_msm6295: ~D failures~%" *fails*))

(run-tests)
