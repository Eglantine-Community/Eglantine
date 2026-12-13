;;;; exec.lisp - the UNIVAC 1219 as a guest: per model the executor, the decoder, the time of an instruction, the step and the run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; For each model M (the one model is u1219, so the names are U1219-...):
;;;;
;;;;   (M-execute cpu insn)  run the 18-bit word INSN
;;;;   (M-decode insn)       its instruction's index in M, or -1
;;;;   (M-insn-us insn)      its execution time in microseconds ([PX3943]
;;;;                         Tables 1.2-2 to 1.2-15, ops.lisp; SF adds the
;;;;                         time of its shifts itself, sem.lisp)
;;;;   (M-step cpu)          one instruction: the word at P, npc = P + 1, the
;;;;                         body, the time to us, the comparison designator
;;;;                         cleared unless the instruction is a compare
;;;;                         (02, 03, 06, 07) or a jump 60 to 67 ([PX3943]
;;;;                         1.2-4d.4c: "cleared by the execution of any
;;;;                         instruction other than ... 60-67"), P <- npc,
;;;;                         then a key typed to the teletype's input buffer
;;;;                         (io.lisp). Nothing when the computer is stopped
;;;;                         or an exception waits.
;;;;   (M-run cpu max)       steps until a STOP stops the computer, an
;;;;                         exception, or MAX steps -> the steps run
;;;;   (M-start cpu p)       P = p, the computer running, no exception
;;;;   (M-set-keys cpu stop skip)  the console's stop keys and skip keys
;;;;                         (bits 4-0 each)
;;;;
;;;; The time is the oracle's count ([U1219-SE] emulator.rs: the time of
;;;; each instruction run, from instruction.rs microseconds()), with
;;;; [PX3943]'s times where the two differ (README.md, "The time").
;;;;
;;;; An illegal code ([PX3943] Table 1.2-15: 00, 01, 77, 50:00, 50:77;
;;;; [PX5010]'s "Not Used" codes) is the fault interrupt: the next
;;;; instruction from address 0 (or 0500, by the AUTO RECOVERY switch),
;;;; in the interrupt mode. Interrupts are not described: the step leaves
;;;; the exception :illegal and P at the code, the time not counted.

(in-package :isa.u1219)

(defun u1219-illegal (cpu insn)
  (declare (type u1219 cpu))
  (setf (u1219-exc cpu) +exc-fault+ (u1219-bad cpu) insn (u1219-npc cpu) (u1219-pc cpu))
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun u1219-time-cases (isa)
    "the CASE clauses of ISA's time: ((indices) time) for each time, the shifts (:shift) apart"
    (let ((groups nil))
      (dolist (i (isa-insn-list isa))
        (let* ((tm (u1219-time-of (insn-name i))) (key (if (eq tm :sf) 4 tm)) (g (assoc key groups)))
          (if g (push (insn-index i) (cdr g)) (push (list key (insn-index i)) groups))))
      (loop for (tm . idx) in groups
            collect `(,(reverse idx) ,(if (eq tm :shift) '(if (= k 0) 2 (+ 4 (* 2 (floor k 4)))) tm)))))

  (defun u1219-cpu-forms (m)
    (let ((isa (u1219-model-isa m)))
      `((define-executor ,(u1219-sym isa "EXECUTE") ,isa :illegal u1219-illegal)
        (define-decoder ,(u1219-sym isa "DECODE") ,isa)
        (defun ,(u1219-sym isa "INSN-US") (insn)
          "the execution time of INSN in microseconds; 2 for an illegal code"
          (declare (type (unsigned-byte 32) insn))
          (let ((k (wrap 6 insn)))
            (declare (type (unsigned-byte 32) k) (ignorable k))
            (the (unsigned-byte 32)
                 (case (,(u1219-sym isa "DECODE") insn)
                   ,@(u1219-time-cases isa)
                   (t 2)))))
        (defun ,(u1219-sym isa "STEP") (cpu)
          (declare (type u1219 cpu))
          (with-isa (,isa)
            (when (and (= (u1219-stop cpu) +stop-run+) (= (u1219-exc cpu) 0))
              (let* ((insn (u1219-word cpu (u1219-pc cpu))) (f (bit-field insn 12 6)))
                (declare (type (unsigned-byte 32) insn f))
                (setf (u1219-npc cpu) (wrap 16 (+ (u1219-pc cpu) 1)))
                (,(u1219-sym isa "EXECUTE") cpu insn)
                (when (= (u1219-exc cpu) 0)
                  ;; a compare (02, 03, 06, 07) and the jumps 60 to 67 keep the comparison designator
                  (unless (or (and (< f 8) (= (bit-at f 1) 1)) (= (ash f -3) 6))
                    (set-reg-fields des cmp 0 eq 0 lt 0))
                  (setf (u1219-us cpu) (+ (u1219-us cpu) (,(u1219-sym isa "INSN-US") insn)))
                  (step-end)
                  (u1219-tty-poll cpu)))))
          nil)
        (defun ,(u1219-sym isa "RUN") (cpu max)
          (declare (type u1219 cpu) (type (unsigned-byte 32) max))
          (let ((n 0))
            (declare (type (unsigned-byte 32) n))
            (loop
              (when (or (/= (u1219-stop cpu) +stop-run+) (/= (u1219-exc cpu) 0) (>= n max))
                (return n))
              (,(u1219-sym isa "STEP") cpu)
              (setq n (+ n 1)))))
        (defun ,(u1219-sym isa "START") (cpu p)
          (declare (type u1219 cpu) (type (unsigned-byte 32) p))
          (setf (u1219-pc cpu) (wrap 16 p) (u1219-npc cpu) (wrap 16 p)
                (u1219-stop cpu) +stop-run+ (u1219-stopped cpu) 0 (u1219-exc cpu) 0)
          nil)
        (defun ,(u1219-sym isa "SET-KEYS") (cpu stop skip)
          (declare (type u1219 cpu) (type (unsigned-byte 32) stop skip))
          (setf (u1219-stopkeys cpu) (wrap 5 stop) (u1219-skipkeys cpu) (wrap 5 skip))
          nil)))))

(defmacro define-u1219-cpus ()
  `(progn ,@(loop for m in (u1219-models) append (u1219-cpu-forms m))))

(define-u1219-cpus)
