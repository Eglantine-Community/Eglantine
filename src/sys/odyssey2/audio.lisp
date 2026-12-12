;;;; audio.lisp - Intel 8244/8245 VDC 24-bit shift-register audio synthesizer (48 kHz f32).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.odyssey2)

(declaim (type u8 *audio-on* *snd-ctrl* *snd-out* *snd-bit*)
         (type u32 *aud-buf* *aud-n* *snd-shift* *snd-reload* *snd-cnt* *snd-lfsr*)
         (type u64 *aud-phase* *aud-periods* *audio-samples* *audio-nonzero*))

(defparameter *audio-on* 1)
(defparameter *aud-buf* 0)
(defparameter *aud-n* 0)
(defparameter *aud-phase* 0)
(defparameter *aud-periods* 0)
(defparameter *audio-samples* 0)
(defparameter *audio-nonzero* 0)
(defparameter *snd-ctrl* 0)
(defparameter *snd-out* 0)
(defparameter *snd-bit* 0)
(defparameter *snd-shift* 0)
(defparameter *snd-reload* 0)
(defparameter *snd-cnt* 0)
(defparameter *snd-lfsr* #x1F)

(defun o2-audio-power-on ()
  (setq *aud-n* 0 *aud-phase* 0 *aud-periods* 0
        *audio-samples* 0 *audio-nonzero* 0
        *snd-ctrl* 0 *snd-out* 0 *snd-bit* 0
        *snd-shift* 0 *snd-reload* 0 *snd-cnt* 0 *snd-lfsr* #x1F)
  nil)

(defun o2-sound-load (b0 b1 b2 ctrl)
  "update 24-bit shift register (A7h..A9h) and sound control (AAh)"
  (declare (type u8 b0 b1 b2 ctrl))
  (let ((pat (logior b0 (ash (the u32 b1) 8) (ash (the u32 b2) 16))))
    (declare (type u32 pat))
    (setq *snd-reload* pat
          *snd-shift* pat
          *snd-ctrl* ctrl
          *snd-bit* 0))
  nil)

(defun o2-audio-emit (sample)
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

(defun o2-audio-advance (cycles)
  (declare (type u32 cycles))
  (setq *aud-phase* (+ *aud-phase* (* (the u64 cycles) 48000)))
  (loop while (>= *aud-phase* +cpu-hz+) do
    (setq *aud-phase* (- *aud-phase* +cpu-hz+))
    (let ((samp 0))
      (declare (type s32 samp))
      (when (logbitp 7 *snd-ctrl*) ; audio enable
        (let ((div (if (logbitp 5 *snd-ctrl*) 12 49)) ; ~3933 Hz or ~983 Hz at 48 kHz
              (vol (logand *snd-ctrl* #x0F)))
          (declare (type u32 div) (type u8 vol))
          (setq *snd-cnt* (+ *snd-cnt* 1))
          (when (>= *snd-cnt* div)
            (setq *snd-cnt* 0)
            (let ((b (logand *snd-shift* 1)))
              (declare (type u8 b))
              (setq *snd-shift* (ash *snd-shift* -1)
                    *snd-bit* (+ *snd-bit* 1))
              (when (>= *snd-bit* 24)
                (setq *snd-bit* 0)
                (if (logbitp 6 *snd-ctrl*)
                    (setq *snd-shift* *snd-reload*)
                    (setq *snd-ctrl* (logand *snd-ctrl* #x7F))))
              (when (logbitp 4 *snd-ctrl*) ; noise modulation
                (let ((fb (logand (logxor *snd-lfsr* (ash *snd-lfsr* -2)) 1)))
                  (setq *snd-lfsr* (logior (ash *snd-lfsr* -1) (ash fb 4))
                        b (logxor b (logand *snd-lfsr* 1)))))
              (setq *snd-out* b)))
          (when (> vol 0)
            (let ((amp (* (the s32 vol) 512)))
              (setq samp (if (= *snd-out* 1) amp (- 0 amp)))))))
      (o2-audio-emit samp)))
  nil)
