;;;; package.lisp - the SYS.SG1000 package: SG-1000 / SC-3000 8-bit system.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.sg1000
  (:use :cl :core :lib :isa.z80 :dev.video.tms9918 :dev.audio.sn76489 :dev.io.i8255)
  (:export
    #:+cpu-hz+ #:+cycles-per-line+ #:+lines-per-frame+ #:+screen-w+ #:+screen-h+
    #:+ram+ #:+cart+
    #:*cpu* #:*cycles* #:*insns* #:*frames* #:*frame-limit* #:*insn-limit*
    #:*cart-size* #:*scanline* #:*sg-stop* #:*frame-done* #:*hash-every*
    #:*audio-on* #:*audio-samples* #:*audio-nonzero*
    #:sg1000-clock-usec #:sg1000-size #:screen-pixel #:sg1000-frame-hash #:sg1000-show
    #:sg1000-pad-set #:sg1000-read8 #:sg1000-write8
    #:cart-load #:cart-load-bytes
    #:sg1000-power-on #:sg1000-step #:sg1000-run))
