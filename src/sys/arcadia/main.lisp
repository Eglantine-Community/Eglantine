;;;; main.lisp - Emerson Arcadia 2001 as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.arcadia.main
  (:use :cl :core :lib :isa.s2650 :sys.arcadia :run))

(in-package :sys.arcadia.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: an Emerson Arcadia 2001 cartridge ROM (4/8 KiB)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:sys.arcadia))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (arc-clock-usec))
(defun machine-size () (arc-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  (declare (type u32 address))
  (let ((a (logand address #x7FFF)))
    (declare (type u32 a))
    (logior (arc-peek8 a)
            (ash (arc-peek8 (logand (+ a 1) #x7FFF)) 8)
            (ash (arc-peek8 (logand (+ a 2) #x7FFF)) 16)
            (ash (arc-peek8 (logand (+ a 3) #x7FFF)) 24))))

(defun machine-boot ()
  (apply-options)
  (let ((r (rom-load *opt-image*)))
    (when (= r 0) (arc-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 128 208 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *arc-stop* 0)
  (arc-run)
  (if (= *arc-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (s2650-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (s2650-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
