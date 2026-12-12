;;;; present.lisp - SG-1000 256x192 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sg1000)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun sg1000-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (tms-pixel x y))

(define-picture-hash sg1000-frame-hash (sg1000-size) (x y) (screen-pixel x y))

(declaim (notinline sg1000-show))
(defun sg1000-show () nil)

(defun sg1000-frame ()
  (picture-frame-end *frames* 1 sg1000-show *hash-every* sg1000-frame-hash (sg1000-size))
  nil)
