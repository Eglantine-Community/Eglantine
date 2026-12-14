;;;; gena64.lisp - emitters made from isel plans, at build time: the A64 scalar, FP and NEON forms of a plan.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The host layer of gen.lisp for A64 (src/isel/a64.lisp + a64vec.lisp tiles, emita64.lisp + veca64.lisp +
;;;; spacea64.lisp runtime). A plan node is (:op op rkind okinds child...) or (:leaf x) or (:static test a b):
;;;;
;;;;   a form       its encoding (:insn), fixed fields (:fixed, :bits), operand fields (:fields), repeated
;;;;                fields (:same) and immediate expressions (:exprs); three-address into Rd (GPR for :i64,
;;;;                V register for :v128/:f32/:f64), with tied first operand copied into Rd first (MOVK, MLA,
;;;;                FMLA, BSL, INS)
;;;;   comparison   (:cc producer width cond imm consumer) for scalar integers and (:fcc fmt cond consumer)
;;;;                for scalar FP (FCMP + CSET/FCSEL)
;;;;   memory       (:mem :load/:store/:store-whole/:store-swap w) on flat [membase, Waddr, UXTW] (8..128 bits)
;;;;                and (:smem :load/:store w) on a declared secondary space (spacea64.lisp)
;;;;   7-bit shift  (:shift7 :left/:right) via REC-A64-SHIFT7
;;;;
;;;; Shared subplans (gen.lisp's VARIANT-SHARE) are computed once and pinned in their GPR or V register until
;;;; their last reader, matching gen.lisp's SHARED-TEMPS and avoiding redundant memory reads.

(in-package :rec)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun tile-of (op)
    "the A64 tile OP (src/isel/a64.lisp and a64vec.lisp)"
    (isel::a64-tile-of op))

  (defun host-tile-traps-p (op)
    "no A64 form traps on what it reads (integer division by zero yields 0)"
    (declare (ignore op))
    nil)

  ;; what gen.lisp asks of a host that x86 answers from its forms (genx86.lisp)
  (defun pool-operands (plan) plan)
  (defun writes-pool-operands (writes) writes)
  (defun non-evex-vec-bounce-count (plan) (declare (ignore plan)) 0)
  (defun fixed-temps (op) (declare (ignore op)) nil)
  (defun implicit-result-p (op) (declare (ignore op)) nil)
  (defun result-in-operand-p (plan)
    "does PLAN's form write its result into one of its operands? A64 forms write Rd, except tied ones (MOVK, MLA, BSL, INS)"
    (and (eq (car plan) :op) (stringp (second plan)) (getf (tile-of (second plan)) :tied) t))

  (defun tied-operand (plan)
    "the operand of PLAN's form that its result is written over: the first, for a :tied tile (MOVK, MLA,
     FMLA, BSL, INS); else nil"
    (and (result-in-operand-p plan) 0))

  (defun copy-units (kind)
    "A64's price of the copy of a value of KIND that a tied form takes (gen.lisp, SPILL-KEY-COST): the ORR that
     REC-VMOV (a V register) or REC-MOV (a general one) writes; 0 for another kind"
    (case kind
      (:v128 (isel::a64-cost "orr-advsimd-reg/q1" :v128))
      (:i64 (isel::a64-cost (getf (a64-glue-form :move '(0 (:reg isel::a)) '(:i64 :i64) '(logior 0 (:reg isel::a))) :op)
                            :i64))
      (t 0)))

  (defun a64-vec-kind-p (kind)
    "does KIND live in an A64 SIMD/FP V register?"
    (member kind '(:v128 :f32 :f64)))

  (defun gen-plan (plan kind want &optional share path)
    "-> the forms emitting PLAN (a value of KIND), the variable holding its result register (nil for an
     effect), and the variables to bind (name . type); WANT: the preferred result register (a form). SHARE and
     PATH are gen.lisp's (VARIANT-SHARE): repeated subplans are computed once and pinned until their last reader."
    (let ((forms nil) (vars nil) (n 0) (frames nil))
      (labels ((new-var (type)
                 (let ((v (intern (format nil "V~D" (incf n)) :rec)))
                   (push (cons v type) vars)
                   v))
               (leaf (x kind)
                 (cond
                   ((eq kind :space)
                    (let ((v (new-var 'u64)))
                      (push `(setq ,v ,(if (integerp x) x 0)) forms)
                      v))
                   ((eq kind :v128)
                    (let ((v (new-var 'u8)))
                      (cond ((and (consp x) (eq (car x) :reg))
                             (push `(setq ,v (rec-vec-in ,(second x))) forms))
                            ((and (consp x) (eq (car x) :slot))
                             (push `(setq ,v (rec-vstate-in (rec-state-off ,(second x)))) forms))
                            ((and (consp x) (eq (car x) :rf) (cddr x))
                             (push `(setq ,v (rec-vstate-in (rec-file-off ,(second x) ,(third x)))) forms))
                            ((and (consp x) (keywordp (car x)))
                             (error "gena64: no emitter for 128-bit leaf ~S" x))
                            (t (let ((c (new-var '(unsigned-byte 128))))
                                 (push `(setq ,c (wrap 128 ,x)) forms)
                                 (push `(setq ,v (rec-vconst-in (ldb (byte 64 64) ,c) (ldb (byte 64 0) ,c)))
                                       forms))))
                      v))
                   ((member kind '(:f32 :f64))
                    (let ((v (new-var 'u8)) (fw (if (eq kind :f32) 32 64)))
                      (cond ((and (consp x) (eq (car x) :fpr))
                             (push `(setq ,v (rec-fstate-in (rec-fpr-off ,(second x)) ,fw)) forms))
                            ((and (consp x) (eq (car x) :slot))
                             (push `(setq ,v (rec-fstate-in (rec-state-off ,(second x)) ,fw)) forms))
                            ((and (consp x) (eq (car x) :rf) (cddr x))
                             (push `(setq ,v (rec-fstate-in (rec-file-off ,(second x) ,(third x)) ,fw)) forms))
                            ((and (consp x) (keywordp (car x)))
                             (error "gena64: no emitter for ~S leaf ~S" kind x))
                            (t (push `(setq ,v (rec-fconst-in ,fw (wrap ,fw ,x))) forms)))
                      v))
                   (t
                    (multiple-value-bind (expr type) (rec-scalar-leaf x kind)
                      (let ((v (new-var type)))
                        (push `(setq ,v ,expr) forms)
                        v)))))
               (branch (p kind want)
                 (let ((saved forms))
                   (setq forms nil)
                   (let* ((r (and p (node p kind want))) (mine (nreverse forms)))
                     (setq forms saved)
                     (values mine r))))
               (operands (p)
                 "each operand of form node P computed in *OPERAND-ORDER*, returned in P's operand order"
                 (let ((out (make-list (length (cddddr p)))))
                   (dolist (o (isel::ordered-operands p) out)
                     (setf (nth (first o) out) (node (second o) (third o) 255)))))
               (free-operands (args okinds gpr-keep vec-keep)
                 (loop for a in args for k in okinds
                       do (cond ((eq k :i64) (push `(rec-temp-free ,a ,gpr-keep) forms))
                                ((a64-vec-kind-p k) (push `(rec-vtemp-free ,a ,vec-keep) forms)))))
               (cc-node (p want)
                 (let ((tile (tile-of (second p))) (args (operands p)) (r (new-var 'u8)))
                   (push `(rec-a64 ,(a64-cc-word tile (first args) (second args))) forms)
                   (push `(setq ,r (rec-dest ,want 255 255 255)) forms)
                   (push `(rec-a64 ,(a64-consumer-word tile r args)) forms)
                   (free-operands args (fourth p) r 255)
                   r))
               (fcc-node (p want)
                 (let* ((tile (tile-of (second p)))
                        (args (operands p))
                        (is-vec (a64-vec-kind-p (third p)))
                        (r (new-var 'u8)))
                   (push `(rec-a64 ,(a64-fcc-word tile (first args) (second args))) forms)
                   (push `(setq ,r ,(if is-vec
                                        `(rec-vdest ,want 255 255 255)
                                        `(rec-dest ,want 255 255 255)))
                         forms)
                   (push `(rec-a64 ,(a64-fconsumer-word tile r args)) forms)
                   (free-operands args (fourth p) (if is-vec 255 r) (if is-vec r 255))
                   r))
               (mem-node (p want)
                 (destructuring-bind ((m what w) rkind okinds &rest children) (cdr p)
                   (declare (ignore m children))
                   (let ((args (operands p)) (is-vec (eq rkind :v128)))
                     (if (eq what :load)
                         (let ((r (new-var 'u8)))
                           (push `(setq ,r ,(if is-vec
                                                `(rec-vdest ,want 255 255 255)
                                                `(rec-dest ,want 255 255 255)))
                                 forms)
                           (if (= w 128)
                               (push `(rec-a64-vmem 1 ,r ,(first args)) forms)
                               (push `(rec-a64-mem 1 ,w ,r ,(first args)) forms))
                           (free-operands args okinds (if is-vec 255 r) (if is-vec r 255))
                           r)
                         (progn
                           (cond ((= w 128)
                                  (push `(rec-a64-vmem 0 ,(first args) ,(second args)) forms))
                                 ((eq what :store-swap)
                                  (push `(progn (rec-a64-rev16 17 ,(first args)) (rec-a64-mem 0 ,w 17 ,(second args))) forms))
                                 (t
                                  (push `(rec-a64-mem 0 ,w ,(first args) ,(second args)) forms)))
                           (free-operands args okinds 255 255)
                           nil)))))
               (smem-node (p want)
                 (destructuring-bind ((m what w) rkind okinds &rest children) (cdr p)
                   (declare (ignore m children))
                   (let ((args (operands p)) (is-vec (eq rkind :v128)))
                     (if (eq what :load)
                         (let ((r (new-var 'u8)))
                           (push `(setq ,r ,(if is-vec
                                                `(rec-vdest ,want 255 255 255)
                                                `(rec-dest ,want 255 255 255)))
                                 forms)
                           (push `(rec-a64-space 1 ,w ,r ,(first args)) forms)
                           (free-operands args okinds (if is-vec 255 r) (if is-vec r 255))
                           r)
                         (progn
                           ;; args: (v addr space)
                           (push `(rec-a64-space 0 ,w ,(first args) ,(second args)) forms)
                           ;; keep the address in a dedicated register or record before freeing:
                           ;; rec-space-store-check runs at instruction end, so preserve addr in *rec-store-reg*
                           ;; (do not free addr until after rec-space-store-check, or copy to a scratch temp).
                           (push `(rec-space-stored ,(second args) ,(floor w 8)) forms)
                           (when (a64-vec-kind-p (first okinds))
                             (push `(rec-vtemp-free ,(first args) 255) forms))
                           (when (eq (first okinds) :i64)
                             (push `(rec-temp-free ,(first args) ,(second args)) forms))
                           nil)))))
               (shift7-node (p want)
                 (let ((args (operands p)) (r (new-var 'u8)))
                   (push `(setq ,r (rec-dest ,want 255 255 255)) forms)
                   (push `(rec-a64-shift7 ,(if (eq (second (second p)) :left) 1 0) ,r ,(first args) ,(second args)) forms)
                   (free-operands args (fourth p) r 255)
                   r))
               (fp-node (p want)
                 "GPR-hosted scalar FP tile (:xmm INNER-OP): FMOV float GPR operands into V temps, run the
                  scalar FP form or (:fcc ...) pair, and FMOV any float result back to a GPR."
                 (let* ((tile (tile-of (second p)))
                        (inner-op (second (second p)))
                        (inner-tile (tile-of inner-op))
                        (widths (getf tile :widths))
                        (rwidth (getf tile :rwidth))
                        (okinds (fourth p))
                        (args (operands p))
                        (vtemps nil)
                        (vargs (loop for a in args for w in widths
                                     collect (if w
                                                 (let ((v (new-var 'u8)))
                                                   (push `(setq ,v (rec-vtemp)) forms)
                                                   (push `(rec-g2f ,w ,v ,a) forms)
                                                   (push v vtemps)
                                                   v)
                                                 a)))
                        (r (new-var 'u8)))
                   (setq vtemps (nreverse vtemps))
                   (flet ((vdest ()
                            (or (first vtemps)
                                (let ((v (new-var 'u8)))
                                  (push `(setq ,v (rec-vtemp)) forms)
                                  (push v vtemps)
                                  v))))
                     (cond
                       ((and (consp inner-op) (eq (car inner-op) :fcc))
                        (push `(rec-a64 ,(a64-fcc-word inner-tile (first vargs) (second vargs))) forms)
                        (if rwidth
                            (let ((vr (vdest)))
                              (push `(rec-a64 ,(a64-fconsumer-word inner-tile vr vargs)) forms)
                              (push `(setq ,r (rec-dest ,want 255 255 255)) forms)
                              (push `(rec-f2g ,rwidth ,r ,vr) forms))
                            (progn
                              (push `(setq ,r (rec-dest ,want 255 255 255)) forms)
                              (push `(rec-a64 ,(a64-fconsumer-word inner-tile r vargs)) forms))))
                       (rwidth
                        (let ((vr (vdest)))
                          (push `(rec-a64 ,(a64-form-word inner-tile vr vargs)) forms)
                          (push `(setq ,r (rec-dest ,want 255 255 255)) forms)
                          (push `(rec-f2g ,rwidth ,r ,vr) forms)))
                       (t
                        (push `(setq ,r (rec-dest ,want 255 255 255)) forms)
                        (push `(rec-a64 ,(a64-form-word inner-tile r vargs)) forms))))
                   (dolist (v vtemps) (push `(rec-vtemp-free ,v 255) forms))
                   (free-operands args okinds r 255)
                   r))
               (form-node (p want)
                 (let* ((tile (tile-of (second p)))
                        (rkind (third p))
                        (okinds (fourth p))
                        (is-vec (a64-vec-kind-p rkind))
                        (args (operands p))
                        (tied (getf tile :tied))
                        (same-class-regs (loop for a in args for k in okinds
                                               when (if is-vec (a64-vec-kind-p k) (eq k :i64))
                                                 collect a))
                        (r (new-var 'u8)))
                   (push `(setq ,r ,(if is-vec
                                        `(rec-vdest ,want ,(if tied (first args) 255)
                                                    ,(or (second same-class-regs) 255)
                                                    ,(or (third same-class-regs) 255))
                                        `(rec-dest ,want ,(if tied (first args) 255)
                                                   ,(or (second same-class-regs) 255)
                                                   ,(or (third same-class-regs) 255))))
                         forms)
                   (push `(rec-a64 ,(a64-form-word tile r args)) forms)
                   (free-operands args okinds (if is-vec 255 r) (if is-vec r 255))
                   r))
               (compute (p kind want)
                 (cond
                   ((eq (car p) :leaf) (leaf (second p) kind))
                   ((eq (car p) :static)
                    (let ((r (and (not (eq kind :effect)) (new-var 'u8))) (outer path))
                      (multiple-value-bind (fa ra) (progn (setq path (cons (list p 1) outer)) (branch (third p) kind want))
                        (multiple-value-bind (fb rb) (progn (setq path (cons (list p 2) outer)) (branch (fourth p) kind want))
                          (setq path outer)
                          (push `(if ,(second p)
                                     (progn ,@fa ,@(and r ra `((setq ,r ,ra))))
                                     (progn ,@fb ,@(and r rb `((setq ,r ,rb)))))
                                forms)))
                      r))
                   ((and (consp (second p)) (eq (car (second p)) :cc)) (cc-node p want))
                   ((and (consp (second p)) (eq (car (second p)) :fcc)) (fcc-node p want))
                   ((and (consp (second p)) (eq (car (second p)) :xmm)) (fp-node p want))
                   ((and (consp (second p)) (eq (car (second p)) :mem)) (mem-node p want))
                   ((and (consp (second p)) (eq (car (second p)) :smem)) (smem-node p want))
                   ((and (consp (second p)) (eq (car (second p)) :shift7)) (shift7-node p want))
                   ((stringp (second p)) (form-node p want))
                   (t (error "gena64: no emitter for the plan node ~S" (second p)))))
               (prefix-p (a b)
                 "is static path A a prefix of path B (i.e. A dominates B)?"
                 (let ((na (length a)) (nb (length b)))
                   (and (<= na nb) (equal a (nthcdr (- nb na) b)))))
               (node (p kind want)
                 (let* ((shareable (and share (member kind '(:i64 :v128))
                                        (not (pool-leaf-p p kind))
                                        (not (eq (car p) :static))))
                        (use (and shareable (assoc (cons kind p) (getf (cdr share) :uses) :test #'equal)))
                        (multi (and use (> (cdr use) 1)))
                        (def (and multi (find-if (lambda (d) (and (equal (first d) (cons kind p))
                                                                  (prefix-p (second d) path)))
                                                 (getf (cdr share) :defs)))))
                   (cond
                     (def
                      ;; already computed in a dominating path: decrement remaining uses and unpin on last reader
                      ;; unless under a static choice, live in an enclosing form, or held for commit (fourth = nil)
                      (let ((reg (third def)))
                        (when path (setf (fourth def) nil))
                        (when (fourth def)
                          (decf (fourth def))
                          (when (= (fourth def) 0)
                            (if (some (lambda (f) (member (first def) f :test #'equal)) frames)
                                (setf (fourth def) nil)
                                (push (if (eq kind :v128) `(rec-vunpin ,reg) `(rec-unpin ,reg)) forms))))
                        (when frames (push (first def) (first frames)))
                        reg))
                     (multi
                      ;; first occurrence of a shared subplan: compute once (ignoring WANT so aliases stay clean), pin
                      (push nil frames)
                      (let ((reg (compute p kind 255)))
                        (pop frames)
                        (push (if (eq kind :v128) `(rec-vpin ,reg) `(rec-pin ,reg)) forms)
                        (push (list (cons kind p) path reg (and (null path) (1- (cdr use)))) (getf (cdr share) :defs))
                        (when frames (push (cons kind p) (first frames)))
                        reg))
                     (t
                      (if (eq (car p) :op)
                          (progn (push nil frames)
                                 (prog1 (compute p kind want) (pop frames)))
                          (compute p kind want)))))))
        (let ((root (node plan kind want)))
          ;; a shared value that is this write's result stays pinned until the instruction commits
          (when (and share root)
            (dolist (d (getf (cdr share) :defs))
              (when (eq (third d) root)
                (setf (fourth d) nil)
                (when (and forms (member (car (first forms)) '(rec-unpin rec-vunpin)) (eq (second (first forms)) root))
                  (pop forms)))))
          ;; gen.lisp commits :f32/:f64 roots via scalar rec-state-out (which expects a GPR):
          ;; move the final scalar FP V-register result to a GPR via FMOV and free the V temp.
          (when (and root (member kind '(:f32 :f64)))
            (let ((g (new-var 'u8)))
              (push `(setq ,g (rec-dest ,want 255 255 255)) forms)
              (push `(rec-f2g ,(if (eq kind :f32) 32 64) ,g ,root) forms)
              (push `(rec-vtemp-free ,root 255) forms)
              (setq root g)))
          (values (nreverse forms) root (nreverse vars)))))))
