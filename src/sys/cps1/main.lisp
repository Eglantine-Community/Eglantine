;;;; main.lisp - CPS-1 arcade board as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.cps1.main
  (:use :cl :core :lib :isa.m68k :isa.z80 :dev.audio.ym2151 :dev.audio.msm6295 :sys.cps1 :run))

(in-package :sys.cps1.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: a CPS1 bundle (68k + Z80 + GFX + ADPCM) or raw 68000 Program ROM"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:dev.audio.ym2151 :dev.audio.msm6295 :sys.cps1))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (cps1-clock-usec))
(defun machine-size () (cps1-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "big-endian 32-bit peek at ADDRESS in 68000 24-bit space"
  (declare (type u32 address))
  (logior (ash (cps-peek16 address) 16)
          (cps-peek16 (wrap 32 (+ address 2)))))

(defun machine-boot ()
  (apply-options)
  (let ((r (cps-load *opt-image*)))
    (when (= r 0) (cps1-power-on))
    r))

(defun machine-open ()
  (present:present-video-mode 384 224 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *cps-stop* 0)
  (cps1-run)
  (if (= *cps-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " z80 " (udec *z80-insns*) " pc " (hex (m68k-pc *cpu*) 6))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: 68k " (udec *insns*) ", z80 " (udec *z80-insns*)
         ", frames " (udec *frames*) ", pc " (hex (m68k-pc *cpu*) 6))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
