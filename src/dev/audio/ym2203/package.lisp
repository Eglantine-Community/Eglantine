;;;; package.lisp - the DEV.AUDIO.YM2203 package: Yamaha YM2203 (OPN) FM + SSG sound chip.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.ym2203
  (:use :cl :core :dev.audio.fm)
  (:export
    #:*opn-regs* #:*opn-status* #:*opn-writes*
    #:ym2203-reset #:ym2203-write-addr #:ym2203-write-data
    #:ym2203-read-status #:ym2203-read-data #:ym2203-irq-p
    #:ym2203-set-port-a #:ym2203-set-port-b
    #:ym2203-step #:ym2203-sample))
