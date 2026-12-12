;;;; show.lisp - SG-1000 screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sg1000)

(define-picture-show sg1000-show (sg1000-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
