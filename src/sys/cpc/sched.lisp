;;;; sched.lisp - Amstrad CPC PAL timing, 128 KiB RAM/ROM flat layout and shared run state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Z80 at 4.00 MHz, 256 T-states (64 us) per scanline, 312 scanlines/frame (50.08 Hz).

(in-package :sys.cpc)

(defconstant +cpu-hz+ 4000000)
(defconstant +cycles-per-line+ 256)
(defconstant +lines-per-frame+ 312)
(defconstant +screen-w+ 640)
(defconstant +screen-h+ 200)

;; Guest flat-memory regions (well below stage-base 60000000h)
(defconstant +ram+  #x00000000)         ; 128 KiB Main + Extended RAM (CPC 6128)
(defconstant +lrom+ #x00020000)         ; 16 KiB Lower Firmware ROM (0000h-3FFFh)
(defconstant +urom+ #x00024000)         ; 16 KiB Upper ROM (BASIC, C000h-FFFFh)

(declaim (type z80 *cpu*))
(defvar *cpu* (make-z80))

(declaim (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *lrom-size* *urom-size*)
         (type u16 *scanline* *line-cycles* *bin-entry*)
         (type u8 *cpc-stop* *frame-done* *sna-loaded*))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *lrom-size* 0)
(defparameter *urom-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *bin-entry* #x4000)
(defparameter *cpc-stop* 0)
(defparameter *frame-done* 0)
(defparameter *sna-loaded* 0)

(defun cpc-clock-usec ()
  "machine time in microseconds (4.00 MHz Z80 clock)"
  (floor *cycles* 4))
