;;;; main.lisp - Midway 8080 B&W arcade board as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.midway8080.main
  (:use :cl :core :lib :isa.z80 :sys.midway8080 :run))

(in-package :sys.midway8080.main)

(declaim (type u64 *opt-hash* *opt-overlay*))
(defparameter *opt-hash* 0)
(defparameter *opt-overlay* 0)

(define-machine-options "IMAGE: a Midway 8080 Program ROM binary (up to 8 KiB, mapped at 0000h-1FFFh)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:flag "--overlay" *opt-overlay* "apply classic horizontal colour-gel overlay to the 1-bpp portrait display (default: off, B&W)"))

(define-state :packages (:sys.midway8080))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*
        *overlay* (wrap 8 *opt-overlay*))
  nil)

(defun virtual-usec () (mw-clock-usec))
(defun machine-size () (mw-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 16-bit Midway 8080 address space"
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (mw-peek8 a)
            (ash (mw-peek8 (wrap 16 (+ a 1))) 8)
            (ash (mw-peek8 (wrap 16 (+ a 2))) 16)
            (ash (mw-peek8 (wrap 16 (+ a 3))) 24))))

(defun machine-boot ()
  (apply-options)
  (setq *rom-size* 0)
  (let ((r (mw-rom-load *opt-image*)))
    (when (= r 0) (mw-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 224 256 3 4)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *mw-stop* 0)
  (mw-run)
  (if (= *mw-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (z80-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (z80-pc *cpu*) 4)
         ", watchdog " (udec *watchdog-kicks*))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
