;;;; present.lisp - ColecoVision 256x192 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.coleco)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun coleco-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  "screen pixel at (X, Y) as #x00RRGGBB"
  (declare (type u32 x y))
  (tms-pixel x y))

(define-picture-hash coleco-frame-hash (coleco-size) (x y) (screen-pixel x y))

(declaim (notinline coleco-show))
(defun coleco-show ()
  "show the screen: nothing without a presenter"
  nil)

(defun coleco-frame ()
  "a frame ended: shown, hashed when asked"
  (picture-frame-end *frames* 1 coleco-show *hash-every* coleco-frame-hash (coleco-size))
  nil)
