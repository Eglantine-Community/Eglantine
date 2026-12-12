;;;; present.lisp - Vectrex 256x320 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.vectrex)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun vec-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (vec-pixel x y))

(define-picture-hash vec-frame-hash (vec-size) (x y) (screen-pixel x y))

(declaim (notinline vec-show))
(defun vec-show () nil)

(defun vec-frame ()
  (picture-frame-end *frames* 1 vec-show *hash-every* vec-frame-hash (vec-size))
  nil)
