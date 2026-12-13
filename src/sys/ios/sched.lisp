;;;; sched.lisp - iOS AArch64 24 MHz system counter, CPU state and event slots.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ios)

(defconstant +cpu-hz+ 24000000)         ; 24 MHz ARMv8 generic timer / A-series CNTFRQ_EL0
(defconstant +frame-cycles+ 400000)     ; 60 Hz display refresh (24 MHz / 60)

(declaim (type a64 *cpu*)
         (type u32 *cpi*)
         (type u64 *insns* *frame-limit* *insn-limit*))
(defvar *cpu* (make-a64))
(defparameter *cpi* 1)
(defparameter *insns* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)

(defun ios-clock-usec ()
  (floor (* *now* 1000000) +cpu-hz+))

;; Override OS.DARWIN clock hooks with the 24 MHz AArch64 generic timer
(defun darwin-clock-usec () (ios-clock-usec))
(defun darwin-abstime () *now*)

(defconstant ev-vsync 0)
(define-event-slots ev-count 1 run-event)

;; Deterministic 24 MHz system counter for CNTPCT_EL0 / CNTVCT_EL0 and mach_absolute_time.
(defun a64-counter (cpu)
  (declare (type a64 cpu) (ignore cpu))
  *now*)
