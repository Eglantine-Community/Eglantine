;;;; sched.lisp - SG-1000 NTSC timing, flat guest memory layout and shared run state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 at 3.579545 MHz (NTSC colourburst), 228 T-states per scanline,
;;;; 262 scanlines per frame (59,736 T-states/frame, ~59.92 Hz).

(in-package :sys.sg1000)

(defconstant +cpu-hz+ 3579545)
(defconstant +cycles-per-line+ 228)
(defconstant +lines-per-frame+ 262)
(defconstant +screen-w+ 256)
(defconstant +screen-h+ 192)

;; Guest flat-memory regions (well below stage-base 60000000h)
(defconstant +ram+  #x00000000)         ; 1 KiB Work RAM (mirrored C000h-FFFFh)
(defconstant +cart+ #x00010000)         ; up to 48 KiB Cartridge ROM (0000h-BFFFh)

(declaim (type z80 *cpu*))
(defvar *cpu* (make-z80))

(declaim (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *cart-size*)
         (type u16 *scanline* *line-cycles*)
         (type u8 *sg-stop* *frame-done*))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *cart-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *sg-stop* 0)
(defparameter *frame-done* 0)

(defun sg1000-clock-usec ()
  "machine time in microseconds (3.579545 MHz Z80 clock)"
  (floor (* *cycles* 1000000) +cpu-hz+))
