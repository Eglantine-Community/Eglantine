;;;; package.lisp - the DEV.AUDIO.TMS5220 package: TI TMS5220 LPC-10 speech synthesizer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.tms5220
  (:use :cl :core)
  (:export
    #:+tms5220-ts+ #:+tms5220-bl+ #:+tms5220-be+
    #:*tms5220-fifo-count* #:*tms5220-talking* #:*tms5220-out* #:*tms5220-writes*
    #:tms5220-reset #:tms5220-write #:tms5220-read-status
    #:tms5220-irq-p #:tms5220-ready-p #:tms5220-step #:tms5220-sample))
