;;;; sched.lisp - Namco Z80 arcade board clocks, memory layout and state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pacman)

(defconstant +cpu-hz+ 3072000)
(defconstant +cycles-per-line+ 192)
(defconstant +lines-per-frame+ 264)
(defconstant +screen-w+ 224)
(defconstant +screen-h+ 288)

;; Guest flat-memory layout
(defconstant +prom+     #x00000000) ; 16 KiB Z80 Program ROM (0000h-3FFFh)
(defconstant +prom-max+ #x00008000)
(defconstant +vram+     #x00010000) ; 1 KiB Video RAM (4000h-43FFh)
(defconstant +cram+     #x00010400) ; 1 KiB Color RAM (4400h-47FFh)
(defconstant +ram+      #x00010800) ; 1 KiB Work/Sprite RAM (4C00h-4FFFh)
(defconstant +tilerom+  #x00014000) ; 4 KiB 8x8 2-bpp Tile ROM (256 tiles)
(defconstant +sprrom+   #x00018000) ; 4 KiB 16x16 2-bpp Sprite ROM (64 sprites)

(declaim (type z80 *cpu*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *prom-size*)
         (type u16 *scanline* *line-cycles*)
         (type u8 *pac-stop* *frame-done*))

(defvar *cpu* (make-z80))
(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *prom-size* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *pac-stop* 0)
(defparameter *frame-done* 0)

(defun pac-clock-usec ()
  "machine time in microseconds at 3.072 MHz"
  (floor (* *cycles* 1000) 3072))
