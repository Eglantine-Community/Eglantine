;;;; sched.lisp - Apple II NTSC timing, 64 KiB RAM/ROM flat layout and shared run state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; MOS 6502 at 1.023 MHz, 65 cycles/scanline, 262 scanlines/frame (17,030 cycles, ~60.05 Hz).

(in-package :sys.apple2)

(defconstant +cpu-hz+ 1022727)
(defconstant +cycles-per-line+ 65)
(defconstant +lines-per-frame+ 262)
(defconstant +screen-w+ 280)
(defconstant +screen-h+ 192)

;; Guest flat-memory regions (well below stage-base 60000000h)
(defconstant +ram+ #x00000000)          ; 64 KiB (48 KiB Main + 16 KiB Language Card RAM)
(defconstant +rom+ #x00010000)          ; 12 KiB Monitor/Applesoft ROM (D000h-FFFFh)

(declaim (type m6502 *cpu*))
(defvar *cpu* (make-m6502))

(declaim (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *rom-size*)
         (type u16 *scanline* *line-cycles* *bin-entry*)
         (type u8 *a2-stop* *frame-done*))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *rom-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *bin-entry* #x0800)
(defparameter *a2-stop* 0)
(defparameter *frame-done* 0)

(defun apple2-clock-usec ()
  "machine time in microseconds (1.022727 MHz 6502 clock)"
  (floor (* *cycles* 1000000) +cpu-hz+))
