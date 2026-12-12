;;;; sched.lisp - MSX1 NTSC timing, flat guest memory layout and shared run state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 at 3.579545 MHz (NTSC colourburst), 228 T-states per scanline,
;;;; 262 scanlines per frame (59,736 T-states/frame, ~59.92 Hz).

(in-package :sys.msx1)

(defconstant +cpu-hz+ 3579545)
(defconstant +cycles-per-line+ 228)
(defconstant +lines-per-frame+ 262)
(defconstant +screen-w+ 256)
(defconstant +screen-h+ 192)

;; Guest flat-memory regions (well below stage-base 60000000h)
(defconstant +ram+  #x00000000)         ; 64 KiB Main RAM (Slot 3)
(defconstant +bios+ #x00010000)         ; 32 KiB BIOS ROM (Slot 0, 0000h-7FFFh)
(defconstant +cart+ #x00020000)         ; up to 64 KiB Cartridge ROM (Slot 1)

(declaim (type z80 *cpu*))
(defvar *cpu* (make-z80))

(declaim (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *cart-size* *bios-size*)
         (type u16 *scanline* *line-cycles* *cart-entry*)
         (type u8 *msx1-stop* *frame-done*))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *cart-size* 0)
(defparameter *bios-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *cart-entry* #x4000)
(defparameter *msx1-stop* 0)
(defparameter *frame-done* 0)

(defun msx1-clock-usec ()
  "machine time in microseconds (3.579545 MHz Z80 clock)"
  (floor (* *cycles* 1000000) +cpu-hz+))
