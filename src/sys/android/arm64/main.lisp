;;;; main.lisp - Android arm64 HLE as an executable kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.android.main
  (:use :cl :core :lib :isa.a64 :sys.android :run))

(in-package :sys.android.main)

(declaim (type u64 *opt-hash*)
         (type u32 *opt-vfs-root* *opt-apk*))
(defparameter *opt-hash* 0)
(defparameter *opt-vfs-root* #xFFFFFFFF)
(defparameter *opt-apk* #xFFFFFFFF)

(define-machine-options "IMAGE: an AArch64 Android ELF64 executable, PIE, ET_DYN (.so) or APK/ZIP archive (.apk)"
  (:number "--frame-hash" *opt-hash* "N" "print a hash of the display surface every N frames (default 0: never)")
  (:path "--vfs-root" *opt-vfs-root* "DIR" "host directory backing the guest filesystem (default: none)")
  (:path "--apk" *opt-apk* "FILE" "mount an APK/ZIP archive for guest VFS assets and DT_NEEDED libraries"))

(define-state :packages (:os.android :sys.android))

(defun apply-options ()
  (host-wmem-reserve +aspace-bits+)
  (setq *fmt-verbose* (min *opt-log* 3)
        *hash-every* *opt-hash*)
  (vfs-set-root-arg *opt-vfs-root*)
  nil)

(defun virtual-usec () (android-clock-usec))
(defun machine-size () (android-size))
(define-machine-counters :frames *frames* :insns *insns* :clock (virtual-usec) :loaded ((apply-options)))

(defun machine-peek (address)
  (declare (type u32 address))
  (android-peek32 address))

(defun machine-boot ()
  (apply-options)
  (android-reset)
  (let ((ar (apk-mount-file *opt-apk*)))
    (declare (type s32 ar))
    (if (/= ar 0)
        ar
        (let ((r (android-load-file *opt-image*)))
          (when (= r 0) (android-boot))
          r))))

(defun machine-open ()
  (present:present-video-mode *fb-w* *fb-h* 9 16)
  0)

(defun machine-run (until)
  (declare (type u64 until) (ignore until))
  (setq *frame-limit* (wrap 64 (+ *frames* 1)) *insn-limit* *opt-insns* *android-stop* 0)
  (android-run)
  (cond ((= *android-stop* 2) +run-exit+)
        ((= *android-stop* 3) +run-fault+)
        (t +run-go+)))

(defun machine-exit-status ()
  (wrap 32 *exit-code*))

(defun machine-status ()
  (say 0 "ok frame " (udec *frames*) " insns " (udec *insns*)
       " pc " (hex (a64-pc *cpu*) 16)
       " svc " (udec *svc-calls*) " bionic " (udec *bionic-calls*))
  nil)

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (let ((virtual (virtual-usec)))
    (say 0 "run: instructions " (udec *insns*) ", frames " (udec *frames*)
         ", svc " (udec *svc-calls*) ", bionic " (udec *bionic-calls*)
         ", exit " (udec *exit-code*) ", pc " (hex (a64-pc *cpu*) 16))
    (say-run-times virtual real-us *frames* *insns*))
  nil)

(define-machine-entry)
