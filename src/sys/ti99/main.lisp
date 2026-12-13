;;;; main.lisp - Texas Instruments TI-99/4A as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.ti99.main
  (:use :cl :core :lib :isa.tms9900 :dev.video.tms9918 :dev.audio.sn76489 :dev.audio.tms5220 :sys.ti99 :run))

(in-package :sys.ti99.main)

(declaim (type u64 *opt-hash*))
(defparameter *opt-hash* 0)

(define-machine-options "IMAGE: a TI-99/4A Console ROM or TI99 Console+Cartridge bundle"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)"))

(define-state :packages (:dev.video.tms9918 :dev.audio.sn76489 :dev.audio.tms5220 :sys.ti99))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (ti99-clock-usec))
(defun machine-size () (ti99-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  (declare (type u32 address))
  (let ((a (logand address #xFFFE)))
    (declare (type u32 a))
    (logior (ash (ti99-peek16 a) 16)
            (ti99-peek16 (logand (+ a 2) #xFFFE)))))

(defun machine-boot ()
  (apply-options)
  (let ((r (rom-load *opt-image*)))
    (when (= r 0) (ti99-power-on 1))
    r))

(defun machine-open ()
  (present:present-video-mode 256 192 4 3)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *ti99-stop* 0)
  (ti99-run)
  (if (= *ti99-stop* 2) +run-fault+ +run-go+))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " wp " (hex (tms9900-wp *cpu*) 4) " pc " (hex (tms9900-pc *cpu*) 4))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (tms9900-pc *cpu*) 4))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
