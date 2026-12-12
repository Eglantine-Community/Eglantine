;;;; show.lisp - TI-99/4A screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ti99)

(define-picture-show ti99-show (ti99-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
