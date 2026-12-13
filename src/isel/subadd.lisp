;;;; subadd.lisp - two's complement subtractions as additions, for every host: an add-only host's path for a guest's subtract.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Identities of the core vocabulary modulo 2^w, true for every operand (tests/isel/egraph.lisp proves
;;;; each as an axiom; tests/isel/ocadd.lisp at 8, 16 and 60 bits). The cover tries each as another
;;;; spelling, the e-graph uses each as an axiom; a host that subtracts directly keeps its own plan, as
;;;; the subtraction prices lower. On an add-only host they matter: the CDC 6600's subtractive one's
;;;; complement adders give the two's complement sum of small values (host-cdc.lisp's OC-ADD-60 and
;;;; OC-ADD-18), and a subtract spelled as an add never goes negative, where one's complement 0 - 1 is
;;;; -1 (777...776B), whose low byte is 376B, not 377B.

(in-package :isel)

;; a decrement is the add of 2^w - 1 (the 6502's DEX, DEY, DEC)
(defrewrite wrap-dec-is-add (w x)
  (wrap w (- x 1))
  (wrap w (+ x (- (ash 1 w) 1))))

;; a subtraction with a borrow in is the add of the complement and the
;; carry in: a - b - (1 - c) = a + not b + c modulo 2^w (the 6502's SBC; its
;; own ALU adds so, [MCS6500]). The complement is the w-bit one, which the
;; e-graph's proof (tests/isel/egraph.lisp) settles where an exclusive or
;; with 2^w - 1 does not
(defrewrite sub-borrow-is-add (w a b c)
  (wrap w (- a b (- 1 c)))
  (wrap w (+ (+ a (wrap w (lognot b))) c)))

;; a subtraction is the add of the complement and 1 (the 6502's CMP's N)
(defrewrite sub-is-add-complement (w a b)
  (wrap w (- a b))
  (wrap w (+ (+ a (logxor b (- (ash 1 w) 1))) 1)))

;; a w-bit complement is its low w bits xor w ones: an immediate's stays an
;; immediate below 2^w (255 - imm), a loaded byte's is one exclusive or with
;; 2^w - 1 (the 6600's BXi Xj-Xk with 377B: it complements only a whole
;; 60-bit word). Where the complement and the exclusive or price the same,
;; the cover keeps the complement as written (tile.lisp's COVER-BETTER-P: a
;; tile beats a rewrite in a tie), so the SPU's SPIR-V plans keep OpNot
;; (isel_tile)
(defrewrite wrapped-not-is-xor (w x)
  (wrap w (lognot x))
  (logxor (wrap w x) (- (ash 1 w) 1)))
