;;;; grvpeep.lisp - arch-neutral solver-derived RVSDG peephole extension hook (Phase 1.5, #2497).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Declarative mechanism for registering and applying solver-derived RVSDG peephole rules in the
;;;; shared arch-neutral core RVSDG (grv.lisp / grvpass.lisp). Whenever an instruction-selection
;;;; solver's decision-tree depth or cost exceeds the real-time emission budget (*GRV-PEEPHOLE-MAX-DEPTH*,
;;;; *GRV-PEEPHOLE-MAX-COST*), it can derive and register an RVSDG subgraph rewrite here with full
;;;; cost/depth provenance metadata — zero hand-written architecture tiles.
;;;;
;;;; Each registered peephole matches a pure RVSDG subgraph pattern + optional predicate and builds a
;;;; derived replacement subgraph (either from a declarative template or a derived builder function).
;;;; GRV-APPLY-PEEPHOLES rewrites the RVSDG arena to a fixed point while preserving structured regions
;;;; (gamma/theta), CSE/hash-consing, DCE, uniformity, topological order, and all RVSDG invariants.
;;;; Declarative rules without runtime predicates can also be compiled into O(1) static switches at
;;;; build time via GRV-PEEPHOLES-CASE (lowerable to C99 alongside GRV-RULES-CASE).

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defstruct (grv-peephole (:conc-name grvp-))
    (name nil)
    (kind "" :type string)
    (kind-num 0 :type integer)
    (pattern nil)
    (replacement nil)
    (predicate nil)
    (cost-before 0 :type integer)
    (cost-after 0 :type integer)
    (tree-depth 0 :type integer)
    (emit-budget 0 :type integer)
    (derived-from nil)
    (model nil)
    (priority 0 :type integer))

  (defvar *grv-peepholes* nil
    "registered solver-derived RVSDG peephole rules (list of GRV-PEEPHOLE, ordered by priority descending)")
  (defvar *grv-peephole-max-depth* 8
    "default solver decision-tree depth budget beyond which derived RVSDG peepholes should be emitted")
  (defvar *grv-peephole-max-cost* 16
    "default solver emit-cost budget beyond which derived RVSDG peepholes should be emitted")
  (defvar *grv-peephole-hits* 0
    "number of solver-derived peephole rewrites applied during the last GRV-APPLY-PEEPHOLES run")

  (defun grv-peephole-budget-exceeded-p (tree-depth cost
                                         &key (max-depth *grv-peephole-max-depth*)
                                              (max-cost *grv-peephole-max-cost*))
    "true when solver decision-tree TREE-DEPTH or emit COST exceeds the real-time emission budget"
    (or (> tree-depth max-depth) (> cost max-cost)))

  (defun grv-peephole-structural-kind-p (name)
    "true when kind NAME is a structural/effectful kind disallowed as a pure peephole root"
    (or (grv-kind-prop name :effect)
        (member name '("gamma" "theta" "arg" "out" "join" "sample" "barrier"
                       "atomic-add" "atomic-and" "atomic-or" "image-store")
                :test #'string=)))

  (defun grv-peephole-kind-exists-p (name)
    "true when NAME is a declared grv node kind"
    (and (stringp name) (assoc name *grv-kinds* :test #'string=) t))

  (defun grv-peephole-check (name kind pattern replacement
                             &key (cost-before 0) (cost-after 0) model allow-non-decreasing)
    "check peephole NAME's root kind, pattern kinds/arities, declarative replacement, model, and cost -> (values ok why)"
    (unless (member model '(nil :unsafe))
      (return-from grv-peephole-check
        (values nil (format nil "unknown float model ~S in peephole ~S" model name))))
    (unless (grv-peephole-kind-exists-p kind)
      (return-from grv-peephole-check
        (values nil (format nil "unknown root kind ~S in peephole ~S" kind name))))
    (when (grv-peephole-structural-kind-p kind)
      (return-from grv-peephole-check
        (values nil (format nil "peephole ~S root kind ~S is effectful or structural" name kind))))
    (when (and (> cost-before 0) (not allow-non-decreasing) (> cost-after cost-before))
      (return-from grv-peephole-check
        (values nil (format nil "peephole ~S increases cost (~D -> ~D)" name cost-before cost-after))))
    (let ((params (grv-kind-prop kind :params))
          (okinds (grv-kind-prop kind :okinds))
          (root-ty (grv-kind-prop kind :type))
          (leaf-types nil))
      (unless (and (listp pattern) (= (length pattern) (length params)))
        (return-from grv-peephole-check
          (values nil (format nil "peephole ~S pattern ~S arity mismatch for ~S (want ~D)"
                              name pattern kind (length params)))))
      (labels ((fail (msg) (return-from grv-peephole-check (values nil msg)))
               (check-pat (p expect-ty)
                 (cond ((grv-wildcard-p p) nil)
                       ((integerp p) nil)
                       ((symbolp p)
                        (let ((prev (assoc p leaf-types)))
                          (if prev
                              (unless (eq (cdr prev) expect-ty)
                                (fail (format nil "peephole ~S leaf ~S type mismatch (~S vs ~S)"
                                              name p (cdr prev) expect-ty)))
                              (push (cons p expect-ty) leaf-types))))
                       ((consp p)
                        (let ((pk (first p)))
                          (unless (grv-peephole-kind-exists-p pk)
                            (fail (format nil "peephole ~S unknown sub-pattern kind ~S" name pk)))
                          (let ((pparams (grv-kind-prop pk :params))
                                (pokinds (grv-kind-prop pk :okinds))
                                (pty (grv-kind-prop pk :type)))
                            (unless (= (length (rest p)) (length pparams))
                              (fail (format nil "peephole ~S sub-pattern ~S arity mismatch (want ~D)"
                                            name p (length pparams))))
                            (when (and expect-ty (not (eq expect-ty :any)) (not (eq pty :any)) (not (eq pty expect-ty)))
                              (fail (format nil "peephole ~S sub-pattern ~S type ~S mismatches ~S"
                                            name pk pty expect-ty)))
                            (loop for sub in (rest p) for sok in pokinds do (check-pat sub sok)))))
                       (t (fail (format nil "peephole ~S bad pattern element ~S" name p)))))
               (check-repl (r expect-ty)
                 (cond ((integerp r)
                        (unless (and (>= r 0) (< r (length pattern)))
                          (fail (format nil "peephole ~S operand index ~D out of range" name r)))
                        (let ((oty (nth r okinds)))
                          (when (and expect-ty (not (eq expect-ty :any)) (not (eq oty expect-ty)))
                            (fail (format nil "peephole ~S operand ~D type ~S mismatches ~S"
                                          name r oty expect-ty)))))
                       ((symbolp r)
                        (let ((prev (assoc r leaf-types)))
                          (unless prev
                            (fail (format nil "peephole ~S unbound replacement leaf ~S" name r)))
                          (when (and expect-ty (not (eq expect-ty :any)) (not (eq (cdr prev) expect-ty)))
                            (fail (format nil "peephole ~S leaf ~S type ~S mismatches ~S"
                                          name r (cdr prev) expect-ty)))))
                       ((and (consp r) (eq (car r) :const))
                        (unless (and (= (length r) 2) (integerp (second r)))
                          (fail (format nil "peephole ~S bad constant replacement ~S" name r))))
                       ((and (consp r) (eq (car r) :node))
                        (let ((nk (second r)) (args (cddr r)))
                          (unless (grv-peephole-kind-exists-p nk)
                            (fail (format nil "peephole ~S unknown replacement kind ~S" name nk)))
                          (when (grv-peephole-structural-kind-p nk)
                            (fail (format nil "peephole ~S replacement kind ~S is effectful or structural" name nk)))
                          (let ((nparams (grv-kind-prop nk :params))
                                (nokinds (grv-kind-prop nk :okinds))
                                (nty (grv-kind-prop nk :type)))
                            (unless (= (length args) (length nparams))
                              (fail (format nil "peephole ~S replacement ~S arity mismatch (want ~D)"
                                            name r (length nparams))))
                            (when (and expect-ty (not (eq expect-ty :any)) (not (eq nty expect-ty)))
                              (fail (format nil "peephole ~S replacement ~S type ~S mismatches ~S"
                                            name nk nty expect-ty)))
                            (loop for a in args for aok in nokinds do (check-repl a aok)))))
                       (t (fail (format nil "peephole ~S bad replacement form ~S" name r))))))
        (loop for sub in pattern for ok in okinds do (check-pat sub ok))
        (unless (functionp replacement)
          (check-repl replacement root-ty))))
    (values t nil))

  (defun grv-peephole-validate (name kind pattern replacement cost-before cost-after model allow-non-decreasing)
    "validate peephole NAME or signal an error"
    (multiple-value-bind (ok why)
        (grv-peephole-check name kind pattern replacement
                            :cost-before cost-before :cost-after cost-after
                            :model model :allow-non-decreasing allow-non-decreasing)
      (unless ok (error "grvpeep: ~A" why))
      t))

  (defun grv-peephole-insert-sorted (rule rules)
    "insert RULE into RULES preserving descending GRVP-PRIORITY order (stable among ties)"
    (cond ((null rules) (list rule))
          ((> (grvp-priority rule) (grvp-priority (first rules)))
           (cons rule rules))
          (t (cons (first rules) (grv-peephole-insert-sorted rule (rest rules))))))

  (defun grv-peephole-same-name-p (a b)
    (cond ((and (stringp a) (stringp b)) (string= a b))
          (t (equal a b))))

  (defun grv-register-peephole (name kind pattern replacement
                                &key predicate (cost-before 0) (cost-after 0)
                                     (tree-depth 0) (emit-budget 0) derived-from
                                     model priority allow-non-decreasing)
    "register a solver-derived RVSDG peephole RULE (idempotent by NAME) -> GRV-PEEPHOLE"
    (grv-peephole-validate name kind pattern replacement cost-before cost-after model allow-non-decreasing)
    (let* ((prio (if priority priority (- cost-before cost-after)))
           (rule (make-grv-peephole
                  :name name
                  :kind kind
                  :kind-num (grv-kind-number kind)
                  :pattern pattern
                  :replacement replacement
                  :predicate predicate
                  :cost-before cost-before
                  :cost-after cost-after
                  :tree-depth tree-depth
                  :emit-budget emit-budget
                  :derived-from derived-from
                  :model model
                  :priority prio))
           (cleaned (remove-if (lambda (r) (grv-peephole-same-name-p (grvp-name r) name))
                               *grv-peepholes*)))
      (setq *grv-peepholes* (grv-peephole-insert-sorted rule cleaned))
      rule))

  (defun grv-unregister-peephole (name)
    "remove registered peephole NAME -> T if removed, NIL if absent"
    (let ((before (length *grv-peepholes*)))
      (setq *grv-peepholes*
            (remove-if (lambda (r) (grv-peephole-same-name-p (grvp-name r) name))
                       *grv-peepholes*))
      (< (length *grv-peepholes*) before)))

  (defun grv-clear-peepholes ()
    "clear all registered solver-derived RVSDG peepholes"
    (setq *grv-peepholes* nil))

  (defun grv-find-peephole (name)
    "find registered peephole by NAME -> GRV-PEEPHOLE or NIL"
    (find-if (lambda (r) (grv-peephole-same-name-p (grvp-name r) name)) *grv-peepholes*))

  (defun grv-peephole-list ()
    "all registered solver-derived peepholes in priority order"
    (copy-list *grv-peepholes*))

  (defun grv-peephole-active-p (rule)
    "true when peephole RULE is active under *GRV-FLOAT-MODEL*"
    (or (null (grvp-model rule)) (eq (grvp-model rule) *grv-float-model*)))

  (defun grv-active-peephole-list ()
    "registered solver-derived peepholes active under *GRV-FLOAT-MODEL*, in priority order"
    (remove-if-not #'grv-peephole-active-p *grv-peepholes*)))

(defmacro defgrv-peephole (name kind pattern replacement
                           &key predicate (cost-before 0) (cost-after 0)
                                (tree-depth 0) (emit-budget 0) derived-from
                                model priority allow-non-decreasing)
  "declaratively register a solver-derived RVSDG peephole rule NAME with cost/depth provenance"
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (grv-register-peephole ',name ,kind ',pattern
                            ,(if (and (consp replacement)
                                      (member (car replacement) '(lambda function)))
                                 replacement
                                 `',replacement)
                            :predicate ,predicate
                            :cost-before ,cost-before
                            :cost-after ,cost-after
                            :tree-depth ,tree-depth
                            :emit-budget ,emit-budget
                            :derived-from ',derived-from
                            :model ,model
                            :priority ,priority
                            :allow-non-decreasing ,allow-non-decreasing)))

(defmacro with-grv-peepholes (rules &body body)
  "evaluate BODY with *GRV-PEEPHOLES* dynamically bound to RULES (e.g., NIL for an isolated registry)"
  `(let ((*grv-peepholes* ,rules))
     ,@body))

;;; ---- static build-time switch emission (for C99-lowerable derived declarative peepholes)

(defmacro grv-peepholes-case (kind type a b c n)
  "static CASE dispatch for declarative active derived peepholes (no runtime predicate) -> node + 1 or 0"
  (let* ((ops (list a b c))
         (static (remove-if-not (lambda (r) (and (null (grvp-predicate r))
                                                 (not (functionp (grvp-replacement r)))))
                                (grv-active-peephole-list)))
         (kinds (remove-duplicates (mapcar #'grvp-kind static) :test #'string= :from-end t)))
    `(case ,kind
       ,@(loop for name in kinds
               for rules = (remove-if-not (lambda (r) (string= (grvp-kind r) name)) static)
               when rules
                 collect `(,(grv-kind-number name)
                           (cond ,@(loop for r in rules
                                         collect (let ((pat (grvp-pattern r)) (res (grvp-replacement r)))
                                                   (multiple-value-bind (tests leaves) (grv-rule-match pat ops)
                                                     `((and (= ,n ,(length pat)) ,@tests)
                                                       ,(cond ((integerp res) `(+ ,(nth res ops) 1))
                                                              ((and (consp res) (eq (car res) :const))
                                                               `(+ (grv-make (grv-kind "const") ,type ,(second res) 0 0 0 0) 1))
                                                              (t `(+ ,(grv-rule-build res leaves type) 1)))))))
                                 (t 0))))
       (t 0))))

;;; ---- dynamic RVSDG subgraph matching, replacement construction, and region-preserving rewrite pass

(defun grv-peephole-match-pattern (pattern node)
  "match operand PATTERN against live arena NODE -> (values matched-p bindings-alist)"
  (let ((n (aref *grv-nargs* node)))
    (unless (= n (length pattern))
      (return-from grv-peephole-match-pattern (values nil nil)))
    (let ((bindings nil))
      (labels ((walk (p x)
                 (cond ((grv-wildcard-p p) t)
                       ((integerp p)
                        (and (grv-const-p x) (= (aref *grv-imm* x) p)))
                       ((symbolp p)
                        (let ((e (assoc p bindings)))
                          (if e
                              (= x (cdr e))
                              (progn (push (cons p x) bindings) t))))
                       ((consp p)
                        (let ((knum (grv-kind-number (first p)))
                              (subs (rest p)))
                          (and (= (aref *grv-kind* x) knum)
                               (= (aref *grv-nargs* x) (length subs))
                               (loop for sub in subs for j from 0
                                     always (walk sub (grv-arg-of x j))))))
                       (t nil))))
        (if (loop for p in pattern for i from 0
                  always (walk p (grv-arg-of node i)))
            (values t bindings)
            (values nil nil))))))

(defun grv-peephole-build (repl node bindings type)
  "build replacement REPL for NODE with BINDINGS and result TYPE in the current RVSDG arena -> node id"
  (cond ((functionp repl)
         (let ((res (funcall repl node bindings)))
           (unless (and (integerp res) (>= res 0) (< res *grv-n*))
             (error "grvpeep: builder returned invalid node id ~S (arena size ~D)" res *grv-n*))
           res))
        ((integerp repl)
         (grv-arg-of node repl))
        ((symbolp repl)
         (let ((e (assoc repl bindings)))
           (unless e (error "grvpeep: unbound replacement leaf ~S" repl))
           (cdr e)))
        ((and (consp repl) (eq (car repl) :const))
         (grv-make (grv-kind "const") type (second repl) 0 0 0 0))
        ((and (consp repl) (eq (car repl) :node))
         (let* ((nk (second repl))
                (args (cddr repl))
                (okinds (grv-kind-prop nk :okinds))
                (vals (loop for a in args for ok in okinds
                            collect (grv-peephole-build a node bindings (grv-kw-type ok))))
                (nargs (length vals)))
           (grv-node (grv-kind-number nk) (grv-type-number nk) 0
                     (if (> nargs 0) (first vals) 0)
                     (if (> nargs 1) (second vals) 0)
                     (if (> nargs 2) (third vals) 0)
                     nargs)))
        (t (error "grvpeep: invalid replacement form ~S" repl))))

(defun grv-peephole-try-node (node &optional (rules (grv-active-peephole-list)))
  "try active peephole RULES on rebuilt arena NODE -> (values result-node matched-rule-or-nil)"
  (when (or (null rules) (= *grv-full* 1))
    (return-from grv-peephole-try-node (values node nil)))
  (let ((k (aref *grv-kind* node))
        (ty (aref *grv-type* node)))
    (dolist (rule rules (values node nil))
      (when (= (grvp-kind-num rule) k)
        (multiple-value-bind (ok bindings) (grv-peephole-match-pattern (grvp-pattern rule) node)
          (when (and ok (or (null (grvp-predicate rule))
                            (funcall (grvp-predicate rule) node bindings)))
            (let ((repl (grv-peephole-build (grvp-replacement rule) node bindings ty)))
              (when (and (= *grv-full* 0) (/= repl node))
                (return-from grv-peephole-try-node (values repl rule))))))))))

(defun grv-peephole-rebuild-region (old-r rules)
  "rebuild live nodes of snapshot region OLD-R into *GRV-CUR*, applying peephole RULES -> rewrite count"
  (let ((x (aref *grv-p-s-rg-first* old-r))
        (end (if (= old-r 0) *grv-p-s-n* (aref *grv-p-s-rg-end* old-r)))
        (rewrites 0))
    (loop
      (when (or (>= x end) (= *grv-full* 1)) (return rewrites))
      (when (and (= (aref *grv-p-s-region* x) old-r)
                 (/= (logand (aref *grv-p-s-flags* x) +grv-live+) 0)
                 (= (aref *grv-p-map* x) +grv-none+))
        (let ((k (aref *grv-p-s-kind* x)))
          (cond
            ((= k (grv-kind "arg")) nil)
            ((= k (grv-kind "gamma"))
             (let* ((rt (logand (aref *grv-p-s-imm* x) #xFFFF))
                    (re (logand (ash (aref *grv-p-s-imm* x) -16) #xFFFF))
                    (p (aref *grv-p-map* (grv-p-s-arg-of x 0)))
                    (nrt (grv-region-open))
                    (nre 0))
               (setq rewrites (+ rewrites (grv-peephole-rebuild-region rt rules)))
               (dotimes (j (aref *grv-p-s-rg-nres* rt))
                 (grv-stage j (aref *grv-p-map* (grv-p-s-result rt j))))
               (grv-region-close nrt (aref *grv-p-s-rg-nres* rt))
               (setq nre (grv-region-open))
               (setq rewrites (+ rewrites (grv-peephole-rebuild-region re rules)))
               (dotimes (j (aref *grv-p-s-rg-nres* re))
                 (grv-stage j (aref *grv-p-map* (grv-p-s-result re j))))
               (grv-region-close nre (aref *grv-p-s-rg-nres* re))
               (setf (aref *grv-p-map* x) (grv-gamma p nrt nre))))
            ((= k (grv-kind "theta"))
             (let* ((r (wrap 32 (aref *grv-p-s-imm* x)))
                    (n (aref *grv-p-s-nargs* x))
                    (nr (grv-theta-open n)))
               (dotimes (j n)
                 (let ((oa (grv-p-s-rg-arg r j)))
                   (when (/= oa +grv-none+)
                     (setf (aref *grv-p-map* oa) (grv-arg nr j (aref *grv-p-s-type* oa))))))
               (setq rewrites (+ rewrites (grv-peephole-rebuild-region r rules)))
               (dotimes (j (aref *grv-p-s-rg-nres* r))
                 (grv-stage j (aref *grv-p-map* (grv-p-s-result r j))))
               (grv-region-close nr (aref *grv-p-s-rg-nres* r))
               (dotimes (j n)
                 (grv-stage j (aref *grv-p-map* (grv-p-s-arg-of x j))))
               (setf (aref *grv-p-map* x) (grv-theta nr n))))
            ((= k (grv-kind "out"))
             (setf (aref *grv-p-map* x)
                   (grv-out (aref *grv-p-map* (grv-p-s-arg-of x 0))
                            (wrap 32 (aref *grv-p-s-imm* x))
                            (aref *grv-p-s-type* x))))
            ((= k (grv-kind "join"))
             (let ((cnt 1))
               (grv-stage 0 (aref *grv-p-map* (grv-p-s-arg-of x 0)))
               (dotimes (j (- (aref *grv-p-s-nargs* x) 1))
                 (let ((op (grv-p-s-arg-of x (+ j 1))))
                   (when (and (/= (logand (aref *grv-p-s-flags* op) +grv-live+) 0)
                              (/= (aref *grv-p-map* op) +grv-none+))
                     (grv-stage cnt (aref *grv-p-map* op))
                     (setq cnt (+ cnt 1)))))
               (setf (aref *grv-p-map* x) (grv-join cnt))))
            ((or (= k (grv-kind "image-store")) (= k (grv-kind "sample")) (= k (grv-kind "barrier"))
                 (= k (grv-kind "atomic-add")) (= k (grv-kind "atomic-and")) (= k (grv-kind "atomic-or")))
             (let ((na (aref *grv-p-s-nargs* x)))
               (dotimes (j na) (grv-stage j (aref *grv-p-map* (grv-p-s-arg-of x j))))
               (setf (aref *grv-p-map* x) (grv-make-n k (aref *grv-p-s-type* x) (aref *grv-p-s-imm* x) na))))
            (t
             (let* ((na (aref *grv-p-s-nargs* x))
                    (a (if (> na 0) (aref *grv-p-map* (grv-p-s-arg-of x 0)) 0))
                    (b (if (> na 1) (aref *grv-p-map* (grv-p-s-arg-of x 1)) 0))
                    (c (if (> na 2) (aref *grv-p-map* (grv-p-s-arg-of x 2)) 0))
                    (built (grv-node k (aref *grv-p-s-type* x) (aref *grv-p-s-imm* x) a b c na)))
               (if (= (aref *grv-kind-effect* k) 0)
                   (multiple-value-bind (rewritten rule) (grv-peephole-try-node built rules)
                     (when rule (setq rewrites (+ rewrites 1)))
                     (setf (aref *grv-p-map* x) rewritten))
                   (setf (aref *grv-p-map* x) built)))))))
      (setq x (+ x 1)))))

(defun grv-apply-peepholes-once (&optional (rules (grv-active-peephole-list)))
  "run one region-preserving sweep applying solver-derived peephole RULES -> number of rewrites"
  (when (or (null rules) (= *grv-full* 1) (= *grv-n* 0))
    (return-from grv-apply-peepholes-once 0))
  (grv-dead)
  (setq *grv-p-s-n* *grv-n* *grv-p-s-nroots* *grv-nroots* *grv-p-s-nregs* *grv-nregions*)
  (dotimes (x *grv-n*)
    (setf (aref *grv-p-s-kind* x) (aref *grv-kind* x)
          (aref *grv-p-s-region* x) (aref *grv-region* x)
          (aref *grv-p-s-type* x) (aref *grv-type* x)
          (aref *grv-p-s-flags* x) (aref *grv-flags* x)
          (aref *grv-p-s-nargs* x) (aref *grv-nargs* x)
          (aref *grv-p-s-arg0* x) (aref *grv-arg0* x)
          (aref *grv-p-s-imm* x) (aref *grv-imm* x)
          (aref *grv-p-map* x) +grv-none+))
  (dotimes (i *grv-nargs-used*) (setf (aref *grv-p-s-args* i) (aref *grv-args* i)))
  (dotimes (r *grv-nregions*)
    (setf (aref *grv-p-s-rg-parent* r) (aref *grv-rg-parent* r)
          (aref *grv-p-s-rg-nres* r) (aref *grv-rg-nres* r)
          (aref *grv-p-s-rg-owner* r) (aref *grv-rg-owner* r)
          (aref *grv-p-s-rg-first* r) (aref *grv-rg-first* r)
          (aref *grv-p-s-rg-end* r) (aref *grv-rg-end* r)
          (aref *grv-p-s-rg-res* r) (aref *grv-rg-res* r)
          (aref *grv-p-s-rg-args* r) (aref *grv-rg-args* r)))
  (dotimes (r *grv-nroots*) (setf (aref *grv-p-s-root* r) (aref *grv-root* r)))
  (grv-reset)
  (let ((rewrites (grv-peephole-rebuild-region 0 rules)))
    (dotimes (r *grv-p-s-nroots*)
      (let ((nr (aref *grv-p-map* (aref *grv-p-s-root* r))))
        (when (/= nr +grv-none+) (grv-root nr))))
    (grv-dead)
    (grv-uniform)
    (setq *grv-peephole-hits* (+ *grv-peephole-hits* rewrites))
    rewrites))

(defun grv-apply-peepholes (&key (max-passes 4) (rules (grv-active-peephole-list)))
  "iterate GRV-APPLY-PEEPHOLES-ONCE to a fixed point (at most MAX-PASSES) -> (values total-rewrites live-count)"
  (setq *grv-peephole-hits* 0)
  (let ((total 0))
    (dotimes (pass max-passes)
      (declare (ignorable pass))
      (let ((hits (grv-apply-peepholes-once rules)))
        (setq total (+ total hits))
        (when (or (= hits 0) (= *grv-full* 1)) (return))))
    (values total (grv-dead))))

;;; ---- RVSDG structural invariant verifier

(defun grv-region-encloses-p (anc r)
  "true when region ANC is R or an enclosing ancestor of R"
  (let ((q r))
    (loop
      (when (= q anc) (return t))
      (when (= q 0) (return nil))
      (setq q (aref *grv-rg-parent* q)))))

(defun grv-verify-invariants ()
  "verify all core RVSDG arena, region, topological-order, visibility, and gamma/theta invariants -> T (or error)"
  (when (/= *grv-full* 0) (error "grv-verify: arena overflow flag *GRV-FULL* is set"))
  (when (/= *grv-cur* 0) (error "grv-verify: unclosed region *GRV-CUR*=~D" *grv-cur*))
  (when (> *grv-n* +grv-nodes+) (error "grv-verify: *GRV-N* ~D exceeds +GRV-NODES+" *grv-n*))
  (when (> *grv-nargs-used* +grv-args+) (error "grv-verify: *GRV-NARGS-USED* ~D exceeds +GRV-ARGS+" *grv-nargs-used*))
  (when (> *grv-nregions* +grv-regions+) (error "grv-verify: *GRV-NREGIONS* ~D exceeds +GRV-REGIONS+" *grv-nregions*))
  (when (> *grv-nroots* +grv-roots+) (error "grv-verify: *GRV-NROOTS* ~D exceeds +GRV-ROOTS+" *grv-nroots*))
  (dotimes (i *grv-nroots*)
    (let ((rt (aref *grv-root* i)))
      (unless (< rt *grv-n*)
        (error "grv-verify: root ~D node ~D out of range (~D)" i rt *grv-n*))))
  (loop for r from 1 below *grv-nregions* do
    (let ((parent (aref *grv-rg-parent* r))
          (first (aref *grv-rg-first* r))
          (end (aref *grv-rg-end* r))
          (owner (aref *grv-rg-owner* r))
          (nres (aref *grv-rg-nres* r)))
      (unless (< parent r)
        (error "grv-verify: region ~D parent ~D is not strictly earlier" r parent))
      (unless (and (<= first end) (<= end *grv-n*))
        (error "grv-verify: region ~D span [~D, ~D) out of bounds (*GRV-N*=~D)" r first end *grv-n*))
      (when (and (/= owner +grv-none+) (/= owner +grv-dropped+))
        (unless (and (< owner *grv-n*) (>= owner end))
          (error "grv-verify: region ~D owner ~D must follow region end ~D" r owner end))
        (dotimes (j nres)
          (let ((rv (grv-result r j)))
            (unless (< rv owner)
              (error "grv-verify: region ~D result ~D (~D) does not precede owner ~D" r j rv owner))
            (unless (grv-region-encloses-p (aref *grv-region* rv) r)
              (error "grv-verify: region ~D result ~D (~D in region ~D) not visible in region ~D"
                     r j rv (aref *grv-region* rv) r)))))))
  (dotimes (x *grv-n*)
    (let ((k (aref *grv-kind* x))
          (r (aref *grv-region* x))
          (na (aref *grv-nargs* x)))
      (when (= k 0) (error "grv-verify: node ~D has invalid kind 0" x))
      (unless (< r *grv-nregions*)
        (error "grv-verify: node ~D has invalid region ~D" x r))
      (unless (<= (+ (aref *grv-arg0* x) na) *grv-nargs-used*)
        (error "grv-verify: node ~D operands exceed *GRV-NARGS-USED*" x))
      (dotimes (j na)
        (let ((op (grv-arg-of x j)))
          (unless (< op x)
            (error "grv-verify: topological violation at node ~D operand ~D (~D >= ~D)" x j op x))
          (unless (grv-region-encloses-p (aref *grv-region* op) r)
            (error "grv-verify: visibility violation at node ~D (r~D) operand ~D (~D in r~D)"
                   x r j op (aref *grv-region* op)))))
      (cond
        ((= k (grv-kind "gamma"))
         (let ((rt (logand (aref *grv-imm* x) #xFFFF))
               (re (logand (ash (aref *grv-imm* x) -16) #xFFFF)))
           (unless (and (> rt 0) (< rt *grv-nregions*) (> re 0) (< re *grv-nregions*))
             (error "grv-verify: gamma ~D has invalid arm regions (~D, ~D)" x rt re))
           (when (and (/= (aref *grv-rg-owner* rt) +grv-dropped+)
                      (/= (aref *grv-rg-owner* re) +grv-dropped+))
             (unless (and (= (aref *grv-rg-owner* rt) x) (= (aref *grv-rg-owner* re) x))
               (error "grv-verify: gamma ~D arm owners (~D, ~D) mismatch"
                      x (aref *grv-rg-owner* rt) (aref *grv-rg-owner* re)))
             (unless (= (aref *grv-rg-nres* rt) (aref *grv-rg-nres* re))
               (error "grv-verify: gamma ~D arm result counts differ (~D vs ~D)"
                      x (aref *grv-rg-nres* rt) (aref *grv-rg-nres* re))))))
        ((= k (grv-kind "theta"))
         (let ((br (wrap 32 (aref *grv-imm* x))))
           (unless (and (> br 0) (< br *grv-nregions*))
             (error "grv-verify: theta ~D has invalid body region ~D" x br))
           (unless (= (aref *grv-rg-owner* br) x)
             (error "grv-verify: theta ~D body region ~D owner ~D mismatch"
                    x br (aref *grv-rg-owner* br)))
           (unless (= (aref *grv-rg-nres* br) (+ na 1))
             (error "grv-verify: theta ~D body has ~D results, want ~D"
                    x (aref *grv-rg-nres* br) (+ na 1)))
           (unless (= (aref *grv-type* (grv-result br na)) +grv-bool+)
             (error "grv-verify: theta ~D loop predicate is not +GRV-BOOL+" x)))))))
  t)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (let ((syms '(grv-peephole make-grv-peephole grv-peephole-p
                grvp-name grvp-kind grvp-kind-num grvp-pattern grvp-replacement grvp-predicate
                grvp-cost-before grvp-cost-after grvp-tree-depth grvp-emit-budget grvp-derived-from
                grvp-model grvp-priority
                *grv-peepholes* *grv-peephole-max-depth* *grv-peephole-max-cost* *grv-peephole-hits*
                grv-peephole-budget-exceeded-p grv-peephole-check grv-register-peephole grv-unregister-peephole
                grv-clear-peepholes grv-find-peephole grv-peephole-list grv-peephole-active-p
                grv-active-peephole-list defgrv-peephole with-grv-peepholes grv-peepholes-case
                grv-peephole-match-pattern grv-peephole-build grv-peephole-try-node
                grv-peephole-rebuild-region grv-apply-peepholes-once grv-apply-peepholes
                grv-region-encloses-p grv-verify-invariants)))
    (export syms :core)
    (when (find-package :isel)
      (export syms :isel))))
