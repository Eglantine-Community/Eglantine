;;;; sched.lisp - Arcadia 2001 clocks, Signetics 2650 CPU and flat memory layout.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(defconstant +cpu-hz+          894886) ; 3.579545 MHz / 4
(defconstant +lines-per-frame+    262)
(defconstant +cycles-per-line+     57) ; ~14934 cycles/frame = 59.9 Hz
(defconstant +screen-w+           128)
(defconstant +screen-h+           208)

;; Flat guest memory regions
(defconstant +cart-rom+ #x00000) ; 8 KiB Cartridge ROM (0000h-0FFFh + 2000h-2FFFh)
(defconstant +uvi-ram+  #x04000) ; 768 B UVI registers, Screen RAM, UDG & scratchpad (1800h-1AFFh)

(declaim (type s2650 *cpu*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *scanline* *line-cycles* *rom-size*)
         (type u8 *arc-stop* *frame-done* *vblank-flag* *flag-out* *pad1* *pad2*))

(defparameter *cpu* (make-s2650))
(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *rom-size* 0)
(defparameter *arc-stop* 0)
(defparameter *frame-done* 0)
(defparameter *vblank-flag* 0)
(defparameter *flag-out* 0)
(defparameter *pad1* 0)
(defparameter *pad2* 0)

(defun arc-clock-usec ()
  (floor (* *cycles* 1000000) +cpu-hz+))
