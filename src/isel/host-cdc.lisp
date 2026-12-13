;;;; host-cdc.lisp - what the CDC hosts share (src/isel/c12.lisp, c60.lisp, c48.lisp, c16.lisp): the one's complement axioms and the adders' range rewrites.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded before each CDC host layer (XSPE_ISEL_FAMILY_cdc12 and _cdc60
;;;; are cdc). The axioms are true for every integer (DEFAXIOM: they only
;;;; steer the search, PROVE-SAME proves what it extracts), so any host's
;;;; saturation may use them; tests/isel/c12.lisp proves each instance at
;;;; 12, 18 and 60 bits.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; The complement of an n-bit word is its xor with n ones, the
  ;; lognot under the wrap; the subtractive adder's A - B - borrow
  ;; ([CDC160ARM] 2-1, src/isa/cdc12/state.lisp's OC-SUB) is A + not B +
  ;; the carry out, the end-around adder's spelling, which a two's
  ;; complement host's add-with-carry tiles cover.
  (defaxiom oc-ones (w) (ones w) (- (ash 1 w) 1) :when w)
  (defaxiom oc-xor-ones (w x m) (wrap w (logxor x m)) (wrap w (lognot x))
    :when (and w m (= m (1- (ash 1 w)))) :both t)
  (defaxiom oc-sub-borrow (a b) (- a b (b2i (< a b))) (+ a (lognot b) (- 1 (b2i (< a b)))) :both t))

;;; ---- the subtractive adders as two's complement adds, where the operands are small --------------
;;
;; The 6600's long adder (IX) and its 18-bit increment adders (SX) subtract
;; the complement (src/isa/cdc60/state.lisp's OC-ADD, [C170HR]): j - (k xor
;; ones) - borrow. For j and k below 2^(n-2), j is below the complement, the
;; borrow is 1, and the difference modulo 2^n is j + k exactly: the two's
;; complement sum. So a guest's add of
;; small values (a 6502 byte, an address) is the adder's, but only there:
;; for wide operands the end-around borrow and -0 differ (the 6502's DEX of
;; 0 on the 6600 is 376B, not 377B). The :WIDTHS say where: the cover and
;; the e-graph apply a rewrite only where the operands' UWIDTH proves them,
;; tests/isel/ocadd.lisp proves each one for operands of those widths and
;; refutes it for operands of the adder's width, and SAT proves each plan
;; against the instructions' own bodies.

;; IX: 60 bits, the sum exact for operands below 2^58 (the sum below 2^59 <
;; 2^60 - 1, which would be -0)
(defrewrite oc-add-60 (j k)
  (+ j k)
  (wrap 60 (- j (logxor k (ones 60)) (b2i (< j (logxor k (ones 60))))))
  :widths ((j 58) (k 58)))

;; SXi Xj+K: 18 bits sign-extended to 60, the sum exact for operands below
;; 2^16 (the sum below 2^17, which the sign extension keeps); its borrow
;; reads Xj's low 18 bits, as the instruction's body does
(defrewrite oc-add-18 (j k)
  (+ j k)
  (wrap 60 (sext 18 (- j (logxor k (ones 18)) (b2i (< (wrap 18 j) (logxor k (ones 18)))))))
  :widths ((j 16) (k 16)))

;; a sum of three, as two sums of two: the CDC adders take two operands (a
;; host with an add-with-carry tile covers the three at once, so this stays
;; with the CDC hosts)
(defrewrite add-three-as-two (a b c)
  (+ a b c)
  (+ (+ a b) c))

;;; ---- a subtraction as an addition: the value never goes negative ------------------------------
;;
;; Identities of two's complement arithmetic modulo 2^w, true for every
;; operand (tests/isel/ocadd.lisp proves each at 8, 16 and 60 bits). On an
;; add-only host they matter: with the sums above, a guest's subtract is the
;; adder's sum of the complement, and no value goes negative, where one's
;; complement 0 - 1 is -1 (777...776B), whose low byte is 376B, not 377B.
;; They stay with the CDC hosts: on x86 they gave the SPU's plans other,
;; longer code (rec_bytes_spu), where the host subtracts directly.

;; a decrement is the add of 2^w - 1 (the 6502's DEX, DEY, DEC)
(defrewrite wrap-dec-is-add (w x)
  (wrap w (- x 1))
  (wrap w (+ x (- (ash 1 w) 1))))

;; a subtraction with a borrow in is the add of the complement and the
;; carry in: a - b - (1 - c) = a + (2^w - 1 - b) + c (the 6502's SBC; its
;; own ALU adds so, [MCS6500])
(defrewrite sub-borrow-is-add (w a b c)
  (wrap w (- a b (- 1 c)))
  (wrap w (+ a (logxor b (- (ash 1 w) 1)) c)))

;; a subtraction is the add of the complement and 1 (the 6502's CMP's N)
(defrewrite sub-is-add-complement (w a b)
  (wrap w (- a b))
  (wrap w (+ (+ a (logxor b (- (ash 1 w) 1))) 1)))

;;; ---- a flag from arithmetic: the 6600 has no instruction that sets a register from a compare -------
;;
;; Only a branch reads a compare on the 6600 (ZR, NZ, PL, NG ...). A guest's
;; flag write (the 6502's Z, C, V) is a value of 0 or 1: the core forms
;; CARRY-OUT, ADD-OVERFLOW, BORROW-OUT, SUB-OVERFLOW, b2i of = and >= (the
;; forms flagfuse.lisp's lazy formulas give too). Here they become adds,
;; shifts and booleans. All but OC-GE-60 are identities of the core
;; vocabulary, true on every host where their :widths hold
;; (tests/isel/ocflags.lisp proves each at 8 and 16 bits and refutes those
;; with :widths for wider operands). They stay with the CDC hosts: loaded
;; for every host, they changed one of rec_bytes_ppu's x86 blocks (863 ->
;; 910 bytes). tile.lisp's CARRY-OUT-COMPARE and ADD-OVERFLOW-SIGNS cover a
;; carry in of 0 only, and with a compare.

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

;; a >= b on the long adder: IXi Xj-Xk is a - b, or one's complement
;; negative (bit 59 set) when a < b, for a and b below 2^58; bit 59 of its
;; complement, rotated to bit 0 (LX 1), masked (the 6502's CMP's C)
(defrewrite oc-ge-60 (a b)
  (b2i (>= a b))
  (logand (rotl 60 (wrap 60 (logxor (wrap 60 (- a b (b2i (< a b)))) (- (ash 1 60) 1))) 1) 1)
  :widths ((a 58) (b 58)))
