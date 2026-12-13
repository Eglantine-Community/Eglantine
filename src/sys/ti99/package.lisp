;;;; package.lisp - the SYS.TI99 package: Texas Instruments TI-99/4A home computer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.ti99
  (:use :cl :core :lib :isa.tms9900 :dev.video.tms9918 :dev.audio.sn76489 :dev.audio.tms5220)
  (:export
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*scanline* #:*ti99-stop* #:*hash-every* #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:ti99-clock-usec #:ti99-size #:ti99-read8 #:ti99-write8 #:ti99-peek16
    #:ti99-key-set #:ti99-power-on #:ti99-run #:ti99-frame-hash #:ti99-show
    #:rom-load #:rom-load-bytes))
