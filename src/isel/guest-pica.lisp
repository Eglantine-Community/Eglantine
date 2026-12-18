;;;; guest-pica.lisp - the PICA200's shader instructions as lane maps, for its pairs in both roles.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A PICA value is a vec4 of f32 lanes (core's VEC4), and a lane-wise
;;;; instruction writes an FMAP (src/isa/pica/sem.lisp):
;;;;   (pica-write dest (fmap (a b) (fadd :f32 :rne a b) (pica-src 1 src1 addr) (pica-src 2 src2 0)))
;;;; PICA-LANE-MAP gives its lane variables, its lane body (the lane
;;;; functions it calls, the PICA's multiply PICA-MUL-LANE, inlined) and its
;;;; sources. The same lane bodies are what a guest's pair covers with a
;;;; host's tiles (picagrv.lisp: PICA -> core:grv) and the tiles the PICA is
;;;; covered with as a host (pica.lisp). src/isel/files.cmake loads this
;;;; file before either.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(pica-lane-map pica-lane-kind pica-source-forms))

  (dolist (m '("PICA-SRC" "PICA-SRCX" "PICA-WRITE"))
    (pushnew m *vocabulary-macros* :test #'string=))

  (defun pica-fmap (form)
    "FMAP forms as the VMAP they are"
    (cond ((atom form) form)
          ((eq (car form) 'quote) form)
          ((eq (car form) 'fmap) (pica-fmap (macroexpand-1 form)))
          (t (mapcar #'pica-fmap form))))

  (defun pica-inline-lanes (x)
    "X with the lane functions (DEFLANE) it calls inlined: the PICA's multiply (PICA-MUL-LANE) is one"
    (cond ((atom x) x)
          ((eq (car x) 'quote) x)
          ((assoc (car x) *shade-lanes*)
           (destructuring-bind (params body) (rest (assoc (car x) *shade-lanes*))
             (pica-inline-lanes (sublis (mapcar #'cons params (mapcar #'pica-inline-lanes (rest x))) body))))
          (t (mapcar #'pica-inline-lanes x))))

  (defun pica-source-p (x)
    "a source form: PICA-SRC or PICA-SRCX (an operand through its descriptor)"
    (and (consp x) (symbolp (car x)) (member (symbol-name (car x)) (quote ("PICA-SRC" "PICA-SRCX")) :test (function string=))))

  (defun pica-write-form (body)
    "the (PICA-WRITE dest v) form of a body, wherever it is in BODY, or nil"
    (cond ((atom body) nil)
          ((and (symbolp (car body)) (string= (symbol-name (car body)) "PICA-WRITE")) body)
          (t (some #'pica-write-form body))))

  (defun pica-lane-kind (insn)
    "the lane kind of INSN's result: :f32 when it writes a lane map, else nil"
    (let ((w (pica-write-form (insn-body insn))))
      (and w (consp (third w)) (string= (symbol-name (car (third w))) "FMAP") :f32)))

  (defun pica-lane-map (insn)
    "-> lane params, the lane body, the source forms, or nil (LANE-MAP of its write's value)"
    (let ((w (pica-write-form (insn-body insn))))
      (when (and w (pica-lane-kind insn))
        (lane-map (canon (pica-inline-lanes (canon (pica-fmap (third w)))))
                  (mapcar (lambda (f) (cons (first f) (third f))) (insn-fields insn))
                  :operand-p #'pica-source-p))))

  (defun pica-source-forms (form)
    "-> (n register-field addressed x-only) of each source form (PICA-SRC, PICA-SRCX) in FORM"
    (cond ((atom form) nil)
          ((pica-source-p form)
           (list (list (second form) (third form) (if (eql (fourth form) 0) 0 1)
                       (if (string= (symbol-name (car form)) "PICA-SRCX") 1 0))))
          (t (loop for f in form append (pica-source-forms f))))))
