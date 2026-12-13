;;;; package.lisp - the DEV.TIMER.HPET package: an IA-PC high precision event timer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.timer.hpet
  (:use :cl :core :lib :dev)
  (:export
    #:hpet #:make-hpet #:+hpet-hz+ #:hpet-reset #:hpet-read #:hpet-write #:hpet-advance #:hpet-next-event
    #:hpet-take-fired #:hpet-levels #:hpet-route #:hpet-legacy-p))
