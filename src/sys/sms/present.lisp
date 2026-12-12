;;;; present.lisp - Sega Master System 256x192 picture: hashing and presenter hook.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.sms)

(declaim (type u64 *hash-every*))
(defparameter *hash-every* 0)

(defun sms-size () (+ +screen-w+ (ash +screen-h+ 16)))

(defun screen-pixel (x y)
  (declare (type u32 x y))
  (vdp-pixel x y))

(define-picture-hash sms-frame-hash (sms-size) (x y) (screen-pixel x y))

(declaim (notinline sms-show))
(defun sms-show () nil)

(defun sms-frame ()
  (picture-frame-end *frames* 1 sms-show *hash-every* sms-frame-hash (sms-size))
  nil)
