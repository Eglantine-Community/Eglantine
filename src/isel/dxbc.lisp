;;;; dxbc.lisp - the DXBC SM 5.0/5.1 host layer: DXBC operations as tiles, for every guest.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Mirrors src/isel/spv.lisp: builds host tiles directly from DEFDXBC
;;;; semantics (ISA.DXBC:DXBC-INST-LIST / ISA.DXBC:DXBC-SEM-LAMBDA) on
;;;; scalar (:u32, :f32) and 4-lane vector types, priced by
;;;; DXBC-OP-COST-UNITS on core's GPU cost model. Defines the :dxbc-scalar
;;;; and :dxbc-int host tables and DXBC-FLOAT-HOST; grv's DXBC back end
;;;; (grvdxbc.lisp) reads its tiles.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(dxbc-lane-type dxbc-tile dxbc-int-ops dxbc-float-ops
            dxbc-int-tiles dxbc-scalar-int-tiles
            dxbc-float-tiles dxbc-scalar-float-tiles dxbc-tile-cost dxbc-scalar-tile-cost
            dxbc-operand-value *dxbc-float-rules* dxbc-float-body dxbc-float-leaf-p
            dxbc-float-host dxbc-scalar-float-host dxbc-op-lambda)))

(eval-when (:compile-toplevel :load-toplevel :execute)

  (pushnew "DXBC-VMAP" *vocabulary-macros* :test #'string=)

  (defun dxbc-lane-type (kind &optional (lanes 1))
    "The DXBC SM 5.0/5.1 type of lane KIND: scalar (LANES 1) or 4-lane vector.
     Every DXBC register component is 32 bits (:u32 or :f32)."
    (if (= lanes 1)
        (ecase kind (:u32 'isa.dxbc::u32) (:f32 'isa.dxbc::f32))
        (ecase kind (:u32 'isa.dxbc::v4u32) (:f32 'isa.dxbc::v4f32))))

  (defun dxbc-lambda-body (l lanes)
    (let ((form (car (last (cddr l)))))
      (if (= lanes 1)
          (values (second l) form)
          (lane-lambda form))))

  (defparameter *dxbc-float-rules*
    `((dxbc-precision (w n x) (isa.dxbc::dxbc-ulp w n x) x)
      (dxbc-inherited (w x) (isa.dxbc::dxbc-inexact w x) x)
      (dxbc-same-result (c x) (if c x x) x)
      (dxbc-square-root (x) (if (and (= (fsign :f32 x) 1) (not (fzero-p :f32 x))) (fdefault-nan :f32) (fsqrt :f32 :rne x))
       (fsqrt :f32 :rne x))
      (dxbc-nan-flushed (f x) (fnan-p f (fdaz f x)) (fnan-p f x))
      (dxbc-inf-flushed (f x) (finf-p f (fdaz f x)) (finf-p f x))
      (dxbc-log2-one (x) (if (= (feq :f32 x (fconst :f32 1.0)) 1) 0 (flog2 :f32 x)) (flog2 :f32 x)))
    "Normalization rules for DXBC float semantics, matching *SPV-FLOAT-RULES*.")

  (defun apply-dxbc-float-rules (x)
    (let ((x (if (and (consp x) (not (eq (car x) 'quote))) (mapcar #'apply-dxbc-float-rules x) x)))
      (dolist (r *dxbc-float-rules* x)
        (destructuring-bind (name vars pattern replacement) r
          (declare (ignore name))
          (let ((b (unify pattern x vars nil)))
            (unless (eq b :fail)
              (return (apply-dxbc-float-rules (sublis b replacement)))))))))

  (defun dxbc-float-body (op rtype ops fenv &optional (lanes 1))
    (let* ((l (isa.dxbc:dxbc-sem-lambda op rtype :ops ops :fenv fenv))
           (l (canon (apply-dxbc-float-rules (if (= lanes 1) (let-inline l) l)))))
      (multiple-value-bind (params body) (dxbc-lambda-body l lanes)
        (and params (values params (float-literals body))))))

  (defun dxbc-tile (op rkind okinds &key fenv (lanes 1) (ops (mapcar (lambda (k) (dxbc-lane-type k lanes)) okinds)))
    "Build a matcher tile from DEFDXBC semantics of OP."
    (multiple-value-bind (params body)
        (if fenv
            (dxbc-float-body op (dxbc-lane-type rkind lanes) ops fenv lanes)
            (dxbc-lambda-body (canon (let-inline (isa.dxbc:dxbc-sem-lambda op (dxbc-lane-type rkind lanes) :ops ops))) lanes))
      (and params (not (and fenv (mentions-p body '(undefined undefined-behavior))))
           (append (list :op op :rkind rkind :params params
                         :okinds (or okinds (mapcar (constantly rkind) params)) :body body)
                   (and (= lanes 1) (list :lanes 1))))))

  (defun dxbc-int-ops ()
    "Derive (op rkind okinds) specs for all DEFDXBC integer instructions."
    (let ((out nil))
      (dolist (inst (isa.dxbc:dxbc-inst-list))
        (let ((sem (isa.dxbc::dxbci-sem inst))
              (cls (isa.dxbc::dxbci-class inst)))
          (when (and sem (null (isa.dxbc::dxbcs-expander sem))
                     (not (string= cls "Conversion")))
            (let ((cl (assoc :int (isa.dxbc::dxbcs-clauses sem))))
              (when (and cl (eq (third cl) t))
                (let ((n (length (isa.dxbc::dxbcs-params sem))))
                  (push (list (isa.dxbc::dxbci-name inst) :u32
                              (make-list n :initial-element :u32))
                        out)))))))
      (sort out #'string< :key #'first)))

  (defun dxbc-op-lambda (op rkind okinds)
    "the DXBC operation OP at RKIND, OKINDS as a lambda in core's vocabulary: a float one's (a float operand or
     result) in the IEEE environment grv's back ends declare (DXBC-FLOAT-BODY), as a guest's (grvop.lisp)"
    (if (or (eq rkind :f32) (member :f32 okinds))
        (multiple-value-bind (params body) (dxbc-float-body op rkind okinds '(:denorm :preserve :nan :preserve) 1)
          (and params `(lambda ,params ,body)))
        (isa.dxbc:dxbc-sem-lambda op (dxbc-lane-type rkind 1) :ops (mapcar (lambda (k) (dxbc-lane-type k 1)) okinds))))

  (defun dxbc-float-ops ()
    "Derive (op rkind okinds) specs for all DEFDXBC scalar/lane-wise float instructions."
    (let ((out nil))
      (dolist (inst (isa.dxbc:dxbc-inst-list))
        (let ((sem (isa.dxbc::dxbci-sem inst))
              (cls (isa.dxbc::dxbci-class inst))
              (name (isa.dxbc::dxbci-name inst)))
          (when (and sem (null (isa.dxbc::dxbcs-expander sem))
                     (not (string= cls "Conversion"))
                     (not (member name '("dp2" "dp3" "dp4") :test #'string=)))
            (let ((cl (assoc :float (isa.dxbc::dxbcs-clauses sem))))
              (when (and cl (eq (third cl) t))
                (let* ((n (length (isa.dxbc::dxbcs-params sem)))
                       (rkind (if (string= cls "Comparison") :u32 :f32))
                       (okinds (if (string= name "movc")
                                   '(:u32 :f32 :f32)
                                   (make-list n :initial-element :f32))))
                  (push (list name rkind okinds) out)))))))
      (sort out #'string< :key #'first)))

  (defun dxbc-modifier-tiles (fenv lanes)
    "Source operand modifier variants (:neg / :abs on add and mov) derived from add/mov semantics."
    (let* ((add-tl (dxbc-tile "add" :f32 '(:f32 :f32) :fenv fenv :lanes lanes))
           (mov-tl (dxbc-tile "mov" :f32 '(:f32) :fenv fenv :lanes lanes))
           (out nil))
      (when add-tl
        (let* ((ps (getf add-tl :params))
               (body (canon (float-literals `(fsub :f32 :rne ,(first ps) ,(second ps))))))
          (push (append (list :op "fsub" :rkind :f32 :params ps :okinds '(:f32 :f32) :body body)
                        (and (= lanes 1) (list :lanes 1)))
                out)))
      (when mov-tl
        (let* ((ps (getf mov-tl :params))
               (p (first ps)))
          (push (append (list :op "fneg" :rkind :f32 :params ps :okinds '(:f32)
                              :body (canon (float-literals `(fneg :f32 ,p))))
                        (and (= lanes 1) (list :lanes 1)))
                out)
          (push (append (list :op "fabs" :rkind :f32 :params ps :okinds '(:f32)
                              :body (canon (float-literals `(fabs :f32 ,p))))
                        (and (= lanes 1) (list :lanes 1)))
                out)))
      (nreverse out)))

  (defvar *dxbc-scalar-int-tiles* nil)
  (defvar *dxbc-int-tiles* nil)
  (defvar *dxbc-scalar-float-tiles* nil)
  (defvar *dxbc-float-tiles* nil)

  (defun dxbc-scalar-int-tiles ()
    (or *dxbc-scalar-int-tiles*
        (setq *dxbc-scalar-int-tiles*
              (remove nil (mapcar (lambda (s) (dxbc-tile (first s) (second s) (third s) :lanes 1))
                                  (dxbc-int-ops))))))

  (defun dxbc-int-tiles ()
    (or *dxbc-int-tiles*
        (setq *dxbc-int-tiles*
              (remove nil (mapcar (lambda (s) (dxbc-tile (first s) (second s) (third s) :lanes 4))
                                  (dxbc-int-ops))))))

  (defun dxbc-scalar-float-tiles (fenv)
    (or (cdr (assoc fenv *dxbc-scalar-float-tiles* :test #'equal))
        (let ((tiles (append
                      (remove nil
                              (mapcar (lambda (s)
                                        (dxbc-tile (first s) (second s) (third s) :fenv fenv :lanes 1))
                                      (dxbc-float-ops)))
                      (dxbc-modifier-tiles fenv 1))))
          (push (cons fenv tiles) *dxbc-scalar-float-tiles*)
          tiles)))

  (defun dxbc-float-tiles (fenv)
    (or (cdr (assoc fenv *dxbc-float-tiles* :test #'equal))
        (let ((tiles (append
                      (remove nil
                              (mapcar (lambda (s)
                                        (dxbc-tile (first s) (second s) (third s) :fenv fenv :lanes 4))
                                      (dxbc-float-ops)))
                      (dxbc-modifier-tiles fenv 4))))
          (push (cons fenv tiles) *dxbc-float-tiles*)
          tiles)))

  (defun dxbc-scalar-tile-cost (op kind)
    (let* ((base (cond ((string= op "fsub") "add")
                       ((member op '("fneg" "fabs") :test #'equal) "mov")
                       (t op)))
           (f (find-symbol "DXBC-OP-COST-UNITS" :isa.dxbc)))
      (if (and f (fboundp f))
          (or (funcall f base (dxbc-lane-type kind 1)) 1000000)
          1)))

  (defun dxbc-tile-cost (op kind)
    (let* ((base (cond ((string= op "fsub") "add")
                       ((member op '("fneg" "fabs") :test #'equal) "mov")
                       (t op)))
           (f (find-symbol "DXBC-OP-COST-UNITS" :isa.dxbc)))
      (if (and f (fboundp f))
          (or (funcall f base (dxbc-lane-type kind 4)) 1000000)
          1)))

  (defun dxbc-operand-value (kind x)
    (declare (ignore kind))
    `(wrap 32 ,x))

  (defun dxbc-float-leaf-p (expr kind leaves)
    (or (and (eq kind :f32) (or (member expr leaves) (integerp expr)))
        (and (eq kind :u32) (or (member expr leaves) (integerp expr)))))

  (defun dxbc-scalar-leaf-p (expr kind leaves)
    (declare (ignore kind))
    (or (member expr leaves) (integerp expr)))

  (define-isel-host :dxbc-scalar
    :tiles dxbc-scalar-int-tiles :leaf-p dxbc-scalar-leaf-p
    :cost dxbc-scalar-tile-cost :operand dxbc-operand-value)

  (define-isel-host :dxbc-int
    :tiles dxbc-int-tiles :cost dxbc-tile-cost :operand dxbc-operand-value)

  (defun dxbc-scalar-float-host (fenv)
    (list :tiles (lambda () (dxbc-scalar-float-tiles fenv))
          :leaf-p #'dxbc-float-leaf-p
          :cost #'dxbc-scalar-tile-cost
          :operand #'dxbc-operand-value))

  (defun dxbc-float-host (fenv)
    (list :tiles (lambda () (dxbc-float-tiles fenv))
          :leaf-p #'dxbc-float-leaf-p
          :cost #'dxbc-tile-cost
          :operand #'dxbc-operand-value)))
