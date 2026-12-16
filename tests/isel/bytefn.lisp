;;;; bytefn.lisp - a sign-bit count as a leading-zero count, and a byte function as two nibble lookups (src/isel/bytefn.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;;  1. NIBBLE-SPLIT of byte functions: population count a sum, bit reversal one too (its nibbles' bits
;;;;     apart), the leading and trailing zero counts minima, the sign-bit count none over every byte but a
;;;;     minimum over those of top bit 0 (it is sign-symmetric), a square none;
;;;;  2. CLS-ALTERNATIVES proved equal to the sign-bit count at 8, 16, 32 and 64 bits (PROVE-SAME);
;;;;  3. the x86-64 covers of A64's CNT, RBIT, CLZ and CLS lanes and of a 32- and 64-bit CLS (the build CPU of
;;;;     the tests has no VPOPCNTB, GF2P8AFFINEQB or CLS): their forms, each plan proved. The CLZ of words
;;;;     stays VPLZCNTD (AVX-512CD): the nibble lookups are tried only where no lane tile covers a byte map.

(in-package :isel)

;; 1. the splits
(flet ((table (fn) (loop for x below 256 collect (logand (funcall fn x) 255)))
       (cls8 (x) (let ((v (if (logbitp 7 x) (logxor x 255) x))) (- 7 (integer-length v)))))
  (dolist (c (list (list "population count" #'logcount)
                   (list "bit reversal" (lambda (x) (loop for i below 8 sum (if (logbitp i x) (ash 1 (- 7 i)) 0))))
                   (list "leading zeros" (lambda (x) (- 8 (integer-length x))))
                   (list "trailing zeros" (lambda (x) (if (= x 0) 8 (1- (integer-length (logand x (- x)))))))
                   (list "sign bits" #'cls8)
                   (list "square" (lambda (x) (* x x)))))
    (let* ((tb (table (second c))) (split (nibble-split tb)))
      (format t "~A: ~(~S~)~@[, sign-symmetric: ~(~S~) over the top bit clear~]~%" (first c) (and split (first split))
              (and (null split) (nibble-sign-symmetric-p tb) (list (first (nibble-split tb :highs 8))))))))

;; 2. the sign-bit count as a leading-zero count
(let ((*print-pretty* nil) (r '(:reg 1)))
  (dolist (w '(8 16 32 64))
    (let* ((e `(wrap ,w (cls ,w (wrap ,w ,r)))) (alt (first (cls-alternatives e))))
      (format t "cls ~D: ~(~A~)~%" w (car (prove-same e alt :reg-width 64))))))

;; 3. the x86-64 covers, each proved
(defun bf-cover (name e kind)
  (with-isel-host ((isel-host :x86))
    (let ((*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) (if (eq kind :v128) 128 64))))
          (*print-pretty* nil))
      (multiple-value-bind (c p) (cover (simp e) kind '((:reg 1)) (make-hash-table :test 'equal))
        (if (null c)
            (format t "~A: no cover~%" name)
            (let* ((ssa (first (writes-ssa (list (cons (list kind) p)) (lambda (x) (declare (ignore x)) kind))))
                   (h (catch 'unprovable (host-plan-expr p (isel-host :x86))))
                   (w (if (eq kind :v128) 128 64)))
              (format t "~A: ~(~{~A~^ ~}~); ~(~A~)~%" name
                      (mapcar (lambda (o) (isa.x86::x86-mnemonic (isa.x86:find-x86-form (second o)))) ssa)
                      (if (and (consp h) (eq (car h) :unsupported))
                          h
                          (car (prove-same (simp e) `(wrap ,w ,h) :reg-width w))))))))))
(with-isel-host ((isel-host :x86))
  (format t "the byte lookup tile: ~(~A~)~%" (isa.x86::x86-mnemonic (isa.x86:find-x86-form (getf (x86-byte-lookup-tile) :op)))))
(let ((r '(:reg 1)))
  (bf-cover "cnt of 16 bytes" `(vmap 8 (lambda (x) (wrap 8 (popcnt 8 x))) ,r) :v128)
  (bf-cover "rbit of 16 bytes" `(vmap 8 (lambda (x) (wrap 8 (bitrev 8 x))) ,r) :v128)
  (bf-cover "clz of 16 bytes" `(vmap 8 (lambda (x) (wrap 8 (clz 8 x))) ,r) :v128)
  (bf-cover "clz of 4 words" `(vmap 32 (lambda (x) (wrap 32 (clz 32 x))) ,r) :v128)
  (bf-cover "cls of 16 bytes" `(vmap 8 (lambda (x) (wrap 8 (cls 8 x))) ,r) :v128)
  (bf-cover "cls of 4 words" `(vmap 32 (lambda (x) (wrap 32 (cls 32 x))) ,r) :v128)
  (bf-cover "cls of a word" `(wrap 32 (cls 32 (wrap 32 ,r))) :i64)
  (bf-cover "cls of a doubleword" `(wrap 64 (cls 64 ,r)) :i64))
