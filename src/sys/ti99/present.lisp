;;;; present.lisp - TI-99/4A 256x192 TMS9918A picture hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ti99)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun ti99-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (tms-pixel x y))

(define-picture-hash ti99-frame-hash (ti99-size) (x y) (screen-pixel x y))

(declaim (notinline ti99-show))
(defun ti99-show () nil)

(defun ti99-frame ()
  (picture-frame-end *frames* 1 ti99-show *hash-every* ti99-frame-hash (ti99-size))
  nil)
