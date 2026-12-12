;;;; audio.lisp - CPS-1 audio mixer: YM2151 OPM stereo FM + OKI MSM6295 ADPCM to 48 kHz f32.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; At 20 MHz master clock:
;;;;   YM2151 sample step every 358 master clocks (~55,866 Hz)
;;;;   MSM6295 ADPCM step every 2640 master clocks (~7,576 Hz)
;;;;   Host stereo mix emitted at 48,000 Hz.

(in-package :sys.cps1)

(defconstant +opm-clocks+ 358)
(defconstant +msm-clocks+ 2640)

(declaim (type u8 *audio-on*)
         (type u32 *aud-buf* *aud-n* *opm-clk* *msm-clk*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *opm-clk* 0)
(defparameter *msm-clk* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)

(defun cps1-audio-power-on ()
  (ym2151-reset)
  (msm-reset)
  (msm-set-rom +adpcm+ *adpcm-size*)
  (setq *aud-n* 0 *opm-clk* 0 *msm-clk* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0)
  nil)

(defun cps1-audio-emit (sl sr)
  "emit one 48 kHz stereo f32 frame from signed L/R samples SL, SR"
  (declare (type s32 sl sr))
  (setq *audio-samples* (+ *audio-samples* 1))
  (when (or (/= sl 0) (/= sr 0))
    (setq *audio-nonzero* (+ *audio-nonzero* 1)))
  (when (= *audio-on* 1)
    (when (= *aud-buf* 0)
      (setq *aud-buf* (stage-alloc 2048)))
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

(defun cps1-audio-advance (mclocks)
  "advance YM2151, MSM6295 and 48 kHz stereo output by MCLOCKS master clocks"
  (declare (type u32 mclocks))
  (setq *opm-clk* (+ *opm-clk* mclocks)
        *msm-clk* (+ *msm-clk* mclocks))
  (loop while (>= *opm-clk* +opm-clocks+) do
    (setq *opm-clk* (- *opm-clk* +opm-clocks+))
    (ym2151-step))
  (loop while (>= *msm-clk* +msm-clocks+) do
    (setq *msm-clk* (- *msm-clk* +msm-clocks+))
    (msm-step))
  (setq *aud-phase* (+ *aud-phase* (* mclocks 48000)))
  (loop while (>= *aud-phase* +master-hz+) do
    (setq *aud-phase* (- *aud-phase* +master-hz+))
    (let* ((adp (ash (msm-sample) 1))
           (sl (+ (ym2151-sample-l) adp))
           (sr (+ (ym2151-sample-r) adp)))
      (declare (type s32 adp sl sr))
      (when (> sl 32767) (setq sl 32767))
      (when (< sl -32768) (setq sl -32768))
      (when (> sr 32767) (setq sr 32767))
      (when (< sr -32768) (setq sr -32768))
      (cps1-audio-emit sl sr)))
  nil)
