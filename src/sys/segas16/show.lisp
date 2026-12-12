;;;; show.lisp - Sega System 16B screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.segas16)

(define-picture-show s16-show (s16-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
