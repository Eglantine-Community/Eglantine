;; The UNIVAC I as a guest: our own program, F(30) by a loop, run by the interpreter. The same file is
;; evaluated (univac1_prog: ctil --eval, run.lisp calling main) and lowered to C (lower_univac1).
;;
;;   000  B00101 H00105    rA = b, (105) = b
;;   001  A00100 C00101    b = a + b
;;   002  B00105 C00100    a = the old b
;;   003  B00102 A00103    rA = the count + 1
;;   004  H00102 L00104    (102) = the count, rL = 30
;;   005  000000 Q00007    to 007 when the count is 30
;;   006  000000 U00000
;;   007  900000 000000    stop
;;
;; a = F(0) = 0 and b = F(1) = 1 at the start, so (100) is F(30) = 832040 at the stop. The run is 29 passes of
;; 14 instructions and one of 12: 418 instructions before the stop, which UNIVAC1-RUN does not count.
(in-package :isa.univac1)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *fib-words*
    '((0 "B00101H00105") (1 "A00100C00101") (2 "B00105C00100") (3 "B00102A00103") (4 "H00102L00104")
      (5 "000000Q00007") (6 "000000U00000") (7 "900000000000")
      (100 "000000000000") (101 "000000000001") (102 "000000000000") (103 "000000000001")
      (104 "000000000030")))
  (defparameter *fib-codes* (loop for (a s) in *fib-words* append (cons a (u1-word-codes s)))))

(defmacro fib-n () (length *fib-codes*))
(defparameter *fib* (make-array (fib-n) :element-type '(unsigned-byte 8) :initial-contents *fib-codes*))
(declaim (type (simple-array (unsigned-byte 8) (#.(length *fib-codes*))) *fib*))

;; the same pairs as calls of the run-time encoders (enc.lisp), the host role: (left right), each (name address)
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *fib-pairs*
    '((0 (bring 101) (hold 105)) (1 (add 100) (clear 101)) (2 (bring 105) (clear 100))
      (3 (bring 102) (add 103)) (4 (hold 102) (load 104)) (5 (skip-or-shift-left 0) (equality-transfer 7))
      (6 (skip-or-shift-left 0) (transfer 0)) (7 (stop 0) (skip-or-shift-left 0)))))

(defmacro fib-emit (cpu)
  "-> how many pairs the encoders gave (8 when none was refused)"
  `(+ ,@(mapcar (lambda (p)
                  (flet ((enc (x) `(,(univac1-encoder-name (first x)) 3 (univac1-addr-field ,(second x)))))
                    `(univac1-emit-pair ,cpu ,(first p) ,(enc (second p)) ,(enc (third p)))))
                *fib-pairs*)))

(defvar *cpu* (make-univac))
(declaim (type univac *cpu*))

(define-entry main "main" ()
  (let ((cpu *cpu*))
    ;; the words, each its address then its 12 codes
    (dotimes (k (floor (fib-n) 13))
      (dotimes (i 12) (u1-put cpu (aref *fib* (* 13 k)) i (aref *fib* (+ (* 13 k) 1 i)))))
    (univac1-reset cpu)
    (host-write-string "fib: ran ")
    (host-write-dec (univac1-run cpu 10000))
    (host-write-string (if (= (univac-exc cpu) +exc-stop+) ", stop" ", no stop"))
    (host-write-string ", (100) ")
    (dotimes (i 12) (host-write-dec (- (u1-get cpu 100 i) 3)))
    (host-newline)
    ;; the host role: the program again, from the run-time encoders, against the assembled words
    (dotimes (i 12) (u1-put cpu 100 i 3) (u1-put cpu 101 i 3) (u1-put cpu 102 i 3))
    (u1-put cpu 101 11 4)
    (let ((same 1) (pairs (fib-emit cpu)))
      (declare (type (unsigned-byte 8) same))
      (dotimes (k 8)
        (dotimes (i 12) (unless (= (u1-get cpu k i) (aref *fib* (+ (* 13 k) 1 i))) (setq same 0))))
      (univac1-reset cpu)
      (host-write-string "encoders: ")
      (host-write-dec pairs)
      (host-write-string (if (= same 1) " pairs, the same code, ran " " pairs, code differs, ran "))
      (host-write-dec (univac1-run cpu 10000))
      (host-write-string ", (100) ")
      (dotimes (i 12) (host-write-dec (- (u1-get cpu 100 i) 3)))
      (host-newline)))
  0)
