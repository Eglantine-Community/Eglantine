;;;; main.lisp - Atari 800 home computer as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.atari800.main
  (:use :cl :core :lib :isa.m6502 :dev.audio.pokey :dev.io.m6821 :sys.atari800 :run))

(in-package :sys.atari800.main)

(declaim (type u64 *opt-hash*)
         (type u32 *opt-os*))
(defparameter *opt-hash* 0)
(defparameter *opt-os* arg-none)

(define-machine-options "IMAGE: an Atari 800 .XEX executable or 8/16 KiB cartridge ROM"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:path "--os" *opt-os* "FILE" "optional 10 KiB Atari 800 OS ROM (D800h-FFFFh)"))

(define-state :packages (:dev.audio.pokey :dev.io.m6821 :sys.atari800))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (a8-clock-usec))
(defun machine-size () (a8-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 64 KiB Atari 800 space"
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (a8-peek8 a)
            (ash (a8-peek8 (wrap 16 (+ a 1))) 8)
            (ash (a8-peek8 (wrap 16 (+ a 2))) 16)
            (ash (a8-peek8 (wrap 16 (+ a 3))) 24))))

(defun machine-boot ()
  (apply-options)
  (setq *os-size* 0 *cart-size* 0)
  (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0))
  (let ((r (xex-load *opt-image*)))
    (when (and (= r 0) (/= *opt-os* arg-none)) (setq r (os-load *opt-os*)))
    (when (= r 0) (a8-power-on 0))
    r))

(defun machine-open ()
  (present:present-video-mode 320 192 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *a8-stop* 0)
  (a8-run)
  (if (= *a8-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (m6502-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (m6502-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
