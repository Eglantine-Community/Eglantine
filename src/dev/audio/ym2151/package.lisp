;;;; package.lisp - the DEV.AUDIO.YM2151 package: Yamaha YM2151 (OPM) 8-ch 4-op FM synth.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.ym2151
  (:use :cl :core :dev.audio.fm)
  (:export
    #:*opm-regs* #:*opm-addr* #:*opm-status* #:*opm-writes*
    #:*opm-ct* #:*opm-out-l* #:*opm-out-r*
    #:ym2151-reset #:ym2151-write-addr #:ym2151-write-data
    #:ym2151-read-status #:ym2151-irq-p #:ym2151-ct-pins
    #:ym2151-step #:ym2151-sample-l #:ym2151-sample-r))
