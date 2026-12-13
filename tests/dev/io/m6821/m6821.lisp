;;;; m6821.lisp - unit tests for shared Motorola MC6821 PIA (src/dev/io/m6821).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :dev.io.m6821)

(defparameter *fails* 0)
(defvar *p* (make-pia))

(defun chk (name got want)
  (when (/= got want)
    (setq *fails* (+ *fails* 1))
    (format t "FAIL ~A: got ~4,'0X want ~4,'0X~%" name got want)))

(defun run-tests ()
  (pia-reset *p*)
  ;; CRA bit 2 = 0 selects DDRA; bit 2 = 1 selects Port A data
  (pia-write *p* 1 #x00)
  (pia-write *p* 0 #xF0) ; high nibble output, low nibble input
  (chk "ddra-rd" (pia-read *p* 0) #xF0)
  (pia-write *p* 1 #x07) ; CRA bit 2=1 (ORA), bit 1=1 (CA1 rising), bit 0=1 (IRQA1 enable)
  (pia-write *p* 0 #xA0)
  (pia-set-in-a *p* #x05)
  (chk "porta-mix" (pia-read *p* 0) #xA5)
  ;; CA1 rising-edge interrupt
  (pia-ca1-edge *p* 0)
  (chk "ca1-before" (pia-irqa-p *p*) 0)
  (pia-ca1-edge *p* 1)
  (chk "ca1-after" (pia-irqa-p *p*) 1)
  (chk "cra-bit7" (logand (pia-read *p* 1) #x80) #x80)
  ;; Reading Port A clears CRA bits 7:6 and IRQA
  (pia-read *p* 0)
  (chk "ca1-clr" (pia-irqa-p *p*) 0)
  ;; CB1 falling-edge interrupt (CRB bit 1=0, bit 0=1, bit 2=1 -> CRB=#x05)
  (pia-cb1-edge *p* 1)
  (pia-write *p* 3 #x05)
  (pia-cb1-edge *p* 0)
  (chk "cb1-irq" (pia-irqb-p *p*) 1)
  (pia-read *p* 2)
  (chk "cb1-clr" (pia-irqb-p *p*) 0)
  ;; Manual CB2 output mode (CRB bits 5:4=11, bit 3=level)
  (pia-write *p* 3 #x34)
  (chk "cb2-lo" (pia-cb2-out *p*) 0)
  (pia-write *p* 3 #x3C)
  (chk "cb2-hi" (pia-cb2-out *p*) 1)
  (format t "dev_m6821: ~D failures~%" *fails*))

(run-tests)
