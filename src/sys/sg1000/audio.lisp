;;;; audio.lisp - SG-1000 audio mixer: SN76489 PSG to 48 kHz stereo f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SN76489 is clocked at 3.579545 MHz; one internal step (clock / 16)
;;;; equals 16 Z80 T-states (~223,722 Hz).

(in-package :sys.sg1000)

(defconstant +sn-step-clocks+ 16)
(defconstant +sn-tick-hz+ 223722)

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

(defun sg1000-audio-power-on ()
  (sn-reset)
  (setq *aud-n* 0 *aud-clk* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun sg1000-audio-emit (sample)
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

(defun sg1000-audio-advance (tstates)
  (declare (type u32 tstates))
  (setq *aud-clk* (+ *aud-clk* tstates))
  (loop while (>= *aud-clk* +sn-step-clocks+) do
    (setq *aud-clk* (- *aud-clk* +sn-step-clocks+))
    (sn-step)
    (setq *aud-phase* (+ *aud-phase* 48000))
    (loop while (>= *aud-phase* +sn-tick-hz+) do
      (setq *aud-phase* (- *aud-phase* +sn-tick-hz+))
      (sg1000-audio-emit (sn-sample))))
  nil)
