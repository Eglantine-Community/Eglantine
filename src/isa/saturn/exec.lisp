;;;; exec.lisp - the Saturn as a guest: per model the decoder, the executor, the length, the step and the run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Per model M (DEFINE-SATURN-CPU), each with M's ISA in scope:
;;;;
;;;;   (M-decode word)            the index of the instruction of WORD (the 8 nibbles at the pc,
;;;;                              the first lowest), or -1
;;;;   (M-length index word)      its length in nibbles: the code's, or for LC and LA the code's
;;;;                              and c+1 nibbles of data
;;;;   (M-step cpu)               one instruction; an undecoded code raises :illegal (the word in
;;;;                              saturn-bad) with the pc kept
;;;;   (M-run cpu max)            steps until an exception is pending or MAX steps ran -> the steps
;;;;   (M-interrupt cpu)          an interrupt request: taken when maskable interrupts are on and
;;;;                              none is in service -> 1 (taken) or 0. [SASM] 2.10: "All Saturn
;;;;                              CPU interrupts cause a subroutine jump to address #0000F"; RTI
;;;;                              ends the service (6.7, "enable interrupt handling")
;;;;   (M-wake cpu)               after SHUTDN (+exc-shutdown+, the pc at it): on to the next
;;;;                              instruction. [SASM] 6.11.3: "Stop CPU here, stay in low-power
;;;;                              state until wake-up requested"; what requests it is the machine's

(in-package :isa.saturn)

;; the instructions of gen/opcodes.lisp, which loads after sem.lisp (its DEFSATENC)
(define-saturn-insns)

(defmacro define-saturn-cpu (m)
  (let* ((isa (saturn-model-isa m))
         (decode (saturn-sym m 'decode)) (execute (saturn-sym m 'execute-index)) (illegal (saturn-sym m 'illegal))
         (len (saturn-sym m 'length)) (step (saturn-sym m 'step)) (run (saturn-sym m 'run))
         (interrupt (saturn-sym m 'interrupt)) (wake (saturn-sym m 'wake))
         (groups nil) (loads nil))
    ;; the length of each instruction of the model, by its index
    (dolist (i (isa-insn-list isa))
      (let ((e (find (insn-name i) (saturn-encs) :key #'saturn-enc-name)))
        (if (saturn-enc-load e)
            (push (list (insn-index i) (saturn-enc-nibbles e)) loads)
            (let ((g (assoc (saturn-enc-nibbles e) groups)))
              (if g (push (insn-index i) (cdr g)) (push (list (saturn-enc-nibbles e) (insn-index i)) groups))))))
    `(progn
       (defun ,illegal (cpu insn)
         ,(format nil "a code that ~(~A~) does not decode: :illegal, the word recorded" m)
         (declare (type saturn cpu) (type (unsigned-byte 32) insn))
         (with-isa (,isa) (raise :illegal :address insn))
         nil)
       (define-decoder ,decode ,isa)
       (define-index-executor ,execute ,isa :illegal ,illegal)
       (defun ,len (index insn)
         (declare (type (signed-byte 32) index) (type (unsigned-byte 32) insn))
         (the (unsigned-byte 8)
              (case index
                ,@(mapcar (lambda (l) `(,(first l) (+ ,(second l) 1 (bit-field insn ,(* 4 (1- (second l))) 4))))
                          (sort loads #'< :key #'first))
                ,@(mapcar (lambda (g) `(,(sort (copy-list (cdr g)) #'<) ,(car g)))
                          (sort groups #'< :key #'car))
                (t 1))))
       (defun ,step (cpu)
         (declare (type saturn cpu))
         (with-isa (,isa)
           (let* ((insn (wrap 32 (saturn-nibs cpu (saturn-pc cpu) 8)))
                  (index (,decode insn)))
             (declare (type (unsigned-byte 32) insn) (type (signed-byte 32) index))
             (if (< index 0)
                 (raise :illegal :address insn)
                 (progn
                   (step-begin (,len index insn))
                   (,execute cpu index insn)
                   (when (= (saturn-exc cpu) +exc-none+)
                     (step-end))))))
         nil)
       (defun ,run (cpu max)
         (declare (type saturn cpu) (type (unsigned-byte 64) max))
         (let ((n 0))
           (declare (type (unsigned-byte 64) n))
           (loop
             (when (or (/= (saturn-exc cpu) +exc-none+) (>= n max)) (return n))
             (,step cpu)
             (when (= (saturn-exc cpu) +exc-none+) (setq n (+ n 1))))))
       (defun ,interrupt (cpu)
         (declare (type saturn cpu))
         (with-isa (,isa)
           (if (and (= (reg ie) 1) (= (reg inirq) 0))
               (progn
                 (saturn-push cpu (saturn-pc cpu))
                 (setf (saturn-pc cpu) #x0000F)
                 (set-reg inirq 1)
                 1)
               0)))
       (defun ,wake (cpu)
         (declare (type saturn cpu))
         (when (= (saturn-exc cpu) +exc-shutdown+)
           (setf (saturn-pc cpu) (wrap 20 (+ (saturn-pc cpu) 3))
                 (saturn-exc cpu) +exc-none+))
         nil))))

(defmacro define-saturn-cpus ()
  `(progn ,@(mapcar (lambda (m) `(define-saturn-cpu ,m)) (saturn-models))))
(define-saturn-cpus)

;;; ---- an assembler of words, for tests ---------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun saturn-encode (name &rest fields)
    "the nibbles of instruction NAME with FIELDS (:fs 3 :y 5 ...), as a list, first first; its length is the
     code's"
    (let* ((e (or (find name (saturn-encs) :key #'saturn-enc-name)
                  (error "saturn-encode: no instruction ~S" name)))
           (isa (saturn-model-isa (first (saturn-models))))
           (word (apply #'isa-encode isa name fields)))
      (loop for i below (saturn-enc-nibbles e) collect (ldb (byte 4 (* 4 i)) word)))))
