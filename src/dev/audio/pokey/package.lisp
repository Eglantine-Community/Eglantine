;;;; package.lisp - the DEV.AUDIO.POKEY package: Atari POKEY (C012294).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.pokey
  (:use :cl :core)
  (:export
    #:*pokey-audf* #:*pokey-audc* #:*pokey-audctl* #:*pokey-irqen* #:*pokey-irqst*
    #:*pokey-skctl* #:*pokey-skstat* #:*pokey-kbcode* #:*pokey-writes*
    #:pokey-reset #:pokey-read #:pokey-write #:pokey-set-key
    #:pokey-step-cycles #:pokey-sample #:pokey-irq-p))
