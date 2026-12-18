;;;; grv_peephole_derive.lisp - Phase 1.5 Step 2: automatic solver-derived RVSDG peepholes & grvpass integration (#2497).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded with ONLY XSPE_CORE + XSPE_CORE_GRV (zero src/isel/ or src/isa/ files), proving 100% arch-neutral:
;;;;   1. grvpass no-op guarantee when no peepholes are active (zero overhead, exact parity).
;;;;   2. Data-Oriented flat C99-lowerable runtime peephole table inside plain GRV-P-OPTIMIZE.
;;;;   3. Budget gate: shallow within-budget decision trees derive 0 peepholes.
;;;;   4. Automatic solver decision-tree peephole extraction on Liz's multi-form 8-bit rotate scenario
;;;;      (constant shift, register-loaded shift, and post-call region-out shift variants) with bit-exact
;;;;      GRV-FOLD semantic verification, unsound-candidate rejection, joint GRV-P-OPTIMIZE-WITH-PEEPHOLES
;;;;      fixed point, RVSDG invariant preservation, idempotence, and emit-time decision-step speedup.

(in-package :core)

(defparameter *gpd-checks* 0)

(defun gpd-assert (cond msg)
  (unless cond (error "core_grv_peephole_derive FAIL: ~A" msg))
  (setq *gpd-checks* (+ *gpd-checks* 1)))

;;; Helper: build a pure RVSDG 8-bit left rotate:
;;;   rotl8(x, k1, k2) = (and (or (shl (and x #xFF) k1) (shr (and x #xFF) k2)) #xFF)
(defun gpd-build-rotl8 (x k1 k2)
  (let* ((m255 (grv "const" :imm #xFF))
         (xb (grv "and" x m255)))
    (grv "and" (grv "or" (grv "shl" xb k1) (grv "shr" xb k2)) m255)))

;;; Reference 8-bit left rotate in pure arithmetic (for independent bit-exact checks)
(defun gpd-ref-rotl8 (x k)
  (let ((b (logand x #xFF))
        (s (logand k 7)))
    (if (= s 0)
        b
        (logand (logior (ash b s) (ash b (- s 8))) #xFF))))

;;; 1. grvpass no-op guarantee when no peepholes are active

(defun test-grvpass-noop ()
  (with-grv-peepholes nil
    (grv-rt-peep-clear)
    (let ((n1 0) (l1 0) (n2 0) (l2 0))
      (flet ((make-sample-graph ()
               (grv-reset)
               (let* ((p0 (grv "param" :imm 0))
                      (p1 (grv "param" :imm 1))
                      (c3 (grv "const" :imm 3))
                      (sum (grv "add" (grv "mul" p0 c3) (grv "and" p1 (grv "const" :imm #xFF)))))
                 (grv-root sum))))
        (make-sample-graph)
        (setq l1 (grv-p-optimize) n1 *grv-n*)
        (make-sample-graph)
        (multiple-value-bind (live hits) (grv-p-optimize-with-peepholes :rules nil)
          (setq l2 live n2 *grv-n*)
          (gpd-assert (= hits 0) "no-op rules nil -> 0 hits")))
      (gpd-assert (= l1 l2) "no-op live node count identical")
      (gpd-assert (= n1 n2) "no-op arena size identical")
      (gpd-assert (= *grv-rt-npeeps* 0) "rt peephole table remains empty"))))

;;; 2. Flat C99-lowerable runtime table directly inside plain GRV-P-OPTIMIZE

(defun test-flat-rt-grvpass ()
  (with-grv-peepholes nil
    (grv-register-peephole
     'rt-and-or-absorb "and" '(("or" a b) a) 'a
     :cost-before 6 :cost-after 1 :tree-depth 10 :emit-budget 8
     :derived-from '(:solver :flat-rt-test))
    (grv-register-peephole
     'rt-xor-not-all1 "xor" '(a ("not" a)) '(:const #xFFFFFFFF)
     :cost-before 5 :cost-after 1 :tree-depth 9 :emit-budget 8
     :derived-from '(:solver :flat-rt-test))
    (let ((synced (grv-sync-rt-peepholes)))
      (gpd-assert (= synced 2) "2 declarative rules synced to flat C99-lowerable table")
      (gpd-assert (= *grv-rt-npeeps* 2) "*grv-rt-npeeps* = 2"))
    (grv-reset)
    (let* ((p0 (grv "param" :imm 0))
           (p1 (grv "param" :imm 1))
           (e1 (grv "and" (grv "or" p0 p1) p0))
           (e2 (grv "xor" p1 (grv "not" p1)))
           (top (grv "add" e1 e2)))
      (grv-root top)
      (let ((live (grv-p-optimize)))
        (gpd-assert (> *grv-rt-peep-hits* 0) "plain grv-p-optimize fired flat rt peepholes")
        (gpd-assert (> live 0) "graph live after flat rt optimization")
        (gpd-assert (grv-verify-invariants) "invariants valid after flat rt grv-p-optimize")
        ;; Root should now be (+ p0 #xFFFFFFFF) with no OR/NOT/XOR left
        (let ((r (aref *grv-root* 0)))
          (gpd-assert (= (aref *grv-kind* r) (grv-kind "add")) "root is add")
          (gpd-assert (= (aref *grv-kind* (grv-arg-of r 0)) (grv-kind "param")) "lhs absorbed to param")
          (gpd-assert (and (grv-const-p (grv-arg-of r 1))
                           (= (grv-imm-of (grv-arg-of r 1)) #xFFFFFFFF))
                      "rhs folded to #xFFFFFFFF"))))
    (grv-rt-peep-clear)
    (gpd-assert (= *grv-rt-npeeps* 0) "rt table cleared cleanly")))

;;; 3. Budget gate: within-budget shallow tree derives 0 peepholes

(defun test-within-budget-no-derive ()
  (with-grv-peepholes nil
    (let ((shallow-dt
            '(:branch :test (:const-p b) :cost 1
              :then (:leaf :form const-rhs :cost 2 :replacement a)
              :else (:leaf :form reg-rhs :cost 4))))
      (gpd-assert (= (grv-dtree-depth shallow-dt) 1) "shallow tree depth = 1")
      (gpd-assert (= (grv-dtree-cost shallow-dt) 5) "shallow tree worst cost = 5")
      (multiple-value-bind (rules stats)
          (grv-derive-peepholes-from-dtree 'shallow "add" '(a b) shallow-dt)
        (gpd-assert (null rules) "no rules derived within budget")
        (gpd-assert (null (getf stats :exceeded)) "stats :exceeded is nil")
        (gpd-assert (= (getf stats :derived) 0) "stats :derived = 0")
        (gpd-assert (null (grv-peephole-list)) "registry stays empty")))))

;;; 4. Liz's multi-form 8-bit rotate scenario:
;;;    Deep decision tree (depth 9 > budget 8, worst-case cost 22 > budget 16) classifying
;;;    constant, register-loaded, and post-call (region-out) shift variants.

(defun gpd-make-rotl8-dtree ()
  ;; Root pattern: "and" '(("or" ("shl" ("and" x #xFF) k1) ("shr" ("and" x #xFF) k2)) #xFF)
  ;; Arch-neutral multi-form decision tree classifying constant, register-loaded (param/load),
  ;; and post-call (region-out) 8-bit rotate forms by operand/mask/uniformity facts.
  (let* ((repl-masked-fast '(:node "and" (:node "or" (:node "shl" x k1) (:node "shr" x k2)) (:const #xFF)))
         (repl-unmasked-fast '(:node "and" (:node "or" (:node "shl" x k1)
                                            (:node "shr" (:node "and" x (:const #xFF)) k2))
                                     (:const #xFF)))
         (deep-fallback
           `(:branch :test (:uniform-p x) :cost 2
             :then (:branch :test (:uniform-p k1) :cost 2
                    :then (:branch :test (:const-eq k1 4) :cost 2
                           :then (:leaf :form fallback-uni :cost 8)
                           :else (:leaf :form fallback-gen :cost 10))
                    :else (:leaf :form fallback-lane :cost 10))
             :else (:leaf :form fallback-div :cost 10))))
    `(:branch :test (:const-p k1) :cost 2
      :then (:branch :test (:const-sum-eq k1 k2 8) :cost 2
             :then (:branch :test (:const-range k1 1 7) :cost 1
                    :then (:branch :test (:known-mask x #xFF) :cost 1
                           :then (:leaf :form const-masked :cost 3 :replacement ,repl-masked-fast)
                           :else (:leaf :form const-unmasked :cost 4 :replacement ,repl-unmasked-fast))
                    :else (:leaf :form const-oob :cost 12))
             :else (:leaf :form const-noncomp :cost 12))
      :else (:branch :test (:kind-in k1 ("param" "load")) :cost 2
             :then (:branch :test (:kind-eq k2 "sub") :cost 2
                    :then (:branch :test (:known-mask x #xFF) :cost 1
                           :then (:leaf :form reg-masked :cost 5 :replacement ,repl-masked-fast)
                           :else (:leaf :form reg-unmasked :cost 6 :replacement ,repl-unmasked-fast))
                    :else ,deep-fallback)
             :else (:branch :test (:kind-eq k1 "out") :cost 2
                    :then (:branch :test (:kind-eq k2 "sub") :cost 2
                           :then (:branch :test (:known-mask x #xFF) :cost 1
                                  :then (:leaf :form postcall-masked :cost 7 :replacement ,repl-masked-fast)
                                  :else (:leaf :form postcall-unmasked :cost 8 :replacement ,repl-unmasked-fast))
                           :else ,deep-fallback)
                    :else ,deep-fallback)))))

(defun gpd-verify-rotl8-candidate (form repl pred conds)
  "arch-neutral semantic verifier callback for GRV-DERIVE-PEEPHOLES-FROM-DTREE:
   constructs a representative RVSDG test graph for FORM and verifies bit-exact equality
   between original rotl8 and derived REPL across boundary + pseudo-random values via GRV-FOLD."
  (declare (ignore conds))
  (let ((samples-x '(0 1 #x5A #x80 #xFF #x12345678 #xDEADBEEF #xFFFFFFFF))
        (samples-k '(1 2 3 4 5 6 7)))
    (grv-reset)
    (let* ((raw-x (grv "param" :imm 0))
           (x (if (member form '(const-masked reg-masked postcall-masked))
                  (grv "and" raw-x (grv "const" :imm #xFF))
                  raw-x))
           (k1 (cond ((member form '(const-masked const-unmasked)) (grv "const" :imm 3))
                     ((member form '(reg-masked reg-unmasked)) (grv "param" :imm 1))
                     ((member form '(postcall-masked postcall-unmasked))
                      (let* ((rt (grv-region-open))
                             (v1 (grv "param" :imm 1))
                             (c1 (progn (grv-stage 0 v1) (grv-region-close rt 1)))
                             (re (grv-region-open))
                             (v2 (grv "param" :imm 2))
                             (c2 (progn (grv-stage 0 v2) (grv-region-close re 1)))
                             (g (grv-gamma (grv "eq" (grv "param" :imm 3) (grv "const" :imm 0)) rt re)))
                        (declare (ignorable c1 c2))
                        (grv-out g 0 +grv-u32+)))
                     (t (grv "param" :imm 1))))
           (k2 (cond ((member form '(const-masked const-unmasked)) (grv "const" :imm 5))
                     (t (grv "sub" (grv "const" :imm 8) k1))))
           (orig (gpd-build-rotl8 x k1 k2)))
      (multiple-value-bind (ok bindings)
          (grv-peephole-match-pattern
           '(("or" ("shl" ("and" x #xFF) k1) ("shr" ("and" x #xFF) k2)) #xFF)
           orig)
        (unless ok (return-from gpd-verify-rotl8-candidate nil))
        (when (and pred (not (funcall pred orig bindings)))
          (return-from gpd-verify-rotl8-candidate nil))
        (let ((rewritten (grv-peephole-build repl orig bindings +grv-u32+))
              (vecs nil)
              (leaves (if (grv-const-p k1) (list raw-x) (list raw-x k1))))
          (dolist (xv samples-x)
            (if (grv-const-p k1)
                (push (list xv) vecs)
                (dolist (kv samples-k)
                  (push (list xv kv) vecs))))
          (multiple-value-bind (same bad)
              (grv-verify-peephole-semantics orig rewritten leaves vecs)
            (and same (= bad 0))))))))

(defun test-rotl8-auto-derivation-and-fastpath ()
  (let ((dt (gpd-make-rotl8-dtree))
        (root-pat '(("or" ("shl" ("and" x #xFF) k1) ("shr" ("and" x #xFF) k2)) #xFF)))
    ;; Verify decision tree exceeds default emit budget (depth > 8 or cost > 16)
    (let ((d (grv-dtree-depth dt))
          (c (grv-dtree-cost dt)))
      (gpd-assert (= d 7) "rotl8 dtree depth = 7")
      (gpd-assert (= c 24) "rotl8 dtree worst-case cost = 24 (> default budget 16)")
      (gpd-assert (grv-peephole-budget-exceeded-p d c) "rotl8 dtree exceeds real-time emit budget"))

    ;; Test automatic derivation + semantic verification + rejection of unsound candidate
    (with-grv-peepholes nil
      ;; First test unsound candidate rejection using a tree with an unsound leaf at k1=4
      (let ((bad-dt '(:branch :test (:const-p k1) :cost 2
                      :then (:branch :test (:const-sum-eq k1 k2 8) :cost 2
                             :then (:leaf :form const-unmasked :cost 1 :replacement x)
                             :else (:leaf :form fallback :cost 20))
                      :else (:leaf :form fallback2 :cost 20))))
        (multiple-value-bind (rules stats)
            (grv-derive-peepholes-from-dtree 'bad-rot "and" root-pat bad-dt
                                             :verify-fn #'gpd-verify-rotl8-candidate
                                             :derived-from '(:solver :rotl8-unsound-test))
          (gpd-assert (null rules) "unsound candidate rejected and not registered")
          (gpd-assert (= (getf stats :rejected) 1) "stats :rejected = 1")
          (gpd-assert (= (getf stats :derived) 0) "stats :derived = 0")))

      ;; Now derive all verified fast-path peepholes from the full multi-form 8-bit rotate decision tree
      (multiple-value-bind (derived stats)
          (grv-derive-peepholes-from-dtree 'rotl8 "and" root-pat dt
                                           :emit-budget 8
                                           :verify-fn #'gpd-verify-rotl8-candidate
                                           :derived-from '(:solver :rotl8-multi-form))
        (gpd-assert (getf stats :exceeded) "budget exceeded triggered auto derivation")
        (gpd-assert (= (getf stats :rejected) 0) "0 verified candidates rejected")
        (gpd-assert (= (length derived) 6) "derived 6 verified fast-path rules (const/reg/postcall)")
        (gpd-assert (= (length (grv-peephole-list)) 6) "all 6 rules registered in *grv-peepholes*")
        ;; Check provenance on derived rules
        (let ((r0 (first (grv-peephole-list))))
          (gpd-assert (= (grvp-cost-before r0) 24) "provenance :cost-before = 24")
          (gpd-assert (= (grvp-cost-after r0) 3) "highest-priority rule is const-masked (cost 3)")
          (gpd-assert (= (grvp-tree-depth r0) 7) "provenance :tree-depth = 7")
          (gpd-assert (= (grvp-emit-budget r0) 8) "provenance :emit-budget = 8")
          (gpd-assert (eq (first (grvp-derived-from r0)) :auto-dtree) "provenance tagged :auto-dtree"))

        ;; Build a single combined RVSDG graph containing ALL multi-form 8-bit rotate variants:
        ;;   (1) Constant shift, unmasked x (k = 3)
        ;;   (2) Constant shift, pre-masked x (k = 5)
        ;;   (3) Register-loaded shift (param k1, pre-masked x)
        ;;   (4) Post-call shift (gamma-out k1, unmasked x)
        (grv-reset)
        (let* ((x0 (grv "param" :imm 0))
               (x1-masked (grv "and" (grv "param" :imm 1) (grv "const" :imm #xFF)))
               (k-reg (grv "param" :imm 2))
               (sel-p (grv "eq" (grv "param" :imm 3) (grv "const" :imm 0)))
               ;; Post-call / region-boundary shift amount via gamma output
               (rt (grv-region-open))
               (rt-c (progn (grv-stage 0 (grv "param" :imm 4)) (grv-region-close rt 1)))
               (re (grv-region-open))
               (re-c (progn (grv-stage 0 (grv "param" :imm 5)) (grv-region-close re 1)))
               (g-call (grv-gamma sel-p rt re))
               (k-post (grv-out g-call 0 +grv-u32+))
               (c8 (grv "const" :imm 8))
               ;; Four multi-form 8-bit rotates across const/reg/post-call
               (rot-const (gpd-build-rotl8 x0 (grv "const" :imm 3) (grv "const" :imm 5)))
               (rot-const-m (gpd-build-rotl8 x1-masked (grv "const" :imm 5) (grv "const" :imm 3)))
               (rot-reg (gpd-build-rotl8 x1-masked k-reg (grv "sub" c8 k-reg)))
               (rot-post (gpd-build-rotl8 x0 k-post (grv "sub" c8 k-post)))
               (nodes (list rot-const rot-const-m rot-reg rot-post)))
          (declare (ignorable rt-c re-c))
          (grv-root rot-const)
          (grv-root rot-const-m)
          (grv-root rot-reg)
          (grv-root rot-post)
          (grv-dead)
          (grv-uniform)
          (gpd-assert (grv-verify-invariants) "combined multi-form graph invariants before")

          ;; Measure emit-time decision steps & cost: baseline (no peepholes) vs derived peepholes!
          (let ((base-steps 0) (base-cost 0) (fast-steps 0) (fast-cost 0))
            (dolist (nd nodes)
              (multiple-value-bind (m1 r1 s1 c1) (grv-emit-select nd root-pat dt :rules nil)
                (declare (ignore r1))
                (gpd-assert (eq m1 :dtree) "baseline uses full dtree")
                (setq base-steps (+ base-steps s1) base-cost (+ base-cost c1)))
              (multiple-value-bind (m2 r2 s2 c2) (grv-emit-select nd root-pat dt)
                (declare (ignore r2))
                (gpd-assert (eq m2 :peephole) "fast path short-circuits via derived peephole")
                (setq fast-steps (+ fast-steps s2) fast-cost (+ fast-cost c2))))
            (gpd-assert (= fast-steps 4) "fast path takes exactly 1 step per op (4 total)")
            (gpd-assert (> base-steps (* 3 fast-steps)) "decision steps reduced > 3x")
            (gpd-assert (< fast-cost base-cost) "emit cost strictly reduced")

            ;; Run joint GRV-P-OPTIMIZE-WITH-PEEPHOLES on the combined graph
            (let ((live-before (grv-dead)))
              (multiple-value-bind (live-after hits) (grv-p-optimize-with-peepholes)
                (gpd-assert (= hits 4) "all 4 multi-form rotl8 nodes rewritten via joint grvpass+peephole")
                (gpd-assert (< live-after live-before) "live RVSDG node count strictly reduced")
                (gpd-assert (grv-verify-invariants) "combined multi-form graph invariants after")

                ;; Bit-exact semantic verification of all 4 rewritten roots against independent reference!
                (let ((r-const (aref *grv-root* 0))
                      (r-const-m (aref *grv-root* 1))
                      (r-reg (aref *grv-root* 2))
                      (r-post (aref *grv-root* 3))
                      (p-nodes (make-array 6 :initial-element +grv-none+))
                      (out-node +grv-none+))
                  (dotimes (x *grv-n*)
                    (when (grv-live-p x)
                      (cond ((= (aref *grv-kind* x) (grv-kind "param"))
                             (when (< (grv-imm-of x) 6)
                               (setf (aref p-nodes (grv-imm-of x)) x)))
                            ((= (aref *grv-kind* x) (grv-kind "out"))
                             (setq out-node x)))))
                  (gpd-assert (/= out-node +grv-none+) "post-call gamma out node preserved")
                  (dolist (xv '(#x00 #x01 #x81 #x5A #xA5 #xFF #x123456AB #xDEADBEEF))
                    (dolist (kv '(1 2 3 5 7))
                      (let ((env (list (cons (aref p-nodes 0) xv)
                                       (cons (aref p-nodes 1) xv)
                                       (cons (aref p-nodes 2) kv)
                                       (cons out-node kv))))
                        (gpd-assert (= (grv-eval-subgraph r-const env) (gpd-ref-rotl8 xv 3))
                                    "const unmasked rotl8 bit-exact")
                        (gpd-assert (= (grv-eval-subgraph r-const-m env) (gpd-ref-rotl8 xv 5))
                                    "const masked rotl8 bit-exact")
                        (gpd-assert (= (grv-eval-subgraph r-reg env) (gpd-ref-rotl8 xv kv))
                                    "register-loaded rotl8 bit-exact")
                        (gpd-assert (= (grv-eval-subgraph r-post env) (gpd-ref-rotl8 xv kv))
                                    "post-call rotl8 bit-exact")))))

                ;; Idempotence: second joint optimization pass makes 0 peephole rewrites
                (multiple-value-bind (live2 hits2) (grv-p-optimize-with-peepholes)
                  (gpd-assert (= hits2 0) "joint grvpass+peephole is idempotent (0 hits)")
                  (gpd-assert (= live2 live-after) "live count stable on second pass")
                  (gpd-assert (grv-verify-invariants) "invariants valid after second pass")))

              ;; Print crisp deterministic summary of emit-time metrics
              (host-write-string "rotl8 emit steps: baseline ")
              (host-write-udec base-steps)
              (host-write-string " -> derived ")
              (host-write-udec fast-steps)
              (host-write-string ", cost: ")
              (host-write-udec base-cost)
              (host-write-string " -> ")
              (host-write-udec fast-cost)
              (host-newline))))))))

(test-grvpass-noop)
(test-flat-rt-grvpass)
(test-within-budget-no-derive)
(test-rotl8-auto-derivation-and-fastpath)
(host-write-string "core_grv_peephole_derive: ")
(host-write-udec *gpd-checks*)
(host-write-string " checks passed")
(host-newline)
