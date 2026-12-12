;;;; word.lisp - the UNIVAC I's characters and words: the code, the decimal adder, the products and quotients.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The character code: [U1-M54] Chart C (PDF p122), [U1-M59] Figure 1-18.
;;;; A code is zone * 16 + the excess-3 bits. The table below is its rows
;;;; (excess-3 0000 to 1111) by the zones 00 01 10 11. The characters that
;;;; have no ASCII form (ignore, carriage return, tab, printer stop and
;;;; breakpoint, the cent sign) are NIL here, and U1-CODE refuses them.
;;;;
;;;; The adder ([U1-M53] PDF p55 to 62, [U1-M59] printed p58 to 59, p109):
;;;;   - The sign is position 1: "0" plus, "-" minus. Any other sign
;;;;     character acts as plus and stays in the result's sign position.
;;;;     With no real sign in either operand: the adder-alphabetic error.
;;;;   - Positions 2 to 12 of zone 00 act as their excess-3 value less 3:
;;;;     "-" is -1, "'" 10, "&" 11, "(" 12.
;;;;   - A digit and a letter give the letter, and the carry into the letter
;;;;     is lost ([U1-M54] PDF p13: "a carry from position 5 into the A
;;;;     position ... is lost"). Two letters: the adder-alphabetic error.
;;;;   - Only -0 + -0 and -0 - 0 give -0 ([U1-M53] PDF p63).
;;;;   - A carry into the sign position is an overflow ([U1-M59] printed
;;;;     p112): it is lost.
;;;; With unlike signs the adder takes the smaller magnitude from the larger,
;;;; the letters counted as 0 in the comparison: *our choice*, [U1-M53]
;;;; gives no example of letters with unlike signs.
;;;;
;;;; Multiply and divide ignore the zones ([U1-M59] printed p110 to 113):
;;;; each character of positions 2 to 12 acts as its excess-3 bits less 3.

(in-package :isa.univac1)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *u1-chars*
    ;; row (excess-3 bits) by zone 00 01 10 11
    '((nil nil nil nil) (#\Space #\, #\" nil) (#\- #\. #\| #\:) (#\0 #\; #\) #\+)
      (#\1 #\A #\J #\/) (#\2 #\B #\K #\S) (#\3 #\C #\L #\T) (#\4 #\D #\M #\U)
      (#\5 #\E #\N #\V) (#\6 #\F #\O #\W) (#\7 #\G #\P #\X) (#\8 #\H #\Q #\Y)
      (#\9 #\I #\R #\Z) (#\' #\# #\$ #\%) (#\& nil #\* #\=) (#\( #\@ #\? nil)))

  (defun u1-code (ch)
    "the 6-bit code of character CH"
    (loop for row in *u1-chars* for x from 0
          do (let ((z (position ch row))) (when z (return-from u1-code (+ (* z 16) x)))))
    (error "UNIVAC I: no code for ~S" ch))

  (defun u1-char (code)
    "the character of CODE, or #\\~ for one that has none here"
    (or (nth (ash code -4) (nth (logand code 15) *u1-chars*)) #\~))

  (defun u1-word-codes (s)
    "the 12 codes of the word S (12 characters)"
    (unless (= (length s) 12) (error "UNIVAC I: a word is 12 characters: ~S" s))
    (map 'list #'u1-code s)))

(defconstant +c0+ 3 "the character 0")
(defconstant +cminus+ 2 "the character -")

(defun u1-check-bit (c)
  "the check bit of the code C: the count of 1 bits of the 7 is odd ([U1-M54] PDF p55)"
  (declare (type (unsigned-byte 8) c))
  (- 1 (logand (logcount (logand c 63)) 1)))

;;; ---- memory ---------------------------------------------------------------------------

(defun u1-get (cpu w i)
  "character I (0 to 11) of word W"
  (declare (type univac cpu) (type (unsigned-byte 16) w) (type (unsigned-byte 8) i) (ignorable cpu))
  (with-isa (univac1) (the (unsigned-byte 8) (wrap 6 (mem 8 (+ (* 12 w) i))))))

(defun u1-put (cpu w i c)
  (declare (type univac cpu) (type (unsigned-byte 16) w) (type (unsigned-byte 8) i c) (ignorable cpu))
  (with-isa (univac1) (set-mem 8 (+ (* 12 w) i) (wrap 6 c)))
  nil)

(defun u1-load (cpu r w)
  "word W to the 12 characters R"
  (declare (type univac cpu) (type u1word r) (type (unsigned-byte 16) w))
  (dotimes (i 12) (setf (aref r i) (u1-get cpu w i)))
  nil)

(defun u1-store (cpu r w)
  "the 12 characters R to word W"
  (declare (type univac cpu) (type u1word r) (type (unsigned-byte 16) w))
  (dotimes (i 12) (u1-put cpu w i (aref r i)))
  nil)

(defun u1-copy (to from)
  (declare (type u1word to from))
  (dotimes (i 12) (setf (aref to i) (aref from i)))
  nil)

(defun u1-zero (r)
  "decimal zeros: twelve characters 0"
  (declare (type u1word r))
  (dotimes (i 12) (setf (aref r i) +c0+))
  nil)

(defun u1-addr (m)
  "the address of the three characters M (18 bits), or -1 when one is not a digit: the tank selector error"
  (declare (type (unsigned-byte 32) m))
  (let ((a 0) (ok 1))
    (declare (type (signed-byte 32) a) (type (unsigned-byte 8) ok))
    (dotimes (k 3)
      (let ((c (bit-field m (* 6 (- 2 k)) 6)))
        (if (and (< c 16) (>= c 3) (<= c 12))
            (setq a (+ (* a 10) (- c 3)))
            (setq ok 0))))
    (if (= ok 1) a -1)))

(defun u1-digit (c)
  "the digit 0 to 9 of character C, or -1"
  (declare (type (unsigned-byte 8) c))
  (if (and (>= c 3) (<= c 12)) (- c 3) -1))

;;; ---- the adder ------------------------------------------------------------------------

(defun u1-sign-real-p (c)
  (declare (type (unsigned-byte 8) c))
  (or (= c +c0+) (= c +cminus+)))

(defun u1-mag-cmp (a b)
  "the magnitudes of A and B (positions 2 to 12, a letter as 0): -1, 0 or 1"
  (declare (type u1word a b))
  (loop for i from 1 below 12
        do (let ((x (if (< (aref a i) 16) (- (aref a i) 3) 0))
                 (y (if (< (aref b i) 16) (- (aref b i) 3) 0)))
             (declare (type (signed-byte 16) x y))
             (when (> x y) (return-from u1-mag-cmp 1))
             (when (< x y) (return-from u1-mag-cmp -1))))
  0)

(defun u1-add (d a b)
  "A + B to D (D may be A or B) -> 0, 1 (an overflow) or 2 (the adder-alphabetic error, D not written)"
  (declare (type u1word d a b))
  (let* ((sa (aref a 0)) (sb (aref b 0))
         (ra (u1-sign-real-p sa)) (rb (u1-sign-real-p sb)))
    (when (and (not ra) (not rb)) (return-from u1-add 2))
    ;; two letters in one position: the error, before a write
    (loop for i from 1 below 12
          do (when (and (>= (aref a i) 16) (>= (aref b i) 16)) (return-from u1-add 2)))
    (let* ((na (= sa +cminus+)) (nb (= sb +cminus+))
           (sign (cond ((not ra) sa) ((not rb) sb) (t +c0+))))
      (declare (type (unsigned-byte 8) sign))
      (if (eq na nb)
          ;; like signs: the sum of the magnitudes
          (let ((c 0))
            (declare (type (signed-byte 16) c))
            (loop for i from 11 downto 1
                  do (let ((x (aref a i)) (y (aref b i)))
                       (declare (type (unsigned-byte 8) x y))
                       (cond ((>= x 16) (setf (aref d i) x) (setq c 0))
                             ((>= y 16) (setf (aref d i) y) (setq c 0))
                             (t (let ((s (+ (- x 3) (- y 3) c)))
                                  (declare (type (signed-byte 16) s))
                                  (setf (aref d i) (+ (mod s 10) 3))
                                  (setq c (floor s 10)))))))
            (setf (aref d 0) (if (and (u1-sign-real-p sign) na) +cminus+ sign))
            (if (> c 0) 1 0))
          ;; unlike signs: the larger magnitude less the smaller
          (let* ((k (u1-mag-cmp a b))
                 (big (if (< k 0) b a)) (small (if (< k 0) a b))
                 (neg (if (< k 0) nb na))
                 (bw 0))
            (declare (type (signed-byte 16) bw))
            (loop for i from 11 downto 1
                  do (let ((x (aref big i)) (y (aref small i)))
                       (declare (type (unsigned-byte 8) x y))
                       (cond ((>= x 16) (setf (aref d i) x) (setq bw 0))
                             ((>= y 16) (setf (aref d i) y) (setq bw 0))
                             (t (let ((s (- (- x 3) (- y 3) bw)))
                                  (declare (type (signed-byte 16) s))
                                  (setf (aref d i) (+ (mod s 10) 3))
                                  (setq bw (- (floor s 10))))))))
            (setf (aref d 0) (if (u1-sign-real-p sign) (if (and neg (/= k 0)) +cminus+ +c0+) sign))
            0)))))

;;; ---- numbers, for multiply and divide ---------------------------------------------------

(defun u1-mag (r)
  "positions 2 to 12 of R as an integer, each character its excess-3 bits less 3, the zones ignored"
  (declare (type u1word r))
  (let ((v 0))
    (declare (type (signed-byte 64) v))
    (loop for i from 1 below 12 do (setq v (+ (* v 10) (- (logand (aref r i) 15) 3))))
    v))

(defun u1-set-mag (r from count v)
  "the COUNT low decimal digits of V (0 or more) to R's positions FROM to FROM + COUNT - 1, as digits"
  (declare (type u1word r) (type (unsigned-byte 8) from count) (type (signed-byte 64) v))
  (let ((x v))
    (declare (type (signed-byte 64) x))
    (loop for i from (+ from count -1) downto from
          do (setf (aref r i) (+ (mod x 10) 3)) (setq x (floor x 10))))
  nil)
