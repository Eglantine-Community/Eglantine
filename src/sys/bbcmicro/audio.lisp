;;;; audio.lisp - BBC Micro SN76489 PSG (4 MHz) mixed to 48 kHz stereo f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SN76489 is clocked at 4.00 MHz; one internal step (clock / 16 = 250 kHz)
;;;; equals 8 cycles of the 2.00 MHz 6502.

(in-package :sys.bbcmicro)

(defconstant +sn-step-clocks+ 8)
(defconstant +sn-tick-hz+ 250000)

(declaim (type u8 *audio-on*)
         (type u32 *aud-buf* *aud-n* *aud-clk*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-clk* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun bbc-audio-power-on ()
  (sn-reset)
  (setq *aud-n* 0 *aud-clk* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun bbc-audio-emit (sample)
  (declare (type s32 sample))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (/= sample 0)
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0)
      (setq *aud-buf* (stage-alloc 2048)))
    (let* ((s (/ (float sample 1.0) 10240.0))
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

(defun bbc-audio-tick ()
  "advance SN76489 and 48 kHz resampler by one 2 MHz 6502 cycle"
  (setq *aud-clk* (+ *aud-clk* 1))
  (when (>= *aud-clk* +sn-step-clocks+)
    (setq *aud-clk* (- *aud-clk* +sn-step-clocks+))
    (sn-step)
    (setq *aud-phase* (+ *aud-phase* 48000))
    (when (>= *aud-phase* +sn-tick-hz+)
      (setq *aud-phase* (- *aud-phase* +sn-tick-hz+))
      (bbc-audio-emit (sn-sample))))
  nil)
