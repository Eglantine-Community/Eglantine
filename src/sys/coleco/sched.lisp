;;;; sched.lisp - ColecoVision NTSC timing, memory layout constants and shared state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 at 3.579545 MHz, 228 T-states/line, 262 lines/frame (~59.92 Hz).

(in-package :sys.coleco)

(defconstant +cpu-hz+ 3579545)
(defconstant +cycles-per-line+ 228)
(defconstant +lines-per-frame+ 262)
(defconstant +screen-w+ 256)
(defconstant +screen-h+ 192)

;; Guest flat-memory regions (well below stage-base 60000000h)
(defconstant +ram+  #x00000000)         ; 1 KiB Work RAM (mirrored 6000h-7FFFh)
(defconstant +bios+ #x00001000)         ; 8 KiB BIOS ROM (0000h-1FFFh)
(defconstant +cart+ #x00008000)         ; 32 KiB Cartridge ROM (8000h-FFFFh)

(declaim (type z80 *cpu*))
(defvar *cpu* (make-z80))

(declaim (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *cart-size* *bios-size*)
         (type u16 *scanline* *line-cycles* *cart-entry*)
         (type u8 *coleco-stop* *frame-done* *ctrl-mode*))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *cart-size* 0)
(defparameter *bios-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *cart-entry* #x8000)
(defparameter *coleco-stop* 0)
(defparameter *frame-done* 0)
(defparameter *ctrl-mode* 1)            ; 1 = joystick mode (C0h), 0 = keypad mode (80h)

(defun coleco-clock-usec ()
  "machine time in microseconds (3.579545 MHz Z80 clock)"
  (floor (* *cycles* 1000000) +cpu-hz+))
