;;;; package.lisp - the DEV.INPUT.PS2 package: an i8042 keyboard controller with a PS/2 keyboard and mouse.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :dev.input.ps2
  (:use :cl :core :lib :dev)
  (:export
    #:kbc #:make-kbc #:kbc-reset #:kbc-read #:kbc-write #:kbc-lines #:kbc-a20 #:kbc-reset-request #:kbc-reset-taken
    #:kbc-hid #:kbc-host-keys #:kbc-host-byte #:kbc-set1-byte #:kbc-direct-mode-p #:kbc-keys-scan #:kbc-key-room #:kbc-mouse #:kbc-mouse-buttons #:kbc-pad #:kbc-keys-sent
    #:+key-esc+ #:+key-enter+ #:+key-tab+ #:+key-space+ #:+key-backspace+ #:+key-up+ #:+key-down+ #:+key-left+
    #:+key-right+ #:+key-lctrl+ #:+key-lalt+ #:+key-lshift+ #:+key-f1+ #:+key-f2+ #:+key-y+ #:+key-n+
    #:+key-pgup+ #:+key-pgdn+ #:+key-pause+ #:+key-print+))
