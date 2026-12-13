;;;; main.lisp - Sega Master System as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.sms.main
  (:use :cl :core :lib :isa.z80 :dev.audio.sn76489 :sys.sms :run))

(in-package :sys.sms.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: a Master System cartridge ROM (.sms / .rom, up to 1 MiB)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:dev.audio.sn76489 :sys.sms))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (sms-clock-usec))
(defun machine-size () (sms-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 8 KiB SMS Work RAM"
  (declare (type u32 address))
  (let ((a (logand address #x1FFF)))
    (declare (type u16 a))
    (logior (mem-read 8 (+ +ram+ a))
            (ash (mem-read 8 (+ +ram+ (logand (+ a 1) #x1FFF))) 8)
            (ash (mem-read 8 (+ +ram+ (logand (+ a 2) #x1FFF))) 16)
            (ash (mem-read 8 (+ +ram+ (logand (+ a 3) #x1FFF))) 24))))

(defun machine-boot ()
  (apply-options)
  (setq *cart-size* 0)
  (let ((r (cart-load *opt-image*)))
    (when (= r 0) (sms-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 256 192 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *sms-stop* 0)
  (sms-run)
  (if (= *sms-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (z80-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (z80-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
