;;;; main.lisp - TKG4 dual-CPU arcade board as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.dkong.main
  (:use :cl :core :lib :isa.z80 :isa.mcs48 :dev.io.i8255 :sys.dkong :run))

(in-package :sys.dkong.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: a TKG4 flat Z80 ROM or DKG4 multi-ROM bundle"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:dev.io.i8255 :sys.dkong))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (dk-clock-usec))
(defun machine-size () (dk-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (dk-peek8 a)
            (ash (dk-peek8 (wrap 16 (+ a 1))) 8)
            (ash (dk-peek8 (wrap 16 (+ a 2))) 16)
            (ash (dk-peek8 (wrap 16 (+ a 3))) 24))))

(defun machine-boot ()
  (apply-options)
  (let ((r (rom-load *opt-image*)))
    (when (= r 0) (dk-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 224 256 3 4)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *dk-stop* 0)
  (dk-run)
  (if (= *dk-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " mcu " (udec *mcu-insns*) " pc " (hex (z80-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", mcu " (udec *mcu-insns*)
         ", cycles " (udec *cycles*) ", frames " (udec *frames*)
         ", pc " (hex (z80-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
