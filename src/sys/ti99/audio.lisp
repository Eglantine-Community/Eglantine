;;;; audio.lisp - TI-99/4A SN76489 PSG + TMS5220 LPC-10 speech 48 kHz stereo mixer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ti99)

(defconstant +sn-tick-hz+      223722) ; 3.579545 MHz / 16
(defconstant +speech-tick-hz+    8000) ; 8 kHz TMS5220 sample rate

(declaim (type u8 *audio-on*)
         (type u32 *aud-buf* *aud-n*)
         (type u64 *aud-sn-phase* *aud-sp-phase* *aud-out-phase*
               *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-sn-phase* 0)
(defparameter *aud-sp-phase* 0)
(defparameter *aud-out-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun ti99-audio-power-on ()
  (sn-reset)
  (tms5220-reset)
  (setq *aud-n* 0 *aud-sn-phase* 0 *aud-sp-phase* 0 *aud-out-phase* 0
        *aud-periods* 0 *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun ti99-audio-emit (sample)
  (declare (type s32 sample))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (/= sample 0)
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0)
      (setq *aud-buf* (stage-alloc 2048)))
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

(defun ti99-audio-advance (dt)
  "advance SN76489, TMS5220, and 48 kHz output resampler by DT TMS9900 cycles"
  (declare (type u32 dt))
  (setq *aud-sn-phase* (+ *aud-sn-phase* (* dt +sn-tick-hz+)))
  (loop while (>= *aud-sn-phase* +cpu-hz+) do
    (setq *aud-sn-phase* (- *aud-sn-phase* +cpu-hz+))
    (sn-step))
  (setq *aud-sp-phase* (+ *aud-sp-phase* (* dt +speech-tick-hz+)))
  (loop while (>= *aud-sp-phase* +cpu-hz+) do
    (setq *aud-sp-phase* (- *aud-sp-phase* +cpu-hz+))
    (tms5220-step))
  (setq *aud-out-phase* (+ *aud-out-phase* (* dt 48000)))
  (loop while (>= *aud-out-phase* +cpu-hz+) do
    (setq *aud-out-phase* (- *aud-out-phase* +cpu-hz+))
    (let* ((psg (ash (sn-sample) 1))
           (spk (ash (tms5220-sample) -1))
           (mix (max -32768 (min 32767 (+ psg spk)))))
      (declare (type s32 psg spk mix))
      (ti99-audio-emit mix)))
  nil)
