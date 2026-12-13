;;;; m6522.lisp - unit tests for shared MOS 6522 VIA (src/dev/io/m6522).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.io.m6522)

(defparameter *fails* 0)
(defvar *v* (make-via))

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~8,'0X want ~8,'0X~%" name got want)))

(defun run-tests ()
  (via-reset *v*)
  ;; Port A direction masking (high nibble out = 5, low nibble in = A)
  (via-write *v* 3 #xF0)
  (via-write *v* 1 #x55)
  (via-set-in-a *v* #x0A)
  (chk "porta-mix" (via-read *v* 1) #x5A)
  ;; Timer 1 one-shot underflow & IRQ
  (via-write *v* 14 #xC0) ; enable T1 IRQ (bit 6)
  (via-write *v* 11 #x00) ; T1 one-shot
  (via-write *v* 4 #x05)
  (via-write *v* 5 #x00) ; load T1 = 5
  (chk "t1-irq-before" (via-irq-p *v*) 0)
  (via-step *v* 6)
  (chk "t1-irq-after" (via-irq-p *v*) 1)
  (chk "t1-ifr" (logand (via-read *v* 13) #xC0) #xC0)
  ;; Reading T1C-L clears T1 flag and IRQ
  (via-read *v* 4)
  (chk "t1-irq-clr" (via-irq-p *v*) 0)
  ;; CA1 rising-edge interrupt (PCR bit 0 = 1)
  (via-write *v* 12 #x01)
  (via-write *v* 14 #x82) ; enable CA1 IRQ (bit 1)
  (via-ca1-edge *v* 0)
  (via-ca1-edge *v* 1)
  (chk "ca1-irq" (via-irq-p *v*) 1)
  ;; Write IFR bit 1 clears CA1 flag
  (via-write *v* 13 #x02)
  (chk "ca1-clr" (via-irq-p *v*) 0)
  (format t "dev_m6522: ~D failures~%" *fails*))

(run-tests)
