;;;; x86af.lisp - x86-64's AF on the PPU: the carry out of bit 3 of a wider addition, covered and proved.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; AF of ADD is (carry-out 4 dest src) on operands of 8 to 64 bits: the
;;;; carry out of their low 4 bits (src/core/bits.lisp). The rewrite
;;;; carry-out-compare (src/isel/tile.lisp) once gave (b2i (< (wrap 4 (+ a
;;;; b)) a)), true only for operands of 4 bits: with dest = #x10 and src = 0
;;;; it is 1, and AF is 0. Here each AF write of the ADD forms is covered on
;;;; the PPU (the ppc host table) and proved by SAT against the form's
;;;; semantics, with x86 as the ISA of the guest (src/isa/x86/state.lisp's
;;;; DEFISA). The old identity is refuted on 64-bit operands, the guard of
;;;; carry-out-compare (its :widths) keeps it off them, and
;;;; carry-out-compare-wide is proved for them.

(in-package :isel)

(let ((*print-pretty* nil) (h (isel-host :ppc)) (proved 0) (n 0))
  ;; the old identity, for 64-bit operands: refuted
  (format t "old carry-out-compare on 64-bit operands: ~(~A~)~%"
          (car (prove-same '(carry-out 4 a b) '(b2i (< (wrap 4 (+ a b)) a))
                           :fields '((a . 64) (b . 64)) :isa 'isa.x86::x86)))
  ;; carry-out-compare says the width it needs (:widths ((a w))): the cover does not apply it to a
  ;; 64-bit register, and applies it to a 4-bit value
  (let ((*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 64))))
    (format t "carry-out-compare applies to 64-bit operands: ~:[no~;yes~], to 4-bit ones: ~:[no~;yes~]~%"
            (member '(b2i (< (wrap 4 (+ (:reg a) (:reg b))) (:reg a))) (rewrites-of '(carry-out 4 (:reg a) (:reg b))) :test #'equal)
            (member '(b2i (< (wrap 4 (+ (wrap 4 (:reg a)) (:reg b))) (wrap 4 (:reg a))))
                    (rewrites-of '(carry-out 4 (wrap 4 (:reg a)) (:reg b))) :test #'equal)))
  ;; carry-out-compare-wide: the compare with a's low 4 bits, proved for 64-bit operands
  (format t "carry-out-compare-wide on 64-bit operands: ~(~A~)~%"
          (car (prove-same '(carry-out 4 a b) (sublis '((w . 4)) (fourth (find 'carry-out-compare-wide *rewrites* :key #'first)))
                           :fields '((a . 64) (b . 64)) :isa 'isa.x86::x86)))
  (dolist (name '(isa.x86::add.r/m8.r8 isa.x86::add.r/m16.r16 isa.x86::add.r/m32.r32 isa.x86::add.r/m64.r64))
    (let* ((f (isa.x86::find-x86-form name))
           (ops (isa.x86:x86f-operands f))
           ;; each operand a guest register numbered by its field, read at the operand's width
           (fields (mapcar (lambda (o) (cons (first o) 4)) ops))
           (env (mapcar (lambda (o) (let ((r (list :reg (first o))))
                                      (cons (first o) (if (< (fourth o) 64) `(wrap ,(fourth o) ,r) r))))
                        ops))
           (af (simp (cdr (assoc "AF" (symexec (isa.x86:x86f-body f) env)
                                 :key (lambda (k) (and (symbolp k) (symbol-name k))) :test #'equal))))
           (target '(:slot af 1)))
      (incf n)
      (with-isel-host (h)
        (let* ((*prove-isa* 'isa.x86::x86)
               (*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 64)))
               (plan (nth-value 1 (cover af :i64 fields (make-hash-table :test 'equal))))
               (r (and plan (prove-write target af plan :host h :fields fields :isa 'isa.x86::x86))))
          (when (eq (car r) :proved) (incf proved))
          (format t "~(~A~): af ~S~%  plan ~S~%  ~(~A~)~@[ ~S~]~%" name af plan (car r) (cdr r))))))
  (format t "AF of ADD on the PPU: ~D of ~D plans proved~%" proved n))
