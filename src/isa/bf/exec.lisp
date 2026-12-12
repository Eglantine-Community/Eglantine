;;;; exec.lisp - brainfuck as a guest: per model the loader, executor, decoder, step and run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Per model M (DEFINE-BF-CPU), each with M's ISA in scope:
;;;;
;;;;   (M-load-begin cpu)        an empty program
;;;;   (M-load-byte cpu b)       the next byte of the program -> +load-ok+ or +load-long+;
;;;;                             on a model whose :load-end is :nul-or-high, a byte 0 or
;;;;                             of 128 and up ends the program, and the later bytes are
;;;;                             not taken
;;;;   (M-load-end cpu)          the bracket table, the tape cleared, pc = ptr = 0
;;;;                             -> +load-ok+ or +load-unbalanced+
;;;;   (M-execute cpu byte)      the command (sem.lisp), decoded; any other byte is a comment
;;;;   (M-step cpu)              one step
;;;;   (M-run cpu max)           steps until an exception is pending or MAX
;;;;                             steps ran -> the steps that ran
;;;;   (M-cell cpu n)            cell N of the tape, for tests and machines
;;;;
;;;; The bracket table. A [ and a ] match when the ] is the first one after
;;;; the [ at which as many ] as [ have been read since the [ ([ESO-BF]:
;;;; "the matching ]"; the brackets nest as loops, [BF2] "Starts loop",
;;;; "Indicates end of loop"). The loader reads the program once with a stack
;;;; of the open [: a [ pushes its index, a ] pops its match, and the table
;;;; gets both indexes. A ] with an empty stack, or a [ left on it at the end,
;;;; is a program that the language does not define: the loader refuses it
;;;; (+load-unbalanced+, *our choice*).
;;;;
;;;; A step at the end of the program (pc = its length) is the end: +exc-halt+
;;;; with the pc kept. The tape is all 0 at the start ([ESO-BF]: "each
;;;; initially set to zero").

(in-package :isa.bf)

(defmacro define-bf-cpu (m)
  (let* ((isa (bf-model-isa m))
         (execute (bf-sym m 'execute)) (decode (bf-sym m 'decode)) (comment (bf-sym m 'comment))
         (step (bf-sym m 'step)) (run (bf-sym m 'run)) (cell (bf-sym m 'cell))
         (lbegin (bf-sym m 'load-begin)) (lbyte (bf-sym m 'load-byte)) (lend (bf-sym m 'load-end)))
    `(progn
       (defun ,comment (cpu insn)
         ,(format nil "a byte that is not a command on ~(~A~): a comment, nothing done" m)
         (declare (type bf cpu) (type (unsigned-byte 8) insn) (ignore cpu insn))
         nil)
       (define-executor ,execute ,isa :illegal ,comment)
       (define-decoder ,decode ,isa)
       (defun ,step (cpu)
         (declare (type bf cpu))
         (with-isa (,isa)
           (if (>= (bf-pc cpu) (bf-len cpu))
               (raise :breakpoint)
               (progn
                 (step-begin)
                 (,execute cpu (mem 8 (+ +bf-code+ (bf-pc cpu))))
                 (when (= (bf-exc cpu) +exc-none+)
                   (step-end)))))
         nil)
       (defun ,run (cpu max)
         (declare (type bf cpu) (type (unsigned-byte 64) max))
         (let ((n 0))
           (declare (type (unsigned-byte 64) n))
           (loop
             (when (or (/= (bf-exc cpu) +exc-none+) (>= n max)) (return n))
             (,step cpu)
             (when (= (bf-exc cpu) +exc-none+) (setq n (+ n 1))))))
       (defun ,cell (cpu n)
         (declare (type bf cpu) (type (unsigned-byte 32) n) (ignore cpu))
         (with-isa (,isa) (the (unsigned-byte 32) (cell-at n))))
       (defun ,lbegin (cpu)
         (declare (type bf cpu))
         (setf (bf-len cpu) 0 (bf-stop cpu) 0)
         nil)
       (defun ,lbyte (cpu b)
         (declare (type bf cpu) (type (unsigned-byte 8) b))
         (with-isa (,isa)
           (cond
             ((= (bf-stop cpu) 1) +load-ok+)
             ((and ,(eq (bf-model-value m :load-end) :nul-or-high) (or (= b 0) (>= b 128)))
              (setf (bf-stop cpu) 1)
              +load-ok+)
             ((>= (bf-len cpu) +bf-code-max+) +load-long+)
             (t (set-mem 8 (+ +bf-code+ (bf-len cpu)) b)
                (setf (bf-len cpu) (+ (bf-len cpu) 1))
                +load-ok+))))
       (defun ,lend (cpu)
         (declare (type bf cpu))
         (with-isa (,isa)
           (let ((depth 0) (ok t))
             (declare (type (unsigned-byte 32) depth))
             (dotimes (i (bf-len cpu))
               (let ((b (mem 8 (+ +bf-code+ i))))
                 (cond ((= b ,(char-code #\[))
                        (set-mem 32 (+ +bf-stack+ (* 4 depth)) i)
                        (setq depth (+ depth 1)))
                       ((= b ,(char-code #\]))
                        (if (= depth 0)
                            (setq ok nil)
                            (let ((o (mem 32 (+ +bf-stack+ (* 4 (- depth 1))))))
                              (setq depth (- depth 1))
                              (set-mem 32 (+ +bf-match+ (* 4 o)) i)
                              (set-mem 32 (+ +bf-match+ (* 4 i)) o)))))))
             (if (or (not ok) (/= depth 0))
                 +load-unbalanced+
                 (progn
                   (dotimes (n (model-value :cells))
                     (set-cell-at n 0))
                   (setf (bf-pc cpu) 0 (bf-npc cpu) 0 (bf-ptr cpu) 0 (bf-exc cpu) +exc-none+ (bf-bad cpu) 0)
                   +load-ok+))))))))

(defmacro define-bf-cpus ()
  `(progn ,@(mapcar (lambda (m) `(define-bf-cpu ,m)) (bf-models))))
(define-bf-cpus)

(defun bf-halted-p (cpu)
  "did the program end: the pc at its end"
  (declare (type bf cpu))
  (= (bf-exc cpu) +exc-halt+))
