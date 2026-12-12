;;;; main.lisp - Magnavox Odyssey 2 / Videopac G7000 as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.odyssey2.main
  (:use :cl :core :lib :isa.mcs48 :sys.odyssey2 :run))

(in-package :sys.odyssey2.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: an Odyssey 2 / Videopac cartridge ROM (2/4/8 KiB) or O2RM BIOS+cart image"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:sys.odyssey2))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (o2-clock-usec))
(defun machine-size () (o2-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (o2-peek8 a)
            (ash (o2-peek8 (wrap 16 (+ a 1))) 8)
            (ash (o2-peek8 (wrap 16 (+ a 2))) 16)
            (ash (o2-peek8 (wrap 16 (+ a 3))) 24))))

(defun machine-boot ()
  (apply-options)
  (let ((r (rom-load *opt-image*)))
    (when (= r 0) (o2-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 160 200 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *o2-stop* 0)
  (o2-run)
  (if (= *o2-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (mcs48-pc *cpu*) 3))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (mcs48-pc *cpu*) 3))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
