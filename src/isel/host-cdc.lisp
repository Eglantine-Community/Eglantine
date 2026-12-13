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
