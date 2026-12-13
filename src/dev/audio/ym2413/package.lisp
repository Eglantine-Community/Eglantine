;;;; package.lisp - the DEV.AUDIO.YM2413 package: Yamaha YM2413 (OPLL) FM synthesizer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.ym2413
  (:use :cl :core :dev.audio.fm)
  (:export
    #:*opll-regs* #:*opll-addr* #:*opll-out* #:*opll-writes*
    #:ym2413-reset #:ym2413-write-addr #:ym2413-write-data #:ym2413-write
    #:ym2413-step #:ym2413-sample))
