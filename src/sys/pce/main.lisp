;;;; main.lisp - PC Engine / TurboGrafx-16 as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.pce.main
  (:use :cl :core :lib :isa.m6502 :sys.pce :run))

(in-package :sys.pce.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: a PC Engine / TurboGrafx-16 HuCard ROM (.pce)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:sys.pce))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (pce-clock-usec))
(defun machine-size () (pce-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "Little-endian 32-bit peek at 21-bit physical ADDRESS (e.g. 0x1F0000 for Work RAM)."
  (declare (type u32 address))
  (logior (pce-peek8 address)
          (ash (pce-peek8 (wrap 32 (+ address 1))) 8)
          (ash (pce-peek8 (wrap 32 (+ address 2))) 16)
          (ash (pce-peek8 (wrap 32 (+ address 3))) 24)))

(defun machine-boot ()
  (apply-options)
  (let ((r (pce-load-file *opt-image*)))
    (when (= r 0) (pce-power-on))
    r))

(defun machine-open ()
  (present:present-video-mode +screen-w+ +screen-h+ 4 3)
  0)

(define-machine-frame pce-run *pce-stop* *frame-limit* *insn-limit*)

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (m6502-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", dmas " (udec *vdc-dmas*)
         ", pc " (hex (m6502-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
