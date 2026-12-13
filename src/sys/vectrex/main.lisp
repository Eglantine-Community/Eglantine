;;;; main.lisp - GCE Vectrex vector console as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.vectrex.main
  (:use :cl :core :lib :isa.m6809 :dev.io.m6522 :dev.audio.ay8910 :sys.vectrex :run))

(in-package :sys.vectrex.main)

(declaim (type u64 *opt-hash*)
         (type u32 *opt-bios*))
(defparameter *opt-hash* 0)
(defparameter *opt-bios* arg-none)

(define-machine-options "IMAGE: a Vectrex cartridge ROM (up to 32 KiB at 0000h-7FFFh)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:path "--bios" *opt-bios* "FILE" "optional 8 KiB Vectrex executive BIOS ROM (E000h-FFFFh)"))

(define-state :packages (:dev.io.m6522 :dev.audio.ay8910 :sys.vectrex))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (vec-clock-usec))
(defun machine-size () (vec-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "big-endian 32-bit peek at ADDRESS in 64 KiB Vectrex space"
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (ash (vec-peek8 a) 24)
            (ash (vec-peek8 (wrap 16 (+ a 1))) 16)
            (ash (vec-peek8 (wrap 16 (+ a 2))) 8)
            (vec-peek8 (wrap 16 (+ a 3))))))

(defun machine-boot ()
  (apply-options)
  (setq *bios-size* 0)
  (let ((r (cart-load *opt-image*)))
    (when (and (= r 0) (/= *opt-bios* arg-none)) (setq r (bios-load *opt-bios*)))
    (when (= r 0) (vec-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 256 320 4 5)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *vec-stop* 0)
  (vec-run)
  (if (= *vec-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " draws " (udec *vec-draws*) " pc " (hex (m6809-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (m6809-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
