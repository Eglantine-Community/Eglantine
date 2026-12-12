;;;; u1107.lisp - the UNIVAC 1107: 16-bit addresses, film memory below 0200, right shifts only.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [U1107]: UT-2463, Technical Bulletin, UNIVAC 1107 Central Computer,
;;;; November 1961. Its film memory at 0 to 0177 holds the same registers
;;;; at the same addresses as the 1108's user control registers (B1 to B15
;;;; at 01 to 017, A0 to A15 at 014 to 033, R0 to R15 at 0100 to 0117).

(in-package :isa.u1100)

(defu1100 u1107 :doc "UNIVAC 1107 ([U1107])" :addr-bits 16 :features (:u1107))
