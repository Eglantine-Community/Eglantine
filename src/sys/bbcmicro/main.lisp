;;;; main.lisp - BBC Micro Model B as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.bbcmicro.main
  (:use :cl :core :lib :isa.m6502 :dev.video.mc6845 :dev.audio.sn76489 :dev.io.m6522 :sys.bbcmicro :run))

(in-package :sys.bbcmicro.main)

(declaim (type u64 *opt-hash* *opt-entry*)
         (type u32 *opt-os* *opt-srom*))
(defparameter *opt-hash* 0)
(defparameter *opt-entry* 0)
(defparameter *opt-os* arg-none)
(defparameter *opt-srom* arg-none)

(define-machine-options "IMAGE: a BBC Micro binary (4-byte addr+len header or flat binary at 0E00h)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:number "--entry" *opt-entry* "ADDR" "override start address in decimal (default 0: auto from header or 0E00h)")
  (:path "--os" *opt-os* "FILE" "optional 16 KiB MOS OS ROM (C000h-FFFFh)")
  (:path "--srom" *opt-srom* "FILE" "optional 16 KiB Sideways ROM (slot 15, 8000h-BFFFh)"))

(define-state :packages (:dev.video.mc6845 :dev.audio.sn76489 :dev.io.m6522 :sys.bbcmicro))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (bbc-clock-usec))
(defun machine-size () (bbc-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 64 KiB BBC Micro space"
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (bbc-peek8 a)
            (ash (bbc-peek8 (wrap 16 (+ a 1))) 8)
            (ash (bbc-peek8 (wrap 16 (+ a 2))) 16)
            (ash (bbc-peek8 (wrap 16 (+ a 3))) 24))))

(defun machine-boot ()
  (apply-options)
  (setq *os-size* 0 *srom-size* 0)
  (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0))
  (let ((r (bin-load *opt-image*)))
    (when (and (= r 0) (/= *opt-os* arg-none)) (setq r (os-load *opt-os*)))
    (when (and (= r 0) (/= *opt-srom* arg-none)) (setq r (srom-load *opt-srom*)))
    (when (= r 0)
      (when (and (/= *opt-entry* 0) (<= *opt-entry* #xFFFF))
        (setq *bin-entry* *opt-entry*))
      (bbc-power-on 0))
    r))

(defun machine-open ()
  (present:present-video-mode 640 256 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *bbc-stop* 0)
  (bbc-run)
  (if (= *bbc-stop* 2) +run-fault+ +run-go+))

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
