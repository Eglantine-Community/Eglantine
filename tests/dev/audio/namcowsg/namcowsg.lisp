;;;; namcowsg.lisp - standalone Namco 3-voice WSG unit test.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :test.namcowsg (:use :cl :core :dev.audio.namcowsg))
(in-package :test.namcowsg)

(defparameter *fails* 0)
(defun chk (name ok)
  (unless ok
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A~%" name)))

(defun run ()
  (wsg-reset)
  ;; Program Voice 0: sine wave (0), 20-bit freq = 0x04000, vol = 12
  (wsg-write #x05 0)
  (wsg-write #x10 0) (wsg-write #x11 0) (wsg-write #x12 0)
  (wsg-write #x13 4) (wsg-write #x14 0)
  (wsg-write #x15 12)
  ;; Program Voice 1: square wave (3), 16-bit freq = 0x0800 (shifted <<4 = 0x08000), vol = 8
  (wsg-write #x0A 3)
  (wsg-write #x16 0) (wsg-write #x17 0) (wsg-write #x18 8) (wsg-write #x19 0)
  (wsg-write #x1A 8)
  (let ((min-s 32767) (max-s -32768) (nz 0))
    (dotimes (i 64)
      (wsg-step)
      (let ((s (wsg-sample)))
        (when (< s min-s) (setq min-s s))
        (when (> s max-s) (setq max-s s))
        (when (/= s 0) (setq nz (+ nz 1)))))
    (chk "nonzero" (> nz 40))
    (chk "bipolar" (and (< min-s -500) (> max-s 500))))
  ;; Verify mute gate
  (wsg-set-enable 0)
  (wsg-step)
  (chk "muted" (= (wsg-sample) 0))
  (wsg-set-enable 1)
  ;; Custom PROM byte programming
  (wsg-set-prom-byte 0 15)
  (chk "prom-wr" (= (aref *wsg-prom* 0) 15))
  (chk "writes" (> *wsg-writes* 10))
  (format t "dev-namcowsg: ~D failures~%" *fails*)
  (if (= *fails* 0) (format t "PASS~%") (format t "FAIL~%")))

(run)
