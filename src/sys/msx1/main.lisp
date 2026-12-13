;;;; main.lisp - MSX1 as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.msx1.main
  (:use :cl :core :lib :isa.z80 :dev.video.tms9918 :dev.audio.ay8910 :dev.io.i8255 :sys.msx1 :run))

(in-package :sys.msx1.main)

(declaim (type u64 *opt-hash*)
         (type u32 *opt-bios*))
(defparameter *opt-hash* 0)
(defparameter *opt-bios* arg-none)

(define-machine-options "IMAGE: an MSX1 cartridge ROM (.rom, 8-64 KiB, AB header auto-detected)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:path "--bios" *opt-bios* "FILE" "optional 32 KiB MSX1 BIOS ROM"))

(define-state :packages (:dev.video.tms9918 :dev.audio.ay8910 :dev.io.i8255 :sys.msx1))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (msx1-clock-usec))
(defun machine-size () (msx1-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 64 KiB MSX1 Main RAM"
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (mem-read 8 (+ +ram+ a))
            (ash (mem-read 8 (+ +ram+ (logand (+ a 1) #xFFFF))) 8)
            (ash (mem-read 8 (+ +ram+ (logand (+ a 2) #xFFFF))) 16)
            (ash (mem-read 8 (+ +ram+ (logand (+ a 3) #xFFFF))) 24))))

(defun machine-boot ()
  (apply-options)
  (setq *bios-size* 0 *cart-size* 0)
  (let ((r (cart-load *opt-image*)))
    (when (and (= r 0) (/= *opt-bios* arg-none)) (setq r (bios-load *opt-bios*)))
    (when (= r 0) (msx1-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 256 192 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *msx1-stop* 0)
  (msx1-run)
  (if (= *msx1-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (z80-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (z80-pc *cpu*) 4)
         ", ppiA " (hex (ppi-out-a) 2))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
