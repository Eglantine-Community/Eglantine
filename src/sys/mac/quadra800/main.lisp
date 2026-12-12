;;;; main.lisp - the Apple Macintosh (68k Quadra 800 profile) as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.mac.main
  (:use :cl :core :lib :isa.m68k :sys.mac :run))

(in-package :sys.mac.main)

(declaim (type u64 *opt-hash* *opt-entry*)
         (type u32 *opt-rom*))
(defparameter *opt-hash* 0)
(defparameter *opt-entry* 0)
(defparameter *opt-rom* arg-none)

(define-machine-options "IMAGE: a Quadra 800 512 KiB/1 MiB ROM or flat 68040 binary"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:number "--entry" *opt-entry* "ADDR" "override start address in decimal (default 0: $010000 or ROM reset)")
  (:path "--rom" *opt-rom* "FILE" "optional 512 KiB or 1 MiB Macintosh ROM image"))

(define-state :packages (:sys.mac))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (q8-clock-usec))
(defun machine-size () (q8-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "big-endian 32-bit peek at ADDRESS in 32-bit Quadra 800 space"
  (declare (type u32 address))
  (q8-peek32 address))

(defun machine-boot ()
  (apply-options)
  (dotimes (i (ash *ram-size* -3)) (mem-write 64 (+ +ram+ (* i 8)) 0 :le))
  (dotimes (i (ash +vram-size+ -3)) (mem-write 64 (+ +vram+ (* i 8)) 0 :le))
  (setq *rom-size* 0)
  (let ((r 0))
    (declare (type s32 r))
    (when (/= *opt-rom* arg-none)
      (setq r (rom-load *opt-rom*)))
    (when (and (= r 0) (/= *opt-image* arg-none))
      (setq r (image-load *opt-image*)))
    (when (= r 0)
      (when (and (/= *opt-entry* 0) (< *opt-entry* *ram-size*))
        (setq *entry* *opt-entry*))
      (q8-power-on 0))
    r))

(defun machine-open ()
  (present:present-video-mode 640 480 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *q8-stop* 0)
  (q8-run)
  (if (= *q8-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (m68k-pc *cpu*) 8))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (m68k-pc *cpu*) 8)
         ", depth " (udec *dafb-depth*) ", vbr " (hex (m68k-vbr *cpu*) 8))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
