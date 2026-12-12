;;;; show.lisp - Android display surface through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.android)

(define-picture-show android-show (android-size) (x y) (logior (ash (android-pixel x y) 8) #xFF))
