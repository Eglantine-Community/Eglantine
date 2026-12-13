;;;; main.lisp - Sega System 16B arcade board as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.segas16.main
  (:use :cl :core :lib :isa.m68k :isa.z80 :dev.audio.ym2151 :sys.segas16 :run))

(in-package :sys.segas16.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: an S16B bundle (68k + Z80 + tiles + sprites) or raw 68000 Program ROM"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:dev.audio.ym2151 :sys.segas16))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (s16-clock-usec))
(defun machine-size () (s16-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "big-endian 32-bit peek at ADDRESS in 68000 24-bit space"
  (declare (type u32 address))
  (logior (ash (s16-peek16 address) 16)
          (s16-peek16 (wrap 32 (+ address 2)))))

(defun machine-boot ()
  (apply-options)
  (let ((r (s16-load *opt-image*)))
    (when (= r 0) (s16-power-on))
    r))

(defun machine-open ()
  (present:present-video-mode 320 224 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *s16-stop* 0)
  (s16-run)
  (if (= *s16-stop* 2) +run-fault+ +run-go+))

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
