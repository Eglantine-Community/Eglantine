;;;; package.lisp - the DEV.IO.M6522 package: MOS 6522 Versatile Interface Adapter (VIA).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.io.m6522
  (:use :cl :core)
  (:export
    #:via #:make-via
    #:via-ora #:via-orb #:via-ddra #:via-ddrb
    #:via-t1c #:via-t1l #:via-t2c #:via-sr #:via-ifr #:via-ier #:via-acr #:via-pcr #:via-irq
    #:via-reset #:via-read #:via-write #:via-step
    #:via-set-in-a #:via-set-in-b #:via-out-a #:via-out-b
    #:via-ca1-edge #:via-cb1-edge #:via-irq-p))
