;;;; package.lisp - the DEV.AUDIO.PSG package: the Game Boy's four sound channels (the Game Boy's APU, the GBA's sound).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.audio.psg
  (:use :cl :core)
  (:export
    #:*psg-banks* #:*ps-sample* #:*ps-on* #:*env-vol* #:*wv-ram* #:*wv-bank* #:*psg-right* #:*psg-left* #:*psg-enables*
    #:ps-enabled-p #:psg-catch-up #:psg-seq-step #:psg-read-nr #:psg-write-nr #:psg-write-len #:psg-reset
    #:psg-power-off #:psg-power-on #:*psg-dmg* #:*fs-step*))
