;;;; package.lisp - the DEV.VIDEO.MC6845 package: Motorola 6845 CRT Controller.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.video.mc6845
  (:use :cl :core)
  (:export
    #:*crtc-regs* #:*crtc-addr* #:*crtc-ra* #:*crtc-vc* #:*crtc-ma*
    #:*crtc-vsync* #:*crtc-writes*
    #:crtc-reset #:crtc-write-addr #:crtc-write-data #:crtc-read-data
    #:crtc-latch-lp #:crtc-step-line
    #:crtc-start-addr #:crtc-cursor-addr #:crtc-hdisp #:crtc-vdisp
    #:crtc-max-ra #:crtc-vsync-p #:crtc-disp-p #:crtc-cursor-p))
