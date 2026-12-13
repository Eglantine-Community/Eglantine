;;;; package.lisp - the DEV.IO.UART package: a 16550 UART.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.io.uart
  (:use :cl :core :lib :dev)
  (:export
    #:uart #:make-uart #:uart-reset #:uart-read #:uart-write #:uart-line #:uart-sent #:uart-take-sent
    #:uart-receive #:uart-chars))
