;;;; present.lisp - Arcadia 2001 128x208 UVI picture hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.arcadia)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun arc-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (arc-uvi-pixel x y))

(define-picture-hash arc-frame-hash (arc-size) (x y) (screen-pixel x y))

(declaim (notinline arc-show))
(defun arc-show () nil)

(defun arc-frame ()
  (arc-uvi-render)
  (picture-frame-end *frames* 1 arc-show *hash-every* arc-frame-hash (arc-size))
  nil)
