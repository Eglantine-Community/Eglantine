;;;; package.lisp - the DEV.MSM6295 package: OKI MSM6295 4-channel ADPCM.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.msm6295
  (:use :cl :core)
  (:export
    #:*msm-rom-base* #:*msm-rom-size* #:*msm-writes*
    #:msm-reset #:msm-set-rom #:msm-write #:msm-read-status
    #:msm-step #:msm-sample))
