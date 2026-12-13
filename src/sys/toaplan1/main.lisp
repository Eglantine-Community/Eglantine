;;;; main.lisp - Toaplan 1 arcade board as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.toaplan1.main
  (:use :cl :core :lib :isa.m68k :isa.z80 :dev.audio.ym2151 :sys.toaplan1 :run))

(in-package :sys.toaplan1.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: a Toaplan 1 68000 P-ROM or TP1! multi-ROM bundle"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:dev.audio.ym2151 :sys.toaplan1))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (tp1-clock-usec))
(defun machine-size () (tp1-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  (declare (type u32 address))
  (let ((a (logand address #xFFFFFE)))
    (declare (type u32 a))
    (logior (ash (tp1-peek16 a) 16)
            (tp1-peek16 (wrap 32 (+ a 2))))))

(defun machine-boot ()
  (apply-options)
  (let ((r (rom-load *opt-image*)))
    (when (= r 0) (tp1-power-on))
    r))

(defun machine-open ()
  (present:present-video-mode 320 240 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *tp1-stop* 0)
  (tp1-run)
  (if (= *tp1-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " z80 " (udec *z80-insns*) " pc " (hex (m68k-pc *cpu*) 6))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", z80 " (udec *z80-insns*)
         ", frames " (udec *frames*) ", pc " (hex (m68k-pc *cpu*) 6))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
