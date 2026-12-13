;;;; package.lisp - the DEV.IRQ.IOAPIC package: an I/O APIC.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.irq.ioapic
  (:use :cl :core :lib :dev)
  (:export
    #:ioapic #:make-ioapic #:+ioapic-pins+ #:ioapic-reset #:ioapic-read #:ioapic-write #:ioapic-set-line
    #:ioapic-eoi #:ioapic-take))
