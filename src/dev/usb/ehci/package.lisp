;;;; package.lisp - the DEV.USB.EHCI package: an EHCI USB 2.0 host controller, for any machine that has one.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.usb.ehci
  (:use :cl :core :lib :dev :dev.usb.core)
  (:export
    #:ehci #:make-ehci #:+ehci-never+ #:+ehci-uframe-ticks+
    #:ehci-set-ports #:ehci-set-memory #:ehci-reset #:ehci-read #:ehci-write
    #:ehci-advance #:ehci-to-event #:ehci-line))
