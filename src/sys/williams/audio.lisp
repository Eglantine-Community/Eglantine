;;;; audio.lisp - Williams 6809 PIA0 sound command DAC & tone generator (48 kHz stereo f32).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.williams)

(declaim (type u8 *audio-on* *snd-active* *snd-out*)
         (type u32 *aud-buf* *aud-n* *snd-period* *snd-cnt* *snd-dur*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)
(defparameter *snd-active* 0)
(defparameter *snd-out* 0)
(defparameter *snd-period* 32)
(defparameter *snd-cnt* 0)
(defparameter *snd-dur* 0)

(defun wms-audio-power-on ()
  (setq *aud-n* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0
        *snd-active* 0 *snd-out* 0 *snd-period* 32 *snd-cnt* 0 *snd-dur* 0)
  nil)

(defun wms-sound-trigger (cmd)
  "latch a 6-bit Williams sound command from PIA0 Port B"
  (declare (type u8 cmd))
  (let ((c (logand cmd #x3F)))
    (declare (type u8 c))
    (setq *sound-cmd* c)
    (if (= c 0)
        (setq *snd-active* 0 *snd-dur* 0)
        (setq *snd-active* 1
              *snd-period* (+ 12 (* c 2))
              *snd-cnt* 0
              *snd-dur* 12000)))
  nil)

(defun wms-audio-emit (sample)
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

(defun wms-audio-advance (cycles)
  "advance sound synthesizer and 48 kHz resampler by CYCLES 1 MHz clocks"
  (declare (type u32 cycles))
  (setq *aud-phase* (+ *aud-phase* (* (the u64 cycles) 48000)))
  (loop while (>= *aud-phase* +cpu-hz+) do
    (setq *aud-phase* (- *aud-phase* +cpu-hz+))
    (let ((samp 0))
      (declare (type s32 samp))
      (when (= *snd-active* 1)
        (setq *snd-cnt* (+ *snd-cnt* 1))
        (when (>= *snd-cnt* *snd-period*)
          (setq *snd-cnt* 0
                *snd-out* (logxor *snd-out* 1)))
        (setq samp (if (= *snd-out* 1) 4096 -4096))
        (if (> *snd-dur* 0)
            (setq *snd-dur* (- *snd-dur* 1))
            (setq *snd-active* 0)))
      (wms-audio-emit samp)))
  nil)
