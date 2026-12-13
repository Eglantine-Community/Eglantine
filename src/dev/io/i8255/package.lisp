;;;; package.lisp - the DEV.IO.I8255 package: Intel 8255A Programmable Peripheral Interface.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.io.i8255
  (:use :cl :core)
  (:export
    #:*ppi-a* #:*ppi-b* #:*ppi-c* #:*ppi-ctrl*
    #:ppi-reset #:ppi-read #:ppi-write #:ppi-set-in
    #:ppi-out-a #:ppi-out-b #:ppi-out-c))
