;;;; package.lisp - the DEV.AUDIO.SID package: MOS 6581/8580 Sound Interface Device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.sid
  (:use :cl :core)
  (:export
    #:*sid-regs* #:*sid-acc* #:*sid-env* #:*sid-writes*
    #:sid-reset #:sid-write #:sid-read #:sid-set-pots
    #:sid-step #:sid-step-n #:sid-sample))
