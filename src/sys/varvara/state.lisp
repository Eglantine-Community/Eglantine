;;;; state.lisp - Varvara's state around its Uxn: the counters, the clock, the vectors' run, the places in memory.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The flat memory (src/isa/uxn/state.lisp holds the Uxn's own places
;;;; below #x00100300):
;;;;
;;;;   +stage+    the staging area of the File device: a directory entry's
;;;;              name (dir listings)
;;;;   +layers+   the Screen's two layers, a byte a pixel, with a margin of 8
;;;;              pixels on each side ([UXN11]'s screen_layers): bits 0-1 the
;;;;              background's colour, bits 2-3 the foreground's
;;;;
;;;; The clock is virtual: a frame is 1/60 s, the Screen's vector rate
;;;; ([VARVARA] "Screen": "evaluated 60 times per second").

(in-package :sys.varvara)

(defconstant +stage+ #x00110000)
(defconstant +layers+ #x02000000)
(defconstant +slice+ 4000000)           ; instructions a run turn gives a vector before the frame goes on

(defvar *cpu* (make-uxn))
(declaim (type uxn *cpu*)
         (type u64 *insns* *frames* *vectors* *audio-notes*)
         (type u8 *halted* *busy* *deterministic* *no-input-end*)
         (type s32 *in-handle*) (type u64 *in-at* *in-size*) (type u32 *arg-first*))
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *vectors* 0)              ; vectors run to their BRK
(defparameter *halted* 0)               ; 1 once System/state was not zero at a vector's end
(defparameter *busy* 0)                 ; 1 while a vector runs past a run turn's slice
(defparameter *deterministic* 0)
(defparameter *audio-notes* 0)          ; notes the Audio devices were asked to play: not described yet
(defparameter *in-handle* -1)           ; the console's input file (--input)
(defparameter *in-at* 0)
(defparameter *in-size* 0)
(defparameter *arg-first* 0)            ; the first host argument for the console, 0: none
(defparameter *no-input-end* 0)         ; 1: no console end event when the input has ended

(defun vv-clock-usec () (floor (* *frames* 1000000) 60))

;; the halt of [VARVARA] "System": "If at the end of the current vector, the value in
;; System/state is not zero, the application will stop listening to new events and terminate."
(defun vv-vector-end ()
  (setq *vectors* (+ *vectors* 1))
  (when (/= (uxn-dev8 #x0f) 0) (setq *halted* 1))
  nil)

(defun vv-continue ()
  "the vector that runs goes on, at most a slice; at its BRK it ends"
  (let ((n (uxn-run *cpu* +slice+)))
    (setq *insns* (+ *insns* n))
    (if (= (uxn-exc *cpu*) +exc-brk+)
        (progn (setf (uxn-exc *cpu*) +exc-none+) (setq *busy* 0) (vv-vector-end))
        (setq *busy* 1)))
  nil)

(defun vv-eval (vector)
  "VECTOR run from its first instruction: to its BRK, or to the end of a slice (*BUSY*). None while
   another runs or after the halt; vector 0 is none ([UXN11]: \"if(console_vector)\")"
  (declare (type u16 vector))
  (when (and (/= vector 0) (= *busy* 0) (= *halted* 0))
    (setf (uxn-pc *cpu*) vector (uxn-exc *cpu*) +exc-none+)
    (vv-continue))
  nil)
