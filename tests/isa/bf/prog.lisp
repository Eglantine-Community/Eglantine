;; brainfuck as a guest: programs loaded by each model's loader and run by its interpreter (M-run).
;; The same file is evaluated (bf_prog: ctil --eval, run.lisp calling main) and lowered to C
;; (lower_bf): both must print the same.
;;
;;   hello  [ESO-BF]'s Hello World (CC0): "Hello World!" and a newline, on every model
;;   rule   ours: "+," and 48 "+" then "." with no input: the model's end of input plus 48, mod
;;          2^cell, low 8 bits out: '1' (kept), '0' (zero) or '/' (-1 on 8 bits)
(in-package :isa.bf)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun bytes (s)
    (make-array (length s) :element-type '(unsigned-byte 8) :initial-contents (map 'list #'char-code s))))

(defconstant +hello-n+ 106)
(defparameter *hello*
  (bytes "++++++++[>++++[>++>+++>+++>+<<<<-]>+>+>->>+[<]<-]>>.>---.+++++++..+++.>>.<-.<.+++.------.--------.>>+.>++."))
(declaim (type (simple-array (unsigned-byte 8) (106)) *hello*))

(defconstant +rule-n+ 51)
(defparameter *rule* (bytes (concatenate 'string "+," (make-string 48 :initial-element #\+) ".")))
(declaim (type (simple-array (unsigned-byte 8) (51)) *rule*))

(defvar *cpu* (make-bf))
(declaim (type bf *cpu*))

;; PROG (N bytes) on every model of the build: its output, then the steps and how it ended
(defmacro run-on-models (prog n)
  `(progn
     ,@(mapcar (lambda (m)
                 `(let ((cpu *cpu*) (r 0))
                    (declare (type (unsigned-byte 8) r))
                    (host-write-string ,(format nil "~(~A~): " m))
                    (,(bf-sym m 'load-begin) cpu)
                    (dotimes (i ,n)
                      (when (= r +load-ok+) (setq r (,(bf-sym m 'load-byte) cpu (aref ,prog i)))))
                    (when (= r +load-ok+) (setq r (,(bf-sym m 'load-end) cpu)))
                    (if (/= r +load-ok+)
                        (progn (host-write-string "load refused ") (host-write-dec r))
                        (let ((k (,(bf-sym m 'run) cpu 100000)))
                          (host-newline)
                          (host-write-string "  ran ")
                          (host-write-dec k)
                          (host-write-string (if (bf-halted-p cpu) " ended" " did not end"))))
                    (host-newline)))
               (bf-models))))

(define-entry main "main" ()
  (host-write-string "hello") (host-newline)
  (run-on-models *hello* +hello-n+)
  (host-write-string "rule") (host-newline)
  (run-on-models *rule* +rule-n+)
  0)
