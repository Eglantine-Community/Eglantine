;;;; opmatch.lisp - one operation (a lambda in core's vocabulary) matched on a scalar host's tiles, each plan proved by SAT.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The BURS cover first (tile.lisp's COVER), its plan proved equal by SAT under the operation's
;;;; definedness; else the cheapest single tile proved equal, its operands in an order of the same
;;;; kinds. SPIR-V's operations on a GPU's forms (spv.lisp's SPV-MATCH-INT-ON), a guest IR's operations on
;;;; grv's kinds (grvop.lisp) and grv's node kinds and fusions (grvrules.lisp) are matched with it.
;;;;
;;;;   (op-match-on '(lambda (a b) body) rkind okinds host) -> (values cost plan :proved), or nil nil :unmatched

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(op-strip-undef op-plan-expr op-match-on op-sat-find-tile op-kind-width))

  (defun op-strip-undef (body)
    "BODY (if GUARD (undefined...) DEFINED) -> (values DEFINED (not GUARD)); any other BODY -> BODY, nil"
    (if (and (consp body) (eq (car body) 'if) (= (length body) 4) (consp (third body))
             (member (car (third body)) '(undefined undefined-behavior)))
        (values (fourth body) `(not ,(second body)))
        (values body nil)))

  (defun op-kind-width (k) (ecase k (:u32 32) (:f32 32) (:u64 64) (:f64 64) (:bool 1)))

  (defun op-plan-expr (plan tiles)
    "PLAN as a core expression, each tile's defined body with its operands put in"
    (if (eq (car plan) :leaf)
        (second plan)
        (let ((tl (find-if (lambda (x) (and (equal (getf x :op) (second plan)) (eq (getf x :rkind) (third plan))
                                            (equal (getf x :okinds) (fourth plan))))
                           tiles)))
          (unless tl (error "OP-PLAN-EXPR: no tile ~S ~S ~S" (second plan) (third plan) (fourth plan)))
          (sublis (mapcar #'cons (getf tl :params) (mapcar (lambda (p) (op-plan-expr p tiles)) (cddddr plan)))
                  (tile-defined-body tl)))))

  (defun op-prove-plan-eq (a b fields assume &optional w)
    "A = B under ASSUME: equal canonical forms are (reflexivity: the float forms included, whose free
     functions the SAT model does not pair across the sides when a NaN result runs), else by SAT; a form the
     prover reads only at a width asked (a deposit at a variable place) on the result's W bits; when SAT
     leaves a float free function unpaired across sides, congruence on matching pure heads proves equal args."
    (let ((ca (canon (let-inline a))) (cb (canon (let-inline b))))
      (if (equal ca cb)
          '(:proved)
          (let ((r (prove-same a b :fields fields :assume assume)))
            (cond ((eq (car r) :proved) r)
                  ((and w (eq (car r) :unsupported))
                   (prove-same `(wrap ,w ,a) `(wrap ,w ,b) :fields fields :assume assume))
                  ((and (consp ca) (consp cb) (eq (car ca) (car cb)) (= (length ca) (length cb))
                        (member (car ca) '(fadd fsub fmul fdiv ffma fsqrt fminnum fmaxnum
                                           fexp2 flog2 fsin fcos fpow fround-int flt fle feq))
                        (every (lambda (x y) (eq (car (op-prove-plan-eq x y fields assume)) :proved))
                               (cdr ca) (cdr cb)))
                   '(:proved))
                  (t r))))))

  (defun op-operand-orders (params okinds t-okinds)
    "the orders of PARAMS whose kinds are T-OKINDS"
    (let ((n (length params)) (out nil))
      (labels ((perms (l) (if (null l) '(()) (loop for x in l append (mapcar (lambda (p) (cons x p)) (perms (remove x l)))))))
        (dolist (idx (if (<= n 3) (perms (loop for i below n collect i)) (list (loop for i below n collect i))))
          (when (equal (mapcar (lambda (i) (nth i okinds)) idx) t-okinds)
            (push (mapcar (lambda (i) (nth i params)) idx) out))))
      (nreverse out)))

  (defun op-sat-find-tile (def-body rkind params okinds assume tiles cost)
    "the cheapest single tile of TILES proved equal to DEF-BODY under ASSUME -> (values cost plan)"
    (let ((fields (mapcar (lambda (p k) (cons p (op-kind-width k))) params okinds)) (best nil) (best-plan nil))
      (dolist (tl tiles (values best best-plan))
        (when (and (eq (getf tl :rkind) rkind) (= (length (getf tl :params)) (length params)))
          (let ((c (funcall cost (getf tl :op) rkind)))
            (when (or (null best) (< c best))
              (dolist (args (op-operand-orders params okinds (getf tl :okinds)))
                (let* ((plan (list* :op (getf tl :op) rkind (getf tl :okinds) (mapcar (lambda (p) (list :leaf p)) args)))
                       (guard (nth-value 1 (tile-defined-body tl)))
                       (guard-ok (or (null guard)
                                     (eq (car (prove-same `(b2i ,(sublis (mapcar #'cons (getf tl :params) args) guard)) 0
                                                          :fields fields :assume assume))
                                         :proved))))
                  (when (and guard-ok
                             (eq (car (op-prove-plan-eq def-body (op-plan-expr plan tiles) fields assume)) :proved))
                    (setq best c best-plan plan)
                    (return))))))))))

  (defun op-match-on (lambda-form rkind okinds host)
    "the operation LAMBDA-FORM ((lambda params body) in core's vocabulary, its result RKIND, its operands
     OKINDS) on HOST -> (values cost plan :proved), or (values nil nil :unmatched): SPIR-V's operations
     (spv.lisp's SPV-MATCH-INT-ON) and grv's node kinds (grvrules.lisp) alike"
    (let* ((lam (canon (let-inline lambda-form)))
           (params (second lam)) (body (car (last (cddr lam))))
           (tiles (funcall (host-entry host :tiles))) (cost (host-entry host :cost))
           (fields (mapcar (lambda (p k) (cons p (op-kind-width k))) params okinds)))
      (multiple-value-bind (def-body assume) (op-strip-undef body)
        (multiple-value-bind (c plan)
            (with-isel-host (host) (cover (explicit-conditions def-body) rkind params (make-hash-table :test 'equal)))
          (when (and plan (eq (car (op-prove-plan-eq def-body (op-plan-expr plan tiles) fields assume
                                                     (op-kind-width rkind)))
                              :proved))
            (return-from op-match-on (values c plan :proved))))
        (multiple-value-bind (c plan) (op-sat-find-tile def-body rkind params okinds assume tiles cost)
          (if plan (values c plan :proved) (values nil nil :unmatched)))))))
