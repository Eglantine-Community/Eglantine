;;;; audio.lisp - Namco Z80 arcade board audio mixer: Namco WSG (96 kHz -> 48 kHz stereo f32).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pacman)

(defconstant +wsg-step-clocks+ 32) ; 3.072 MHz / 32 = 96 kHz WSG sample clock

(declaim (type u8 *audio-on* *wsg-decim*)
         (type u32 *aud-buf* *aud-n* *aud-clk*)
         (type u64 *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *wsg-decim* 0)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-clk* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun pac-audio-power-on ()
  (wsg-reset)
  (wsg-set-enable 0)
  (setq *wsg-decim* 0 *aud-n* 0 *aud-clk* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun pac-audio-emit (sample)
  (declare (type s32 sample))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (/= sample 0) (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0) (setq *aud-buf* (stage-alloc 2048)))
    (let* ((s (/ (float sample 1.0) 8192.0))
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

(defun pac-audio-advance (tstates)
  (declare (type u32 tstates))
  (setq *aud-clk* (+ *aud-clk* tstates))
  (loop while (>= *aud-clk* +wsg-step-clocks+) do
    (setq *aud-clk* (- *aud-clk* +wsg-step-clocks+))
    (wsg-step)
    ;; Exact 2:1 decimation from 96 kHz to 48 kHz
    (setq *wsg-decim* (logxor *wsg-decim* 1))
    (when (= *wsg-decim* 0)
      (pac-audio-emit (wsg-sample))))
  nil)
