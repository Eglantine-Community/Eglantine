;;;; sched.lisp - TRS-80 MC-10 clocks, flat memory layout and state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mc10)

(defconstant +cpu-hz+ 894886)
(defconstant +cycles-per-line+ 57)
(defconstant +lines-per-frame+ 262)
(defconstant +screen-w+ 256)
(defconstant +screen-h+ 192)

;; Guest flat-memory layout
(defconstant +iram+    #x00000000) ; 128 bytes MC6803 internal RAM (0080h-00FFh)
(defconstant +ram+     #x00001000) ; 20 KiB external RAM (4000h-8FFFh)
(defconstant +rom+     #x00010000) ; 8 KiB System ROM (E000h-FFFFh)

(declaim (type m6800 *cpu*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *rom-size*)
         (type u16 *scanline* *line-cycles* *entry-addr*)
         (type u8 *mc10-stop* *frame-done*))

(defvar *cpu* (make-m6800))
(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *rom-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *entry-addr* #x4400)
(defparameter *mc10-stop* 0)
(defparameter *frame-done* 0)

(defun mc10-clock-usec ()
  "machine time in microseconds at 0.894886 MHz"
  (floor (* *cycles* 1000) 895))
