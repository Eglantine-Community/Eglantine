;;;; sched.lisp - Taito F2 clocks (24 MHz master / 12 MHz 68000 / 4 MHz Z80) and flat memory map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.taitof2)

(defconstant +master-hz+      24000000)
(defconstant +bus-clocks+            8) ; 4 cycles of 12 MHz 68000 = 8 master clocks
(defconstant +z80-clocks+            6) ; 1 T-state of 4 MHz Z80 = 6 master clocks
(defconstant +line-clocks+        1526) ; 262 lines/frame -> ~60.03 Hz
(defconstant +lines-per-frame+     262)
(defconstant +screen-w+            320)
(defconstant +screen-h+            224)

;; Flat guest memory regions (below stage-base)
(defconstant +prom+    #x000000) ; 1 MiB 68000 Program ROM
(defconstant +ram+     #x100000) ; 64 KiB 68000 Work RAM
(defconstant +palram+  #x110000) ;  8 KiB RGB555 Palette RAM (4096 x u16)
(defconstant +scnram+  #x120000) ; 64 KiB TC0100SCN Tilemap RAM
(defconstant +objram+  #x130000) ; 16 KiB TC0200OBJ Sprite RAM
(defconstant +zram+    #x140000) ;  8 KiB Z80 Sound RAM
(defconstant +srom+    #x150000) ; 64 KiB Z80 Sound ROM
(defconstant +tchr+    #x160000) ; 64 KiB TC0100SCN 4-bpp Tile GFX ROM
(defconstant +schr+    #x170000) ; 64 KiB TC0200OBJ 4-bpp Sprite GFX ROM
(defconstant +adpcma+  #x180000) ; 64 KiB YM2610 ADPCM-A ROM
(defconstant +adpcmb+  #x190000) ; 64 KiB YM2610 ADPCM-B ROM

(declaim (type m68k *cpu*) (type z80 *z80*))
(defvar *cpu* (make-m68k))
(defvar *z80* (make-z80))

(declaim (type u64 *insns* *z80-insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *prom-size* *srom-size* *tchr-size* *schr-size* *adpcma-size* *adpcmb-size*)
         (type u16 *vline*)
         (type u8 *tf2-stop* *frame-done*))

(defparameter *insns* 0)
(defparameter *z80-insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *prom-size* 0)
(defparameter *srom-size* 0)
(defparameter *tchr-size* 0)
(defparameter *schr-size* 0)
(defparameter *adpcma-size* 0)
(defparameter *adpcmb-size* 0)
(defparameter *vline* 0)
(defparameter *tf2-stop* 0)
(defparameter *frame-done* 0)

(defconstant +ev-line+ 0)

(declaim (notinline tf2-line-event tf2-frame))
(defun tf2-line-event () nil)
(defun tf2-frame () nil)

(defun tf2-dispatch-event (slot)
  (declare (type u8 slot) (ignore slot))
  (tf2-line-event)
  nil)

(define-event-slots ev-count 1 tf2-dispatch-event)

(defun tf2-clock-usec ()
  (floor *now* 24))

(defun tf2-cycles (n)
  (declare (type u64 n))
  (setq *now* (+ *now* n))
  (when (>= *now* *next-event*) (run-events))
  nil)
