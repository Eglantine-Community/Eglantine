;; SPDX-License-Identifier: GPL-3.0-or-later
;; an error: CAR of an atom, inside a function
(%defun g (x)
  (car x))
(print (g 5))
