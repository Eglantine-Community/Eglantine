;;;; present.lisp - Darwin 320x240 XRGB8888 display framebuffer scan-out, hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :os.darwin)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun ios-size ()
  (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  "Active 320x240 display pixel at (X, Y) as #x00RRGGBB from +fb-base+."
  (declare (type u32 x y))
  (let ((idx (+ x (* y +screen-w+))))
    (declare (type u32 idx))
    (logand (ios-r32 (wrap 64 (+ +fb-base+ (* idx 4)))) #xFFFFFF)))

(define-picture-hash ios-frame-hash (ios-size) (x y) (screen-pixel x y))

(declaim (notinline ios-show))
(defun ios-show () nil)

(defun ios-frame ()
  (picture-frame-end *frames* 1 ios-show *hash-every* ios-frame-hash (ios-size))
  nil)
