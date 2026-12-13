;;;; package.lisp - the DEV.AUDIO.OPL package: Yamaha's YM3812 (OPL2) and YMF262 (OPL3) as register files over the FM voices.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.opl
  (:use :cl :core :lib :dev)
  (:export
    #:opl #:make-opl #:opl-reset #:opl-read #:opl-write #:opl-catch-up #:opl-fm #:opl-src #:opl-model #:opl-made
    #:opl-status #:+opl-rate+ #:opl-writes #:opl-take-write #:opl-use-host))
