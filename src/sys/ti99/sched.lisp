;;;; sched.lisp - TI-99/4A clocks, TMS9900 CPU and flat guest memory layout.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ti99)

(defconstant +cpu-hz+          3000000) ; 3.0 MHz TMS9900
(defconstant +lines-per-frame+     262)
(defconstant +cycles-per-line+     191) ; ~50042 cycles/frame = 59.95 Hz
(defconstant +screen-w+            256)
(defconstant +screen-h+            192)

;; Flat guest memory regions
(defconstant +console-rom+ #x00000) ;  8 KiB Console ROM (0000h-1FFFh)
(defconstant +low-ram+     #x02000) ;  8 KiB Low Expansion RAM (2000h-3FFFh)
(defconstant +dsr-rom+     #x04000) ;  8 KiB DSR Expansion ROM (4000h-5FFFh)
(defconstant +scratch-ram+ #x06000) ; 256 B  16-bit Scratchpad RAM (8000h-83FFh mirrored)
(defconstant +high-ram+    #x07000) ; 24 KiB High Expansion RAM (A000h-FFFFh)
(defconstant +cart-rom+    #x10000) ; 64 KiB Banked Cartridge ROM (6000h-7FFFh, 8 x 8 KiB)

(declaim (type tms9900 *cpu*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *scanline* *line-cycles* *cart-size* *cart-bank*)
         (type u8 *ti99-stop* *frame-done* *vdp-irq-en* *kbd-col*))

(defparameter *cpu* (make-tms9900))
(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *cart-size* 0)
(defparameter *cart-bank* 0)
(defparameter *ti99-stop* 0)
(defparameter *frame-done* 0)
(defparameter *vdp-irq-en* 1)
(defparameter *kbd-col* 0)

(defun ti99-clock-usec ()
  (floor (* *cycles* 1000000) +cpu-hz+))
