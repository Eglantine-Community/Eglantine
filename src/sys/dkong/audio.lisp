;;;; audio.lisp - TKG4 arcade 48 kHz audio mixer (Intel 8035 8-bit R-2R DAC + discrete triggers).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.dkong)

(declaim (type u8 *audio-on* *disc-out*)
         (type u32 *aud-buf* *aud-n* *disc-cnt* *disc-dur*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)
(defparameter *disc-out* 0)
(defparameter *disc-cnt* 0)
(defparameter *disc-dur* 0)

(defun dk-audio-power-on ()
  (setq *aud-n* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0
        *dac-out* #x80 *discrete-snd* 0
        *disc-out* 0 *disc-cnt* 0 *disc-dur* 0)
  nil)

(defun dk-discrete-trigger (mask)
  (declare (type u8 mask))
  (setq *discrete-snd* mask)
  (when (/= mask 0)
    (setq *disc-dur* 2000))
  nil)

(defun dk-audio-emit (sample)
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

(defun dk-audio-advance (z80-cycles)
  "advance 48 kHz resampler by Z80-CYCLES 3.072 MHz clocks"
  (declare (type u32 z80-cycles))
  (setq *aud-phase* (+ *aud-phase* (* (the u64 z80-cycles) 48000)))
  (loop while (>= *aud-phase* +cpu-hz+) do
    (setq *aud-phase* (- *aud-phase* +cpu-hz+))
    (let ((dac (* (- (the s32 *dac-out*) 128) 64))
          (disc 0))
      (declare (type s32 dac disc))
      (when (> *disc-dur* 0)
        (setq *disc-dur* (- *disc-dur* 1)
              *disc-cnt* (+ *disc-cnt* 1))
        (when (>= *disc-cnt* 24)
          (setq *disc-cnt* 0 *disc-out* (logxor *disc-out* 1)))
        (setq disc (if (= *disc-out* 1) 2048 -2048)))
      (dk-audio-emit (+ dac disc))))
  nil)
