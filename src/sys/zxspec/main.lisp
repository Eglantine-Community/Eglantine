;;;; main.lisp - Sinclair ZX Spectrum 48K as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.zxspec.main
  (:use :cl :core :lib :isa.z80 :sys.zxspec :run))

(in-package :sys.zxspec.main)

(declaim (type u64 *opt-hash*)
         (type u32 *opt-rom*))
(defparameter *opt-hash* 0)
(defparameter *opt-rom* arg-none)

(define-machine-options "IMAGE: a 48K .sna snapshot (49,179 bytes), 16 KiB ROM, or flat Z80 binary"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:path "--rom" *opt-rom* "FILE" "optional 16 KiB ZX Spectrum 48K System ROM"))

(define-state :packages (:sys.zxspec))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (zx-clock-usec))
(defun machine-size () (zx-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 64 KiB ZX Spectrum space"
  (declare (type u32 address))
  (let ((a (logand address #xFFFF)))
    (declare (type u16 a))
    (logior (zx-peek8 a)
            (ash (zx-peek8 (wrap 16 (+ a 1))) 8)
            (ash (zx-peek8 (wrap 16 (+ a 2))) 16)
            (ash (zx-peek8 (wrap 16 (+ a 3))) 24))))

(defun machine-boot ()
  (apply-options)
  (setq *rom-size* 0 *sna-loaded* 0)
  (dotimes (i #xC000) (mem-write 8 (+ +ram+ #x4000 i) 0))
  (let ((r (zx-load *opt-image*)))
    (when (and (= r 0) (/= *opt-rom* arg-none)) (setq r (zx-rom-load *opt-rom*)))
    (when (= r 0) (zx-power-on 0))
    r))

(defun machine-open ()
  (present:present-video-mode 320 240 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *zx-stop* 0)
  (zx-run)
  (if (= *zx-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (z80-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (z80-pc *cpu*) 4)
         ", border " (udec *ula-border*))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
