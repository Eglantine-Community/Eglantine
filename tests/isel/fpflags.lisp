;;;; fpflags.lisp - an IEEE operation's flags word: x86-64's flag tiles, the prover's facts, the spelling of a guest's.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; src/isel/x86flags.lisp reads MXCSR after each scalar float form from its description; src/isel/fpflags.lisp
;;;; gives the prover a flags word as a function of its operation and operands whose invalid, divide by zero,
;;;; overflow and inexact flags do not depend on when tininess is detected, and the cover a guest's flags word
;;;; as the host's flag tile, its flags moved to core's places. Printed: the operations with a flag tile and
;;;; where MXCSR keeps each flag; the prover's answers on the facts (the four flags equal across tininess, the
;;;; whole words not proved: one reading's underflow is not the other's); each flags word of a guest that
;;;; detects tininess after rounding against its spelling from a flag tile, and of one that detects it before
;;;; rounding, whose underflow is its own test, its other four flags against the tile's.

(in-package :isel)

(let ((tiles (x86-flag-tiles)))
  (format t "flag tiles of:~{ ~(~A~)~}~%"
          (sort (remove-duplicates (mapcar (lambda (tl) (format nil "~{~A~^ ~}" (getf tl :flags-of))) tiles) :test #'string=)
                #'string<))
  (format t "core's flag bits at MXCSR's: ~S, tininess ~(~S~)~%" (x86-flag-layout) (getf (first tiles) :tininess))
  (let ((*print-pretty* nil))
    (dolist (q (list (list "invalid, divide by zero, overflow and inexact, before = after rounding"
                           '(logand (fflags fadd :f64 :rne (:reg a) (:reg b) :tiny :before) 23)
                           '(logand (fflags fadd :f64 :rne (:reg a) (:reg b) :tiny :after) 23))
                     (list "the whole word, before = after rounding"
                           '(fflags fmul :f64 :rne (:reg a) (:reg b) :tiny :before)
                           '(fflags fmul :f64 :rne (:reg a) (:reg b) :tiny :after))
                     (list "the same operation of other operands"
                           '(logand (fflags fadd :f64 :rne (:reg a) (:reg b)) 23)
                           '(logand (fflags fadd :f64 :rne (:reg a) (:reg c)) 23))))
      (format t "~A: ~(~A~)~%" (first q) (first (prove-same (second q) (third q)))))
    (let ((*tile-source* (lambda () tiles)))
      (dolist (op '((fadd :f64 :rne a b) (fsub :f64 :rne a b) (fmul :f64 :rne a b) (fdiv :f64 :rne a b) (fsqrt :f64 :rne a)
                    (ffma :f64 :rne a b c) (fadd :f32 :rne (wrap 32 a) (wrap 32 b)) (fsqrt :f32 :rne (wrap 32 a))))
        (let ((args (mapcar (lambda (x) (subst '(:reg a) 'a (subst '(:reg b) 'b (subst '(:reg c) 'c x)))) (nthcdr 3 op))))
          (dolist (tiny '(:after :before))
            (let* ((g `(fflags ,@(subseq op 0 3) ,@args :tiny ,tiny))
                   (alt (first (fp-flag-word-alternatives g))))
              (format t "~(~A ~A~) tiny ~(~A~): ~A~%" (first op) (second op) tiny
                      (cond ((null alt) "no flag tile")
                            (t (format nil "~:[the tile's five flags~;the tile's four flags and the guest's underflow test~], ~(~A~)"
                                       (let ((z (car (last alt)))) (and (consp z) (eq (car z) 'if)))
                                       (first (if (eq tiny :after)
                                                  (prove-same g alt)
                                                  (prove-same `(logand ,g 23) `(logand ,alt 23)))))))))))))))

;; A host with no directed rounding (x86's scalar float tiles and flag tiles without the forms of {rd-sae},
;; {ru-sae} and {rz-sae}, as x86-64-v3 has them): no choice from the directed results, and the guest's
;; underflow test before rounding from the result, its flag tile's inexact and, for a product or a quotient,
;; a residual (src/isel/fpflags.lisp's FP-FLAG-RESIDUAL-ALTERNATIVES), proved; then the whole flags word with
;; it, against the guest's
(let* ((directed '(:rup :rdn :rtz :rna))
       (tiles (remove-if (lambda (tl)
                           (labels ((has (x) (cond ((member x directed) t)
                                                   ((consp x) (or (has (car x)) (has (cdr x))))
                                                   (t nil))))
                             (has (getf tl :body))))
                         (append (x86-scalar-gpr-tiles) (x86-flag-tiles))))
       (*tile-source* (lambda () tiles))
       (*print-pretty* nil))
  (dolist (op '((fadd :f64 :rne a b) (fsub :f64 :rne a b) (fmul :f64 :rne a b) (fdiv :f64 :rne a b) (fsqrt :f64 :rne a)
                (fadd :f32 :rne (wrap 32 a) (wrap 32 b)) (fmul :f32 :rne (wrap 32 a) (wrap 32 b))
                (fdiv :f32 :rne (wrap 32 a) (wrap 32 b)) (fsqrt :f32 :rne (wrap 32 a))))
    (let* ((args (mapcar (lambda (x) (subst '(:reg a) 'a (subst '(:reg b) 'b x))) (nthcdr 3 op)))
           (g `(fflags ,@(subseq op 0 3) ,@args :tiny :before))
           (test `(if (/= (logand ,g 8) 0) 8 0))
           (alt (first (fp-flag-residual-alternatives test)))
           (word (first (fp-flag-word-alternatives g))))
      (format t "~(~A ~A~) underflow, no directed tiles: ~:[a~;no~] directed choice, ~A~%" (first op) (second op)
              (null (fp-flag-alternatives test))
              (if (null alt)
                  "no choice"
                  (format nil "from the result~:[~; and a residual~]: ~(~A~), the word ~(~A~)"
                          (labels ((fma-p (x) (and (consp x) (or (eq (car x) 'ffma) (fma-p (car x)) (fma-p (cdr x)))))) (fma-p alt)) (first (prove-same test alt))
                          (first (prove-same g (subst alt test word :test #'equal))))))))
  ;; a wrong plan is not proved: a product's choice without its clause at the least normal (the prover's
  ;; model differs; its counterexample, a product at the least normal, is not one a run of samples finds)
  (let* ((test '(if (/= (logand (fflags fmul :f64 :rne (:reg a) (:reg b) :tiny :before) 8) 0) 8 0))
         (wrong (first (fp-flag-residual-alternatives test :edge nil)))
         (r (first (prove-same test wrong))))
    (format t "fmul f64 underflow without the clause at the least normal: ~:[not proved~;proved~], ~(~A~)~%"
            (eq r :proved) r)))
