;;;; audio.lisp - MSX1 audio mixer: AY-3-8910 PSG + PPI key-click beeper to 48 kHz stereo f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; AY-3-8910 is clocked at 3.579545 MHz / 2 = 1.7897725 MHz; one internal
;;;; PSG step (clock / 8) equals 16 Z80 T-states (~223,721.5 Hz).

(in-package :sys.msx1)

(defconstant +ay-step-clocks+ 16)       ; Z80 T-states per AY-3-8910 tick
(defconstant +ay-tick-hz+ 223722)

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

(defun msx1-audio-power-on ()
  "reset AY-3-8910 and the 48 kHz audio resampler"
  (ay-reset)
  (setq *aud-n* 0 *aud-clk* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun msx1-audio-emit (sample)
  "emit one 48 kHz stereo f32 frame from signed SAMPLE (-9216..+9216)"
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

(defun msx1-audio-advance (tstates)
  "advance AY-3-8910 and 48 kHz resampler by TSTATES Z80 cycles"
  (declare (type u32 tstates))
  (setq *aud-clk* (+ *aud-clk* tstates))
  (loop while (>= *aud-clk* +ay-step-clocks+) do
    (setq *aud-clk* (- *aud-clk* +ay-step-clocks+))
    (ay-step)
    (setq *aud-phase* (+ *aud-phase* 48000))
    (loop while (>= *aud-phase* +ay-tick-hz+) do
      (setq *aud-phase* (- *aud-phase* +ay-tick-hz+))
      (let* ((beep (if (logbitp 7 (ppi-out-c)) 1024 0))
             (s (+ (ay-sample) beep)))
        (declare (type s32 beep s))
        (msx1-audio-emit s))))
  nil)
