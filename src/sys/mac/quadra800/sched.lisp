;;;; sched.lisp - Macintosh Quadra 800 timing, memory layout and shared state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Hardware clocks: 33 MHz MC68040, 60 Hz 640x480 display (525 scanlines/frame,
;;;; 1048 CPU cycles per scanline -> 550,200 cycles/frame, ~59.98 Hz).
;;;; Dual 6522 VIAs run at 783.36 kHz (1 VIA tick per 42 CPU cycles).

(in-package :sys.mac)

(defconstant +cpu-hz+ 33000000)
(defconstant +bus-clocks+ 4)
(defconstant +cycles-per-line+ 1048)
(defconstant +lines-per-frame+ 525)
(defconstant +active-lines+ 480)
(defconstant +screen-w+ 640)
(defconstant +screen-h+ 480)

;; Guest flat-memory layout (all well below stage-base #x60000000)
(defconstant +ram+       #x00000000)     ; up to 8 MiB on-board DRAM
(defconstant +ram-max+   #x00800000)
(defconstant +rom+       #x01000000)     ; up to 1 MiB ROM ($40800000, overlay at $00000000)
(defconstant +rom-max+   #x00100000)
(defconstant +vram+      #x01200000)     ; 1 MiB DAFB VRAM ($F9000000-$F90FFFFF)
(defconstant +vram-size+ #x00100000)
(defconstant +screen+    #x01400000)     ; 640 x 480 x 4 bytes (#x00RRGGBB)
(defconstant +load-base+ #x00010000)     ; default flat binary load address

(declaim (type m68k *cpu*))
(defvar *cpu* (make-m68k))

(declaim (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *ram-size* *rom-size* *entry* *unmapped* *via-accum*)
         (type u16 *scanline* *line-cycle*)
         (type u8 *q8-stop* *frame-done* *rom-overlay*))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *ram-size* #x00800000)     ; 8 MiB default
(defparameter *rom-size* 0)
(defparameter *entry* +load-base+)
(defparameter *unmapped* 0)
(defparameter *via-accum* 0)
(defparameter *scanline* 0)
(defparameter *line-cycle* 0)
(defparameter *q8-stop* 0)
(defparameter *frame-done* 0)
(defparameter *rom-overlay* 0)

(defun q8-clock-usec ()
  "machine time in microseconds (33 MHz MC68040)"
  (floor (* *cycles* 1000000) +cpu-hz+))
