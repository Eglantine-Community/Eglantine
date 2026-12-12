;;;; asm.lisp - a Propeller 1 assembler at transpile time, for the tests: rows and aliases to longs.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (prop1-assemble ORIGIN ITEMS) -> the longs, a list, and the labels, an
;;;; alist (cog addresses). An item is a label (a keyword), (:long V ...), or
;;;; (NAME OPERAND ... EFFECT ...): NAME a row of gen/enc.lisp or an alias,
;;;; the operands as the row's syntax gives them ("D, S", "#S", "D", "S"):
;;;; an integer or a label for a register, (:imm X) for an immediate S. The
;;;; effects: :wz, :wc, :wr, :nr, and (:if CON) with CON the condition's code
;;;; ([P1MAN] table 3-3). R and I start as the row's (or alias's) defaults.
;;;; The longs come from the patterns (core's ISA-ENCODE).

(in-package :isa.prop1)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun prop1-encode (it labels)
    (let* ((alias (assoc (car it) (prop1-aliases)))
           (op (find (if alias (second alias) (car it)) (prop1-ops) :key #'prop1-op-name))
           (syntax (if alias (fifth alias) (prop1-op-syntax op)))
           (r (if alias (third alias) (if (prop1-op-written op) 1 0)))
           (i (if (and alias (fourth alias)) (fourth alias) 0))
           (z 0) (c 0) (con 15) (d 0) (s 0)
           (ops (remove-if (lambda (x) (or (member x '(:wz :wc :wr :nr)) (and (consp x) (eq (car x) :if))))
                           (cdr it))))
      (unless op (error "prop1-assemble: no row ~S" (car it)))
      (flet ((val (x) (cond ((integerp x) x)
                            ((keywordp x) (or (cdr (assoc x labels)) (error "prop1-assemble: no label ~S" x)))
                            (t (error "prop1-assemble: operand ~S" x)))))
        (when (search "D" syntax) (setq d (val (pop ops))))
        (when (search "S" syntax)
          (let ((x (pop ops)))
            (if (and (consp x) (eq (car x) :imm))
                (setq s (val (second x)) i 1)
                (setq s (val x)))))
        (when ops (error "prop1-assemble: ~S has too many operands" it)))
      (dolist (e (cdr it))
        (case e (:wz (setq z 1)) (:wc (setq c 1)) (:wr (setq r 1)) (:nr (setq r 0)))
        (when (and (consp e) (eq (car e) :if)) (setq con (second e))))
      (if (char= (char (prop1-op-pattern op) 0) #\-)
          0
          (let ((plist (list :z z :c c :con con :d (ldb (byte 9 0) d))))
            (when (search "r:1" (prop1-op-pattern op)) (setq plist (list* :r r plist)))
            (when (search "i:1" (prop1-op-pattern op)) (setq plist (list* :i i plist)))
            (when (search "s:9" (prop1-op-pattern op)) (setq plist (list* :s (ldb (byte 9 0) s) plist)))
            (apply #'isa-encode 'prop1 (prop1-op-name op) plist)))))

  (defun prop1-assemble (origin items)
    "the longs of ITEMS placed at the cog address ORIGIN"
    (let ((labels nil) (pc origin) (out nil))
      (dolist (it items)
        (cond ((keywordp it) (push (cons it pc) labels))
              ((eq (car it) :long) (incf pc (length (cdr it))))
              (t (incf pc))))
      (dolist (it items)
        (cond ((keywordp it) nil)
              ((eq (car it) :long) (dolist (v (cdr it)) (push (ldb (byte 32 0) v) out)))
              (t (push (prop1-encode it labels) out))))
      (values (nreverse out) labels))))
