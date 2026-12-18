;;;; main.lisp - the 3DO Interactive Multiplayer as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.threedo.main
  (:use :cl :core :lib :isa.a32 :sys.threedo :run))

(in-package :sys.threedo.main)

(declaim (type u64 *opt-hash* *opt-entry*)
         (type u32 *opt-bios*))
(defparameter *opt-hash* 0)
(defparameter *opt-entry* 0)
(defparameter *opt-bios* arg-none)

(define-machine-options "IMAGE: a 3DO AIF executable, Opera disc image, or flat ARM60 binary"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the screen every N frames (default 0: never)")
  (:number "--entry" *opt-entry* "ADDR" "override start address in decimal (default 0: from AIF or $010000)")
  (:path "--bios" *opt-bios* "FILE" "optional 1 MiB 3DO BIOS ROM image"))

(define-state :packages (:sys.threedo))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  nil)

(defun virtual-usec () (td-clock-usec))
(defun machine-size () (td-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  "little-endian 32-bit peek at ADDRESS in 3DO physical address space"
  (declare (type u32 address))
  (td-peek32 address))

(defun machine-boot ()
  (apply-options)
  (dotimes (i +dram-size+) (mem-write 8 (+ +dram+ i) 0))
  (dotimes (i +vram-size+) (mem-write 8 (+ +vram+ i) 0))
  (setq *rom-size* 0)
  (let ((r 0))
    (declare (type s32 r))
    (when (/= *opt-bios* arg-none)
      (setq r (bios-load *opt-bios*)))
    (when (and (= r 0) (/= *opt-image* arg-none))
      (setq r (image-load *opt-image*)))
    (when (= r 0)
      (when (and (/= *opt-entry* 0) (< *opt-entry* +dram-size+))
        (setq *entry* (logand *opt-entry* #xFFFFFFFC)))
      (td-power-on 0))
    r))

(defun machine-open ()
  (present:present-video-mode 320 240 4 3)
  0)

(define-machine-frame td-run *td-stop* *frame-limit* *insn-limit*)

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " line " (udec *scanline*) " pc " (hex (arm-pc *cpu*) 8))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", cycles " (udec *cycles*)
         ", frames " (udec *frames*) ", pc " (hex (arm-pc *cpu*) 8)
         ", vdl " (hex *clio-vdlptr* 8))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
