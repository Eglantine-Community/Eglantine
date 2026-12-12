;;;; show.lisp - TRS-80 Color Computer screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coco)

(define-picture-show coco-show (coco-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
