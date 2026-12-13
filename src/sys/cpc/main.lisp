;;;; main.lisp - Amstrad CPC as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.cpc.main
  (:use :cl :core :lib :isa.z80 :dev.video.mc6845 :dev.audio.ay8910 :dev.io.i8255 :sys.cpc :run))

(in-package :sys.cpc.main)

(declaim (type u64 *opt-hash*)
         (type u32 *opt-lrom* *opt-urom*))
(defparameter *opt-hash* 0)
(defparameter *opt-lrom* arg-none)
(defparameter *opt-urom* arg-none)

(define-machine-options "IMAGE: an Amstrad CPC .sna snapshot (MV - SNA) or raw Z80 binary"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:path "--lrom" *opt-lrom* "FILE" "optional 16 KiB CPC lower firmware ROM")
  (:path "--urom" *opt-urom* "FILE" "optional 16 KiB CPC upper BASIC ROM"))

(define-state :packages (:dev.video.mc6845 :dev.audio.ay8910 :dev.io.i8255 :sys.cpc))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (cpc-clock-usec))
(defun machine-size () (cpc-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 128 KiB CPC RAM"
  (declare (type u32 address))
  (let ((a (logand address #x1FFFF)))
    (declare (type u32 a))
    (logior (mem-read 8 (+ +ram+ a))
            (ash (mem-read 8 (+ +ram+ (logand (+ a 1) #x1FFFF))) 8)
            (ash (mem-read 8 (+ +ram+ (logand (+ a 2) #x1FFFF))) 16)
            (ash (mem-read 8 (+ +ram+ (logand (+ a 3) #x1FFFF))) 24))))

(defun machine-boot ()
  (apply-options)
  (setq *lrom-size* 0 *urom-size* 0)
  (let ((r 0))
    (declare (type s32 r))
    (when (/= *opt-lrom* arg-none) (setq r (lrom-load *opt-lrom*)))
    (when (and (= r 0) (/= *opt-urom* arg-none)) (setq r (urom-load *opt-urom*)))
    (when (= r 0) (setq r (cpc-load *opt-image*)))
    r))

(defun machine-open ()
  (present:present-video-mode 640 200 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *cpc-stop* 0)
  (cpc-run)
  (if (= *cpc-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (z80-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (z80-pc *cpu*) 4)
         ", mode " (udec (logand *ga-rmr* 3)))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
