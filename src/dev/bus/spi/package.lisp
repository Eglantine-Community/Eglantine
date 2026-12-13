;;;; package.lisp - the DEV.BUS.SPI package: an SPI bus, the register-addressed slave, and the parts that derive from it.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.bus.spi
  (:use :cl :core :lib :dev)
  (:export
    #:+spi-slaves+ #:spi-bus #:make-spi-bus #:spi-kind #:spi-mem #:spi-ptr
    #:spi-attach #:spi-select #:spi-deselect #:spi-xfer #:spi-selected #:spi-reg8
    #:+spi-none+ #:+spi-generic+ #:+lsm6ds3h+
    #:lsm6ds3h-reset))
