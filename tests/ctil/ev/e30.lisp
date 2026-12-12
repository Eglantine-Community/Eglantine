;; SPDX-License-Identifier: GPL-3.0-or-later
;; ERROR with a control string
(%defun check (x) (if (< x 0) (error "~A is negative: ~S" x "here") x))
(print (check 5))
(check -3)
