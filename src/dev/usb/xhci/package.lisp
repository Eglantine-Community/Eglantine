;;;; package.lisp - the DEV.USB.XHCI package: an xHCI USB host controller, for any machine that has one.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.usb.xhci
  (:use :cl :core :lib :dev :dev.usb.core)
  (:export
    #:xhci #:make-xhci #:+xhci-never+ #:+xhci-uframe-ticks+
    #:xhci-set-ports #:xhci-set-memory #:xhci-reset #:xhci-read #:xhci-write
    #:xhci-advance #:xhci-to-event #:xhci-line))
