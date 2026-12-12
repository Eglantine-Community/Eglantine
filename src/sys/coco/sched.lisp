;;;; sched.lisp - TRS-80 Color Computer timing (0.895 MHz NTSC) and memory layout.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coco)

(defconstant +cpu-hz+ 894886)
(defconstant +screen-w+ 256)
(defconstant +screen-h+ 192)
(defconstant +cycles-per-line+ 57)
(defconstant +lines-per-frame+ 262)

;; Flat guest memory regions:
;;   00000h..0FFFFh  64 KiB Main RAM (0000h..FFFFh)
;;   10000h..17FFFh  32 KiB ROM space (8000h..FEFFh when SAM all-RAM = 0)
(defconstant +ram+ #x00000)
(defconstant +rom+ #x10000)

(declaim (type m6809 *cpu*)
         (type pia *pia0* *pia1*)
         (type u64 *cycles* *insns* *frames* *frame-limit* *insn-limit*)
         (type u32 *scanline* *line-cycles* *rom-size*)
         (type u16 *sam-vbase* *entry-addr*)
         (type u8 *sam-vmode* *sam-allram* *vdg-ctrl* *coco-stop* *frame-done*))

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
(defparameter *rom-size* 0)
(defparameter *sam-vbase* #x0400)
(defparameter *sam-vmode* 0)
(defparameter *sam-allram* 0)
(defparameter *vdg-ctrl* 0)
(defparameter *entry-addr* #x0E00)
(defparameter *coco-stop* 0)
(defparameter *frame-done* 0)

(defun coco-clock-usec ()
  (floor (* *cycles* 1000000) +cpu-hz+))
