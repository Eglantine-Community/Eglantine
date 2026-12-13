;;;; main.lisp - Williams 6809 arcade board as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.williams.main
  (:use :cl :core :lib :isa.m6809 :dev.io.m6821 :sys.williams :run))

(in-package :sys.williams.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: a Williams 6809 ROM image (up to 12 KiB at D000h-FFFFh, or 48 KiB banked bundle)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:dev.io.m6821 :sys.williams))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (wms-clock-usec))
(defun machine-size () (wms-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "big-endian 32-bit peek at ADDRESS in 64 KiB Williams 6809 space"
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (ash (wms-peek8 a) 24)
            (ash (wms-peek8 (wrap 16 (+ a 1))) 16)
            (ash (wms-peek8 (wrap 16 (+ a 2))) 8)
            (wms-peek8 (wrap 16 (+ a 3))))))

(defun machine-boot ()
  (apply-options)
  (let ((r (rom-load *opt-image*)))
    (when (= r 0) (wms-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 304 256 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *wms-stop* 0)
  (wms-run)
  (if (= *wms-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (m6809-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (m6809-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
