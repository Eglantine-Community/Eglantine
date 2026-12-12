;;;; dev.lisp - Vectrex unit tests: VIA->AY-3-8912, DAC/MUX, vector beam, Timer 1 IRQ.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.vectrex)

(defparameter *fails* 0)

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (setq *bios-size* 0)
  (vec-power-on 1)
  ;; VIA Port A/B direction
  (vec-bus-write8 #xD003 #xFF)
  (vec-bus-write8 #xD002 #x9F)
  ;; AY-3-8912 write reg 8 = 0Fh via VIA BC1/BDIR
  (vec-bus-write8 #xD001 #x08)
  (vec-bus-write8 #xD000 #x99) ; BDIR=1, BC1=1 (latch addr)
  (vec-bus-write8 #xD000 #x81)
  (vec-bus-write8 #xD001 #x0F)
  (vec-bus-write8 #xD000 #x89) ; BDIR=1, BC1=0 (write data)
  (vec-bus-write8 #xD000 #x81)
  (chk "ay-r8" (aref *ay-regs* 8) #x0F)
  ;; Zero beam, set Z=7Fh, Y=+40h, X=+40h, unblank + RAMP active
  (vec-bus-write8 #xD00C #xCC) ; ZERO=0, BLANK=0
  (vec-bus-write8 #xD001 #x7F) (vec-bus-write8 #xD000 #x84) (vec-bus-write8 #xD000 #x81)
  (vec-bus-write8 #xD001 #x40) (vec-bus-write8 #xD000 #x80) (vec-bus-write8 #xD000 #x81)
  (vec-bus-write8 #xD001 #x40)
  (vec-bus-write8 #xD00C #xEE) ; ZERO=1, BLANK=1
  (vec-bus-write8 #xD000 #x01) ; RAMP=0 (integrating)
  (vec-beam-step 16)
  (chk "beam-draws" (if (> *vec-draws* 0) 1 0) 1)
  (chk "pix-center" (screen-pixel 128 160) #xFEFEFE)
  (chk "pix-diag"   (screen-pixel 136 152) #xFEFEFE)
  (chk "pix-bg"     (screen-pixel 0 0) 0)
  ;; VIA Timer 1 IRQ wired to 6809 IRQ
  (vec-bus-write8 #xD00E #xC0)
  (vec-bus-write8 #xD004 #x10)
  (vec-bus-write8 #xD005 #x00)
  (via-step *via* 20)
  (vec-update-irq)
  (chk "via-irq" (m6809-irq *cpu*) 1)
  (vec-bus-read8 #xD004)
  (chk "via-irq-clr" (m6809-irq *cpu*) 0)
  (format t "vectrex_dev: ~D failures~%" *fails*))

(run-tests)
