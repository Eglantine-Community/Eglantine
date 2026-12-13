;;;; ym2203.lisp - standalone Yamaha YM2203 OPN (FM + SSG + Timers) unit test.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :test.ym2203 (:use :cl :core :dev.audio.ym2203))
(in-package :test.ym2203)

(defparameter *fails* 0)
(defun chk (name ok)
  (unless ok
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A~%" name)))

(defun wr (r v) (ym2203-write-addr r) (ym2203-write-data v))

(defun run ()
  (ym2203-reset)
  ;; 1. Integrated SSG register readback & Port A input
  (ym2203-set-port-a #xA5)
  (wr #x00 #x20) (wr #x01 #x00) ; SSG Ch A period = 32
  (wr #x07 #x3E)                ; enable Ch A tone, Port A/B input
  (wr #x08 #x0C)                ; Ch A volume = 12
  (ym2203-write-addr #x00) (chk "ssg-r0" (= (ym2203-read-data) #x20))
  (ym2203-write-addr #x0E) (chk "ssg-pa" (= (ym2203-read-data) #xA5))
  ;; 2. FM Channel 0: Alg 7 (all 4 ops carriers), fast attack, F-Num 600, Block 4
  (wr #xB0 #x07)
  (wr #x30 #x01) (wr #x34 #x02) (wr #x38 #x01) (wr #x3C #x01) ; MUL
  (wr #x40 #x08) (wr #x44 #x10) (wr #x48 #x10) (wr #x4C #x08) ; TL
  (wr #x50 #x1F) (wr #x54 #x1F) (wr #x58 #x1F) (wr #x5C #x1F) ; AR=31 (instant)
  (wr #x80 #x0F) (wr #x84 #x0F) (wr #x88 #x0F) (wr #x8C #x0F) ; RR=15
  (wr #xA4 #x22) (wr #xA0 #x58) ; Block=4, F-Num=0x258
  (wr #x28 #xF0)                ; Key On all 4 slots on Ch 0
  ;; 3. Timer A overflow + IRQ + reset flag
  (wr #x24 #xFF) (wr #x25 #x00) ; latch = 1020 -> overflows in 4 samples
  (wr #x27 #x15)                ; Load A + Enable A + Reset A
  (let ((min-s 32767) (max-s -32768) (nz 0))
    (dotimes (i 128)
      (ym2203-step)
      (let ((s (ym2203-sample)))
        (when (< s min-s) (setq min-s s))
        (when (> s max-s) (setq max-s s))
        (when (/= s 0) (setq nz (+ nz 1)))))
    (chk "audio-nz" (> nz 80))
    (chk "audio-bipolar" (and (< min-s -1000) (> max-s 1000))))
  (chk "timer-a-flag" (= (logand (ym2203-read-status) 1) 1))
  (chk "timer-a-irq"  (= (ym2203-irq-p) 1))
  (wr #x27 #x10) ; Reset Timer A flag
  (chk "timer-a-clr" (= (ym2203-irq-p) 0))
  (format t "dev-ym2203: ~D failures~%" *fails*)
  (if (= *fails* 0) (format t "PASS~%") (format t "FAIL~%")))

(run)
