;;;; show.lisp - TRS-80 MC-10 screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.mc10)

(define-picture-show mc10-show (mc10-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
