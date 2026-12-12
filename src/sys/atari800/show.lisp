;;;; show.lisp - Atari 800 screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.atari800)

(define-picture-show a8-show (a8-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
