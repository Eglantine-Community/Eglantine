;;;; show.lisp - the Q35 machine's picture through the presenter: the std VGA's pixels (stdvga.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.q35)

;; src/lib/picture.lisp: the presenter's picture from the VGA's pixels (#xRRGGBBAA)
(define-picture-show q35-show (dev.video.vga:vga-size *vga*) (x y) (dev.video.vga:vga-pixel *vga* x y))
