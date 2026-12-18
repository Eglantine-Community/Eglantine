;;;; a32h.lisp - test helpers for AArch32 -> x86-64 plan printing, sampling, and SAT proof reports.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(defvar *a32-x86-tilings* nil
  "A32-X86-TILINGS, once known (A32X86-PLANS or a32names.lisp)")

(defun a32-x86-tilings ()
  "the AArch32 -> x86-64 auto-pair plans, kept once in a run of ctil"
  (or *a32-x86-tilings* (setq *a32-x86-tilings* (a32x86-plans))))

(defun a32-x86-search (&optional names (shard 0) (shards 1) (strategy :best))
  "AArch32 -> x86-64 variants via the generic DEFINSN front (GUEST-SEARCH) across A32, T32 and T16"
  (let ((*trap-guests* (union *a32-isas* *trap-guests*))
        (out nil))
    (loop for isa in *a32-isas*
          for res = (guest-search isa (isel-host :x86) :names names :strategy strategy
                                  :seeds (guest-seeds isa) :part shard :parts shards)
          do (dolist (e res)
               (push (list* (first e) isa (cdr e)) out)))
    (nreverse out)))

(defun verify-a32 (isa name variant samples)
  "VERIFY-GUEST-VARIANT of VARIANT of instruction NAME of ISA on x86-64"
  (let ((*trap-guests* (adjoin isa *trap-guests*)))
    (verify-guest-variant isa (isel-host :x86) name variant samples)))

(defun print-a32-x86 (&optional (samples 0) names)
  "print the plans of NAMES, or of A32-X86-TILINGS (padding missing instructions across
   A32, T32 and T16 when printing the auto pair's full plans)"
  (let* ((ts (if names (a32-x86-search names) (a32-x86-tilings)))
         (padded (if (and (null names) *a32x86-auto* (eq ts (car *a32x86-auto*)))
                     (loop for isa in *a32-isas*
                           append (loop for i in (isa-insn-list isa)
                                        collect (or (find-if (lambda (x)
                                                               (and (eq (first x) (insn-name i))
                                                                    (eq (second x) isa)))
                                                             ts)
                                                    (list (insn-name i) isa))))
                     ts))
         (*print-pretty* nil))
    (format t "x86 tiles: ~D (cost model ~(~A~))~%" (length (x86-tiles)) *cost-cpu*)
    (flet ((show (x)
             (let ((*seed* (guest-sample-seed (first x))))
               (dolist (v (cddr x))
                 (destructuring-bind (cost guards writes assume) v
                   (declare (ignore assume))
                   (format t "~(~A~) [~D]" (first x) cost)
                   (loop with *prove-isa* = (second x)
                         for w in writes for steps in (writes-ssa writes #'write-kind)
                         do (format t " ~S:~{ ~S~}" (car w)
                                    (or steps (list (list :leaf (if (eq (car (cdr w)) :leaf)
                                                                    (second (cdr w))
                                                                    :shared))))))
                   (when guards (format t " when~{ ~S~}" guards))
                   (when (> samples 0)
                     (multiple-value-bind (ok n) (verify-a32 (second x) (first x) v samples)
                       (format t " verified ~D/~D" ok n)))
                   (terpri))))
             nil))
      (if (> samples 0)
          (worker-map #'show padded :what "the a32 plans' samples" :name #'first)
          (mapc #'show padded)))
    (dolist (isa *a32-isas*)
      (let ((mine (remove-if-not (lambda (x) (eq (second x) isa)) padded)))
        (format t "~(~A~): ~D instructions, ~D with native code~%"
                isa (length mine) (count-if #'cddr mine))))))

(defun prove-a32-variant (isa name variant)
  "-> (values status pinned-p) of VARIANT of instruction NAME of ISA"
  (let ((*trap-guests* (adjoin isa *trap-guests*)))
    (prove-guest-variant isa (isel-host :x86) name variant)))

(defvar *a32-pinned* 0 "variants proved only under their own register numbers")

(defun prove-a32-x86 (&optional (tilings (a32-x86-tilings)))
  "((name status microseconds) ...) for every variant of every AArch32
   instruction: NAME, or NAME/k for its k-th variant (k > 1)"
  (setq *a32-pinned* 0)
  (x86-tiles)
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
    (loop for (c cost plan expr) in (a32-cond-plans :x86)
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
  (format t "a32 -> x86-64: ~D proved only under the variant's register numbers~%" *a32-pinned*))
