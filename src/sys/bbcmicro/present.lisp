;;;; present.lisp - BBC Micro 640x256 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.bbcmicro)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun bbc-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (vula-pixel x y))

(define-picture-hash bbc-frame-hash (bbc-size) (x y) (screen-pixel x y))

(declaim (notinline bbc-show))
(defun bbc-show () nil)

(defun bbc-frame ()
  (picture-frame-end *frames* 1 bbc-show *hash-every* bbc-frame-hash (bbc-size))
  nil)
