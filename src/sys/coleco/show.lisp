;;;; show.lisp - ColecoVision screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coleco)

(define-picture-show coleco-show (coleco-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
