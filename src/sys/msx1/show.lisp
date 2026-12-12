;;;; show.lisp - MSX1 screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.msx1)

(define-picture-show msx1-show (msx1-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
