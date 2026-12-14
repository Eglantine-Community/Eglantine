;;;; definsn.lisp - each DEFX86 form is the same instruction of its ISA's DEFINSN registry (src/isa/x86/defx86.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Step B of x86's move to DEFINSN: both registries side by side. For each mode loaded (x86-64, IA-32), every
;;;; form and the ISA's instruction of the same position: the same name and index, the instruction's word's low
;;;; 60 bits the form's encoding word, and its bytes (ISA-ENCODE-UNITS through the ISA's encoder) the
;;;; emitter's for the same operands (a register in each register role, 1 as the immediate). A form whose r/m
;;;; is memory only, or a moffs, takes no register operand: its encoding word is checked, not its bytes.

(in-package :isa.x86)

(defun definsn-emit (mode index reg rm vvvv imm)
  "the emitter's bytes of form INDEX of MODE"
  (let ((buf (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0)) (out nil))
    (dotimes (i (if (eq (x86-mode-key mode) :i386)
                    (funcall (find-symbol "I386-EMIT" :isa.i386) buf 0 index reg rm imm)
                    (x86-emit buf 0 index reg rm vvvv imm)))
      (push (aref buf i) out))
    (nreverse out)))

(defun definsn-register-only-p (f)
  (notany (lambda (o) (or (eq (second o) :moffs) (and (eq (second o) :rm) (eq (third o) 'mem))))
          (x86f-operands f)))

(dolist (entry (reverse *x86-modes*))
  (let* ((mode (cdr entry)) (isa (x86-mode-state mode)))
    (when (and (x86-mode-list mode) (gethash isa *isas*))
      (let ((forms (x86-form-list mode)) (insns (isa-insn-list isa)) (same 0) (emitted 0))
        (loop for f in forms for i in insns
              do (let* ((roles (mapcar #'second (x86f-operands f)))
                        (reg (if (member :reg roles) 1 0))
                        (rm (if (or (member :rm roles) (member :opreg roles)) 2 0))
                        (vvvv (if (member :vvvv roles) 3 0))
                        (imm (if (or (member :imm roles) (member :is4 roles)) 1 0))
                        (ok (and (eq (insn-name i) (x86f-name f)) (= (insn-index i) (x86f-index f))
                                 (= (ldb (byte 60 0) (insn-match i)) (x86f-enc f)))))
                   (when (and ok (definsn-register-only-p f))
                     (incf emitted)
                     (unless (equal (isa-encode-units isa (insn-name i) :reg reg :rm rm :vvvv vvvv :imm imm)
                                    (definsn-emit mode (x86f-index f) reg rm vvvv imm))
                       (setq ok nil)))
                   (if ok
                       (incf same)
                       (format t "DIFFERS ~(~A~): ~(~A~)~%" (x86-mode-key mode) (x86f-name f)))))
        (format t "~(~A~): ~D forms, ~D instructions; the same name, index and encoding word: ~D, the same bytes ~D~%"
                (x86-mode-key mode) (length forms) (length insns) same emitted)))))
