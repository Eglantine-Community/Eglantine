;;;; fclass.lisp - a float's class (NaN, signalling NaN, infinity, zero) and a NaN made quiet as tests and ors of its bits.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Core's class predicates (src/core/float.lisp: FNAN-P, FSNAN-P, FINF-P, FZERO-P) and FQUIET read the fields of
;;;; an IEEE 754 binary32 or binary64 encoding (3.4): the biased exponent all ones with a fraction not 0 is a NaN,
;;;; its fraction's top bit 0 a signalling one (6.2.1), with the fraction 0 an infinity; exponent and fraction both
;;;; 0 a zero; FQUIET sets the fraction's top bit. With M the magnitude (the bits below the sign, LOGAND with
;;;; #x7FFFFFFF or #x7FFF...F) and I the infinity's M, each is an integer test: a NaN is M > I, a signalling NaN
;;;; I < M < I + the quiet bit (an AND as tile.lisp's IF-FORMS writes it), an infinity M = I, a zero M = 0, and
;;;; FQUIET an or of the quiet bit. A guest's NaN rules (A64's FPProcessNaNs, src/isa/a64/fp.lisp) read the
;;;; class so; a host with no float class test (x86-64 has none: UCOMISS's parity flag tells an unordered pair,
;;;; not which operand, nor a signalling NaN) covers them with its integer tiles, a lane's with its lane compares.
;;;; A predicate is rewritten where a choice reads it, (if P A B), and where B2I reads it, (b2i P), as
;;;; those rules read it. Each DEFREWRITE is an identity of the core vocabulary for every operand:
;;;; tests/isel/egraph.lisp proves it as an axiom (72-bit operands: the predicates and the or read the
;;;; format's bits alone, as the tests do).

(in-package :isel)

;; binary32
(defrewrite fnan-p-32-is-magnitude-above-inf (x a b)
  (if (fnan-p :f32 x) a b)
  (if (> (logand x #x7FFFFFFF) #x7F800000) a b))

(defrewrite fsnan-p-32-is-magnitude-below-quiet (x a b)
  (if (fsnan-p :f32 x) a b)
  (if (if (> (logand x #x7FFFFFFF) #x7F800000) (< (logand x #x7FFFFFFF) #x7FC00000) nil) a b))

(defrewrite finf-p-32-is-magnitude-inf (x a b)
  (if (finf-p :f32 x) a b)
  (if (= (logand x #x7FFFFFFF) #x7F800000) a b))

(defrewrite fzero-p-32-is-magnitude-zero (x a b)
  (if (fzero-p :f32 x) a b)
  (if (= (logand x #x7FFFFFFF) 0) a b))

(defrewrite fquiet-32-is-quiet-bit (x)
  (fquiet :f32 x)
  (logior x #x00400000))

;; binary64
(defrewrite fnan-p-64-is-magnitude-above-inf (x a b)
  (if (fnan-p :f64 x) a b)
  (if (> (logand x #x7FFFFFFFFFFFFFFF) #x7FF0000000000000) a b))

(defrewrite fsnan-p-64-is-magnitude-below-quiet (x a b)
  (if (fsnan-p :f64 x) a b)
  (if (if (> (logand x #x7FFFFFFFFFFFFFFF) #x7FF0000000000000) (< (logand x #x7FFFFFFFFFFFFFFF) #x7FF8000000000000) nil) a b))

(defrewrite finf-p-64-is-magnitude-inf (x a b)
  (if (finf-p :f64 x) a b)
  (if (= (logand x #x7FFFFFFFFFFFFFFF) #x7FF0000000000000) a b))

(defrewrite fzero-p-64-is-magnitude-zero (x a b)
  (if (fzero-p :f64 x) a b)
  (if (= (logand x #x7FFFFFFFFFFFFFFF) 0) a b))

(defrewrite fquiet-64-is-quiet-bit (x)
  (fquiet :f64 x)
  (logior x #x0008000000000000))

;; binary32, as B2I reads a predicate
(defrewrite b2i-fnan-p-32-is-magnitude-above-inf (x)
  (b2i (fnan-p :f32 x))
  (b2i (> (logand x #x7FFFFFFF) #x7F800000)))

(defrewrite b2i-fsnan-p-32-is-magnitude-below-quiet (x)
  (b2i (fsnan-p :f32 x))
  (b2i (if (> (logand x #x7FFFFFFF) #x7F800000) (< (logand x #x7FFFFFFF) #x7FC00000) nil)))

(defrewrite b2i-finf-p-32-is-magnitude-inf (x)
  (b2i (finf-p :f32 x))
  (b2i (= (logand x #x7FFFFFFF) #x7F800000)))

(defrewrite b2i-fzero-p-32-is-magnitude-zero (x)
  (b2i (fzero-p :f32 x))
  (b2i (= (logand x #x7FFFFFFF) 0)))

;; binary64, as B2I reads a predicate
(defrewrite b2i-fnan-p-64-is-magnitude-above-inf (x)
  (b2i (fnan-p :f64 x))
  (b2i (> (logand x #x7FFFFFFFFFFFFFFF) #x7FF0000000000000)))

(defrewrite b2i-fsnan-p-64-is-magnitude-below-quiet (x)
  (b2i (fsnan-p :f64 x))
  (b2i (if (> (logand x #x7FFFFFFFFFFFFFFF) #x7FF0000000000000) (< (logand x #x7FFFFFFFFFFFFFFF) #x7FF8000000000000) nil)))

(defrewrite b2i-finf-p-64-is-magnitude-inf (x)
  (b2i (finf-p :f64 x))
  (b2i (= (logand x #x7FFFFFFFFFFFFFFF) #x7FF0000000000000)))

(defrewrite b2i-fzero-p-64-is-magnitude-zero (x)
  (b2i (fzero-p :f64 x))
  (b2i (= (logand x #x7FFFFFFFFFFFFFFF) 0)))
