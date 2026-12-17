;;;; analysis.lisp - generic analyses of a description that a selection calls, its own analysis given as functions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The parts of a width analysis that belong to no pair and no ISA: the bits a register of a file holds
;;;; (FILE-VALUE-WIDTH), the registers narrower than their places (NARROW-REGISTERS), an invariant that every
;;;; instruction's writes keep (WRITES-KEEP-WIDTHS-P). The analysis of a value itself (its width) is the
;;;; caller's (isel's UWIDTH): each function here takes it as an argument, so that core loads first and names
;;;; no ISA.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun file-value-width (isa f)
    "the bits a register of file F of ISA holds as every write gives it (DEFREGS: set-reg's value is already of
     the file's width): its width, a model's form ((model-value :xlen)) resolved for ISA's model; its slot's
     storage when the width is no number"
    (let* ((wf (rf-width f))
           (m (and (consp wf) (eq (car wf) 'model-value) (isa-model isa nil)))
           (w (if m (getf (find-model m) (second wf)) wf)))
      (if (integerp w) w (rf-storage f))))

  (defun narrow-registers (isa)
    "((file . width) ...): ISA's GPR file and its registers of a file of one (DEFREGS) whose width
     (FILE-VALUE-WIDTH) is below their :storage (32 bits in places of 64)"
    (loop for f in (find-regs isa nil)
          for w = (and (rf-storage f) (or (eq (rf-role f) :gpr) (null (rf-count f))) (file-value-width isa f))
          when (and (integerp w) (< w (rf-storage f)))
            collect (cons f w)))

  (defun writes-keep-widths-p (insns within limit width)
    "true when each write (place . value) of each of INSNS to a place that LIMIT bounds (place -> bits, or nil)
     has a value of at most that many bits (WIDTH: value -> bits, or nil; a value :unknown has none): an
     induction over the instructions, which holds for all of them or for none. WITHIN (insn fn) calls FN on
     INSN's writes in INSN's context (its fields' widths), and returns what FN returns"
    (dolist (i insns t)
      (unless (funcall within i
                       (lambda (writes)
                         (every (lambda (x)
                                  (let ((l (funcall limit (car x))))
                                    (or (null l)
                                        (let ((u (and (not (eq (cdr x) :unknown)) (funcall width (cdr x)))))
                                          (and u (<= u l))))))
                                writes)))
        (return nil))))
)
