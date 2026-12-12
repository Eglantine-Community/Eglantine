;;;; audio.lisp - Atari 800 POKEY (1.79 MHz) resampled to 48 kHz stereo f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.atari800)

(declaim (type u8 *audio-on*)
         (type u32 *aud-buf* *aud-n*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun a8-audio-power-on ()
  (pokey-reset)
  (setq *aud-n* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun a8-audio-emit (sample)
  (declare (type s32 sample))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (/= sample 0)
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0)
      (setq *aud-buf* (stage-alloc 2048)))
    (let* ((s (/ (float sample 1.0) 16384.0))
           (bits (f32-bits s))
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

(defun a8-audio-tick ()
  "advance POKEY and 48 kHz resampler by one 1.79 MHz CPU cycle"
  (pokey-step-cycles 1)
  (setq *aud-phase* (+ *aud-phase* 48000))
  (when (>= *aud-phase* +cpu-hz+)
    (setq *aud-phase* (- *aud-phase* +cpu-hz+))
    (a8-audio-emit (pokey-sample)))
  nil)
