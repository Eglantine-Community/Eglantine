;; SPDX-License-Identifier: GPL-3.0-or-later
;; ASH of 1 by 511 needs 513 bits: refused, not -2^511 (btil read the overflow flag before it was set)
(print (ash 1 511))
