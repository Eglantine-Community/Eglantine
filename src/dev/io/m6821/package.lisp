;;;; package.lisp - the DEV.IO.M6821 package: Motorola MC6821 PIA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.io.m6821
  (:use :cl :core)
  (:export
    #:pia #:make-pia #:pia-p
    #:pia-ora #:pia-orb #:pia-ira #:pia-irb
    #:pia-ddra #:pia-ddrb #:pia-cra #:pia-crb
    #:pia-irqa #:pia-irqb
    #:pia-reset #:pia-read #:pia-write
    #:pia-set-in-a #:pia-set-in-b
    #:pia-out-a #:pia-out-b #:pia-ca2-out #:pia-cb2-out
    #:pia-ca1-edge #:pia-ca2-edge #:pia-cb1-edge #:pia-cb2-edge
    #:pia-irqa-p #:pia-irqb-p #:pia-irq-p))
