;;;; show.lisp - ZX Spectrum 48K screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.zxspec)

(define-picture-show zx-show (zx-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
