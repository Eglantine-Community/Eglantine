;;;; present.lisp - Apple II 280x192 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.apple2)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun apple2-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (a2-pixel x y))

(define-picture-hash apple2-frame-hash (apple2-size) (x y) (screen-pixel x y))

(declaim (notinline apple2-show))
(defun apple2-show () nil)

(defun apple2-frame ()
  (picture-frame-end *frames* 1 apple2-show *hash-every* apple2-frame-hash (apple2-size))
  nil)
