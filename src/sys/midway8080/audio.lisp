;;;; audio.lisp - Midway 8080 discrete sound trigger synthesizer (ports 3 and 5) to 48 kHz f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Writes to output ports 3 (*SOUND1*) and 5 (*SOUND2*) gate discrete analogue
;;;; tone/noise channels on the sound board. Each active trigger bit drives an
;;;; independent square-wave oscillator mixed into 48 kHz stereo f32 blocks.

(in-package :sys.midway8080)

(declaim (type u8 *audio-on*)
         (type u32 *aud-buf* *aud-n* *aud-osc*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-osc* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun mw-audio-power-on ()
  "reset discrete sound latches and 48 kHz resampler"
  (setq *sound1* 0 *sound2* 0 *aud-n* 0 *aud-osc* 0
        *aud-phase* 0 *aud-periods* 0 *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun mw-sound-sample ()
  "synthesize current discrete trigger mix from *SOUND1* (bits 0..4) and *SOUND2* (bits 0..4)"
  (let ((s 0)
        (o *aud-osc*))
    (declare (type s32 s) (type u32 o))
    ;; Active bits of sound bank 1 (port 3) and bank 2 (port 5) drive distinct square frequencies
    (when (/= (logand *sound1* #x01) 0) (setq s (+ s (if (logbitp 5 o) 1200 -1200))))
    (when (/= (logand *sound1* #x02) 0) (setq s (+ s (if (logbitp 4 o) 1400 -1400))))
    (when (/= (logand *sound1* #x04) 0) (setq s (+ s (if (logbitp 6 o) 1400 -1400))))
    (when (/= (logand *sound1* #x08) 0) (setq s (+ s (if (logbitp 3 o) 1200 -1200))))
    (when (/= (logand *sound2* #x01) 0) (setq s (+ s (if (logbitp 7 o) 1100 -1100))))
    (when (/= (logand *sound2* #x02) 0) (setq s (+ s (if (logbitp 6 o) 1100 -1100))))
    (when (/= (logand *sound2* #x04) 0) (setq s (+ s (if (logbitp 5 o) 1100 -1100))))
    (when (/= (logand *sound2* #x08) 0) (setq s (+ s (if (logbitp 4 o) 1100 -1100))))
    (when (/= (logand *sound2* #x10) 0) (setq s (+ s (if (logbitp 3 o) 1200 -1200))))
    s))

(defun mw-audio-emit (sample)
  "emit one 48 kHz stereo f32 frame from signed SAMPLE"
  (declare (type s32 sample))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (/= sample 0)
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0)
      (setq *aud-buf* (stage-alloc 2048)))
    (let* ((f (/ (float sample 1.0) 8192.0))
           (bits (f32-bits f))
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

(defun mw-audio-advance (cycles)
  "advance discrete sound synthesizer by CYCLES CPU cycles (1.9968 MHz)"
  (declare (type u32 cycles))
  (setq *aud-phase* (+ *aud-phase* (* (the u64 cycles) 48000)))
  (loop while (>= *aud-phase* +cpu-hz+) do
    (setq *aud-phase* (- *aud-phase* +cpu-hz+)
          *aud-osc* (wrap 32 (+ *aud-osc* 1)))
    (mw-audio-emit (mw-sound-sample)))
  nil)
