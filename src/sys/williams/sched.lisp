;;;; sched.lisp - Williams 6809 timing (1.00 MHz, 60 Hz) and flat guest memory layout.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.williams)

(defconstant +cpu-hz+ 1000000)
(defconstant +screen-w+ 304)
(defconstant +screen-h+ 256)
(defconstant +lines-per-frame+ 262)
(defconstant +cycles-per-line+ 64) ; 262 * 64 = 16768 cycles/frame (~59.64 Hz)

;; Flat guest memory regions:
;;   00000h..0BFFFh  48 KiB Main + Video RAM (0000h..97FFh VRAM 152x256, 9800h..BFFFh RAM)
;;   0C000h..0C3FFh  1 KiB CMOS RAM
;;   10000h..12FFFh  12 KiB Program ROM (mapped at D000h..FFFFh)
;;   20000h..28FFFh  36 KiB Banked ROM (mapped at 0000h..8FFFh when *rom-bank* = 1)
(defconstant +ram+      #x00000)
(defconstant +cmos+     #x0C000)
(defconstant +rom+      #x10000)
(defconstant +bank-rom+ #x20000)

(declaim (type m6809 *cpu*)
         (type pia *pia0* *pia1*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*
                   *watchdog-kicks* *blit-count*)
         (type u32 *scanline* *line-cycles* *rom-size* *bank-rom-size*)
         (type u8 *wms-stop* *frame-done* *rom-bank* *sound-cmd*))

(defparameter *cpu* (make-m6809))
(defparameter *pia0* (make-pia))
(defparameter *pia1* (make-pia))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *scanline* 0)
(defparameter *line-cycles* 0)
(defparameter *wms-stop* 0)
(defparameter *frame-done* 0)
(defparameter *rom-bank* 0)
(defparameter *rom-size* 0)
(defparameter *bank-rom-size* 0)
(defparameter *watchdog-kicks* 0)
(defparameter *blit-count* 0)
(defparameter *sound-cmd* 0)

(defun wms-clock-usec ()
  "virtual microseconds from MC6809 1.00 MHz cycle counter"
  *cycles*)
