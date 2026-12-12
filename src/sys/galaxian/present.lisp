;;;; present.lisp - Galaxian 224x256 picture hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.galaxian)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun gx-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (gx-pixel x y))

(define-picture-hash gx-frame-hash (gx-size) (x y) (screen-pixel x y))

(declaim (notinline gx-show))
(defun gx-show () nil)

(defun gx-frame ()
  (gx-video-render)
  (when (= *stars-on* 1)
    (setq *star-scroll* (logand (+ *star-scroll* 1) #xFF)))
  (picture-frame-end *frames* 1 gx-show *hash-every* gx-frame-hash (gx-size))
  nil)
