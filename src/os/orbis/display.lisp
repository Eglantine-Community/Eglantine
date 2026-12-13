;;;; display.lisp - the Orbis display: scan-out buffers, the flip queue, vblanks, buffer labels.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The display controller of the PS4 and the PS5 scans out one of up to 16
;;;; registered buffers in the guest's memory; a flip selects the next. What
;;;; VideoOut's HLE (hle/videoout.lisp) asks for, an lle build's kernel driver
;;;; would: this file does not depend on the HLE. How a buffer's pixels are
;;;; laid out and shown is the machine's (its GPU's tiling and formats):
;;;; DISPLAY-SHOW, a hook that the machine's display defines again
;;;; (src/sys/ps4/display.lisp, src/sys/ps5/display.lisp).
;;;;
;;;; A buffer is an address, a pixel format (VideoOut's code: 32 bits on the
;;;; PS4, 64 on the PS5), a tiling, a size and a pitch in pixels.
;;;;
;;;; Buffer labels: one u64 per buffer at +display-labels+ (VideoOut's
;;;; "buffer label address"), 1 while a flip to the buffer is pending and
;;;; 0 once shown.
;;;;
;;;; Vblanks and flips. The display refreshes every 1/60 s of the guest's
;;;; clock (+dsp-refresh-insns+ of *cpu-insns*): DISPLAY-TICK, from the run
;;;; loop and from the scheduler's timer (the machine's sched-timer-next/due,
;;;; so a guest whose threads all wait for the vblank is woken at it). A
;;;; flip is queued (DISPLAY-QUEUE-FLIP) and done at a vblank, one per
;;;; vblank (every RATE + 1 with a flip rate), as shadPS4's VideoOutDriver
;;;; does (src/core/libraries/videoout/driver.cpp: SubmitFlip queues, the
;;;; presenter's vblank thread flips, a full queue blocks the submitter
;;;; [SHADPS4]); a full queue here moves the guest's clock to the next
;;;; vblank (the submitter waits for it).

(in-package :os.orbis)

(defconstant +display-labels+ (+ +kdata-base+ #xC0000))
(defconstant +display-buffers+ 16)

(declaim (type (simple-array u64 (16)) *dsp-format*)
         (type (simple-array u32 (16)) *dsp-address* *dsp-tiling* *dsp-width* *dsp-height* *dsp-pitch*)
         (type u64 *dsp-flips* *dsp-vblanks* *dsp-flip-arg* *dsp-shown*) (type u32 *dsp-current*))
(defparameter *dsp-address* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *dsp-format* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *dsp-tiling* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *dsp-width* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *dsp-height* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *dsp-pitch* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *dsp-flips* 0)
(defparameter *dsp-vblanks* 0)
(defparameter *dsp-flip-arg* 0)
(defparameter *dsp-shown* 0)               ; flips shown through the presenter
(defparameter *dsp-current* #xFFFFFFFF)    ; the buffer on screen, all ones: none

(defconstant +dsp-refresh-insns+ 26666666)   ; 1/60 s of the guest's 1.6 GHz
(defconstant +dsp-queue+ 4)                    ; flips pending at most (shadPS4's driver: 4 per port)

(declaim (type (simple-array u32 (4)) *dsp-q-index*) (type (simple-array u64 (4)) *dsp-q-arg*)
         (type u32 *dsp-q-head* *dsp-q-count* *dsp-rate* *dsp-since-flip*) (type u64 *dsp-next-vblank*))
(defparameter *dsp-q-index* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *dsp-q-arg* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *dsp-q-head* 0)
(defparameter *dsp-q-count* 0)
(defparameter *dsp-rate* 0)                    ; flip rate: a flip every RATE + 1 vblanks
(defparameter *dsp-since-flip* 0)
(defparameter *dsp-next-vblank* +dsp-refresh-insns+)

(declaim (notinline display-show display-tick))
(defun display-show (i)
  "show buffer I through the presenter -> 1, or 0 when nothing was shown (the machine's display
   defines it again: its tiling, its formats, its GPU's images)"
  (declare (type u32 i) (ignorable i))
  0)

(defun display-flip (i arg)
  "flip to buffer I (all ones: blank) with the flip argument ARG now; the buffer is shown"
  (declare (type u32 i) (type u64 arg))
  (setq *dsp-flips* (+ *dsp-flips* 1) *dsp-flip-arg* arg *dsp-current* i)
  (say 2 "display: flip " (udec *dsp-flips*) " buffer " (hex i 1))
  (display-show i)
  (when (< i +display-buffers+)
    (mem-write 64 (+ +display-labels+ (* 8 i)) 0 :le))
  nil)

(defun display-vblank ()
  "a vblank: its count; the next pending flip done when the rate allows -> 1 when a flip was done
   (its argument in *dsp-flip-arg*)"
  (setq *dsp-vblanks* (+ *dsp-vblanks* 1) *dsp-since-flip* (+ *dsp-since-flip* 1))
  (if (and (> *dsp-q-count* 0) (> *dsp-since-flip* *dsp-rate*))
      (let ((h *dsp-q-head*))
        (setq *dsp-q-head* (mod (+ h 1) +dsp-queue+) *dsp-q-count* (- *dsp-q-count* 1) *dsp-since-flip* 0)
        (display-flip (aref *dsp-q-index* h) (aref *dsp-q-arg* h))
        1)
      0))

(defun display-vblank-due ()
  "the vblank whose time has come -> 0 none, 1 a vblank, 3 a vblank and a flip"
  (if (>= *cpu-insns* *dsp-next-vblank*)
      (progn
        (setq *dsp-next-vblank* (wrap 64 (+ *dsp-next-vblank* +dsp-refresh-insns+)))
        (when (< *dsp-next-vblank* *cpu-insns*)          ; a long run: no burst of vblanks
          (setq *dsp-next-vblank* (wrap 64 (+ *cpu-insns* +dsp-refresh-insns+))))
        (if (= (display-vblank) 1) 3 1))
      0))

(defun display-tick ()
  "the refresh, called by the run loop and the scheduler's timer (the HLE's VideoOut defines it
   again with its events: hle/videoout.lisp)"
  (display-vblank-due)
  nil)

(defun display-queue-flip (i arg)
  "a flip to buffer I with ARG, done at a coming vblank; with the queue full the guest's clock moves to
   the vblanks that make room"
  (declare (type u32 i) (type u64 arg))
  (loop while (>= *dsp-q-count* +dsp-queue+)
        do (setq *cpu-insns* (max *cpu-insns* *dsp-next-vblank*))
           (display-tick))
  (let ((at (mod (+ *dsp-q-head* *dsp-q-count*) +dsp-queue+)))
    (setf (aref *dsp-q-index* at) i (aref *dsp-q-arg* at) arg)
    (setq *dsp-q-count* (+ *dsp-q-count* 1)))
  (when (< i +display-buffers+)
    (mem-write 64 (+ +display-labels+ (* 8 i)) 1 :le))
  nil)

(defun display-register (i address format tiling width height pitch)
  "register buffer I -> 0, or 1 when I is out of range"
  (declare (type u32 i address tiling width height pitch) (type u64 format))
  (if (>= i +display-buffers+)
      1
      (progn
        (setf (aref *dsp-address* i) address (aref *dsp-format* i) format (aref *dsp-tiling* i) tiling
              (aref *dsp-width* i) width (aref *dsp-height* i) height (aref *dsp-pitch* i) pitch)
        (mem-write 64 (+ +display-labels+ (* 8 i)) 0 :le)
        0)))
