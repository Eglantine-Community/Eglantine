;;;; audio.lisp - Toaplan 1 Yamaha YM2151 OPM 48 kHz stereo mixer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.toaplan1)

(declaim (type u8 *audio-on*)
         (type u32 *aud-buf* *aud-n*)
         (type u64 *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun tp1-audio-power-on ()
  (ym2151-reset)
  (setq *aud-n* 0 *aud-periods* 0 *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun tp1-audio-emit (sl sr)
  (declare (type s32 sl sr))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (or (/= sl 0) (/= sr 0))
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0)
      (setq *aud-buf* (stage-alloc 2048)))
    (let ((ea (+ *aud-buf* (* 8 *aud-n*))))
      (declare (type u32 ea))
      (mem-write 32 ea (f32-bits (/ (float sl 1.0) 32768.0)))
      (mem-write 32 (+ ea 4) (f32-bits (/ (float sr 1.0) 32768.0))))
    (setq *aud-n* (+ *aud-n* 1))
    (when (>= *aud-n* 256)
      (host-audio-block 0 *aud-buf* 2 #x3F800000)
      (host-audio-period *aud-periods*)
      (setq *aud-periods* (+ *aud-periods* 1) *aud-n* 0)))
  nil)

(defun tp1-audio-line ()
  "generate 3 samples per scanline (~47.2 kHz stereo from YM2151 OPM)"
  (dotimes (i 3)
    (ym2151-step)
    (tp1-audio-emit (ym2151-sample-l) (ym2151-sample-r)))
  nil)
