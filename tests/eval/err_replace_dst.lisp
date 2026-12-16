;; SPDX-License-Identifier: GPL-3.0-or-later
;; REPLACE into a list shorter than the destination range: refused, the range and the length named
(replace (list 1 2) (vector 1 2 3 4) :start1 1 :end1 4)
