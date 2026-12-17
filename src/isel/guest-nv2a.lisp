;;;; guest-nv2a.lisp - Xbox NV2A vertex program lane maps and lowering to core:grv RVSDG nodes.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(nv2a-lane-map nv2a-lane-kind))
  (dolist (m '("NVP-SRC" "NVP-SRCX" "NVP-MAC" "NVP-ILU")) (pushnew m *vocabulary-macros* :test #'string=))
  (defun nv2a-fmap (x) (cond ((atom x) x) ((eq (car x) 'quote) x) ((eq (car x) 'fmap) (nv2a-fmap (macroexpand-1 x))) (t (mapcar #'nv2a-fmap x))))
  (defun nv2a-inline (x)
    (cond ((atom x) x) ((eq (car x) 'quote) x)
          ((assoc (car x) *shade-lanes*)
           (destructuring-bind (ps body) (rest (assoc (car x) *shade-lanes*))
             (nv2a-inline (sublis (mapcar #'cons ps (mapcar #'nv2a-inline (rest x))) body))))
          (t (mapcar #'nv2a-inline x))))
  (defun nv2a-source-p (x) (and (consp x) (symbolp (car x)) (member (symbol-name (car x)) '("NVP-SRC" "NVP-SRCX") :test #'string=)))
  (defun nv2a-lane-kind (insn)
    (let ((v (lane-write (insn-body insn) '("NVP-MAC" "NVP-ILU")))) (and v (consp v) (string= (symbol-name (car v)) "FMAP") :f32)))
  (defun nv2a-lane-map (insn)
    "-> lane params, lane body, source forms of INSN's staged result, or nil."
    (let ((v (lane-write (insn-body insn) '("NVP-MAC" "NVP-ILU"))))
      (and v (consp v) (string= (symbol-name (car v)) "FMAP")
           (lane-map (canon (nv2a-inline (canon (nv2a-fmap v))))
                     (mapcar (lambda (f) (cons (first f) (third f))) (insn-fields insn)) :operand-p #'nv2a-source-p)))))

(defmacro define-nv2a-grv ()
  "Lower NV2A-VPM / NV2A-VPI lane maps to core:grv RVSDG nodes via grvop.lisp when loaded."
  (when (and (fboundp 'grv-reset) (fboundp 'grv-op-plan))
    (let ((mac nil) (ilu nil) (cmac nil) (cilu nil))
      (dolist (isa '(isa.nv2a::nv2a-vpm isa.nv2a::nv2a-vpi))
        (dolist (insn (isa-insn-list isa))
          (multiple-value-bind (params body srcs) (nv2a-lane-map insn)
            (when params
              (let* ((okinds (make-list (length params) :initial-element :f32))
                     (plan (grv-op-plan `(lambda ,params ,body) :f32 okinds)))
                (when plan
                  (let* ((leafmap (loop for p in params for s in srcs
                                        collect (cons p (ecase (intern (symbol-name (second s)) :keyword)
                                                          (:a 'sa) (:b 'sb) (:c 'sc)))))
                         (form (if (eq (car plan) :leaf)
                                   (let ((x (second plan)))
                                     (if (integerp x) `(grv "const" :imm ,x) (cdr (assoc x leafmap))))
                                   (multiple-value-bind (r bs) (grv-op-form plan :u32 leafmap)
                                     (if bs `(let* ,bs (declare (type u32 ,@(mapcar #'first bs))) ,r) r))))
                         (idx (insn-index insn)))
                    (if (eq isa 'isa.nv2a::nv2a-vpm)
                        (progn (push `(,idx ,form) mac) (push `(,idx 1) cmac))
                        (progn (push `(,idx ,form) ilu) (push `(,idx 1) cilu))))))))))
      `(progn
         (defun nv2a-grv-op (mac index sa sb sc)
           "Lower NV2A MAC/ILU operation INDEX on grv nodes SA SB SC -> node id, or +GRV-NONE+."
           (declare (type (unsigned-byte 1) mac) (type s32 index) (type u32 sa sb sc) (ignorable sa sb sc))
           (if (= mac 1) (case index ,@(nreverse mac) (otherwise +grv-none+)) (case index ,@(nreverse ilu) (otherwise +grv-none+))))
         (defun nv2a-grv-covered-p (mac index) (declare (type (unsigned-byte 1) mac) (type s32 index))
           (if (= mac 1) (case index ,@(nreverse cmac) (otherwise 0)) (case index ,@(nreverse cilu) (otherwise 0))))
         (eval-when (:compile-toplevel :load-toplevel :execute) (export '(nv2a-grv-op nv2a-grv-covered-p)))))))

(define-nv2a-grv)
