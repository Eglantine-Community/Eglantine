;;;; show.lisp - Galaxian screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.galaxian)

(define-picture-show gx-show (gx-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
