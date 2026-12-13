;;;; package.lisp - the DEV.TIMER.ACPIPM package: the ACPI fixed hardware of a PC's PM block.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.timer.acpipm
  (:use :cl :core :lib :dev)
  (:export
    #:acpipm #:make-acpipm #:+acpipm-hz+ #:acpipm-reset #:acpipm-read #:acpipm-write #:acpipm-advance
    #:acpipm-sci #:acpipm-take-sleep #:acpipm-timer #:acpipm-smien #:acpipm-smists))
