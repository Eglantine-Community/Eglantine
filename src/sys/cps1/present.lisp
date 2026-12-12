;;;; present.lisp - CPS-1 384x224 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.cps1)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun cps1-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (cps-pixel x y))

(define-picture-hash cps1-frame-hash (cps1-size) (x y) (screen-pixel x y))

(declaim (notinline cps1-show))
(defun cps1-show () nil)

(defun cps1-frame ()
  (picture-frame-end *frames* 1 cps1-show *hash-every* cps1-frame-hash (cps1-size))
  nil)
