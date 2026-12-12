;;;; audio.lisp - CAVE Yamaha YM2413 OPLL FM + OKI MSM6295 ADPCM 48 kHz stereo mixer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cave)

(declaim (type u8 *audio-on*)
         (type u32 *aud-buf* *aud-n*)
         (type u64 *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun cave-audio-power-on ()
  (ym2413-reset)
  (msm-reset)
  (msm-set-rom +adpcm+ *adpcm-size*)
  (setq *aud-n* 0 *aud-periods* 0 *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun cave-audio-emit (sample)
  (declare (type s32 sample))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (/= sample 0)
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0)
      (setq *aud-buf* (stage-alloc 2048)))
    (let* ((bits (f32-bits (/ (float sample 1.0) 32768.0)))
           (ea (+ *aud-buf* (* 8 *aud-n*))))
      (declare (type u32 bits ea))
      (mem-write 32 ea bits)
      (mem-write 32 (+ ea 4) bits))
    (setq *aud-n* (+ *aud-n* 1))
    (when (>= *aud-n* 256)
      (host-audio-block 0 *aud-buf* 2 #x3F800000)
      (host-audio-period *aud-periods*)
      (setq *aud-periods* (+ *aud-periods* 1) *aud-n* 0)))
  nil)

(defun cave-audio-line ()
  "generate 3 mixed YM2413 + MSM6295 samples per scanline (~47.2 kHz)"
  (dotimes (i 3)
    (ym2413-step)
    (when (= i 0) (msm-step)) ; ~15.7 kHz ADPCM step
    (let* ((fm (ym2413-sample))
           (adp (ash (msm-sample) 2))
           (mix (max -32768 (min 32767 (+ fm adp)))))
      (declare (type s32 fm adp mix))
      (cave-audio-emit mix)))
  nil)
