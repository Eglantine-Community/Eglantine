;;;; package.lisp - the DEV.AUDIO.TIASOUND package: Atari TIA 2-channel polynomial audio chip.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.tiasound
  (:use :cl :core)
  (:export
    #:*tia-audc* #:*tia-audf* #:*tia-audv* #:*tia-out* #:*tia-writes*
    #:tiasound-reset #:tiasound-write
    #:tiasound-step #:tiasound-sample-ch #:tiasound-sample))
