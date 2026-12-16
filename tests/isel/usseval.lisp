;;;; usseval.lisp - usselow.lisp's modules, printed for spirv-val (isel_ussespv_val; tests/isel/fileout.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defun low-save (name n)
  (file-out-words (format nil "~A.spv" name) (loop for i below n collect (aref (ux-words *low-x*) i))))
(main)
