;;;; show.lisp - Midway 8080 portrait screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.midway8080)

(define-picture-show mw-show (mw-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
