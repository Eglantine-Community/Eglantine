;;;; present.lisp - Atari 800 320x192 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.atari800)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun a8-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (a8-pixel x y))

(define-picture-hash a8-frame-hash (a8-size) (x y) (screen-pixel x y))

(declaim (notinline a8-show))
(defun a8-show () nil)

(defun a8-frame ()
  (picture-frame-end *frames* 1 a8-show *hash-every* a8-frame-hash (a8-size))
  nil)
