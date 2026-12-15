;;;; package.lisp - the SYS.VARVARA package: the Varvara computer's devices around its Uxn CPU.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :sys.varvara
  (:use :cl :core :lib :isa.uxn)
  (:export
    ;; the machine (state.lisp, loop.lisp)
    #:*cpu* #:*insns* #:*frames* #:*vectors* #:*halted* #:*busy* #:*deterministic* #:*in-handle* #:*in-at*
    #:*in-size* #:*arg-first* #:*no-input-end*
    #:vv-power-on #:vv-load-rom #:vv-boot #:vv-frame #:vv-exit-code #:vv-clock-usec #:vv-idle-p #:+slice+
    ;; the screen (screen.lisp)
    #:*screen-w* #:*screen-h* #:vv-size #:vv-pixel #:vv-frame-hash #:vv-show #:*hash-every*
    ;; what is not described (said once, counted)
    #:*audio-notes*))
