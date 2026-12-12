;;;; model.lisp - Hexagon CPU models: each architecture version from the one description, chosen at build time.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One description serves every Hexagon version that QEMU's tables cover,
;;;; V5 to V85 [QEMUHEX] (tag_rev_info.c.inc, cpu-qom.h's HexagonVersion).
;;;; Each version is a model (core's defmodel, docs/norm.md topic 9) of the
;;;; family HEXAGON with two ISAs of one state (HEXAGON): the 32-bit words
;;;; (vNN) and the 16-bit duplex sub-instructions (vNN-sub, a sub-
;;;; instruction's group in bits 15-13 and its 13 bits), because a word whose
;;;; parse bits are 00 holds two of them (packet.lisp):
;;;;
;;;;   (defmodel v73 :family hexagon :isa (v73 v73-sub) :version 73 ...)
;;;;   (defisa v73 :width 32 :endian :little :state hexagon)
;;;;   (defisa v73-sub :width 16 :endian :little :state hexagon)
;;;;
;;;; A model has an instruction when its :version is at least the version
;;;; that adds it (gen/insns.lisp's :since, from tag_rev_info.c.inc) and
;;;; below the one that removes it (:removed; QEMU's table removes none).
;;;; DEFHEXINSN (defhex.lisp) instantiates each instruction once per model
;;;; that has it. What else differs between versions is a property, read in
;;;; a body with model-value:
;;;;
;;;;   :version    5 55 60 62 65 66 67 68 69 71 73 75 79 81 83 85
;;;;   :hvx        nil, or the HVX vector length in bytes of the model's
;;;;               default mode (64 or 128; hvx.lisp, README.md)
;;;;
;;;; Everything is chosen at transpile time: the generated C has one
;;;; function per model and instruction and tests no version at run time
;;;; (docs/design.md, "Zero cost").

(in-package :isa.hexagon)

(define-model-family hexagon)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun hexagon-models ()
    "the build's Hexagon CPU models, as keywords, in load order (excluding :role :cost models)"
    (loop for m in (family-models 'hexagon)
          unless (eq (model-prop m :role) :cost)
            collect (intern (symbol-name m) :keyword)))

  (defun hexagon-model-isa (m)
    "the 32-bit ISA of model M (:v73 -> V73)"
    (model-isa-of m (intern (symbol-name m) :isa.hexagon)))

  (defun hexagon-model-sub-isa (m)
    "the duplex sub-instruction ISA of model M (:v73 -> V73-SUB)"
    (model-isa-of m (intern (concatenate 'string (symbol-name m) "-SUB") :isa.hexagon)))

  (defun hex-sym (m suffix)
    "the symbol M-SUFFIX in ISA.HEXAGON: a model's own function (v73-step)"
    (intern (concatenate 'string (symbol-name m) "-" (symbol-name suffix)) :isa.hexagon)))

(defmacro with-hexagon-model ((m) &body body)
  "BODY with model M's 32-bit ISA (M a keyword) in scope"
  `(with-isa (,(hexagon-model-isa m)) ,@body))

;; define a model and its two ISAs (the model files)
(defmacro defhexmodel (name version &key doc (hvx nil) (features nil))
  (let ((sub (intern (concatenate 'string (symbol-name name) "-SUB") :isa.hexagon)))
    `(progn
       (defmodel ,name :family hexagon :isa (,name ,sub) :doc ,doc :version ,version :hvx ,hvx
         :features ,features)
       (defisa ,name :width 32 :endian :little :state hexagon
         :doc ,(format nil "Hexagon ~(~A~): the 32-bit words" name))
       (defisa ,sub :width 16 :endian :little :state hexagon
         :doc ,(format nil "Hexagon ~(~A~): the duplex sub-instructions" name)))))

;;; A model's own functions (as the SuperH's, src/isa/sh/model.lisp):
;;;
;;;   (defhexfn read-ctrl (n) body...)   V5-READ-CTRL, V73-READ-CTRL ...
;;;   (mcall read-ctrl n)                in a body: the model's own
;;;
;;; BODY runs with the model's 32-bit ISA in scope, in a block HEX-SEM
;;; that a raise leaves. Both are resolved at transpile time.

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *hex-fn-types* (make-hash-table :test #'equal) "a model function's result type, by name"))

;; NAME is a symbol, or (name type) with the type of its result (the
;; default: (unsigned-byte 32)); an argument is a symbol (32 bits) or
;; (name type)
(defmacro defhexfn (name-spec args &body body)
  (let ((decls (loop while (and (consp (car body)) (eq (caar body) 'declare)) collect (pop body)))
        (name (if (consp name-spec) (first name-spec) name-spec))
        (type (if (consp name-spec) (second name-spec) '(unsigned-byte 32))))
    (setf (gethash (symbol-name name) *hex-fn-types*) type)
    `(progn
       (eval-when (:compile-toplevel :load-toplevel :execute)
         (setf (gethash ,(symbol-name name) *hex-fn-types*) ',type))
       ,@(mapcar (lambda (m)
                   `(defun ,(hex-sym m name) (cpu ,@(mapcar (lambda (a) (if (consp a) (first a) a)) args))
                      (declare (type hexagon cpu)
                               ,@(loop for a in args
                                       collect (if (consp a)
                                                   `(type ,(second a) ,(first a))
                                                   `(type (unsigned-byte 32) ,a))))
                      ,@decls
                      (the ,type
                           (with-isa (,(hexagon-model-isa m))
                             (block hex-sem ,@body)))))
                 (hexagon-models))
       ',name)))

(defmacro mcall (name &rest args &environment env)
  `(the ,(gethash (symbol-name name) *hex-fn-types* '(unsigned-byte 32))
        (,(hex-sym (isa-model (isa-in-scope env `(mcall ,name))) name) cpu ,@args)))

;; the clause of CLAUSES whose key (a value or a list of values, t the
;; default) holds the model's property KEY: chosen at transpile time
(defmacro prop-case (key &rest clauses &environment env)
  (let* ((v (model-prop (isa-model (isa-in-scope env `(prop-case ,key))) key))
         (c (find-if (lambda (c) (or (eq (car c) t) (eql (car c) v)
                                     (and (consp (car c)) (member v (car c)))))
                     clauses)))
    (and c `(progn ,@(cdr c)))))

;; the model's version, as a constant (:version)
(defmacro hex-version (&environment env)
  (model-prop (isa-model (isa-in-scope env '(hex-version))) :version))
