;;;; package.lisp - the HOSTISA.D3D8 package: Direct3D 8's device calls as instructions on its state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(defpackage :hostisa.d3d8
  (:use :cl :core)
  (:export
    ;; formats (format.lisp)
    #:+d3d8-format-base+ #:d3d8-format-code
    ;; the device's state (state.lisp)
    #:d8 #:make-d8 #:d8-gfx #:d3d8-reset
    ;; the derivation (derive.lisp)
    #:d3d8-derive
    ;; the calls (cmd.lisp) and their planner's names
    #:d3d8-state-plan #:d3d8-op-plan #:d3d8-planned #:define-d3d8-calls
    ;; the calls made (host.lisp)
    #:*d8-ref* #:d3d8-host-call #:host-d3d8-open #:host-d3d8-target #:host-d3d8-put16 #:host-d3d8-upload
    #:host-d3d8-read #:host-d3d8-get16 #:host-d3d8-vertex #:host-d3d8-close
    #:d3d8-baseline #:host-d3d8-vertex-uv #:host-d3d8-texture #:host-d3d8-put32 #:host-d3d8-tex-upload
    ;; the blend (blend.lisp)
    #:*d3d8-blend-factors* #:*d3d8-blend-ops* #:d3d8-blend-channel-form #:d3d8-write-channel-form))
