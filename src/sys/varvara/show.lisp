;;;; show.lisp - Varvara through the presenter: the Screen's picture shown.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded by the binary only (XSPE_MACHINE_MAIN), after the presenter. The
;;;; picture of the two layers (screen.lisp) becomes a picture of the
;;;; screen's size (src/lib/picture.lisp), each pixel its palette's colour.

(in-package :sys.varvara)

(define-picture-show vv-show (vv-size) (x y) (vv-pixel x y))
