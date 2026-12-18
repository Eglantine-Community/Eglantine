;;;; i915.lisp - the Intel GPU host layer: gen 9's integer EU instructions on one 32-bit lane as tiles.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; As cuda.lisp is CUDA's and rdna.lisp RDNA's: a tile is one form of ISA.I915's DEFI915-SEM
;;;; (src/isa/i915/eusem.lisp), an EU instruction with its types and modifiers on one channel, its lane
;;;; kinds :u32 (a dword of a GRF) and :bool (a flag bit); its conditions written as the cover reads a
;;;; guest's (EXPLICIT-CONDITIONS). The price of a tile is the form's :cost,
;;;; Mesa's gen 9 issue cycles (eusem.lisp's header). The host table :i915-scalar is what grv's kinds are
;;;; planned on (grvrules.lisp, grvi915.lisp), and through them SPIR-V's operations (grvop.lisp).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(i915-tile i915-tiles i915-tile-cost i915-tile-emit))

  (defun i915-tile (s)
    "the tile of S, a form of ISA.I915:*I915-SEMS*"
    (destructuring-bind (name &key params rkind okinds body approx &allow-other-keys) s
      ;; a condition as the cover reads a guest's (EXPLICIT-CONDITIONS: (if (= (b2i TEST) 1) a b)); :approx a
      ;; form whose body is the meaning it approximates (MATH: grvrules.lisp's GRV-PLAN-OK-P)
      (list :op name :rkind rkind :params params :okinds okinds :body (canon (let-inline (explicit-conditions body)))
            :lanes 1 :approx approx)))

  (defvar *i915-tiles* nil)

  (defun i915-tiles ()
    "every Gen 9 scalar host EU form as a tile"
    (or *i915-tiles*
        (setq *i915-tiles*
              (mapcar #'i915-tile
                      (remove-if-not (lambda (s) (getf (rest s) :host)) (isa.i915::i915-sem-list))))))

  (defun i915-tile-cost (op kind)
    "the issue cycles of form OP (eusem.lisp)"
    (declare (ignore kind))
    (getf (rest (isa.i915::i915-sem op)) :cost))

  (defun i915-tile-emit (op)
    "(opcode cmod src1-negate src-type) of form OP: how euenc.lisp writes it"
    (getf (rest (isa.i915::i915-sem op)) :emit))

  (defun i915-leaf-p (expr kind leaves)
    (or (and (eq kind :u32) (or (member expr leaves) (integerp expr)))
        (and (eq kind :bool) (or (member expr leaves) (eql expr 0) (eql expr 1)))))

  (defun i915-operand-value (kind x)
    (if (eq kind :u32) `(wrap 32 ,x) x))

  (define-isel-host :i915-scalar
    :tiles i915-tiles :leaf-p i915-leaf-p :cost i915-tile-cost :operand i915-operand-value))
