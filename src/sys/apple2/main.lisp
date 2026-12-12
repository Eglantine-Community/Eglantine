;;;; main.lisp - Apple II / II+ as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.apple2.main
  (:use :cl :core :lib :isa.m6502 :sys.apple2 :run))

(in-package :sys.apple2.main)

(declaim (type u64 *opt-hash* *opt-entry*)
         (type u32 *opt-rom*))
(defparameter *opt-hash* 0)
(defparameter *opt-entry* 0)
(defparameter *opt-rom* arg-none)

(define-machine-options "IMAGE: an Apple II binary (4-byte addr+len header or flat binary at 0800h)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:number "--entry" *opt-entry* "ADDR" "override start address in decimal (default 0: auto from header or 0800h)")
  (:path "--rom" *opt-rom* "FILE" "optional 12 KiB Monitor/Applesoft ROM (D000h-FFFFh)"))

(define-state :packages (:sys.apple2))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (apple2-clock-usec))
(defun machine-size () (apple2-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 64 KiB Apple II space"
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (apple2-peek8 a)
            (ash (apple2-peek8 (wrap 16 (+ a 1))) 8)
            (ash (apple2-peek8 (wrap 16 (+ a 2))) 16)
            (ash (apple2-peek8 (wrap 16 (+ a 3))) 24))))

(defun machine-boot ()
  (apply-options)
  (setq *rom-size* 0)
  (dotimes (i #x10000) (mem-write 8 (+ +ram+ i) 0))
  (let ((r (bin-load *opt-image*)))
    (when (and (= r 0) (/= *opt-rom* arg-none)) (setq r (rom-load *opt-rom*)))
    (when (= r 0)
      (when (and (/= *opt-entry* 0) (<= *opt-entry* #xFFFF))
        (setq *bin-entry* *opt-entry*))
      (apple2-power-on 0))
    r))

(defun machine-open ()
  (present:present-video-mode 280 192 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *a2-stop* 0)
  (apple2-run)
  (if (= *a2-stop* 2) +run-fault+ +run-go+))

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
