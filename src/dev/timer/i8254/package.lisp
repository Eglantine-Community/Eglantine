;;;; package.lisp - the DEV.TIMER.I8254 package: an 8254 programmable interval timer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.timer.i8254
  (:use :cl :core :lib :dev)
  (:export
    #:i8254 #:make-i8254 #:+i8254-hz+ #:i8254-reset #:i8254-read #:i8254-write #:i8254-set-gate #:i8254-out
    #:i8254-edges #:i8254-next-edge #:i8254-mode #:i8254-count))
