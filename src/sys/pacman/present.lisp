;;;; present.lisp - Namco Z80 arcade board 224x288 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.pacman)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun pac-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (pac-pixel x y))

(define-picture-hash pac-frame-hash (pac-size) (x y) (screen-pixel x y))

(declaim (notinline pac-show))
(defun pac-show () nil)

(defun pac-frame ()
  (picture-frame-end *frames* 1 pac-show *hash-every* pac-frame-hash (pac-size))
  nil)
