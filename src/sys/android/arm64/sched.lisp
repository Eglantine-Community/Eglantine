;;;; sched.lisp - AArch64 EL0 CPU state, 2.84 GHz clock, 19.2 MHz generic timer and 60 Hz VSync.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.android)

(defconstant +cpu-hz+ 2840000000)       ; 2.84 GHz ARMv8-A prime core clock
(defconstant +cntfrq+ 19200000)         ; 19.2 MHz ARM Generic Timer (CNTPCT_EL0)
(defconstant +cnt-ratio+ 148)           ; 2840000000 / 19200000 ~= 148
(defconstant +frame-cycles+ 47333333)   ; 60 Hz display frame (2.84 GHz / 60)

(declaim (type a64 *cpu*)
         (type u8 *last-exc*)
         (type u32 *cpi*)
         (type u64 *insns* *frame-limit* *insn-limit* *last-exc-pc*))
(defvar *cpu* (make-a64))
(defparameter *cpi* 1)
(defparameter *insns* 0)
(defparameter *frame-limit* 0)          ; 0: unlimited
(defparameter *insn-limit* 0)           ; 0: unlimited
(defparameter *last-exc* 0)
(defparameter *last-exc-pc* 0)

(defun cur-cpu ()
  "Return the active AArch64 CPU struct."
  *cpu*)

(defun android-clock-usec ()
  "Virtual elapsed microseconds from AArch64 core cycles."
  (floor (* *now* 1000000) +cpu-hz+))

(defun android-sleep-cycles (cycles)
  "Advance the AArch64 virtual cycle clock on nanosleep."
  (declare (type u64 cycles))
  (setq *now* (+ *now* cycles))
  nil)

;;; ---- events --------------------------------------------------------------------------------

(defconstant ev-vsync 0)
(define-event-slots ev-count 1 run-event)

;; Machine generic timer hook (redefines ISA.A64:A64-COUNTER)
(defun a64-counter (cpu)
  (declare (type a64 cpu) (ignore cpu))
  (floor *now* +cnt-ratio+))
