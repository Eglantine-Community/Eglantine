;; SPDX-License-Identifier: GPL-3.0-or-later
;; ASH of 1 by 1023 needs 1025 bits: refused, not -2^1023 (btil read the overflow flag before it was set)
(print (ash 1 1023))
