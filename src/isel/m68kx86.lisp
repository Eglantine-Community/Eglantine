;;;; m68kx86.lisp - 68000 -> x86-64: the auto pair, every instruction searched, sampled and proved (autopair.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The Motorola 68000 (src/isa/m68k, model m68000) as a guest and x86-64
;;;; (src/isa/x86) as a host. Its plans are the auto pair's: no list, every
;;;; covering of the register results (D0-D7, A0-A7, NPC) and of the exact
;;;; 16-bit SR (CCR) update checked on samples and proved by SAT.
;;;;
;;;; The recompiler's block (src/rec/md.lisp) charges each native instruction
;;;; one bus cycle, its opcode fetch (+BUS-CLOCKS+), where the interpreter
;;;; charges each access it makes. So it takes the variants for which that is
;;;; the instruction's cost, read off each plan and the encoding
;;;; (M68K-X86-BLOCK-VARIANT-P): no memory read or write (an extension word is
;;;; a read of the instruction stream, an operand in memory a bus access), no
;;;; trap condition (the instruction would leave the block for the
;;;; interpreter after the block charged it), and an encoding in its first
;;;; opcode word. Another variant's guard does not hold, so the block ends
;;;; there and the interpreter runs it with its bus cycles.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(m68k-x86-tilings m68k-x86-block-variant-p prove-m68k-x86 print-m68k-x86 print-m68k-x86-proofs
            *m68k-x86-tilings*))

  (defvar *m68k-x86-tilings* nil "M68K-X86-TILINGS, once known (recplans.lisp keeps them)")

  (defun m68k-x86-one-unit-p (insn)
    "is INSN's encoding (its mask and fields) in the first unit of its ISA's word, the unit an instruction is
     aligned to (DEFCONTROL's :insn-align, else :insn-bytes)? A 68000 opcode of one word"
    (let* ((info (find-isa (insn-isa insn)))
           (bits (core::isa-word-bits info))
           (ctrl (core::find-control (insn-isa insn)))
           (unit (* 8 (or (getf ctrl :insn-align)
                          (let ((b (getf ctrl :insn-bytes))) (and (integerp b) b))
                          (ceiling bits 8))))
           (low (max 0 (- bits unit))))
      (and (zerop (ldb (byte low 0) (insn-mask insn)))
           (every (lambda (f) (>= (second f) low)) (insn-fields insn)))))

  (defun m68k-x86-reads-memory-p (plan)
    "does PLAN hold an operation on memory ((:mem FORM), the host's view of a guest access)?"
    (and (consp plan)
         (or (eq (car plan) :mem)
             (loop for y on plan thereis (m68k-x86-reads-memory-p (car y))))))

  (defun m68k-x86-block-variant-p (variant)
    "does VARIANT (cost guards writes assume) cost what md.lisp charges a native instruction (the header):
     it writes registers and state places only, reads no memory and has no trap condition?"
    (every (lambda (w)
             (and (member (caar w) '(:gpr :gpr-then :rf :slot :field))
                  (not (m68k-x86-reads-memory-p (cdr w)))))
           (third variant)))

  (defun m68k-x86-tilings ()
    "the recompiler's plans: the auto pair's (M68KX86-PLANS, below), each instruction encoded in one opcode
     word with its variants M68K-X86-BLOCK-VARIANT-P takes"
    (or *m68k-x86-tilings*
        (setq *m68k-x86-tilings*
              (loop for (name . variants) in (m68kx86-plans)
                    for kept = (and (m68k-x86-one-unit-p (find-insn 'isa.m68k::m68000 name))
                                    (remove-if-not #'m68k-x86-block-variant-p variants))
                    when kept collect (cons name kept)))))

  (defun prove-m68k-x86 (&optional (tilings (m68k-x86-tilings)))
    (prove-guest-tilings 'isa.m68k::m68000 (isel-host :x86) tilings))

  (defun print-m68k-x86 (&optional (samples 0))
    (print-guest-tilings 'isa.m68k::m68000 (isel-host :x86) (m68k-x86-tilings) :samples samples))

  (defun print-m68k-x86-proofs ()
    (print-guest-proofs "m68000 -> x86-64" 'isa.m68k::m68000 (isel-host :x86) (m68k-x86-tilings))))

;; the recompiler's plans with no list; a kit searches them ahead (cmake/pairplans.cmake)
(define-auto-pair "m68kx86" :guest isa.m68k::m68000 :host :x86 :var *m68kx86-auto*)
