;;;; a32x86p.lisp - AArch32 -> x86-64: every plan proved equal to the AArch32 semantics.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Delegates per-variant SAT proof to front.lisp's PROVE-GUEST-VARIANT across
;;;; A32, T32 and T16, and proves every conditional predicate plan (A32-COND-PLANS)
;;;; equal to (b2i (condition-holds c)) for every CPSR.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(prove-a32-variant prove-a32-x86 prove-a32-conds print-a32-x86-proofs))

  (defun prove-a32-variant (isa name variant)
    "-> (values status pinned-p) of VARIANT of instruction NAME of ISA"
    (let ((*trap-guests* (adjoin isa *trap-guests*)))
      (prove-guest-variant isa (isel-host :x86) name variant)))

  (defvar *a32-pinned* 0 "variants proved only under their own register numbers")

  (defun prove-a32-x86 (&optional (tilings (a32-x86-tilings)))
    "((name status microseconds) ...) for every variant of every AArch32
     instruction: NAME, or NAME/k for its k-th variant (k > 1)"
    (setq *a32-pinned* 0)
    (x86-tiles)                         ; built once, outside the times
    (let* ((each (worker-map (lambda (x)
                               (destructuring-bind (name isa . variants) x
                                 (let ((pinned 0))
                                   (list (loop for v in variants
                                               for k from 1
                                               collect (multiple-value-bind (r us)
                                                           (timed (multiple-value-bind (r pin)
                                                                      (prove-a32-variant isa name v)
                                                                    (when (and pin (eq (car r) :proved))
                                                                      (incf pinned))
                                                                    r))
                                                         (list (if (= k 1) name (format nil "~(~A~)/~D" name k))
                                                               r us)))
                                         pinned))))
                             tilings :what "the a32 plans' proofs" :name #'first))
           (rows (loop for e in each append (first e))))
      (setq *a32-pinned* (reduce #'+ each :key #'second))
      (when (some (lambda (r) (and (eq (car (second r)) :proved) (getf (cdr (second r)) :exact))) rows)
        (fexact-check))
      rows))

  (defun prove-a32-conds ()
    "((cond status microseconds) ...): each condition's plan (A32-COND-PLANS)
     proved equal to (b2i (condition-holds c)) for every CPSR"
    (let ((sl (guest-slots 'isa.a32::a32)))
      (loop for (c cost plan expr) in (a32-cond-plans)
            when plan
              collect (multiple-value-bind (r us)
                          (timed (with-isel-host ((isel-host :x86))
                                   (let ((*static-p* #'static-p)
                                         (*uwidth-leaf* (guest-uwidth-leaf-for 'isa.a32::a32 :slots sl))
                                         (*pure-fns* (guest-readers 'isa.a32::a32))
                                         (*prove-isa* 'isa.a32::a32))
                                     (prove-write '(:field cpsr 0 1) expr plan :host (isel-host :x86)
                                                  :fields '((pc . 32)) :slots sl
                                                  :assume t :isa 'isa.a32::a32))))
                        (list (format nil "cond ~D" c) r us)))))

  (defun print-a32-x86-proofs ()
    (prove-report "a32 conditions -> x86-64" (prove-a32-conds))
    (prove-report "a32 -> x86-64" (prove-a32-x86))
    (format t "a32 -> x86-64: ~D proved only under the variant's register numbers~%" *a32-pinned*)))
