;;;; audio.lisp - TRS-80 Color Computer PIA1 6-bit DAC audio resampled to 48 kHz stereo f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coco)

(declaim (type u8 *audio-on* *dac-val* *dac-en*)
         (type u32 *aud-buf* *aud-n*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)
(defparameter *dac-val* 32) ; centered 6-bit DAC (0..63)
(defparameter *dac-en* 0)

(defun coco-audio-power-on ()
  (setq *aud-n* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0
        *dac-val* 32 *dac-en* 0)
  nil)

(defun coco-dac-update ()
  "read 6-bit DAC level from PIA1 Port A bits 7:2 and enable from PIA1 CB2"
  (setq *dac-val* (ash (pia-out-a *pia1*) -2)
        *dac-en* (pia-cb2-out *pia1*))
  nil)

(defun coco-audio-emit (sample)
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

(defun coco-audio-advance (cycles)
  (declare (type u32 cycles))
  (setq *aud-phase* (+ *aud-phase* (* (the u64 cycles) 48000)))
  (loop while (>= *aud-phase* +cpu-hz+) do
    (setq *aud-phase* (- *aud-phase* +cpu-hz+))
    (let ((samp (if (= *dac-en* 1)
                    (* (- (the s32 *dac-val*) 32) 256)
                    0)))
      (declare (type s32 samp))
      (coco-audio-emit samp)))
  nil)
