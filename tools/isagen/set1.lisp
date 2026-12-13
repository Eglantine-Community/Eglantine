;;;; set1.lisp - the PC keyboard's set-1 codes to HID usages, for the dos input back end.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The inverse of src/lib/hidpc.lisp's *HID-SET1* (each usage's set-1 make code, from [KEYCODEMAPDB]), so that the
;;;; guest's keyboard and the host's read one table. Written by buildgen.cmake (ctil --eval after CORE, LIB,
;;;; src/dev/dev and src/dev/input/ps2) as tools/ctil/resolute/dos/hidset1.h, which is committed; the test
;;;; lib_hidset1 makes it again and requires it to be the same. Two arrays of 128: a code's usage without
;;;; and with the E0h prefix (0: no key). Pause (E1h ...) and Print Screen's fake shifts are the back end's.

(in-package :dev.input.ps2)

(let ((plain (make-array 128 :initial-element 0)) (e0 (make-array 128 :initial-element 0)))
  (dotimes (u (length *hid-set1*))
    (let ((c (aref *hid-set1* u)))
      (when (and (/= c 0) (< (logand c #xFF) 128))
        (let ((tab (if (logbitp 8 c) e0 plain)) (i (logand c #x7F)))
          ;; the first usage of a code wins (two usages share some codes: 31h and 32h, the ISO key)
          (when (= (aref tab i) 0) (setf (aref tab i) u))))))
  (format t "/* hidset1.h - a PC keyboard's set-1 make code -> its HID usage ([HID-UT] page 07h), without and with~%")
  (format t " * the E0h prefix. Made by tools/isagen/set1.lisp from src/lib/hidpc.lisp's *HID-SET1* ([KEYCODEMAPDB]). Do not edit. */~%")
  (flet ((out (name tab)
           (format t "static const unsigned char ~a[128] = {~%" name)
           (dotimes (r 8)
             (format t "	")
             (dotimes (k 16)
               (format t "0x~2,'0X,~:[ ~;~]" (aref tab (+ (* r 16) k)) (= k 15)))
             (format t "~%"))
           (format t "};~%")))
    (out "hid_set1" plain)
    (out "hid_set1_e0" e0)))
