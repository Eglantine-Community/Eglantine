;;;; show.lisp - Sega Master System screen through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sms)

(define-picture-show sms-show (sms-size) (x y) (logior (ash (screen-pixel x y) 8) #xFF))
