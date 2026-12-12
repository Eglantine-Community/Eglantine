;;;; sched.lisp - Odyssey 2 clocks, Intel 8048 CPU and flat guest memory regions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.odyssey2)

(defconstant +cpu-hz+          358000) ; 5.37 MHz XTAL / 15 = 358 kHz 8048 machine clock
(defconstant +lines-per-frame+    262)
(defconstant +cycles-per-line+     23) ; ~6026 machine cycles/frame = 59.4 Hz
(defconstant +screen-w+           160)
(defconstant +screen-h+           200)

;; Flat guest memory regions
(defconstant +bios-rom+ #x00000) ;  1 KiB Internal 8048 BIOS (000h-3FFh)
(defconstant +cart-rom+ #x00400) ;  8 KiB Banked Cartridge ROM (4 x 2 KiB / 4 KiB)
(defconstant +xram+     #x03000) ; 128 B External RAM (MOVX when P1.4 = 0)

(declaim (type mcs48 *cpu*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *scanline* *line-cycles* *rom-size*)
         (type u8 *o2-stop* *frame-done* *rom-bank* *p1-latch* *p2-latch* *vdc-status*))

(defparameter *cpu* (make-mcs48))
(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *rom-size* 0)
(defparameter *o2-stop* 0)
(defparameter *frame-done* 0)
(defparameter *rom-bank* 0)
(defparameter *p1-latch* #xFF)
(defparameter *p2-latch* #xFF)
(defparameter *vdc-status* 0)

(defun o2-clock-usec ()
  (floor (* *cycles* 1000000) +cpu-hz+))
