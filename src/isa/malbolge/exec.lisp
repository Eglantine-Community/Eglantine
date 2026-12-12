;;;; exec.lisp - Malbolge as a guest: per model the loader, executor, decoder, fetch, step and run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Per model M (DEFINE-MALBOLGE-CPU), each with M's ISA in scope:
;;;;
;;;;   (M-load-begin cpu)       an empty load
;;;;   (M-load-char cpu code)   the next character of the source -> +load-ok+,
;;;;                            +load-invalid+ or +load-long+
;;;;   (M-load-end cpu)         the fill and the reset -> +load-ok+ or +load-short+
;;;;   (M-fetch cpu)            the code of the operation at C: (value + class of C) mod 94
;;;;   (M-execute cpu word)     the operation (sem.lisp), decoded; a code of no
;;;;                            operation is o ([MBSPEC] "treated as a nop")
;;;;   (M-step cpu)             one step
;;;;   (M-run cpu max)          steps until an exception is pending or MAX
;;;;                            operations ran -> the operations that ran
;;;;
;;;; The loader ([MBSPEC] "Environment", [MBREF] main, [UNSHK] fillProg):
;;;; whitespace (the model's :whitespace) is skipped; each other character
;;;; is one cell, from address 0. A graphic character (33 .. 126) must be an
;;;; operation at its address, else the source is refused; any other
;;;; character is loaded without a check ([MBREF] checks only 33 .. 126,
;;;; [UNSHK] allows them by default). Then, with fewer than two cells, the
;;;; source is refused (+load-short+: [MBREF] reads before its memory,
;;;; [UNSHK] says "Source program too short"). Else the fill: cell i gets
;;;; crazy(A = cell i-1, [D] = cell i-2) ([MBREF]: "mem[i] = op( mem[i - 1],
;;;; mem[i - 2] )", its op(x, y) taking x as the A trit). classic fills every
;;;; cell up to 59048; unshack keeps the six cells after the program as the
;;;; fill of their classes mod 6 (state.lisp). Then A = C = D = 0 ([MBSPEC]:
;;;; "All registers begin with the value 0").
;;;;
;;;; The step at C: a value that is not 33 .. 126 stops the program on
;;;; classic ([MBSPEC]: "If the original character is not graphic ASCII, the
;;;; program is immediately ended": +exc-halt+; [MBREF] loops for ever
;;;; there instead) and is +exc-illegal+ on unshack ([UNSHK] hangs, *our
;;;; choice* to name it). On unshack a C past the cells is +exc-limit+.

(in-package :isa.malbolge)

(defmacro define-malbolge-cpu (m)
  (let* ((isa (malbolge-model-isa m))
         (execute (malbolge-sym m 'execute)) (decode (malbolge-sym m 'decode)) (other (malbolge-sym m 'other))
         (fetch (malbolge-sym m 'fetch)) (step (malbolge-sym m 'step)) (run (malbolge-sym m 'run))
         (lbegin (malbolge-sym m 'load-begin)) (lchar (malbolge-sym m 'load-char))
         (lend (malbolge-sym m 'load-end)))
    `(progn
       (defun ,other (cpu insn)
         ,(format nil "a code of no operation on ~(~A~): o" m)
         (declare (type malbolge cpu) (type (unsigned-byte 8) insn) (ignore insn))
         (with-isa (,isa) (mb-op :nop))
         nil)
       (define-executor ,execute ,isa :illegal ,other)
       (define-decoder ,decode ,isa)
       (defun ,fetch (cpu)
         ,(format nil "the code of the operation at C on ~(~A~)" m)
         (declare (type malbolge cpu))
         (with-isa (,isa)
           (let ((c (malbolge-c cpu)))
             (the (unsigned-byte 8) (mod (+ (cell c) (mb-class (model-value :trits) c)) 94)))))
       (defun ,step (cpu)
         (declare (type malbolge cpu))
         (with-isa (,isa)
           (let* ((c (malbolge-c cpu)) (x (cell c)))
             (declare (type (unsigned-byte 64) c x))
             (cond ((not (index-ok c)) (raise :limit :address c))
                   ((not (and (>= x 33) (<= x 126)))
                    (model-case (:classic (raise :halt :address c)) (:unshack (raise :illegal :address c))))
                   (t (step-begin)
                      (,execute cpu (,fetch cpu))
                      (when (= (malbolge-exc cpu) +exc-none+)
                        (step-end))))))
         nil)
       (defun ,run (cpu max)
         (declare (type malbolge cpu) (type (unsigned-byte 64) max))
         (let ((n 0))
           (declare (type (unsigned-byte 64) n))
           (loop
             (when (or (/= (malbolge-exc cpu) +exc-none+) (>= n max)) (return n))
             (,step cpu)
             (when (= (malbolge-exc cpu) +exc-none+) (setq n (+ n 1))))))
       (defun ,lbegin (cpu)
         (declare (type malbolge cpu))
         (setf (malbolge-pos cpu) 0 (malbolge-p1 cpu) 0 (malbolge-p2 cpu) 0)
         nil)
       (defun ,lchar (cpu code)
         (declare (type malbolge cpu) (type (unsigned-byte 32) code))
         (with-isa (,isa)
           (let ((pos (malbolge-pos cpu)))
             (declare (type (unsigned-byte 64) pos))
             (cond ((or ,@(mapcar (lambda (k) `(= code ,k)) (malbolge-model-value m :whitespace))) +load-ok+)
                   ((> code (model-value :max-code)) +load-invalid+)
                   ((and (>= code 33) (<= code 126)
                         (not (op-code-p (mod (+ code (mb-class (model-value :trits) pos)) 94))))
                    +load-invalid+)
                   ((model-case (:classic (>= pos (mb-pow3 (model-value :trits)))) (:unshack (not (index-ok pos))))
                    +load-long+)
                   (t (set-cell pos code)
                      (setf (malbolge-p2 cpu) (malbolge-p1 cpu) (malbolge-p1 cpu) code
                            (malbolge-pos cpu) (+ pos 1))
                      +load-ok+)))))
       (defun ,lend (cpu)
         (declare (type malbolge cpu))
         (with-isa (,isa)
           (let ((pos (malbolge-pos cpu)) (n (model-value :trits)))
             (declare (type (unsigned-byte 64) pos))
             (if (< pos 2)
                 +load-short+
                 (progn
                   (model-case
                     (:classic
                      (loop while (< pos (mb-pow3 n))
                            do (let ((v (mb-crazy n (malbolge-p1 cpu) (malbolge-p2 cpu))))
                                 (set-cell pos v)
                                 (setf (malbolge-p2 cpu) (malbolge-p1 cpu) (malbolge-p1 cpu) v)
                                 (setq pos (+ pos 1)))))
                     (:unshack
                      (dotimes (k 6)
                        (let ((v (mb-crazy n (malbolge-p1 cpu) (malbolge-p2 cpu))))
                          (setf (aref (malbolge-fill cpu) (mod (+ pos k) 6)) v
                                (malbolge-p2 cpu) (malbolge-p1 cpu) (malbolge-p1 cpu) v)))))
                   (setf (malbolge-a cpu) 0 (malbolge-c cpu) 0 (malbolge-d cpu) 0 (malbolge-npc cpu) 0
                         (malbolge-exc cpu) +exc-none+ (malbolge-bad cpu) 0
                         (malbolge-rot cpu) (model-value :rot-init) (malbolge-closed cpu) 0)
                   +load-ok+))))))))

(defmacro define-malbolge-cpus ()
  `(progn ,@(mapcar (lambda (m) `(define-malbolge-cpu ,m)) (malbolge-models))))
(define-malbolge-cpus)

(defun malbolge-halted-p (cpu)
  "did the program stop: v (or, on classic, a value at C that is not graphic)"
  (declare (type malbolge cpu))
  (= (malbolge-exc cpu) +exc-halt+))
