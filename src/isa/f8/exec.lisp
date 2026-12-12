;;;; exec.lisp - the F8 as a guest: per model the executor, decoder, step, run, reset and interrupt.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Per model M (DEFINE-F8-CPU), each with M's ISA in scope:
;;;;
;;;;   (M-execute cpu word)    the instruction WORD (opcode in bits 23-16), decoded
;;;;   (M-decode word)         its index, or -1
;;;;   (M-step cpu)            one instruction at PC0: its bytes, then the semantics
;;;;   (M-run cpu stop max)    steps until PC0 = STOP, an exception, or MAX steps
;;;;                           -> the steps that ran
;;;;   (M-reset cpu)           [F3850DS] table 3, RESET: "PC0 <- 0, PC1 <- PC0";
;;;;                           ICB <- 0 ("the interrupt control status bit is set
;;;;                           low", "Power on Detect")
;;;;   (M-interrupt cpu addr)  the acknowledge of an interrupt whose device gives
;;;;                           the address ADDR: when ICB = 1 and the last
;;;;                           instruction did not hold it, PC1 <- PC0, PC0 <-
;;;;                           ADDR and ICB <- 0 (table 3, INTRPT, "Interrupts")
;;;;                           -> 1, else 0. A machine calls it between steps
;;;;
;;;; The step reads only the bytes of the instruction (F8-INSN-LENGTH of the
;;;; opcode): a machine's bus can have effects on a read.

(in-package :isa.f8)

(defmacro define-f8-cpu (m)
  (let* ((isa (f8-model-isa m))
         (execute (f8-sym m 'execute)) (decode (f8-sym m 'decode)) (illegal (f8-sym m 'illegal))
         (step (f8-sym m 'step)) (run (f8-sym m 'run)) (reset (f8-sym m 'reset))
         (interrupt (f8-sym m 'interrupt)))
    `(progn
       (defun ,illegal (cpu insn)
         ,(format nil "an opcode with no row on ~(~A~)" m)
         (declare (type f8 cpu) (type (unsigned-byte 24) insn) (ignore insn))
         (with-isa (,isa) (raise :illegal :address (insn-pc)))
         nil)
       (define-executor ,execute ,isa :illegal ,illegal)
       (define-decoder ,decode ,isa)
       (defun ,step (cpu)
         (declare (type f8 cpu))
         (with-isa (,isa)
           (let* ((pc (insn-pc))
                  (op (mem 8 pc))
                  (n (f8-insn-length op))
                  (b1 (if (> n 1) (mem 8 (wrap 16 (+ pc 1))) 0))
                  (b2 (if (> n 2) (mem 8 (wrap 16 (+ pc 2))) 0)))
             (declare (type (unsigned-byte 8) op n b1 b2))
             (setf (f8-hold cpu) 0)
             (step-begin n)
             (,execute cpu (logior (ash op 16) (ash b1 8) b2))
             (when (= (f8-exc cpu) +exc-none+)
               (step-end))))
         nil)
       (defun ,run (cpu stop max)
         (declare (type f8 cpu) (type (unsigned-byte 16) stop) (type (unsigned-byte 64) max))
         (let ((k 0))
           (declare (type (unsigned-byte 64) k))
           (loop
             (when (or (= (f8-pc0 cpu) stop) (/= (f8-exc cpu) +exc-none+) (>= k max)) (return k))
             (,step cpu)
             (when (= (f8-exc cpu) +exc-none+) (setq k (+ k 1))))))
       (defun ,reset (cpu)
         (declare (type f8 cpu))
         (setf (f8-pc1 cpu) (f8-pc0 cpu)
               (f8-pc0 cpu) 0
               (f8-npc cpu) 0
               (f8-w cpu) (logand (f8-w cpu) #x0F)
               (f8-hold cpu) 0
               (f8-exc cpu) +exc-none+)
         nil)
       (defun ,interrupt (cpu addr)
         (declare (type f8 cpu) (type (unsigned-byte 16) addr))
         (if (and (= (bit-at (f8-w cpu) +w-icb+) 1) (= (f8-hold cpu) 0))
             (progn
               (setf (f8-pc1 cpu) (f8-pc0 cpu)
                     (f8-pc0 cpu) addr
                     (f8-npc cpu) addr
                     (f8-w cpu) (logand (f8-w cpu) #x0F))
               1)
             0)))))

(defmacro define-f8-cpus ()
  `(progn ,@(mapcar (lambda (m) `(define-f8-cpu ,m)) (f8-models))))
(define-f8-cpus)
