;;;; present.lisp - TKG4 224x256 picture hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.dkong)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun dk-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (dk-pixel x y))

(define-picture-hash dk-frame-hash (dk-size) (x y) (screen-pixel x y))

(declaim (notinline dk-show))
(defun dk-show () nil)

(defun dk-frame ()
  (dk-video-render)
  (picture-frame-end *frames* 1 dk-show *hash-every* dk-frame-hash (dk-size))
  nil)
