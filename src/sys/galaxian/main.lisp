;;;; main.lisp - Galaxian-class Z80 arcade hardware as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.galaxian.main
  (:use :cl :core :lib :isa.z80 :dev.audio.ay8910 :sys.galaxian :run))

(in-package :sys.galaxian.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: a Galaxian-class Z80 ROM or GALX multi-ROM bundle"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:dev.audio.ay8910 :sys.galaxian))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (gx-clock-usec))
(defun machine-size () (gx-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (gx-peek8 a)
            (ash (gx-peek8 (wrap 16 (+ a 1))) 8)
            (ash (gx-peek8 (wrap 16 (+ a 2))) 16)
            (ash (gx-peek8 (wrap 16 (+ a 3))) 24))))

(defun machine-boot ()
  (apply-options)
  (let ((r (rom-load *opt-image*)))
    (when (= r 0) (gx-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 224 256 3 4)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *gx-stop* 0)
  (gx-run)
  (if (= *gx-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " stars " (udec *star-scroll*) " pc " (hex (z80-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (z80-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
