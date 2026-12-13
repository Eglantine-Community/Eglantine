;;;; kbdpath.lisp - the PS/2 keyboard fed by the DOS host's own 8042 bytes (src/dev/input/ps2/feed.lisp), in 86Box.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; tests/dos/tests.cmake builds it with kbdbuild.lisp (the dos platform and input host), so that KBC-HOST-KEYS is
;;;; the path the solver chose for that pair, and runs it with dos86.py --keys-after "kbd: ready" --keys
;;;; 1e,30,148,1c: A, B, Up, Enter. The guest's keyboard is in the mode SeaBIOS leaves (KCC on, set 2). The program
;;;; prints the path, then each byte a guest reads from port 60h until ten have come (Escape's 01h and 81h, which
;;;; dos86.py may press at the BIOS's prompt, left out) or 60 s have passed.
;;;;
;;;; Then the bench (docs/hid.md, "Paths"): 2000 times the bytes of A, B and Up pressed and released (8 bytes, 6
;;;; key events), each run through one path into a fresh keyboard and read back by the guest at port 60h: direct
;;;; (KBC-HOST-BYTE), decode (KBC-SET1-BYTE then KBC-HID), event (the back end's decoder, hiddos.c, through
;;;; HOST-KBD-FEED, its queue and HOST-KEY-EVENT once the pattern's 8 bytes are in, then KBC-HID: today's path; its
;;;; last, empty HOST-KEY-EVENT pumps the back end, as a frame's does). Each prints the hash of what the
;;;; guest read (the same for all three) and its microseconds; the times are "bench:" lines, not in the golden file.
(defpackage :doskbd (:use :cl :core :lib :run :dev :dev.input.ps2))
(in-package :doskbd)

(declaim (type (simple-array u8 (8)) *pat*))
(defparameter *pat* (make-array 8 :element-type 'u8 :initial-contents '(#x1E #x9E #x30 #xB0 #xE0 #x48 #xE0 #xC8)))
(defparameter *c* (make-kbc))

(defmacro chosen-path ()
  (string-downcase (symbol-name (getf (hid-path-choose :keyboard :ps2-kbd dev.input.ps2::*kbc-paths*) :path))))

(defun guest-mode (c)
  "C as SeaBIOS leaves it: interrupts, the system flag and translation on, the keyboard in set 2"
  (kbc-reset c)
  (kbc-write c #x64 #x60)
  (kbc-write c #x60 #x45)
  nil)

(defun guest-read (c h)
  "the bytes waiting at port 60h, read as a guest reads them, folded into the hash H"
  (declare (type u32 h))
  (loop while (logbitp 0 (kbc-read c #x64)) do
    (setq h (wrap 32 (+ (* h 31) (kbc-read c #x60)))))
  h)

(defun bench (path n)
  "N times the pattern through PATH (0 direct, 1 decode, 2 event) -> the hash; its time printed"
  (declare (type u32 path n))
  (let ((h 0) (t0 (host-real-usec)))
    (declare (type u32 h) (type u64 t0))
    (guest-mode *c*)
    (dotimes (i n)
      (dotimes (k 8)
        (let ((b (aref *pat* k)))
          (declare (type u32 b))
          (case path
            (0 (kbc-host-byte *c* b))
            (1 (kbc-set1-byte *c* b))
            (t (host-kbd-feed b)))))
      ;; the event path's queue drained once for the pattern's 8 bytes, as a frame drains it once
      (when (> path 1)
        (loop (let ((e (host-key-event)))
                (declare (type u32 e))
                (when (= e 0) (return))
                (kbc-hid *c* (logand e #xFFFF) (ldb (byte 1 16) e)))))
      (setq h (guest-read *c* h)))
    (let ((us (- (host-real-usec) t0)))
      (declare (type u64 us))
      (host-write-string (case path (0 "direct") (1 "decode") (t "event")))
      (host-write-string " hash ") (host-write-hex h 8) (host-newline)
      (host-write-string "bench: ") (host-write-string (case path (0 "direct ") (1 "decode ") (t "event "))) (host-write-dec us) (host-write-string " us") (host-newline))
    h))

(define-entry main "main" ()
  (let ((start (host-real-usec)) (n 0))
    (declare (type u64 start) (type u32 n))
    (guest-mode *c*)
    (host-write-string "path ") (host-write-string (chosen-path)) (host-newline)
    (kbc-host-keys *c*)                 ; opens the keyboard (the loader's IRQ 1)
    (loop while (logbitp 0 (kbc-read *c* #x64)) do (kbc-read *c* #x60))
    (host-write-string "kbd: ready") (host-newline)
    (loop while (and (< n 10) (< (- (host-real-usec) start) 60000000)) do
      (kbc-host-keys *c*)
      (loop while (logbitp 0 (kbc-read *c* #x64)) do
        (let ((b (kbc-read *c* #x60)))
          (declare (type u32 b))
          (unless (or (= b 1) (= b #x81))
            (setq n (+ n 1))
            (host-write-string "60h ") (host-write-hex b 2) (host-newline)))))
    (host-write-string "bytes ") (host-write-dec n) (host-newline)
    (bench 0 2000) (bench 1 2000) (bench 2 2000)
    0))
