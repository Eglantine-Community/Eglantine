;;;; package.lisp - the DEV.IO.SERIAL package: a serial line between a UART and the device attached to it.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.io.serial
  (:use :cl :core :lib :dev)
  (:export
    #:+serial-ring+ #:serial-link #:make-serial-link #:serial-link-p
    #:sl-rts #:sl-dtr #:sl-cts #:sl-dsr #:sl-dcd #:sl-ri #:sl-lost #:sl-down-n #:sl-up-n
    #:serial-reset #:serial-host-room #:serial-host-put #:serial-host-ready #:serial-host-take
    #:serial-dev-n #:serial-dev-take #:serial-dev-room #:serial-dev-put #:serial-dev-flush
    #:serial-console #:make-serial-console #:scon-line #:scon-len #:serial-console-take #:serial-console-clear))
