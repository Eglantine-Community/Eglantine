;;;; audio.lisp - Taito F2 YM2610 OPNB 48 kHz stereo audio mixer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.taitof2)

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

(defun tf2-audio-power-on ()
  (ym2610-reset)
  (setq *aud-n* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun tf2-audio-emit (l r)
  (declare (type s32 l r))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (or (/= l 0) (/= r 0))
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0)
      (setq *aud-buf* (stage-alloc 2048)))
    (let* ((sl (/ (float l 1.0) 16384.0))
           (sr (/ (float r 1.0) 16384.0))
           (ea (+ *aud-buf* (* 8 *aud-n*))))
      (declare (type u32 ea))
      (mem-write 32 ea (f32-bits sl))
      (mem-write 32 (+ ea 4) (f32-bits sr)))
    (setq *aud-n* (+ *aud-n* 1))
    (when (>= *aud-n* 256)
      (host-audio-block 0 *aud-buf* 2 #x3F800000)
      (host-audio-period *aud-periods*)
      (setq *aud-periods* (+ *aud-periods* 1) *aud-n* 0)))
  nil)

(defun tf2-audio-line ()
  "advance YM2610 by ~3 samples/scanline (~48 kHz at 262 lines x 60 Hz)"
  (dotimes (i 3)
    (ym2610-step)
    (tf2-audio-emit (ym2610-sample-l) (ym2610-sample-r)))
  nil)
