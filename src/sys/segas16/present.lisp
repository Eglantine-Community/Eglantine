;;;; present.lisp - Sega System 16B 320x224 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.segas16)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun s16-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (s16-pixel x y))

(define-picture-hash s16-frame-hash (s16-size) (x y) (screen-pixel x y))

(declaim (notinline s16-show))
(defun s16-show () nil)

(defun s16-frame ()
  (picture-frame-end *frames* 1 s16-show *hash-every* s16-frame-hash (s16-size))
  nil)
