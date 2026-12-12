;; SPDX-License-Identifier: GPL-3.0-or-later
;; an error: unknown keyword, and a read error after the output
(%defun k (&key a) a)
(print (k :a 1))
(print (k :b 2))
