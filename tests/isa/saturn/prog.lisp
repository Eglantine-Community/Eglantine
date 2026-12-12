;; HP Saturn as a guest: our own program, assembled here from the description (SATURN-ENCODE), run by each
;; model's interpreter (M-run). The same file is evaluated (saturn_prog: ctil --eval, run.lisp calling main)
;; and lowered to C (lower_saturn): both must print the same.
;;
;;   fib   F(30) in decimal mode: A and B hold F(k) and F(k+1) in W, a subroutine moves them on, D counts
;;         down from 29 (BCD) to the borrow; then DAT1=A W at #80000 and SHUTDN. F(30) = 832040, so A is
;;         #832040 and the 6 nibbles at #80000 are 0 4 0 2 3 8. It runs 7 + 30 * 8 + 2 = 249
;;         instructions before SHUTDN, which M-run does not count (the pc stays at it).
(in-package :isa.saturn)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun sat-assemble (items)
    "ITEMS: (name field value ...), (:label L), (:nibs n ...), or an instruction whose field value is
     (:rel L base bits): the offset of label L from the instruction's address plus BASE, in BITS. -> the
     nibbles, first first"
    (labels ((size (i) (cond ((eq (first i) :label) 0)
                             ((eq (first i) :nibs) (length (rest i)))
                             (t (length (apply #'saturn-encode (first i)
                                               (mapcar (lambda (x) (if (consp x) 0 x)) (rest i))))))))
      (let ((labels nil) (at 0))
        (dolist (i items)
          (when (eq (first i) :label) (push (cons (second i) at) labels))
          (incf at (size i)))
        (setq at 0)
        (loop for i in items
              append (prog1
                         (cond ((eq (first i) :label) nil)
                               ((eq (first i) :nibs) (rest i))
                               (t (apply #'saturn-encode (first i)
                                         (mapcar (lambda (x)
                                                   (if (consp x)
                                                       (ldb (byte (fourth x) 0)
                                                            (- (cdr (assoc (second x) labels)) at (third x)))
                                                       x))
                                                 (rest i)))))
                       (incf at (size i)))))))

  (defparameter *fib-items*
     '((setdec) (a=0/f :fs 7) (b=0/f :fs 7) (b=b+1/f :fs 7)
       (p=/n :n 0) (lc :c 1) (:nibs 9 2) (d=c/a)
       (:label loop)
       (gosub :y (:rel fib 4 12)) (d=d-1/a) (gonc :y (:rel loop 1 8))
       (|D1=(5)| :n #x80000) (dat1=a/f :fs 7) (shutdn)
       (:label fib)
       (c=a/f :fs 7) (c=b+c/f :fs 7) (a=b/f :fs 7) (b=c/f :fs 7) (rtn)))
  (defparameter *fib-nibs* (sat-assemble *fib-items*))

  (defun sat-emit-forms (items model)
    "the same program as forms that call MODEL's run-time encoders (enc.lisp), the host role's: each
     instruction (SATURN-EMIT cpu a (M-enc/NAME fields) n), its fields in the encoding's order"
    (let ((labels nil) (at 0) (isa (saturn-model-isa model)))
      (flet ((size (i) (cond ((eq (first i) :label) 0) ((eq (first i) :nibs) (length (rest i)))
                             (t (saturn-enc-nibbles (find (first i) (saturn-encs) :key #'saturn-enc-name))))))
        (dolist (i items) (when (eq (first i) :label) (push (cons (second i) at) labels)) (incf at (size i)))
        (setq at 0)
        (loop for i in items
              append (prog1
                         (cond ((eq (first i) :label) nil)
                               ((eq (first i) :nibs)
                                (loop for v in (rest i) collect `(saturn-set-nib cpu a ,v) collect `(setq a (+ a 1))))
                               (t (let* ((insn (find-insn isa (first i)))
                                         (args (mapcar (lambda (f)
                                                         (let ((x (getf (rest i) (intern (symbol-name (first f)) :keyword))))
                                                           (if (consp x)
                                                               (ldb (byte (fourth x) 0)
                                                                    (- (cdr (assoc (second x) labels)) at (third x)))
                                                               x)))
                                                       (insn-fields insn))))
                                    (list `(setq a (saturn-emit cpu a (,(saturn-encoder-name model (first i)) ,@args)
                                                                ,(size i)))))))
                       (incf at (size i))))))))

;; the program written by the first model's run-time encoders at address 0 -> the nibbles written
(defmacro fib-emit (cpu)
  `(let ((cpu ,cpu) (a 0))
     (declare (type (unsigned-byte 32) a))
     ,@(sat-emit-forms *fib-items* (first (saturn-models)))
     a))

(defmacro fib-n () (length *fib-nibs*))
(defparameter *fib* (make-array (fib-n) :element-type '(unsigned-byte 8) :initial-contents *fib-nibs*))
(declaim (type (simple-array (unsigned-byte 8) (#.(length *fib-nibs*))) *fib*))

(defvar *cpu* (make-saturn))
(declaim (type saturn *cpu*))

(defun saturn-clear (cpu)
  "every register 0, the pc at 0, no exception"
  (declare (type saturn cpu))
  (dotimes (i 4) (setf (aref (saturn-w cpu) i) 0))
  (dotimes (i 5) (setf (aref (saturn-r cpu) i) 0))
  (dotimes (i 2) (setf (aref (saturn-d cpu) i) 0))
  (dotimes (i 8) (setf (aref (saturn-rstk cpu) i) 0))
  (setf (saturn-pr cpu) 0 (saturn-pc cpu) 0 (saturn-carry cpu) 0 (saturn-st cpu) 0 (saturn-hst cpu) 0
        (saturn-dec cpu) 0 (saturn-ie cpu) 0 (saturn-inirq cpu) 0 (saturn-exc cpu) +exc-none+)
  nil)

(defmacro run-on-models ()
  `(progn
     ,@(mapcar (lambda (m)
                 `(let ((cpu *cpu*))
                    (saturn-clear cpu)
                    (dotimes (i (fib-n)) (saturn-set-nib cpu i (wrap 4 (aref *fib* i))))
                    (dotimes (i 16) (saturn-set-nib cpu (+ #x80000 i) 15))
                    (host-write-string ,(format nil "~(~A~): ran " m))
                    (host-write-dec (,(saturn-sym m 'run) cpu 10000))
                    (host-write-string (if (= (saturn-exc cpu) +exc-shutdown+) ", SHUTDN" ", no SHUTDN"))
                    (host-write-string ", A ")
                    (host-write-hex (aref (saturn-w cpu) +ra+) 16)
                    (host-write-string ", #80000:")
                    (dotimes (i 8)
                      (host-write-string " ")
                      (host-write-dec (saturn-nib cpu (+ #x80000 i))))
                    (host-newline)))
               (saturn-models))))

(defmacro run-emitted-on-models ()
  `(progn
     ,@(mapcar (lambda (m)
                 `(let ((cpu *cpu*) (same 1))
                    (declare (type (unsigned-byte 8) same))
                    (saturn-clear cpu)
                    (dotimes (i (fib-n)) (saturn-set-nib cpu i 0))
                    (unless (= (fib-emit cpu) (fib-n)) (setq same 0))
                    (dotimes (i (fib-n)) (unless (= (saturn-nib cpu i) (aref *fib* i)) (setq same 0)))
                    (dotimes (i 16) (saturn-set-nib cpu (+ #x80000 i) 15))
                    (host-write-string ,(format nil "~(~A~) encoders, ~(~A~): code " (first (saturn-models)) m))
                    (host-write-string (if (= same 1) "the same" "differs"))
                    (host-write-string ", ran ")
                    (host-write-dec (,(saturn-sym m 'run) cpu 10000))
                    (host-write-string ", A ")
                    (host-write-hex (aref (saturn-w cpu) +ra+) 16)
                    (host-newline)))
               (saturn-models))))

(define-entry main "main" ()
  (host-write-string "fib, ")
  (host-write-dec (fib-n))
  (host-write-string " nibbles") (host-newline)
  (run-on-models)
  ;; the host role: the same program from the run-time encoders, run on each guest model
  (run-emitted-on-models)
  0)
