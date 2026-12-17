;; SPDX-License-Identifier: GPL-3.0-or-later
;; a 32-bit lane map computed through binary64 (X86-VEC-WIDENED-COVER): each operand's lanes in 64-bit lanes,
;; the body there, the results packed again. The halves were lanes 0-1 and 2-3, each a byte gather (PSHUFB
;; with a control from the constant pool) of each operand and two more and an or to pack: 7 forms for two
;; operands. The even lanes and the odd ones (VEC-EVEN-ODD-PLAN) are a mask and a shift of each operand,
;; and a shift and an or to pack: 6 forms, one constant. The cheaper is taken; a body that may be wider than
;; 32 bits, or whose width is not written out in its form (a wrap, a mask, a field ...), keeps the gathers
(in-package :isel)
(defun wd-cover (name e)
  (with-isel-host ((isel-host :x86))
    (let ((*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 128)))
          (*print-pretty* nil) (*print-right-margin* 200))
      (multiple-value-bind (c p) (cover (simp e) :v128 '((:reg a) (:reg b)) (make-hash-table :test 'equal))
        (if (null c)
            (format t "~A: no cover~%" name)
            (let ((ssa (first (writes-ssa (list (cons '(:v128) p)) (lambda (x) (declare (ignore x)) :v128)))))
              (format t "~A: ~D forms, cost ~D; byte gathers ~D~%" name (length ssa) c
                      (count-if (lambda (o) (search "PSHUFB" (symbol-name (second o)))) ssa))
              (format t "  the last forms:~%")
              (dolist (o (nthcdr (max 0 (- (length ssa) 3)) ssa)) (format t "  ~S~%" o))))))))
;; the high word of the product of two words read as the high halves of doubles, and the product of two
;; singles through doubles, each spelled field by field (isel_lanefields)
(wd-cover "a product's high word through binary64"
          '(vmap 32 (lambda (a b) (bit-field (fmul :f64 :rne (ash a 32) (ash b 32)) 32 32)) (:reg a) (:reg b)))
(flet ((unpack (x)
         `(if (= (bit-field ,x 23 8) 0) (ash (bit-at ,x 31) 63)
              (logior (ash (bit-at ,x 31) 63) (ash (+ (bit-field ,x 23 8) 896) 52) (ash (bit-field ,x 0 23) 29))))
       (pack (r)
         (let ((s `(ash (bit-at ,r 63) 31)) (e `(bit-field ,r 52 11)))
           `(if (> ,e 1151) (logior ,s 2139095039)
                (if (< ,e 897) ,s (logior ,s (ash (- ,e 896) 23) (bit-field ,r 29 23)))))))
  (wd-cover "a product of singles through doubles"
            `(vmap 32 (lambda (a b) ,(pack `(fmul :f64 :rne ,(unpack 'a) ,(unpack 'b)))) (:reg a) (:reg b))))
;; the plans the cover takes the even and odd lanes apart with, and packs them with
(let ((x '(:reg %wide-x)) (y '(:reg %wide-y)) (*print-pretty* nil))
  (with-isel-host ((isel-host :x86))
    (format t "even lanes: ~S~%odd lanes: ~S~%packed: ~S~%"
            (vec-whole-plan `(vmap 64 (lambda (q) (logand q 4294967295)) ,x) (list (cons x '(:leaf (:reg a)))))
            (vec-whole-plan `(vmap 64 (lambda (q) (ash q -32)) ,x) (list (cons x '(:leaf (:reg a)))))
            (vec-whole-plan `(logior ,x (vmap 64 (lambda (q) (wrap 64 (ash q 32))) ,y))
                            (list (cons x '(:leaf (:reg a))) (cons y '(:leaf (:reg b))))))))
