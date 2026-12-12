;;;; show.lisp - Vectrex screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.vectrex)

(define-picture-show vec-show (vec-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
