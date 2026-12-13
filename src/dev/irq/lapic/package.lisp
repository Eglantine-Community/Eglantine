;;;; package.lisp - the DEV.IRQ.LAPIC package: a local APIC in xAPIC mode.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.irq.lapic
  (:use :cl :core :lib :dev)
  (:export
    #:lapic #:make-lapic #:lapic-reset #:lapic-read #:lapic-write #:lapic-accept #:lapic-pending #:lapic-ack
    #:lapic-enabled-p #:lapic-extint-p #:lapic-advance #:lapic-next-event #:lapic-take-eoi #:lapic-id
    #:lapic-take-ipi))
