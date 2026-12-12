;;;; present.lisp - Amstrad CPC 640x200 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cpc)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun cpc-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (ga-pixel x y))

(define-picture-hash cpc-frame-hash (cpc-size) (x y) (screen-pixel x y))

(declaim (notinline cpc-show))
(defun cpc-show () nil)

(defun cpc-frame ()
  (picture-frame-end *frames* 1 cpc-show *hash-every* cpc-frame-hash (cpc-size))
  nil)
