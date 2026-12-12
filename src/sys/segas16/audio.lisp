;;;; audio.lisp - Sega System 16B audio mixer: YM2151 OPM stereo FM to 48 kHz f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.segas16)

(defconstant +opm-clocks+ 358) ; 20 MHz / 358 ~ 55,866 Hz YM2151 FM sample clock

(declaim (type u8 *audio-on*)
         (type u32 *aud-buf* *aud-n* *opm-clk*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *opm-clk* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun s16-audio-power-on ()
  (ym2151-reset)
  (setq *aud-n* 0 *opm-clk* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun s16-audio-emit (sl sr)
  (declare (type s32 sl sr))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (or (/= sl 0) (/= sr 0))
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0) (setq *aud-buf* (stage-alloc 2048)))
    (let* ((fl (/ (float sl 1.0) 32768.0))
           (fr (/ (float sr 1.0) 32768.0))
           (bl (f32-bits fl))
           (br (f32-bits fr))
           (ea (+ *aud-buf* (* 8 *aud-n*))))
      (declare (type u32 bl br ea))
      (mem-write 32 ea bl)
      (mem-write 32 (+ ea 4) br))
    (setq *aud-n* (+ *aud-n* 1))
    (when (>= *aud-n* 256)
      (host-audio-block 0 *aud-buf* 2 #x3F800000)
      (host-audio-period *aud-periods*)
      (setq *aud-periods* (+ *aud-periods* 1) *aud-n* 0)))
  nil)

(defun s16-audio-advance (mclocks)
  (declare (type u32 mclocks))
  (setq *opm-clk* (+ *opm-clk* mclocks))
  (loop while (>= *opm-clk* +opm-clocks+) do
    (setq *opm-clk* (- *opm-clk* +opm-clocks+))
    (ym2151-step))
  (setq *aud-phase* (+ *aud-phase* (* mclocks 48000)))
  (loop while (>= *aud-phase* +master-hz+) do
    (setq *aud-phase* (- *aud-phase* +master-hz+))
    (s16-audio-emit (ym2151-sample-l) (ym2151-sample-r)))
  nil)
