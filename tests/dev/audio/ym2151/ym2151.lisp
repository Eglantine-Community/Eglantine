;;;; ym2151.lisp - unit tests for shared Yamaha YM2151 OPM FM synth (src/dev/audio/ym2151).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.audio.ym2151)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun wr (r v) (ym2151-write-addr r) (ym2151-write-data v))

(defun run-tests ()
  (ym2151-reset)
  ;; CT1/CT2 output pins in reg 1Bh
  (wr #x1B #xC0)
  (chk "ct-pins" (ym2151-ct-pins) 3)
  ;; Timer A overflow + IRQ + reset
  (wr #x10 #xFF) (wr #x11 #x02) ; latch = 1022 -> overflows in 2 samples
  (wr #x14 #x15)                ; load A + irq-en A + reset A
  (chk "ta-before" (ym2151-irq-p) 0)
  (ym2151-step) (ym2151-step)
  (chk "ta-irq" (ym2151-irq-p) 1)
  (chk "ta-status" (ym2151-read-status) 1)
  (wr #x14 #x10)                ; reset A flag, stop timer
  (chk "ta-cleared" (ym2151-irq-p) 0)
  ;; Channel 0 Algorithm 7 (all carriers), Left-only pan (bit 6), A4 note (KC=4Ah), MUL=1, TL=0, AR=31
  (wr #x20 #x47) ; L only, CON=7
  (wr #x28 #x4A) ; Oct 4, Note A
  (wr #x40 #x01) ; Ch0 M1 MUL=1
  (wr #x60 #x00) ; Ch0 M1 TL=0
  (wr #x80 #x1F) ; Ch0 M1 AR=31 (instant attack)
  (wr #xE0 #x0F) ; Ch0 M1 D1L=0, RR=15
  (wr #x08 #x08) ; Key-On Ch0 M1 (bit 3)
  (let ((nz-l 0) (nz-r 0))
    (dotimes (i 40)
      (ym2151-step)
      (when (/= (ym2151-sample-l) 0) (setq nz-l (+ nz-l 1)))
      (when (/= (ym2151-sample-r) 0) (setq nz-r (+ nz-r 1))))
    (chk "fm-left-nz" (if (> nz-l 10) 1 0) 1)
    (chk "fm-right-zero" nz-r 0))
  (format t "dev_ym2151: ~D failures~%" *fails*))

(run-tests)
