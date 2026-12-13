;;;; fnan.lisp - a guest's NaN rule on a host's exact float tile, read from the guest's declared float mode.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; fexact.lisp covers a guest float operation whose NaN rule is the host's ("the first NaN operand
;;;; quieted", the PowerPC's) and whose invalid cases are written out before it, through the host's exact
;;;; tile: the host's value X, repaired where X is the host's indefinite NaN and no operand is a NaN. Here
;;;; the guest says its rule in its float mode (src/core/fmode.lisp, DEFFLOAT-MODE), and the repair follows
;;;; the declaration, not a pair:
;;;;
;;;;   - :nan-rule :snan-first (A64's FPProcessNaNs): the first signalling NaN quieted, else the first
;;;;     quiet NaN. It differs from the first operand's only where the first operand is a quiet NaN and the
;;;;     second a signalling one: then the second, quieted. The guest's NaN arm is
;;;;     (fquiet (if (fsnan-p a) a (if (fsnan-p b) b (if (fnan-p a) a b)))) under (or (fnan-p a) (fnan-p b));
;;;;   - :default-nan: the NaN of an invalid operation. A guest that leaves its invalid cases to the
;;;;     primitive (A64: FPAdd's infinity minus infinity is the primitive's default NaN) gives that NaN there,
;;;;     so the repair needs no invalid case written in the guest's value.
;;;;
;;;; The value: X where it is no indefinite NaN, else the operand that is X (a NaN operand quieted), else
;;;; the guest's default NaN (FP-NAN-RULE-VALUE), and the second operand quieted where the first is a quiet
;;;; NaN and the second a signalling one. Binary64 operations of one or two operands (the host's exact
;;;; tiles, HOST-EXACT-FP-INST). The prover checks each plan against the guest's semantics, as for
;;;; fexact.lisp's rules.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun fp-snan-first-arm-p (test nan ops)
    "are TEST and NAN the :snan-first rule of OPS (one or two binary64 operands)?"
    (let ((a (first ops)) (b (second ops)))
      (if b
          (and (equal (simp test) (simp `(if (fnan-p :f64 ,a) (fnan-p :f64 ,a) (fnan-p :f64 ,b))))
               (member (simp nan)
                       (let ((q `(fquiet :f64 (if (fsnan-p :f64 ,a) ,a (if (fsnan-p :f64 ,b) ,b (if (fnan-p :f64 ,a) ,a ,b))))))
                         (list (simp q) (simp `(wrap 64 ,q))))
                       :test #'equal)
               t)
          (and (equal (simp test) (simp `(fnan-p :f64 ,a)))
               (member (simp nan) (list (simp `(fquiet :f64 ,a)) (simp `(wrap 64 (fquiet :f64 ,a)))) :test #'equal)
               t))))

  (defun fp-mode-nan-alternatives (expr)
    "a guest's binary64 operation (if NAN-TEST NAN-ARM OP) whose float mode (*PROVE-ISA*'s, DEFFLOAT-MODE)
     declares the :snan-first NaN rule and a default NaN, as the host's exact tile value repaired (the
     header); nil for any other"
    (let* ((isa *prove-isa*)
           (rule (and isa (float-mode-key isa :nan-rule))))
      (when (and (eq rule :snan-first) (consp expr) (eq (car expr) 'if) (= (length expr) 4))
        (destructuring-bind (test nan tail) (cdr expr)
          (let ((ops (fp-guest-operands tail))
                (q (float-mode-default-nan isa :f64)))
            (when (and ops q (<= (length ops) 2) (fp-snan-first-arm-p test nan ops))
              (multiple-value-bind (x ind nan-order) (host-exact-fp-inst tail (third tail))
                (when x
                  (let ((v (fp-nan-rule-value (car tail) ops x ind nan-order q nil)))
                    (list (simp
                           (if (second ops)
                               (let ((a (first ops)) (b (second ops)))
                                 `(if (if (>= (logand ,a #x7FFFFFFFFFFFFFFF) #x7FF8000000000000)
                                          (if (> (logand ,b #x7FFFFFFFFFFFFFFF) #x7FF0000000000000)
                                              (< (logand ,b #x7FFFFFFFFFFFFFFF) #x7FF8000000000000)
                                              nil)
                                          nil)
                                      (logior ,b #x0008000000000000)
                                      ,v))
                               v)))))))))))))
