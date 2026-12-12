;; SPDX-License-Identifier: GPL-3.0-or-later
;; declarations and documentation at the start of a function's body
(%defun f (a &optional (b 2) &key ((:k c) 3)) "doc" (declare (ignore a)) (declare (ignorable b c)) (list b c))
(print (f 1))
(%defun g (x) "only a string")
(print (g 1))
(%defun h (x) (declare (type t x)) (declare (fixnum other)) x)
(print (h 'ok))
