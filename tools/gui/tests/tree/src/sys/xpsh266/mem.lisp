;;;; mem.lisp - the RAM table of a computer of the GUI's tests (tools/gui/tests/xmb.sh)
;;;; SPDX-License-Identifier: GPL-3.0-or-later

;;; each size in MiB, then the depth of the SIMMs of bank 0 and bank 1 (M words of 32 bits, 2 SIMMs a bank)
(defparameter +test-simms+ '((8 1 0) (16 2 0) (24 2 1) (32 4 0) (48 4 2) (64 4 4)))
