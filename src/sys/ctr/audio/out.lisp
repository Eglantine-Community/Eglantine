;;;; out.lisp - the 3DS's sound out to the host: the DSP's frames, CSND's mixed in, at 48 kHz.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;;
;;;; CSND's frames are mixed into the DSP's as ScarletNX's src/3ds/audio/mix.c
;;;; mixes them ([SCARLETNX]), after Azahar's DspInterface (OutputCsndFrame,
;;;; MixCsnd at 6e42de8) (unverified): CSND's samples wait (at most four
;;;; frames, the oldest dropped first) and go into the next DSP frames; when
;;;; two CSND frames come with no DSP frame between them, CSND plays alone,
;;;; mixed into silence.
;;;;
;;;; The frames, 32728 Hz, go to the host's sink (lib/hosts.lisp:
;;;; host-audio-block and -period, every machine's; SDL 3 or --audio-out)
;;;; at its 48 kHz, each sample held to the nearest 48 kHz frame, 256 a block.

(in-package :sys.ctr.hle)

(defconstant +csnd-pending+ 640)              ; Azahar's MaxCsndPendingSamples: 4 frames

(declaim (type (simple-array s16 (1280)) *mix-pending*) (type (simple-array s16 (320)) *silence*)
         (type u32 *mix-count* *mix-dsp-since* *mix-csnd-alone* *mix-alone* *out-buf* *out-n* *out-acc*)
         (type u64 *out-periods* *out-frames*))
(defparameter *mix-pending* (make-array 1280 :element-type 's16 :initial-element 0))
(defparameter *silence* (make-array 320 :element-type 's16 :initial-element 0))
(defparameter *mix-count* 0)
(defparameter *mix-dsp-since* 0)
(defparameter *mix-csnd-alone* 0)
(defparameter *mix-alone* 0)
(defparameter *out-buf* 0)                    ; staging: 256 frames of big-endian f32 L R
(defparameter *out-n* 0)
(defparameter *out-acc* 0)
(defparameter *out-periods* 0)
(defparameter *out-frames* 0)

(defun audio-reset ()
  (setq *mix-count* 0 *mix-dsp-since* 0 *mix-csnd-alone* 0 *mix-alone* 0 *out-n* 0 *out-acc* 0
        *out-periods* 0 *out-frames* 0 *out-buf* (stage-alloc 2048))
  nil)

(defun out-frame (l r)
  "a 48 kHz stereo frame to the host's block"
  (declare (type s32 l r))
  (unless (= *out-buf* 0)
    (let ((ea (+ *out-buf* (* 8 *out-n*))))
      (mem-write 32 ea (f32-bits (/ (float l 1.0) 32768.0)))
      (mem-write 32 (+ ea 4) (f32-bits (/ (float r 1.0) 32768.0))))
    (setq *out-n* (+ *out-n* 1))
    (when (>= *out-n* 256)
      (host-audio-block 0 *out-buf* 2 #x3F800000)
      (host-audio-period *out-periods*)
      (setq *out-periods* (+ *out-periods* 1) *out-n* 0)))
  nil)

(defun audio-frame (frame)
  "a 32728 Hz frame of 160 stereo samples out, CSND's waiting samples mixed in"
  (declare (type (simple-array s16 (320)) frame))
  (let ((n (min *mix-count* +dsp-samples+)))
    (declare (type u32 n))
    (dotimes (i +dsp-samples+)
      (let ((l (aref frame (* 2 i))) (r (aref frame (+ (* 2 i) 1))))
        (declare (type s32 l r))
        (when (< i n)
          (setq l (clamp16 (+ l (aref *mix-pending* (* 2 i)))) r (clamp16 (+ r (aref *mix-pending* (+ (* 2 i) 1))))))
        (setq *out-acc* (+ *out-acc* 48000))
        (loop while (>= *out-acc* 32728)
              do (setq *out-acc* (- *out-acc* 32728))
                 (out-frame l r))))
    (dotimes (k (* 2 (- *mix-count* n))) (setf (aref *mix-pending* k) (aref *mix-pending* (+ k (* 2 n)))))
    (setq *mix-count* (- *mix-count* n) *out-frames* (+ *out-frames* 1))
    (when (= *mix-alone* 0) (setq *mix-dsp-since* (+ *mix-dsp-since* +dsp-samples+))))
  nil)

(defun audio-csnd-frame (frame)
  "CSND's frame, to wait for the DSP's"
  (declare (type (simple-array s16 (320)) frame))
  (setq *mix-csnd-alone* (if (= *mix-dsp-since* 0) (+ *mix-csnd-alone* 1) 0) *mix-dsp-since* 0)
  (when (> (+ *mix-count* +dsp-samples+) +csnd-pending+)
    (let ((drop (- (+ *mix-count* +dsp-samples+) +csnd-pending+)))
      (declare (type u32 drop))
      (dotimes (k (* 2 (- *mix-count* drop))) (setf (aref *mix-pending* k) (aref *mix-pending* (+ k (* 2 drop)))))
      (setq *mix-count* (- *mix-count* drop))))
  (dotimes (k 320) (setf (aref *mix-pending* (+ (* 2 *mix-count*) k)) (aref frame k)))
  (setq *mix-count* (+ *mix-count* +dsp-samples+))
  (when (>= *mix-csnd-alone* 2)
    ;; the DSP is idle: CSND alone
    (setq *mix-alone* 1)
    (loop while (> *mix-count* 0) do (audio-frame *silence*))
    (setq *mix-alone* 0))
  nil)
