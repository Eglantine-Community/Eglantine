;; SPDX-License-Identifier: GPL-3.0-or-later
;; ABS of -2^1023 needs 1025 bits: refused, not -2^511 (btil read the overflow flag before it was set)
(defparameter *min* (- -1 (+ (expt 2 1022) (1- (expt 2 1022)))))
(print (abs *min*))
