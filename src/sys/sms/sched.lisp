;;;; sched.lisp - Sega Master System clocks, memory layout and timing state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sms)

(defconstant +cpu-hz+ 3579545)
(defconstant +cycles-per-line+ 228)
(defconstant +lines-per-frame+ 262)
(defconstant +screen-w+ 256)
(defconstant +screen-h+ 192)

;; Guest flat-memory layout
(defconstant +ram+      #x00000000) ; 8 KiB Work RAM
(defconstant +sram+     #x00008000) ; 32 KiB Cartridge SRAM (2 x 16 KiB)
(defconstant +cart+     #x00020000) ; up to 1 MiB Cartridge ROM
(defconstant +cart-max+ #x00100000)

(declaim (type z80 *cpu*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *cart-size*)
         (type u16 *scanline* *line-cycles*)
         (type u8 *sms-stop* *frame-done*))

(defvar *cpu* (make-z80))
(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *cart-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *sms-stop* 0)
(defparameter *frame-done* 0)

(defun sms-clock-usec ()
  "machine time in microseconds at 3.579545 MHz"
  (floor (* *cycles* 1000) 3580))
