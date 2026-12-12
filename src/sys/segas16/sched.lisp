;;;; sched.lisp - Sega System 16B clocks, flat memory layout, dual CPUs and event scheduler.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.segas16)

(defconstant +master-hz+ 20000000)
(defconstant +bus-clocks+ 8)            ; 4 cycles of 10 MHz 68000
(defconstant +z80-clocks+ 5)            ; 1 T-state of 4 MHz Z80
(defconstant +line-clocks+ 1280)        ; 262 lines/frame -> 59.64 Hz
(defconstant +lines-per-frame+ 262)
(defconstant +screen-w+ 320)
(defconstant +screen-h+ 224)

;; Guest flat-memory layout
(defconstant +prom+     #x00000000)     ; up to 4 MiB 68000 Program ROM
(defconstant +prom-max+ #x00400000)
(defconstant +ram+      #x00400000)     ; 64 KiB 68000 Work RAM (FF0000h-FFFFFFh)
(defconstant +tileram+  #x00420000)     ; 64 KiB Tile RAM (400000h-40FFFFh)
(defconstant +sprram+   #x00430000)     ; 4 KiB Sprite RAM (440000h-440FFFh)
(defconstant +palram+   #x00432000)     ; 4 KiB Palette RAM (840000h-840FFFh)
(defconstant +zram+     #x00434000)     ; 2 KiB Z80 Sound RAM (F800h-FFFFh)
(defconstant +srom+     #x00440000)     ; up to 64 KiB Z80 Sound ROM
(defconstant +srom-max+ #x00010000)
(defconstant +tilerom+  #x00480000)     ; up to 256 KiB 8x8 4-bpp Tile ROM
(defconstant +tilerom-max+ #x00040000)
(defconstant +sprrom+   #x004C0000)     ; up to 256 KiB 4-bpp Sprite ROM
(defconstant +sprrom-max+ #x00040000)

(declaim (type m68k *cpu*) (type z80 *z80*)
         (type u64 *insns* *z80-insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *prom-size* *srom-size* *tile-size* *spr-size*)
         (type u16 *vline*)
         (type u8 *s16-stop* *frame-done*))

(defvar *cpu* (make-m68k))
(defvar *z80* (make-z80))

(defparameter *insns* 0)
(defparameter *z80-insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *prom-size* 0)
(defparameter *srom-size* 0)
(defparameter *tile-size* 0)
(defparameter *spr-size* 0)
(defparameter *vline* 0)
(defparameter *s16-stop* 0)
(defparameter *frame-done* 0)

(defconstant +ev-line+ 0)

(declaim (notinline s16-line-event s16-frame))
(defun s16-line-event () nil)
(defun s16-frame () nil)

(defun s16-dispatch-event (slot)
  (declare (type u8 slot) (ignore slot))
  (s16-line-event)
  nil)

(define-event-slots ev-count 1 s16-dispatch-event)

(defun s16-clock-usec ()
  (floor *now* 20))

(defun s16-cycles (n)
  (declare (type u64 n))
  (setq *now* (+ *now* n))
  (when (>= *now* *next-event*) (run-events))
  nil)
