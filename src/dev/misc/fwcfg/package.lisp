;;;; package.lisp - the DEV.MISC.FWCFG package: QEMU's firmware configuration device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.misc.fwcfg
  (:use :cl :core :lib :dev)
  (:export
    #:fwcfg #:make-fwcfg #:+fwcfg-items+ #:fwcfg-reset #:fwcfg-clear #:fwcfg-add #:fwcfg-add-file
    #:fwcfg-set-memory #:fwcfg-set-wide-memory #:fwcfg-select #:fwcfg-data-read #:fwcfg-dma-read #:fwcfg-dma-write #:fwcfg-dmas))
