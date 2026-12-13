;;;; package.lisp - the DEV.USB.CORE package: shared USB host controller & protocol core.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.usb.core
  (:use :cl :core :lib :dev)
  (:export
    ;; Common host controller constants
    #:+usb-hc-never+ #:+usb-uframe-ticks+ #:+usb-hc-visits+
    ;; Standard USB 2.0/3.0 protocol constants (PIDs, descriptor types, SETUP requests)
    #:+usb-pid-out+ #:+usb-pid-in+ #:+usb-pid-setup+
    #:+usb-desc-device+ #:+usb-desc-config+ #:+usb-desc-string+
    #:+usb-desc-interface+ #:+usb-desc-endpoint+
    #:+usb-req-get-status+ #:+usb-req-clear-feature+ #:+usb-req-set-feature+
    #:+usb-req-set-address+ #:+usb-req-get-descriptor+ #:+usb-req-get-config+
    #:+usb-req-set-config+ #:+usb-req-get-interface+ #:+usb-req-set-interface+
    #:usb-setup-bmrequesttype #:usb-setup-brequest #:usb-setup-wvalue
    #:usb-setup-windex #:usb-setup-wlength
    ;; Shared host controller base struct & accessors
    #:usb-hc #:usb-hc-fault #:usb-hc-mem #:usb-hc-mask #:usb-hc-limit
    #:usb-hc-visits #:usb-hc-frame-left
    ;; Shared DMA, interrupt, root-hub port, visit-budget & periodic-timer helpers
    #:usb-hc-set-memory #:usb-hc-rd32 #:usb-hc-wr32 #:usb-hc-rd64 #:usb-hc-reg64
    #:usb-hc-line #:usb-port-index #:usb-hc-visit-p
    #:usb-hc-to-event #:usb-hc-advance-loop))
