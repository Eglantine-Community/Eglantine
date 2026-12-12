;;;; show.lisp - CPS-1 screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cps1)

(define-picture-show cps1-show (cps1-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
