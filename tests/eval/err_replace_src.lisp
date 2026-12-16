;; SPDX-License-Identifier: GPL-3.0-or-later
;; REPLACE from a list shorter than the source range: refused, the range and the length named (ELT past a
;; list's end gives NIL, which the copy took as an element)
(replace (make-array 5 :initial-element 0) (list 1 2) :end2 4)
