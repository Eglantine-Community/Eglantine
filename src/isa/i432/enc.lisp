;;;; enc.lisp - the iAPX 432 host role: the assembler and the run-time bit writer, from the same tables.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (i432-assemble items) at transpile time -> the fields, each (value .
;;;; bits), in stream order. An item is (:label NAME), or (OP operand...
;;;; [branch]): an operand is :s (the stack) or (:d ENV INDEX DISPLACEMENT),
;;;; a scalar data reference with a direct access selector; a branch is
;;;; (:rel LABEL) or (:abs LABEL). The format is the first of the order's
;;;; formats (table.lisp) whose places fit the operands with the fewest
;;;; references; equal data references share one.
;;;; (i432-emit-forms items start) -> the forms that write the same fields at
;;;; run time with I432-PUT-BITS, from bit START of the instruction object.
;;;;
;;;; Refused: tiles (:bit-stream). A tile is a fixed-width instruction that
;;;; writes one register; the 432 has no register of a value (its operands
;;;; are on the stack or in objects) and its instructions are bit strings of
;;;; variable length. No cost model: [I432-GDP] gives no cycle counts.

(in-package :isa.i432)

(defun i432-put-bits (cpu pos v k)
  "write the K low bits of V at bit POS of the instruction object, the least significant first"
  (declare (type gdp cpu) (type (unsigned-byte 32) pos) (type (unsigned-byte 64) v) (type (unsigned-byte 8) k))
  (with-isa (i432)
    (dotimes (i k)
      (let* ((b (+ pos i)) (a (+ (gdp-ibase cpu) (ash b -3))))
        (set-mem 8 a (dpb (bit-at v i) (byte 1 (logand b 7)) (mem 8 a))))))
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun i432-op (name) (or (find name *i432-ops* :key #'first) (error "no iAPX 432 operator ~S" name)))

  (defun i432-pick-format (order specs)
    "-> (code places drefs): the format of ORDER for the operand SPECS"
    (let ((best nil))
      (dolist (f (rest (assoc order *i432-formats*)))
        (destructuring-bind (code places swap) f
          (declare (ignore swap))
          (let ((refs (make-array 3 :initial-element nil)) (ok t))
            (loop for p in places for s in specs
                  do (cond ((and (= p 0) (eq s :s)))
                           ((or (= p 0) (eq s :s)) (setq ok nil))
                           ((null (aref refs (- p 1))) (setf (aref refs (- p 1)) s))
                           ((not (equal (aref refs (- p 1)) s)) (setq ok nil))))
            (when (and ok (or (null best) (< (reduce #'max places) (reduce #'max (second best)))))
              (setq best (list code places (remove nil (coerce refs 'list))))))))
      (or best (error "iAPX 432: no format of order ~D for ~S" order specs))))

  (defun i432-dref-fields (spec)
    (destructuring-bind (env idx disp) (rest spec)
      (let ((long (>= idx 4)) (wide (>= disp 128)))
        (list (cons 0 2) (cons (if long 2 0) 2) (cons (if wide 1 0) 1)
              (cons (+ env (* 4 idx)) (if long 8 4)) (cons disp (if wide 16 7))))))

  (defun i432-item-fields (item labels at)
    "ITEM's fields; AT its bit displacement, LABELS the bit displacement of each label"
    (destructuring-bind (name &rest args) item
      (destructuring-bind (oname class opcode kind) (i432-op name)
        (declare (ignore oname kind))
        (destructuring-bind (ccode order lens &optional ckind) (i432-class class)
          (declare (ignore ccode lens))
          (let* ((bref (when (eq ckind :branch) (car (last args))))
                 (specs (if bref (butlast args) args))
                 (fmt (when (> order 0) (i432-pick-format order specs))))
            (append (list (cons (i432-code-value class) (length class)))
                    (when fmt (list (cons (i432-code-value (first fmt)) (length (first fmt)))))
                    (when fmt (mapcan #'i432-dref-fields (third fmt)))
                    (when bref
                      (let ((to (or (cdr (assoc (second bref) labels)) 0)))
                        (if (eq (first bref) :rel)
                            (list (cons 0 1) (cons (ldb (byte 10 0) (- to at)) 10))
                            (list (cons 1 1) (cons to 16)))))
                    (when opcode (list (cons (i432-code-value opcode) (length opcode))))))))))

  (defun i432-assemble (items &optional (start 0))
    "the fields of ITEMS from bit START, labels resolved"
    (let ((labels nil) (at start))
      (dolist (i items)
        (if (eq (first i) :label)
            (push (cons (second i) at) labels)
            (incf at (reduce #'+ (mapcar #'cdr (i432-item-fields i nil at))))))
      (setq at start)
      (loop for i in items
            unless (eq (first i) :label)
              append (let ((fs (i432-item-fields i labels at)))
                       (incf at (reduce #'+ (mapcar #'cdr fs)))
                       fs))))

  (defun i432-emit-forms (items start)
    (let ((at start))
      (loop for (v . k) in (i432-assemble items start)
            collect `(i432-put-bits cpu ,at ,v ,k)
            do (incf at k)))))

(defmacro i432-emit (cpu items start)
  "write the program ITEMS (a form that gives the list at transpile time) at bit START at run time
   -> the bits written"
  (let ((l (eval items)))
    `(let ((cpu ,cpu))
       ,@(i432-emit-forms l start)
       ,(reduce #'+ (mapcar #'cdr (i432-assemble l start))))))
