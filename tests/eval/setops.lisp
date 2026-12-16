;;;; setops.lisp - REMOVE-DUPLICATES, UNION, INTERSECTION, SET-DIFFERENCE and SUBSETP on long lists (CLHS 14.2,
;;;; 17.3): a key looked up in a hash table of the other list's keys when the test is EQ, EQL or EQUAL, where a
;;;; MEMBER for each element was N x M (REMOVE-DUPLICATES of 100000 elements: N^2/2 steps, hours). Each result is
;;;; checked against the MEMBER definitions below on random lists, and the tests a table cannot hold stay MEMBER's.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

;; a line for each value (FORMAT ~S: PRINT's form, no trailing space)
(defun show (x) (format t "~S~%" x))

;; the MEMBER definitions (the prelude's before the tables)
(defun ref-remove-duplicates (l &key (key #'identity) (test #'eql) from-end)
  (let ((r nil))
    (if from-end
        (dolist (x l) (unless (member (funcall key x) r :key key :test test) (push x r)))
        (do ((p l (cdr p))) ((endp p))
          (unless (member (funcall key (car p)) (cdr p) :key key :test test) (push (car p) r))))
    (nreverse r)))
(defun ref-union (a b &key (key #'identity) (test #'eql))
  (let ((r b)) (dolist (x a r) (unless (member (funcall key x) b :key key :test test) (push x r)))))
(defun ref-intersection (a b &key (key #'identity) (test #'eql))
  (let ((r nil)) (dolist (x a (nreverse r)) (when (member (funcall key x) b :key key :test test) (push x r)))))
(defun ref-set-difference (a b &key (key #'identity) (test #'eql))
  (let ((r nil)) (dolist (x a (nreverse r)) (unless (member (funcall key x) b :key key :test test) (push x r)))))
(defun ref-subsetp (a b &key (key #'identity) (test #'eql))
  (every (lambda (x) (member (funcall key x) b :key key :test test)) a))

;; long lists: 100000 elements, 1000 keys
(let* ((n 100000) (l (loop for i below n collect (mod (* i 7919) 1000))))
  (show (list (length (remove-duplicates l)) (length (remove-duplicates l :from-end t))
              (subseq (remove-duplicates l) 0 3) (subseq (remove-duplicates l :from-end t) 0 3))))
                                                                ; (1000 1000 (0 919 838) (0 919 838))
(let ((a (loop for i below 50000 collect (* 2 i))) (b (loop for i below 50000 collect (* 3 i))))
  (show (list (length (union a b)) (length (intersection a b)) (length (set-difference a b))
              (subsetp (intersection a b) b) (subsetp a b))))   ; (83333 16667 33333 T NIL)
(let ((a (loop for i below 20000 collect (list i "x"))) (b (loop for i below 20000 by 4 collect (list i "x"))))
  (show (list (length (intersection a b :test #'equal)) (length (set-difference a b :test 'equal))
              (length (remove-duplicates (append a b) :test #'equal)))))  ; (5000 15000 20000)

;; random lists past the table's threshold (and short ones), each function against its MEMBER definition
(let ((seed 2026) (bad 0) (n 0))
  (flet ((rnd (k) (setq seed (mod (+ (* seed 1103515245) 12345) 2147483648)) (mod (ash seed -8) k)))
    (dotimes (i 300)
      (let* ((len (+ (rnd 4) (if (evenp i) 33 (rnd 40))))
             (l (loop repeat len collect (rnd 25)))
             (m (loop repeat (+ 30 (rnd 20)) collect (rnd 25)))
             (pl (mapcar (lambda (x) (list (mod x 7) x)) l)) (pm (mapcar (lambda (x) (list (mod x 7) x)) m)))
        (flet ((same (a b) (incf n) (unless (equal a b) (incf bad) (show (list :differ a b)))))
          (same (remove-duplicates l) (ref-remove-duplicates l))
          (same (remove-duplicates l :from-end t) (ref-remove-duplicates l :from-end t))
          (same (remove-duplicates pl :key #'car) (ref-remove-duplicates pl :key #'car))
          (same (remove-duplicates pl :key #'car :from-end t) (ref-remove-duplicates pl :key #'car :from-end t))
          (same (remove-duplicates pl :test #'equal) (ref-remove-duplicates pl :test #'equal))
          (same (remove-duplicates l :test #'eq) (ref-remove-duplicates l :test #'eq))
          (same (remove-duplicates l :test #'<) (ref-remove-duplicates l :test #'<))
          (same (union l m) (ref-union l m))
          (same (union pl pm :key #'car) (ref-union pl pm :key #'car))
          (same (union pl pm :test 'equal) (ref-union pl pm :test #'equal))
          (same (intersection l m) (ref-intersection l m))
          (same (intersection pl pm :key #'second :test #'eql) (ref-intersection pl pm :key #'second))
          (same (set-difference l m) (ref-set-difference l m))
          (same (set-difference pl pm :test #'equal) (ref-set-difference pl pm :test #'equal))
          (same (set-difference l m :test #'>) (ref-set-difference l m :test #'>))
          (same (subsetp l m) (ref-subsetp l m))
          (same (subsetp (remove-duplicates l) l) t)))))
  (show (list n bad)))                                          ; (5100 0)

;; EQ on boxed integers (two of one value made apart, past an immediate's range, and negatives) in a long list: as
;; MEMBER's EQ makes of them, whatever that is (a Lisp's EQ may tell them apart; btil's compares their values)
(let ((l (append (list (expt 2 100) (* (expt 2 50) (expt 2 50)) -5 (- 0 5) (expt 2 40) (* (expt 2 20) (expt 2 20)))
                 (loop for i below 40 collect i))))
  (show (list (equal (remove-duplicates l :test #'eq) (ref-remove-duplicates l :test #'eq))
              (equal (remove-duplicates l :test #'eq :from-end t) (ref-remove-duplicates l :test #'eq :from-end t))
              (equal (intersection l (reverse l) :test #'eq) (ref-intersection l (reverse l) :test #'eq)))))  ; (T T T)
;; tests a table does not hold stay MEMBER's: EQ on floats (two of one value are two objects), EQUALP, TEST-NOT
(let ((fl (loop for i below 40 collect (* 1.5d0 (+ 1 (* 0 i))))))
  (show (list (length (remove-duplicates fl :test #'eq)) (length (remove-duplicates fl))
              (length (remove-duplicates fl :test #'equalp)))))  ; (40 1 1)
(let ((l (append (loop for i below 40 collect i) (loop for i below 40 collect (float i 1d0)))))
  (show (list (length (remove-duplicates l)) (length (remove-duplicates l :test #'equalp))
              (length (intersection l (loop for i below 40 collect i) :test #'equalp)))))  ; (80 40 80)
(show (remove-duplicates (loop for i below 40 collect (mod i 3)) :test-not #'/=))  ; (1 2 0): the last of each
;; a dotted list is MEMBER's: its end is an error only where MEMBER walks to it
(show (union '(1 2) (append (loop for i below 40 collect i) 99)))  ; (0 1 2 .. 39 . 99)
