;; Malbolge as a guest: programs loaded by each model's loader and run by its interpreter (M-run).
;; The same file is evaluated (malbolge_prog: ctil --eval, run.lisp calling main) and lowered to C
;; (lower_malbolge): both must print the same.
;;
;;   ours   "jpp<v" in normalized Malbolge (asm.lisp): 'M', on both models
;;   hello  [ESO-HW]'s Malbolge "Hello, world." (esolangs.org, CC0), on classic
;;
;; unshack runs first: its memory must be fresh (a cell that nothing wrote reads as the fill), and
;; the classic loader then writes every cell it reads. Expected output: tests/isa/malbolge/sem.lisp
;; checks the same programs against values of an oracle.
(in-package :isa.malbolge)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun codes (s)
    "the character codes of S as a vector of u32"
    (make-array (length s) :element-type '(unsigned-byte 32) :initial-contents (map 'list #'char-code s))))

(defconstant +ours-n+ 5)
(defparameter *ours* (codes (malbolge-assemble "jpp<v")))
(declaim (type (simple-array (unsigned-byte 32) (5)) *ours*))

(defconstant +hello-n+ 89)
(defparameter *hello*
  (codes "(=<`#9]~6ZY32Vw/.R,+Op(L,+k#Gh&}Cdz@aw=;zyKw%ut4Uqp0/mlejihtfrHcbaC2^W\\>Z,XW)UTSL53\\HGFjW"))
(declaim (type (simple-array (unsigned-byte 32) (89)) *hello*))

(defvar *cpu* (make-malbolge))
(declaim (type malbolge *cpu*))

;; PROG (N codes) on model M: the loader's result, the output, the operations that ran, how it ended
(defmacro run-on (m prog n)
  `(let ((cpu *cpu*) (r 0))
     (declare (type (unsigned-byte 8) r))
     (host-write-string ,(format nil "~(~A~): " m))
     (,(malbolge-sym m 'load-begin) cpu)
     (dotimes (i ,n)
       (when (= r +load-ok+) (setq r (,(malbolge-sym m 'load-char) cpu (aref ,prog i)))))
     (when (= r +load-ok+) (setq r (,(malbolge-sym m 'load-end) cpu)))
     (if (/= r +load-ok+)
         (progn (host-write-string "load refused ") (host-write-dec r))
         (let ((k (,(malbolge-sym m 'run) cpu 100000)))
           (host-newline)
           (host-write-string "  ran ")
           (host-write-dec k)
           (host-write-string " exception ")
           (host-write-dec (malbolge-exc cpu))))
     (host-newline)))

(define-entry main "main" ()
  (host-wmem-reserve 39)                ; the wide space of the cells (src/isa/malbolge/state.lisp)
  (host-write-string "ours") (host-newline)
  (run-on :unshack *ours* +ours-n+)
  (run-on :classic *ours* +ours-n+)
  (host-write-string "hello") (host-newline)
  (run-on :classic *hello* +hello-n+)
  0)
