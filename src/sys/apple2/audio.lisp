;;;; audio.lisp - Apple II 1-bit speaker (C030h toggle) mixed to 48 kHz stereo f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.apple2)

(declaim (type u8 *audio-on* *spk-level*)
         (type u32 *aud-buf* *aud-n*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero* *spk-toggles*))

(defparameter *audio-on* 1)
(defparameter *spk-level* 0)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)
(defparameter *spk-toggles* 0)

(defun apple2-audio-power-on ()
  (setq *spk-level* 0 *aud-n* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0 *spk-toggles* 0)
  nil)

(defun apple2-speaker-toggle ()
  "toggle 1-bit Apple II speaker diaphragm on C030h access"
  (setq *spk-level* (logxor *spk-level* 1)
        *spk-toggles* (+ *spk-toggles* 1))
  nil)

(defun apple2-audio-emit (sample)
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

(defun apple2-audio-tick ()
  "advance 48 kHz audio resampler by one 6502 clock (1.022727 MHz)"
  (setq *aud-phase* (+ *aud-phase* 48000))
  (when (>= *aud-phase* +cpu-hz+)
    (setq *aud-phase* (- *aud-phase* +cpu-hz+))
    (let ((amp (if (> *spk-toggles* 0)
                   (if (= *spk-level* 1) 4096 -4096)
                   0)))
      (declare (type s32 amp))
      (apple2-audio-emit amp)))
  nil)
