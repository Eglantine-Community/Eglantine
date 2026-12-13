;;;; package.lisp - the DEV.AUDIO.NAMCOWSG package: Namco 3-voice 4-bit wavetable sound generator.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.namcowsg
  (:use :cl :core)
  (:export
    #:*wsg-regs* #:*wsg-prom* #:*wsg-phase* #:*wsg-enable* #:*wsg-writes*
    #:wsg-reset #:wsg-set-prom-byte #:wsg-set-enable
    #:wsg-write #:wsg-read #:wsg-step #:wsg-sample))
