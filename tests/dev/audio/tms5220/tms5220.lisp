;;;; tms5220.lisp - standalone unit tests for Texas Instruments TMS5220 LPC-10 speech synth.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.tms5220)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~D want ~D~%" name got want)))

(defun pack-lpc-bits (pairs)
  "pack list of (value . nbits) pairs LSB-first into bytes"
  (let ((acc 0) (nb 0) (out nil))
    (dolist (p pairs)
      (let ((v (car p)) (w (cdr p)))
        (dotimes (i w)
          (when (/= (logand (ash v (- i)) 1) 0)
            (setq acc (logior acc (ash 1 nb))))
          (setq nb (+ nb 1))
          (when (= nb 8)
            (push acc out)
            (setq acc 0 nb 0)))))
    (when (> nb 0) (push acc out))
    (nreverse out)))

(defun run-tests ()
  (tms5220-reset)
  ;; 1. Reset status: TS=0, BL=1, BE=1 (60h)
  (chk "reset-stat" (tms5220-read-status) (logior +tms5220-bl+ +tms5220-be+))

  ;; 2. SPEAK EXTERNAL: TS=1, BL=1, BE=1 (E0h), feed 1 voiced frame + 1 unvoiced frame + STOP
  (tms5220-write #x60)
  (chk "spk-ts" (if (/= (logand (tms5220-read-status) +tms5220-ts+) 0) 1 0) 1)
  (let ((stream (pack-lpc-bits
                  '(;; Frame 1: voiced (e=12, rep=0, pitch=20, K1..K10 mid-range)
                    (12 . 4) (0 . 1) (20 . 6)
                    (18 . 5) (14 . 5) (8 . 4) (7 . 4)
                    (8 . 4) (7 . 4) (8 . 4) (4 . 3) (4 . 3) (4 . 3)
                    ;; Frame 2: unvoiced (e=10, rep=0, pitch=0, K1..K4)
                    (10 . 4) (0 . 1) (0 . 6)
                    (16 . 5) (15 . 5) (8 . 4) (8 . 4)
                    ;; Frame 3: STOP (e=15)
                    (15 . 4)))))
    (dolist (b stream) (tms5220-write b))
    ;; With 11 bytes loaded, BL should be 0 and BE should be 0
    (chk "bl-clear" (if (= (logand (tms5220-read-status) +tms5220-bl+) 0) 1 0) 1)
    (chk "be-clear" (if (= (logand (tms5220-read-status) +tms5220-be+) 0) 1 0) 1))

  ;; Step 200 samples (voiced frame) + 200 samples (unvoiced frame) + 1 (STOP frame)
  (let ((nz-v 0) (nz-u 0))
    (dotimes (i 200)
      (tms5220-step)
      (when (/= (tms5220-sample) 0) (setq nz-v (+ nz-v 1))))
    (dotimes (i 200)
      (tms5220-step)
      (when (/= (tms5220-sample) 0) (setq nz-u (+ nz-u 1))))
    (chk "voiced-nz" (if (> nz-v 100) 1 0) 1)
    (chk "unvoiced-nz" (if (> nz-u 100) 1 0) 1))

  ;; Next step decodes STOP frame -> TS clears to 0
  (tms5220-step)
  (chk "stop-ts" (if (= (logand (tms5220-read-status) +tms5220-ts+) 0) 1 0) 1)
  (chk "stop-out" (tms5220-sample) 0)

  ;; 3. RESET command clears talking state mid-stream
  (tms5220-write #x60)
  (chk "respk-ts" (if (/= (logand (tms5220-read-status) +tms5220-ts+) 0) 1 0) 1)
  ;; Underflow stops speak-ext, then RESET command works
  (tms5220-write #x0F) ; STOP frame in low nibble
  (tms5220-step)
  (tms5220-write #x70)
  (chk "after-rst" (tms5220-read-status) (logior +tms5220-bl+ +tms5220-be+))

  (format t "dev_tms5220: ~D failures~%" *fails*)
  (when (> *fails* 0) (error "dev_tms5220 failed")))

(run-tests)
