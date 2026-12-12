;;;; sched.lisp - Vectrex timing (1.50 MHz, 50 Hz) and flat guest memory layout.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.vectrex)

(defconstant +cpu-hz+ 1500000)
(defconstant +screen-w+ 256)
(defconstant +screen-h+ 320)
(defconstant +cycles-per-frame+ 30000) ; 1.50 MHz / 50 Hz = 30,000 cycles/frame

;; Flat guest memory regions:
;;   00000h..003FFh  1 KiB System RAM (mapped at C800h..CFFFh)
;;   01000h..08FFFh  32 KiB Cartridge ROM (mapped at 0000h..7FFFh)
;;   0A000h..0BFFFh  8 KiB Executive BIOS ROM (mapped at E000h..FFFFh)
;;   10000h..23FFFh  81,920-byte 256x320 phosphor intensity framebuffer
(defconstant +ram+  #x00000)
(defconstant +cart+ #x01000)
(defconstant +bios+ #x0A000)
(defconstant +fb+   #x10000)

(declaim (type m6809 *cpu*)
         (type via *via*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit* *vec-draws*)
         (type u32 *frame-cycles* *cart-size* *bios-size*)
         (type u8 *vec-stop* *frame-done*))

(defparameter *cpu* (make-m6809))
(defparameter *via* (make-via))

(defparameter *cycles* 0)
(defparameter *insns* 0)
(defparameter *frames* 0)
(defparameter *frame-limit* 0)
(defparameter *insn-limit* 0)
(defparameter *frame-cycles* 0)
(defparameter *cart-size* 0)
(defparameter *bios-size* 0)
(defparameter *vec-draws* 0)
(defparameter *vec-stop* 0)
(defparameter *frame-done* 0)

(defun vec-clock-usec ()
  "virtual microseconds from 1.50 MHz MC6809 cycles"
  (floor (* *cycles* 2) 3))
