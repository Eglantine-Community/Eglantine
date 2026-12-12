;;;; sched.lisp - BBC Micro PAL 2 MHz timing, memory layout and shared run state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; MOS 6502 at 2.00 MHz, 128 cycles (64 us) per scanline, 312 scanlines/frame (50.08 Hz).

(in-package :sys.bbcmicro)

(defconstant +cpu-hz+ 2000000)
(defconstant +cycles-per-line+ 128)
(defconstant +lines-per-frame+ 312)
(defconstant +screen-w+ 640)
(defconstant +screen-h+ 256)

;; Guest flat-memory regions (well below stage-base 60000000h)
(defconstant +ram+   #x00000000)        ; 64 KiB backing RAM (0000h-7FFFh main + HLE vectors)
(defconstant +srom+  #x00010000)        ; 16 KiB Sideways ROM (8000h-BFFFh)
(defconstant +osrom+ #x00014000)        ; 16 KiB MOS OS ROM (C000h-FFFFh)

(declaim (type m6502 *cpu*)
         (type via *sys-via* *usr-via*))
(defvar *cpu* (make-m6502))
(defvar *sys-via* (make-via))
(defvar *usr-via* (make-via))

(declaim (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *os-size* *srom-size*)
         (type u16 *scanline* *line-cycles* *bin-entry*)
         (type u8 *bbc-stop* *frame-done* *romsel* *ic32*))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *os-size* 0)
(defparameter *srom-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *bin-entry* #x0E00)
(defparameter *bbc-stop* 0)
(defparameter *frame-done* 0)
(defparameter *romsel* 15)
(defparameter *ic32* #x2F)              ; sound WE=1 (inactive), screen wrap = 20K (bits 5..4 = 10b)

(defun bbc-clock-usec ()
  "machine time in microseconds (2.00 MHz 6502 clock)"
  (floor *cycles* 2))
