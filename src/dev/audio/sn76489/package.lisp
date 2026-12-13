;;;; package.lisp - the DEV.AUDIO.SN76489 package: TI SN76489 / SN76496 DCSG PSG.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.sn76489
  (:use :cl :core)
  (:export
    #:*sn-tone* #:*sn-vol* #:*sn-noise-ctrl* #:*sn-writes*
    #:sn-reset #:sn-write #:sn-step #:sn-sample))
