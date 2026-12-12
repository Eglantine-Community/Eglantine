;;;; present.lisp - Odyssey 2 160x200 picture hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.odyssey2)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun o2-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (o2-pixel x y))

(define-picture-hash o2-frame-hash (o2-size) (x y) (screen-pixel x y))

(declaim (notinline o2-show))
(defun o2-show () nil)

(defun o2-frame ()
  (o2-vdc-render)
  (picture-frame-end *frames* 1 o2-show *hash-every* o2-frame-hash (o2-size))
  nil)
