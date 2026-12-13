;;;; package.lisp - the DEV.AUDIO.AY8910 package: AY-3-8910 / YM2149 PSG.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.ay8910
  (:use :cl :core)
  (:export
    #:*ay-regs* #:*ay-addr* #:*ay-writes*
    #:ay-reset #:ay-write-addr #:ay-write-data #:ay-read-data
    #:ay-set-port-a #:ay-set-port-b #:ay-port-a-out #:ay-port-b-out
    #:ay-step #:ay-sample))
