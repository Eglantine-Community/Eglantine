;;;; trit.lisp - Malbolge's ternary words: the crazy op, the rotation, the width, the increment, the class mod 282.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A word of N trits is kept as the integer sum t_i 3^i, i < N, in a u64
;;;; (3^40 - 1 < 2^64). Each function takes N, a constant of the model
;;;; (:trits), which ctil specialises.
;;;;
;;;; classic (N = 10): the words of [MBSPEC], arithmetic modulo 3^10.
;;;;
;;;; unshack (N = 40): a value of Malbolge Unshackled is a 3-adic integer
;;;; whose first trit repeats to the left ([ESO-MU], "Values": "...01 =
;;;; ...001"). The word keeps its low N trits; the top trit, N - 1, is the
;;;; trit that repeats. That is exact for each value of width at most N - 1
;;;; (the width: "the number of trits other than the initial repeating
;;;; ones", [ESO-MU]):
;;;;
;;;;   - the crazy op of two exact values is exact: above both widths each
;;;;     trit is op(the two repeating trits).
;;;;   - a rotation of width W <= N - 1 changes only the trits below W.
;;;;   - the increment of C and D can need one more trit: MB-SUCC-OK says
;;;;     whether it is exact (the carry into the repeating 2s of ...222 is
;;;;     exact: ...222 + 1 = ...000, [UNSHK]'s memory links ...222 to 0).
;;;;
;;;; So only the increment and the rotation width can leave the bound, and
;;;; the bodies check both (sem.lisp).
;;;;
;;;; The class of a value (MB-CLASS) is what [UNSHK] calls its modClass: the
;;;; value modulo 282 = lcm(6, 94), where ...111 and ...222 count as the ten
;;;; trit words 1111111111 (29524) and 2222222222 (59048), and each other
;;;; value as its offset from them ([ESO-MU], "Remainders": "...1102 mod 94
;;;; = (...1111 - 2) mod 94 = (29524 - 2) mod 94 = 6"). The offset of a word
;;;; whose top trit is b is word - b (3^N - 1)/2, so the class is
;;;; (word + b (29524 - (3^N - 1)/2)) mod 282. For N = 10 that is word mod
;;;; 282, the classic rule.

(in-package :isa.malbolge)

(defun mb-pow3 (k)
  "3^K, K at most 40"
  (declare (type (unsigned-byte 8) k))
  (let ((r 1))
    (declare (type (unsigned-byte 64) r))
    (dotimes (i k)
      (setq r (* r 3)))
    r))

(defun mb-trit (v i)
  "trit I of V"
  (declare (type (unsigned-byte 64) v) (type (unsigned-byte 8) i))
  (the (unsigned-byte 2) (mod (floor v (mb-pow3 i)) 3)))

(defun mb-top (n v)
  "the top trit of an N-trit word: in the model unshack, the trit that repeats to the left"
  (declare (type (unsigned-byte 8) n) (type (unsigned-byte 64) v))
  (mb-trit v (- n 1)))

(defun mb-crazy (n a d)
  "[MBSPEC] p: the crazy op, trit by trit, of A (the A register) and D (the value at [D])"
  (declare (type (unsigned-byte 8) n) (type (unsigned-byte 64) a d))
  (let ((r 0) (p 1) (x a) (y d))
    (declare (type (unsigned-byte 64) r p x y))
    (dotimes (i n)
      (setq r (+ r (* (crazy-trit (mod x 3) (mod y 3)) p)))
      (setq x (floor x 3) y (floor y 3))
      (when (< (+ i 1) n) (setq p (* p 3))))
    r))

(defun mb-rotate (n w v)
  "[MBSPEC] *: rotate the low W trits of V right by one, \"The least significant trit becomes the most
   significant trit\" (of the W); the trits from W up stay ([UNSHK] rotate). W is at most N"
  (declare (type (unsigned-byte 8) n w) (type (unsigned-byte 64) v) (ignorable n))
  (let* ((pw (mb-pow3 w)) (lo (mod v pw)) (hi (- v lo)))
    (declare (type (unsigned-byte 64) pw lo hi))
    (the (unsigned-byte 64) (+ hi (floor lo 3) (* (mod lo 3) (floor pw 3))))))

(defun mb-width (n v)
  "the width of V: the trits other than the repeating top trit ([ESO-MU], \"Values\")"
  (declare (type (unsigned-byte 8) n) (type (unsigned-byte 64) v))
  (let ((b (mb-top n v)) (w 0) (x v))
    (declare (type (unsigned-byte 8) w) (type (unsigned-byte 64) x))
    (dotimes (i (- n 1))
      (unless (= (mod x 3) b) (setq w (+ i 1)))
      (setq x (floor x 3)))
    w))

(defun mb-succ (n v)
  "V + 1 modulo 3^N: [MBREF]'s increment of C and D (59048 + 1 is 0)"
  (declare (type (unsigned-byte 8) n) (type (unsigned-byte 64) v))
  (if (= v (- (mb-pow3 n) 1))
      0
      (the (unsigned-byte 64) (+ v 1))))

(defun mb-succ-ok (n v)
  "is (MB-SUCC N V) the exact 3-adic V + 1? Not when the carry reaches the top trit of a word whose top
   trits are 0 or 1 (it would need one more trit); the carry through ...222 is exact"
  (declare (type (unsigned-byte 8) n) (type (unsigned-byte 64) v))
  (let ((b (mb-top n v)))
    (or (= b 2) (= b (mb-top n (mb-succ n v))))))

(defun mb-class (n v)
  "the class of V modulo 282 (the header): the code of an operation is (value + class of C) mod 94, and
   the fill of a cell that no one wrote is chosen by its address's class mod 6"
  (declare (type (unsigned-byte 8) n) (type (unsigned-byte 64) v))
  (let ((k (mod (- 29524 (mod (floor (- (mb-pow3 n) 1) 2) 282)) 282)))
    (the (unsigned-byte 16) (mod (+ (mod v 282) (* (mb-top n v) k)) 282))))

(defun mb-zigzag (n v)
  "the cell of address V in the model unshack: V is h/2, h = 2 word - b 3^N for the top trit b (...111 is
   -1/2, ...222 is -1), and h goes to 2h or -2h - 1, so that the cells near 0, near ...222 and near ...111
   are all near the start of the memory. Our layout, not the language's: [UNSHK] keeps a trie"
  (declare (type (unsigned-byte 8) n) (type (unsigned-byte 64) v))
  (let ((h (- (* 2 v) (* (mb-top n v) (mb-pow3 n)))))
    (declare (type (signed-byte 72) h))
    (the (unsigned-byte 72) (if (>= h 0) (* 2 h) (- (* -2 h) 1)))))
