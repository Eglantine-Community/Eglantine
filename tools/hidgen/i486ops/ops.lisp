;;;; ops.lisp - the PS/2 keyboard's input paths as entries, for i486ops.sh's instruction counts (docs/hid.md, "Paths").
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after tests/dos/kbdbuild.lisp (the dos platform and input host), lib, dev.input.ps2. Each entry runs N times the
;;;; bytes of A, B and Up pressed and released (8 bytes, 6 key events) through one path into the keyboard, the guest
;;;; reading its bytes at port 60h after each pattern, as tests/dos/kbdpath.lisp's bench does. floor is the guest's
;;;; side alone (the bytes put in the queue and read back), which every path pays; raw is the host's raw read alone
;;;; (HOST-KBD-BYTE, its X_KBREAD stubbed to give the pattern's bytes).
(defpackage :kbdops (:use :cl :core :lib :dev :dev.input.ps2))
(in-package :kbdops)

(declaim (type (simple-array u8 (8)) *pat*))
(defparameter *pat* (make-array 8 :element-type 'u8 :initial-contents '(#x1E #x9E #x30 #xB0 #xE0 #x48 #xE0 #xC8)))
(defparameter *c* (make-kbc))

(defun guest-mode (c)
  (kbc-reset c) (kbc-write c #x64 #x60) (kbc-write c #x60 #x45) nil)

(defun guest-read (c h)
  (declare (type u32 h))
  (loop while (logbitp 0 (kbc-read c #x64)) do (setq h (wrap 32 (+ (* h 31) (kbc-read c #x60)))))
  h)

(defun run-path (path n)
  (declare (type u32 path n))
  (let ((h 0))
    (declare (type u32 h))
    (guest-mode *c*)
    (dotimes (i n)
      (dotimes (k 8)
        (let ((b (aref *pat* k)))
          (declare (type u32 b))
          (case path
            (0 (kbc-host-byte *c* b))
            (1 (kbc-set1-byte *c* b))
            (2 (host-kbd-feed b))
            (4 (setq h (wrap 32 (+ h (host-kbd-byte)))))
            (t (dev.input.ps2::kq-put *c* b) (dev.input.ps2::ob-fill *c*)))))
      (when (= path 2)
        (loop (let ((e (host-key-event)))
                (declare (type u32 e))
                (when (= e 0) (return))
                (kbc-hid *c* (logand e #xFFFF) (ldb (byte 1 16) e)))))
      (setq h (guest-read *c* h)))
    h))

(define-entry run-direct "run_direct" (n) (declare (type u32 n)) (run-path 0 n))
(define-entry run-decode "run_decode" (n) (declare (type u32 n)) (run-path 1 n))
(define-entry run-event "run_event" (n) (declare (type u32 n)) (run-path 2 n))
(define-entry run-floor "run_floor" (n) (declare (type u32 n)) (run-path 3 n))
(define-entry run-raw "run_raw" (n) (declare (type u32 n)) (run-path 4 n))
;;; the NES's port 1 (src/sys/nes/pad.lisp): the pattern's bytes, then a frame's feed and the game's read of the eight
;;; buttons; nes-direct by PAD-KBD-BYTE, nes-struct by the back end's decoder (HOST-KBD-FEED) and the sample's
;;; keyboard as a pad; nes-floor the frame's sample and read alone
(defun nes-read ()
  (sys.nes::pad-strobe 1) (sys.nes::pad-cycle 1) (sys.nes::pad-strobe 0) (sys.nes::pad-cycle 1)
  (let ((h 0))
    (declare (type u32 h))
    (dotimes (i 8) (setq h (logior (ash h 1) (sys.nes::pad-read 0))))
    h))

(defun run-nes (path n)
  (declare (type u32 path n))
  (let ((h 0))
    (declare (type u32 h))
    (dotimes (i n)
      (dotimes (k 8)
        (let ((b (aref *pat* k)))
          (declare (type u32 b))
          (case path
            (0 (sys.nes::pad-kbd-byte b))
            (1 (host-kbd-feed b))
            (t nil))))
      (setf (aref sys.nes::*pad-buttons* 0)
            (if (= path 0) (logior (logand sys.nes::*pad-kbd* #xFF) (sys.nes::pad-word 0)) (sys.nes::pad-word 0)))
      (setq h (wrap 32 (+ (* h 31) (nes-read)))))
    h))

(define-entry run-nes-direct "run_nes_direct" (n) (declare (type u32 n)) (run-nes 0 n))
(define-entry run-nes-struct "run_nes_struct" (n) (declare (type u32 n)) (run-nes 1 n))
(define-entry run-nes-floor "run_nes_floor" (n) (declare (type u32 n)) (run-nes 2 n))
