;;;; show.lisp - CAVE screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cave)

(define-picture-show cave-show (cave-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
