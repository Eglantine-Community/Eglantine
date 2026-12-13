;;;; flagarith.lisp - a flag (Z, a carry, an overflow, equality) as arithmetic, for a host with no instruction that sets one.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A guest's flag write is a value of 0 or 1: the core forms CARRY-OUT, ADD-OVERFLOW, BORROW-OUT,
;;;; SUB-OVERFLOW and b2i of = (flagfuse.lisp's lazy formulas give the same forms). A host with flag tiles
;;;; (x86) covers them so; one with none (the CDC 6600, where only a branch reads a compare) needs them as
;;;; adds, shifts and booleans. Each DEFREWRITE is an identity of the core vocabulary, true on every host
;;;; where its :widths hold: tests/isel/egraph.lisp proves each as an axiom for its widths, and
;;;; tests/isel/ocflags.lisp at 8 and 16 bits, refuting those with :widths for wider operands.
;;;; tile.lisp's CARRY-OUT-COMPARE and ADD-OVERFLOW-SIGNS cover a carry in of 0 only, and with a compare.

(in-package :isel)

;; Z: x mod 2^w is 0 exactly when x mod 2^w + 2^w - 1 has no bit w
(defrewrite zero-test-is-carry (w x)
  (b2i (= (wrap w x) 0))
  (logxor (ash (+ (wrap w x) (- (ash 1 w) 1)) (- w)) 1))

;; the carry out of a + b + c: bit w of the sum, for a and b of w bits and c
;; of 1 (the 6502's ADC's C)
(defrewrite carry-out-is-sum-bit (w a b c)
  (carry-out w a b c)
  (ash (+ (+ a b) c) (- w))
  :widths ((a w) (b w) (c 1)))

;; no borrow out of a - b - (1 - c): bit w of a + (2^w - 1 - b) + c (the
;; 6502's SBC's C)
(defrewrite not-borrow-is-sum-bit (w a b c)
  (- 1 (borrow-out w a b (- 1 c)))
  (ash (+ (+ a (logxor b (- (ash 1 w) 1))) c) (- w))
  :widths ((a w) (b w) (c 1)))

;; the signed overflow of a + b + c: the operands' signs agree and the
;; sum's differs [HD13, 2-13], for c of 1 bit (the 6502's ADC's V)
(defrewrite add-overflow-cin-signs (w a b c)
  (add-overflow w a b c)
  (bit-at (logand (logxor (wrap w a) (wrap w (+ a b c))) (logxor (wrap w b) (wrap w (+ a b c)))) (- w 1))
  :widths ((c 1)))

;; the signed overflow of a - b - (1 - c): the operands' signs differ and
;; the difference's differs from a's [HD13, 2-13] (the 6502's SBC's V)
(defrewrite sub-overflow-borrow-signs (w a b c)
  (sub-overflow w a b (- 1 c))
  (bit-at (logand (logxor (wrap w a) (wrap w b)) (logxor (wrap w a) (wrap w (- a b (- 1 c))))) (- w 1))
  :widths ((c 1)))

;; equality as two orders (the 6502's CMP's Z)
(defrewrite equal-is-both-ge (a b)
  (b2i (= a b))
  (logand (b2i (>= a b)) (b2i (>= b a))))
