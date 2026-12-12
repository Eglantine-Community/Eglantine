;;;; present.lisp - MSX1 256x192 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.msx1)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun msx1-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  "screen pixel at (X, Y) as #x00RRGGBB"
  (declare (type u32 x y))
  (tms-pixel x y))

(define-picture-hash msx1-frame-hash (msx1-size) (x y) (screen-pixel x y))

(declaim (notinline msx1-show))
(defun msx1-show ()
  "show the screen: nothing without a presenter"
  nil)

(defun msx1-frame ()
  "a frame ended: shown, hashed when asked"
  (picture-frame-end *frames* 1 msx1-show *hash-every* msx1-frame-hash (msx1-size))
  nil)
