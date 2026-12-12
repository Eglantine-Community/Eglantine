;; SPDX-License-Identifier: GPL-3.0-or-later
;; ABS of -2^511 needs 513 bits: refused, not -2^511 (btil read the overflow flag before it was set)
(defparameter *min* (- -1 (+ (expt 2 510) (1- (expt 2 510)))))
(print (abs *min*))
