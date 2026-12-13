;;;; exec.lisp - the SuperH guest role: per model the executor, decoder, fetch, step and run; illegal and not-described encodings.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Per model M (DEFINE-SH-CPU): M-EXECUTE (cpu insn) runs the instruction
;;;; word INSN, M-DECODE (insn) gives its index, M-STEP (cpu) makes one
;;;; step, M-RUN (cpu n) up to N steps, M-START (cpu pc sp) starts a test
;;;; program, M-RESET (cpu) is the processor's reset (exc.lisp).
;;;;
;;;; A step: an interrupt the CPU accepts is taken (exc.lisp), except
;;;; between a delayed branch and its delay slot [SH4SM] 5.? *(unverified)*;
;;;; else, unless SLEEP waits, one instruction runs: slot <- taken (the
;;;; last instruction was a delayed branch), the fall-through (core's
;;;; step-begin), the word fetched at pc (fetch), the semantics. Then a
;;;; pending exception is delivered (exc.lisp), else the chain moves on
;;;; (step-end).
;;;;
;;;; An encoding of the model's table without semantics is refused
;;;; (+refused-undescribed+): the step stops with stop 3 and sh-refused
;;;; names it. A word outside the table is a general illegal instruction,
;;;; or a slot illegal instruction in a delay slot [SH4SM] 5.?
;;;; *(unverified)*.
;;;;
;;;; stop: 0 running, 1 SLEEP waits for an interrupt, 3 refused.

(in-package :isa.sh)

(defmacro define-sh-cpu (m)
  (let* ((isa (sh-model-isa m))
         (missing (let ((have (mapcar #'insn-name (isa-insn-list isa))))
                    (remove-if (lambda (e) (member (first e) have)) (sh-encodings m))))
         (execute (sh-sym m 'execute)) (decode (sh-sym m 'decode))
         (illegal (sh-sym m 'illegal)) (run (sh-sym m 'run)))
    `(progn
       ;; the table's encodings without semantics: refused (header)
       ,@(mapcar (lambda (e)
                   `(definsn ,isa ,(first e) ,(second e) (:doc "not described yet: refused")
                      (block sh-sem (refuse +refused-undescribed+) 0)))
                 missing)
       (defun ,illegal (cpu insn)
         (declare (type sh cpu) (type (unsigned-byte 16) insn) (ignorable insn))
         (with-isa (,isa)
           (block sh-sem
             (if (= (sh-slot cpu) 1) (raise :slot-illegal) (raise :illegal))
             0)))
       (define-executor ,execute ,isa :illegal ,illegal)
       (define-decoder ,decode ,isa)
       (defsh-1 ,m step ()
         (cond
           ((>= (sh-stop cpu) 2) 0)
           ((and (= (sh-taken cpu) 0) (= (mcall interrupt) 1)) 0)
           ((= (sh-stop cpu) 1) 0)
           (t
            (setf (sh-slot cpu) (sh-taken cpu))
            (step-begin)
            (let ((w (mcall fetch (sh-pc cpu))))
              (when (= (sh-exc cpu) 0)
                (,execute cpu w)))
            (let ((code (sh-exc cpu)))
              (cond
                ((= code 0) (step-end))
                ((= code +exc-refused+) (setf (sh-stop cpu) 3))
                (t (setf (sh-exc cpu) 0)
                   (mcall exception code)))))))
       (defun ,run (cpu n)
         "up to N steps; -> the steps made (fewer when refused)"
         (declare (type sh cpu) (type (unsigned-byte 32) n))
         (let ((k 0))
           (declare (type (unsigned-byte 32) k))
           (loop while (and (< k n) (< (sh-stop cpu) 2))
                 do (,(sh-sym m 'step) cpu) (setq k (+ k 1)))
           k)))))

;; DEFSHFN for model M alone
(defmacro defsh-1 (m name args &body body)
  `(defun ,(sh-sym m name) (cpu ,@args)
     (declare (type sh cpu))
     (with-isa (,(sh-model-isa m))
       (block sh-sem ,@body 0))))

;; the instruction word at PC: level 1 and 2 read the bus (an odd PC is
;; an address error, LLE: state.lisp); level 3 and 4 through the MMU's
;; instruction access (mmu.lisp)
(defshfn (fetch (unsigned-byte 16)) (pc)
  (prop-case :level
    ((1 2)
     (align-check 16 pc :fetch)
     (mem 16 (bus-address pc)))
    (t (mcall ifetch pc))))

(defmacro define-sh-cpus ()
  `(progn ,@(mapcar (lambda (m) `(define-sh-cpu ,m)) (sh-models))))
(define-sh-cpus)

;; start CPU at PC with R15 = SP, privileged (level 3 and 4: MD 1, bank
;; 0, BL 0, IMASK 0; level 1 and 2: IMASK 0), nothing pending: a test's
;; start (the processor's own is M-RESET)
(defshfn start (pc sp)
  (setf (sh-exc cpu) 0 (sh-stop cpu) 0 (sh-refused cpu) 0 (sh-slot cpu) 0
        (sh-irq cpu) 0 (sh-nmi cpu) 0)
  (mcall set-sr (prop-case :level ((1 2) 0) (t #x40000000)))
  (set-reg vbr 0)
  (set-reg r 15 sp)
  (jump-to pc)
  0)

(defun sh-report-stop (cpu)
  "log why CPU stopped (stop >= 2: refused step)"
  (declare (type sh cpu))
  (host-write-string "run: the SH stopped at ")
  (host-write-hex (sh-pc cpu) 8)
  (host-write-string " (refusal ")
  (host-write-udec (sh-refused cpu))
  (host-write-string ")")
  (host-newline)
  nil)

(defmacro sh-step-or-fault (cpu step-form stop-var &key (report t))
  "execute STEP-FORM on CPU; if the SH halted or refused (stop >= 2), optionally log why,
   set STOP-VAR to 2, and (return) from the enclosing loop."
  `(progn
     ,step-form
     (when (>= (sh-stop ,cpu) 2)
       ,@(when report `((sh-report-stop ,cpu)))
       (setq ,stop-var 2)
       (return))))
