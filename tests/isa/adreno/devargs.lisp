;;;; devargs.lisp - a device program's arguments (presentrun.lisp, presentwin.lisp): the unix resolute's bytes as numbers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.adreno)

;; host-arg-byte, the command line's bytes, is core's (src/core/setting.lisp)

(defun arg-num (i)
  "argument I as a decimal number (0 when it is missing or not one)"
  (declare (type (unsigned-byte 32) i))
  (let ((v 0) (k 0))
    (declare (type (unsigned-byte 32) v k))
    (loop
      (let ((c (host-arg-byte i k)))
        (declare (type (signed-byte 32) c))
        (when (or (< c 48) (> c 57)) (return v))
        (setq v (+ (* v 10) (- c 48)) k (+ k 1))))))
