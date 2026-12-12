;;;; audio.lisp - TRS-80 MC-10 1-bit sound DAC (BFFFh bit 7) resampled to 48 kHz stereo f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mc10)

(declaim (type u8 *audio-on* *sound-bit*)
         (type u32 *aud-buf* *aud-n*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *sound-bit* 0)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun mc10-audio-power-on ()
  (setq *sound-bit* 0 *aud-n* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun mc10-audio-emit (sample)
  (declare (type s32 sample))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (/= sample 0) (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0) (setq *aud-buf* (stage-alloc 2048)))
    (let* ((s (/ (float sample 1.0) 32768.0))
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

(defun mc10-audio-advance (cycles)
  (declare (type u32 cycles))
  (setq *aud-phase* (+ *aud-phase* (* cycles 48000)))
  (loop while (>= *aud-phase* +cpu-hz+) do
    (setq *aud-phase* (- *aud-phase* +cpu-hz+))
    (mc10-audio-emit (if (= *sound-bit* 1) 12000 0)))
  nil)
