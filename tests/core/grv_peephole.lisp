;;;; grv_peephole.lisp - pure :core tests for lifted arch-neutral RVSDG (grv) + solver-derived peephole hook (#2497).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded with ONLY XSPE_CORE + XSPE_CORE_GRV (zero src/isel/ or src/isa/ files), proving the lifted
;;;; RVSDG core and solver-derived peephole extension hook are 100% arch-neutral.

(in-package :core)

(defparameter *gp-checks* 0)

(defun gp-assert (cond msg)
  (unless cond (error "core_grv_peephole FAIL: ~A" msg))
  (setq *gp-checks* (+ *gp-checks* 1)))

(defun gp-assert-invalid (name kind pat repl msg &key (cost-before 0) (cost-after 0) model)
  (multiple-value-bind (ok why)
      (grv-peephole-check name kind pat repl :cost-before cost-before :cost-after cost-after :model model)
    (gp-assert (and (not ok) (stringp why)) msg)))

;;; 1. Budget gate & provenance registration / priority / isolation

(defun test-budget-and-registry ()
  (gp-assert (not (grv-peephole-budget-exceeded-p 4 10)) "within default budget")
  (gp-assert (grv-peephole-budget-exceeded-p 9 10) "depth exceeds default budget")
  (gp-assert (grv-peephole-budget-exceeded-p 4 17) "cost exceeds default budget")
  (gp-assert (grv-peephole-budget-exceeded-p 5 5 :max-depth 4 :max-cost 10) "custom max-depth")

  (let ((saved *grv-peepholes*))
    (with-grv-peepholes nil
      (gp-assert (null (grv-peephole-list)) "empty scoped registry")
      (let ((r1 (grv-register-peephole
                 'low-savings "xor" '(a ("not" a)) '(:const #xFFFFFFFF)
                 :cost-before 4 :cost-after 2 :tree-depth 9 :emit-budget 8
                 :derived-from '(:solver :depth-overflow :xor-not)))
            (r2 (grv-register-peephole
                 'high-savings "add" '(("add" a 1) 1) '(:node "add" a (:const 2))
                 :cost-before 10 :cost-after 3 :tree-depth 12 :emit-budget 8
                 :derived-from '(:solver :depth-overflow :add-const))))
        (gp-assert (grv-peephole-p r1) "r1 struct")
        (gp-assert (= (grvp-priority r1) 2) "r1 default priority = cost-before - cost-after")
        (gp-assert (= (grvp-priority r2) 7) "r2 default priority = 7")
        (gp-assert (= (grvp-tree-depth r2) 12) "r2 provenance tree-depth")
        (gp-assert (= (grvp-emit-budget r2) 8) "r2 provenance emit-budget")
        (gp-assert (equal (grvp-derived-from r2) '(:solver :depth-overflow :add-const)) "r2 provenance tag")
        (gp-assert (eq (grvp-name (first (grv-peephole-list))) 'high-savings) "priority descending order")
        ;; Idempotent update by name
        (grv-register-peephole
         'low-savings "xor" '(a ("not" a)) '(:const #xFFFFFFFF)
         :cost-before 20 :cost-after 1 :tree-depth 14 :emit-budget 8
         :derived-from '(:solver :updated))
        (gp-assert (= (length (grv-peephole-list)) 2) "re-registration does not duplicate")
        (gp-assert (eq (grvp-name (first (grv-peephole-list))) 'low-savings) "updated priority re-sorted first")
        (gp-assert (eq (grv-find-peephole 'high-savings) r2) "find by name")
        (gp-assert (grv-unregister-peephole 'high-savings) "unregister returns t")
        (gp-assert (not (grv-unregister-peephole 'high-savings)) "second unregister returns nil")
        (gp-assert (= (length (grv-peephole-list)) 1) "1 rule remains")
        (grv-clear-peepholes)
        (gp-assert (null (grv-peephole-list)) "cleared")))
    (gp-assert (eq *grv-peepholes* saved) "scoped binding restored")))

;;; 2. Validation guards (pure-only, arity, types, cost monotonicity)

(defun test-validation ()
  (gp-assert-invalid 'bad-eff "store" '(s a v) 's "reject effectful root kind store")
  (gp-assert-invalid 'bad-gamma "gamma" '(p) 'p "reject structural root kind gamma")
  (gp-assert-invalid 'bad-arity "add" '(a) 'a "reject wrong pattern arity")
  (gp-assert-invalid 'bad-cost "add" '(a b) 'a "reject non-decreasing cost" :cost-before 4 :cost-after 6)
  (gp-assert-invalid 'bad-type "add" '(a b) '(:node "eq" a b) "reject replacement type mismatch (:bool for :u32)")
  (gp-assert-invalid 'bad-leaf "add" '(a b) 'missing "reject unbound replacement leaf"))

;;; 3. Declarative + predicate/builder peepholes, fixed-point convergence & idempotence

(defun test-rewrite-and-idempotence ()
  (with-grv-peepholes nil
    ;; Declarative template rule: (xor (and a b) a) -> (and a (not b))
    (grv-register-peephole
     'xor-and-self "xor" '(("and" a b) a) '(:node "and" a (:node "not" b))
     :cost-before 6 :cost-after 4 :tree-depth 10 :emit-budget 8
     :derived-from '(:solver :boolean-factor))
    ;; Predicate + derived builder rule: (add (add x c1) c2) where c1,c2 are const -> (add x (wrap 32 (+ c1 c2)))
    (grv-register-peephole
     'add-const-assoc "add" '(("add" x c1) c2)
     (lambda (node bindings)
       (declare (ignore node))
       (let* ((x (cdr (assoc 'x bindings)))
              (c1 (grv-imm-of (cdr (assoc 'c1 bindings))))
              (c2 (grv-imm-of (cdr (assoc 'c2 bindings))))
              (sum (wrap 32 (+ c1 c2))))
         (grv "add" x (grv "const" :imm sum))))
     :predicate (lambda (node bindings)
                  (declare (ignore node))
                  (and (grv-const-p (cdr (assoc 'c1 bindings)))
                       (grv-const-p (cdr (assoc 'c2 bindings)))))
     :cost-before 8 :cost-after 3 :tree-depth 11 :emit-budget 8
     :derived-from '(:solver :affine-fold))

    ;; Graph 1: declarative rewrite + multi-step chained constant add folding
    (grv-reset)
    (let* ((p0 (grv "param" :imm 0))
           (p1 (grv "param" :imm 1))
           (chain (grv "add" (grv "add" (grv "add" p0 (grv "const" :imm 3)) (grv "const" :imm 5))
                       (grv "const" :imm 8)))
           (xored (grv "xor" (grv "and" p0 p1) p0))
           (out (grv "add" chain xored)))
      (grv-root out)
      (gp-assert (grv-verify-invariants) "invariants before peepholes")
      (multiple-value-bind (hits live) (grv-apply-peepholes)
        (gp-assert (= hits 3) "2 chained add-const-assoc + 1 xor-and-self = 3 hits")
        (gp-assert (= *grv-peephole-hits* 3) "global hit counter matches")
        (gp-assert (> live 0) "graph remains live")
        (gp-assert (grv-verify-invariants) "invariants after peepholes")
        ;; Verify exact rewritten structure at root: (+ (+ p0 16) (& p0 (~ p1)))
        (let* ((r (aref *grv-root* 0))
               (lhs (grv-arg-of r 0))
               (rhs (grv-arg-of r 1)))
          (gp-assert (= (aref *grv-kind* r) (grv-kind "add")) "root is add")
          (gp-assert (= (aref *grv-kind* lhs) (grv-kind "add")) "lhs is add")
          (gp-assert (= (grv-imm-of (grv-arg-of lhs 1)) 16) "chained constants folded to 16")
          (gp-assert (= (aref *grv-kind* rhs) (grv-kind "and")) "rhs rewritten to and")
          (gp-assert (= (aref *grv-kind* (grv-arg-of rhs 1)) (grv-kind "not")) "rhs arg1 is not"))
        ;; Idempotence: second run performs 0 rewrites and preserves exact arena size & live count
        (let ((n-after *grv-n*))
          (multiple-value-bind (hits2 live2) (grv-apply-peepholes)
            (gp-assert (= hits2 0) "idempotent: second pass has 0 hits")
            (gp-assert (= *grv-n* n-after) "idempotent: arena size unchanged")
            (gp-assert (= live2 live) "idempotent: live count unchanged")
            (gp-assert (grv-verify-invariants) "invariants after second pass")))))))

;;; 4. Priority resolution & float-model gating

(defun test-priority-and-model ()
  (with-grv-peepholes nil
    ;; Two rules on the same pattern: higher-priority rule must win
    (grv-register-peephole
     'prio-low "or" '(("and" a b) a) '(:node "or" a (:const 0))
     :cost-before 5 :cost-after 4 :derived-from '(:solver :low))
    (grv-register-peephole
     'prio-high "or" '(("and" a b) a) 'a
     :cost-before 10 :cost-after 1 :derived-from '(:solver :absorption))
    ;; Unsafe-only rule
    (grv-register-peephole
     'unsafe-only "fadd" '(a #x00000000) 'a
     :cost-before 4 :cost-after 1 :model :unsafe :derived-from '(:solver :unsafe-zero))
    (gp-assert (= (length (grv-peephole-list)) 3) "3 rules registered")
    (let ((*grv-float-model* :exact))
      (gp-assert (= (length (grv-active-peephole-list)) 2) "unsafe rule inactive under :exact"))
    (let ((*grv-float-model* :unsafe))
      (gp-assert (= (length (grv-active-peephole-list)) 3) "unsafe rule active under :unsafe"))
    (grv-reset)
    (let* ((a (grv "param" :imm 0))
           (b (grv "param" :imm 1))
           (top (grv "or" (grv "and" a b) a)))
      (grv-root top)
      (multiple-value-bind (hits live) (grv-apply-peepholes)
        (declare (ignore live))
        (gp-assert (= hits 1) "absorption rule fired once")
        (gp-assert (= (aref *grv-kind* (aref *grv-root* 0)) (grv-kind "param")) "high-priority rule absorbed to param")
        (gp-assert (grv-verify-invariants) "invariants after priority test")))))

;;; 5. Structured regions (gamma + theta + memory store/join) invariant preservation

(defun test-regions-preserved ()
  (with-grv-peepholes nil
    ;; Multi-form pattern representing solver-derived peephole (e.g., 8-bit masked double-shift collapse)
    (grv-register-peephole
     'double-and-mask "and" '(("and" x m1) m2)
     (lambda (node bindings)
       (declare (ignore node))
       (let ((x (cdr (assoc 'x bindings)))
             (m (logand (grv-imm-of (cdr (assoc 'm1 bindings)))
                        (grv-imm-of (cdr (assoc 'm2 bindings))))))
         (grv "and" x (grv "const" :imm m))))
     :predicate (lambda (node bindings)
                  (declare (ignore node))
                  (and (grv-const-p (cdr (assoc 'm1 bindings)))
                       (grv-const-p (cdr (assoc 'm2 bindings)))))
     :cost-before 6 :cost-after 3 :tree-depth 10 :emit-budget 8
     :derived-from '(:solver :mask-narrow))

    (grv-reset)
    (let* ((s0 (grv "state0" :imm 0))
           (p0 (grv "param" :imm 0))
           (lane (grv "local-id" :imm 0))
           (c0 (grv "const" :imm 0))
           (c1 (grv "const" :imm 1))
           (c4 (grv "const" :imm 4))
           ;; Gamma with rewritable expr + store effect in then arm, pure expr in else arm
           (rt (grv-region-open))
           (tm (grv "and" (grv "and" lane (grv "const" :imm #xFF)) (grv "const" :imm #x0F)))
           (st (grv "store" s0 p0 tm :imm 0))
           (rt-c (progn (grv-stage 0 st) (grv-stage 1 tm) (grv-region-close rt 2)))
           (re (grv-region-open))
           (em (grv "and" (grv "and" p0 (grv "const" :imm #xFFFF)) (grv "const" :imm #xFF)))
           (re-c (progn (grv-stage 0 s0) (grv-stage 1 em) (grv-region-close re 2)))
           (g (grv-gamma (grv "ult" lane c4) rt re))
           (gs (grv-out g 0 +grv-state+))
           (gv (grv-out g 1 +grv-u32+))
           ;; Theta loop carrying counter & accumulator with rewritable mask in body
           (lb (grv-theta-open 2))
           (li (grv-arg lb 0 +grv-u32+))
           (la (grv-arg lb 1 +grv-u32+))
           (lin (grv "add" li c1))
           (lan (grv "add" la (grv "and" (grv "and" li (grv "const" :imm #xFF)) (grv "const" :imm #x3F))))
           (lb-c (progn (grv-stage 0 lin) (grv-stage 1 lan) (grv-stage 2 (grv "ult" lin c4))
                        (grv-region-close lb 3)))
           (th (progn (grv-stage 0 c0) (grv-stage 1 gv) (grv-theta lb 2)))
           (th-a (grv-out th 1 +grv-u32+))
           ;; Final load + join + store
           (ld (grv "load" gs p0 :imm 0))
           (jn (progn (grv-stage 0 gs) (grv-stage 1 ld) (grv-join 2)))
           (fin (grv "store" jn p0 (grv "add" ld th-a) :imm 0)))
      (declare (ignorable rt-c re-c lb-c))
      (grv-root fin)
      (gp-assert (grv-verify-invariants) "region graph invariants before")
      (multiple-value-bind (hits live) (grv-apply-peepholes)
        (gp-assert (= hits 3) "all 3 nested masks inside gamma arms + theta body rewritten")
        (gp-assert (> live 0) "region graph live after rewrite")
        (gp-assert (= *grv-nregions* 4) "root + 2 gamma arms + 1 theta body preserved")
        (gp-assert (grv-verify-invariants) "region graph invariants after")
        ;; Verify uniformity preserved: gamma output is non-uniform (predicate uses local-id), consts uniform
        (let ((found-gamma 0) (found-theta 0) (found-mask-f 0) (found-mask-3f 0))
          (dotimes (x *grv-n*)
            (when (grv-live-p x)
              (let ((k (aref *grv-kind* x)))
                (when (= k (grv-kind "gamma")) (setq found-gamma (+ found-gamma 1)))
                (when (= k (grv-kind "theta")) (setq found-theta (+ found-theta 1)))
                (when (and (= k (grv-kind "and")) (grv-const-p (grv-arg-of x 1)))
                  (when (= (grv-imm-of (grv-arg-of x 1)) #x0F) (setq found-mask-f (+ found-mask-f 1)))
                  (when (= (grv-imm-of (grv-arg-of x 1)) #x3F) (setq found-mask-3f (+ found-mask-3f 1)))))))
          (gp-assert (= found-gamma 1) "gamma preserved")
          (gp-assert (= found-theta 1) "theta preserved")
          (gp-assert (= found-mask-f 1) "gamma then mask collapsed to #x0F")
          (gp-assert (= found-mask-3f 1) "theta body mask collapsed to #x3F"))
        ;; Idempotence on structured regions
        (multiple-value-bind (hits2 live2) (grv-apply-peepholes)
          (gp-assert (= hits2 0) "region rewrite is idempotent")
          (gp-assert (= live2 live) "region live count stable")
          (gp-assert (grv-verify-invariants) "region invariants after second pass"))))))

;;; 6. Static build-time switch macro GRV-PEEPHOLES-CASE

(defgrv-peephole static-and-or-absorb "and" (("or" a b) a) a
  :cost-before 5 :cost-after 1 :tree-depth 10 :emit-budget 8
  :derived-from (:solver :static-switch-test))

(defun gp-static-dispatch (kind type a b c n)
  (declare (type u32 kind type a b c n))
  (grv-peepholes-case kind type a b c n))

(defun test-static-switch ()
  (grv-reset)
  (let* ((a (grv "param" :imm 0))
         (b (grv "param" :imm 1))
         (or-ab (grv "or" a b))
         (r (gp-static-dispatch (grv-kind "and") +grv-u32+ or-ab a 0 2)))
    (gp-assert (= r (+ a 1)) "static GRV-PEEPHOLES-CASE matched and returned a + 1"))
  (grv-unregister-peephole 'static-and-or-absorb)
  (gp-assert (null (grv-find-peephole 'static-and-or-absorb)) "static test rule cleaned up"))

(test-budget-and-registry)
(test-validation)
(test-rewrite-and-idempotence)
(test-priority-and-model)
(test-regions-preserved)
(test-static-switch)
(host-write-string "core_grv_peephole: ")
(host-write-udec *gp-checks*)
(host-write-string " checks passed")
(host-newline)
