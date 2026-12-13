;;;; package.lisp - the DEV.STORAGE.PFLASH package: a CFI parallel flash with the Intel command set.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.storage.pflash
  (:use :cl :core :lib :dev)
  (:export
    #:pflash #:make-pflash #:pflash-attach #:pflash-size #:pflash-reset #:pflash-read #:pflash-write
    #:pflash-array-p #:pflash-writes))
