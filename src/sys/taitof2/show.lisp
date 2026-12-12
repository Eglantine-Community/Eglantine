;;;; show.lisp - Taito F2 screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.taitof2)

(define-picture-show tf2-show (tf2-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
