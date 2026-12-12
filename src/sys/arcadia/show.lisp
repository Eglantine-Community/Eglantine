;;;; show.lisp - Arcadia 2001 screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(define-picture-show arc-show (arc-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
