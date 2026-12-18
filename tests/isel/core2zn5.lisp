;;;; core2zn5.lisp - Same-ISA newer-extension cost report: Core 2 (guest) -> Zen 5 (host).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared Track 1 / Track 2 benchmark (docs/plan.md): the guest is x86-64 at
;;;; the Intel Core 2 feature level (SSE/SSE2/SSE3/SSSE3, core2 cost model) and
;;;; the host is x86-64 at the AMD Zen 5 feature level (znver5 cost model and
;;;; CPUID features). Because guest and host semantics are identical, every
;;;; guest instruction's ideal plan costs at most its own form (the identity).
;;;;
;;;; Each covered plan is SAT-proved against the guest form's SDM semantics,
;;;; and priced apples-to-apples against the identity form under znver5:
;;;;   - cheaper: a newer-extension win (e.g. VEX/EVEX/AVX2/AVX-512/BMI) or
;;;;              zero-cost register move folding;
;;;;   - equal:   matches identity cost;
;;;;   - dearer:  exceeds identity cost (flags a generic solver/simplifier gap);
;;;;   - NIL:     uncovered.
;;;;
;;;; Output uses tools/ci/goldplan.py's one-sided record and summary formats so
;;;; future generic solver improvements pass automatically while regressions
;;;; (dearer or lost plans/proofs) fail.

(in-package :isel)

(defparameter *c2z-flags* '("CF" "PF" "AF" "ZF" "SF" "OF"))
(defparameter *c2z-implicit* '("RAX" "RCX" "RDX" "RBX" "RSI" "RDI"))

(defun c2z-model-cpuid (model-name)
  "CPUID feature keywords implied by x86 cost model MODEL-NAME."
  (let* ((m (find-cost-model model-name))
         (feats (getf (costm-props m) :features))
         (kws (list :sse :cmov :cx8 :fxsr :mmx)))
    (dolist (pair isa.x86::*x86-cpuid-features*)
      (when (member (cdr pair) feats :test #'string=)
        (pushnew (car pair) kws)))
    (sort kws #'string< :key #'symbol-name)))

(defun c2z-name-in (x names)
  (and (symbolp x) x (member (symbol-name x) names :test #'string=)))

(defun c2z-regs (e)
  "Replace pre-state reads of status flags and implicit GPRs with (:reg sym)."
  (cond ((c2z-name-in e (append *c2z-flags* *c2z-implicit*)) (list :reg e))
        ((or (atom e) (eq (car e) 'quote) (keywordp (car e))) e)
        (t (cons (car e) (mapcar #'c2z-regs (cdr e))))))

(defun c2z-leaves (e)
  "Collect distinct (:reg sym) leaves referenced in E."
  (let ((out nil))
    (labels ((walk (x)
               (cond ((and (consp x) (eq (car x) :reg)) (pushnew x out :test #'equal))
                     ((and (consp x) (not (eq (car x) 'quote))) (mapc #'walk (cdr x))))))
      (walk e))
    out))

(defun c2z-flag-leaf-p (x)
  (and (consp x) (eq (car x) :reg) (c2z-name-in (second x) *c2z-flags*)))

(defun c2z-uwidth (x)
  (and (consp x) (eq (car x) :reg) (if (c2z-flag-leaf-p x) 1 64)))

(defun c2z-vec-uwidth (x)
  (and (consp x) (eq (car x) :reg) 128))

(defun c2z-norm (e)
  (let* ((*uwidth-leaf* #'c2z-uwidth) (y (simp (width-tidy (simp e)))))
    (loop for z = (simp (width-tidy y)) until (equal z y) do (setq y z))
    y))

(defun c2z-vec-norm (e)
  (let* ((*uwidth-leaf* #'c2z-vec-uwidth) (y (simp (width-tidy (simp `(wrap 128 ,e))))))
    (loop for z = (simp (width-tidy y)) until (equal z y) do (setq y z))
    y))

(defun c2z-format-op (op)
  (cond ((symbolp op) (string-downcase (symbol-name op)))
        ((consp op) (format nil "(~{~A~^ ~})" (mapcar #'c2z-format-op op)))
        (t (format nil "~(~A~)" op))))

(defun c2z-plan-ops (p)
  (cond ((or (null p) (atom p) (eq (car p) :leaf)) nil)
        ((eq (car p) :static) (append (c2z-plan-ops (third p)) (c2z-plan-ops (fourth p))))
        ((eq (car p) :op) (cons (second p) (loop for c in (cddddr p) append (c2z-plan-ops c))))
        (t nil)))

(defun c2z-scalar-env-entry (o)
  "Operand binding matching defx86's runtime semantics (incl. :sext immediates and :one)."
  (destructuring-bind (name role class width access &rest opts) o
    (declare (ignore role access))
    (cons name
          (cond ((eq class 'isa.x86::imm)
                 (if (getf opts :sext)
                     `(wrap ,(getf opts :sext) (sext ,width ,name))
                     name))
                ((eq class 'isa.x86::one) 1)
                (t
                 (let ((r (list :reg name)))
                   (if (< width 64) `(wrap ,width ,r) r)))))))

(defun c2z-scalar-dest (f)
  "-> (values target expr) for form F's primary register-only 32/64-bit GPR write, or nil."
  (let* ((ops (isa.x86:x86f-operands f))
         (env (mapcar #'c2z-scalar-env-entry ops)))
    (multiple-value-bind (w env2)
        (let ((core::*isa-context* 'isa.x86::x86)) (symexec (isa.x86:x86f-body f) env))
      (unless (some (lambda (p) (or (eq (car p) :unsupported)
                                    (and (consp (car p)) (eq (car (car p)) :effect))))
                    w)
        (dolist (o ops)
          (when (and (eq (third o) 'isa.x86::gpr) (member (fifth o) '(:w :rw)))
            (let ((e (second (assoc (first o) env2))) (r (list :reg (first o))))
              (unless (or (null e) (equal e (cdr (assoc (first o) env)))
                          (mentions-p e '(le-mem le-store)))
                (return-from c2z-scalar-dest
                  (values `(:slot ,(first o) 64)
                          (c2z-regs (case (fourth o)
                                      ((8 16) `(dpb ,e (byte ,(fourth o) 0) ,r))
                                      (32 `(wrap 32 ,e))
                                      (t `(wrap 64 ,e))))))))))))))

(defun c2z-vec-dest (f)
  "-> (values target expr) for form F's primary 128-bit XMM register write, or nil."
  (let* ((ops (isa.x86:x86f-operands f))
         (dest (first ops))
         (env (mapcar (lambda (o)
                        (cons (first o)
                              (if (eq (third o) 'isa.x86::imm) (first o) (list :reg (first o)))))
                      ops)))
    (multiple-value-bind (w env2)
        (let ((core::*isa-context* 'isa.x86::x86)) (symexec (isa.x86:x86f-body f) env))
      (unless (some (lambda (p) (or (eq (car p) :unsupported)
                                    (and (consp (car p)) (eq (car (car p)) :effect))))
                    w)
        (let ((e (second (assoc (first dest) env2))))
          (when (and e (not (equal e (cdr (assoc (first dest) env))))
                     (not (mentions-p e '(le-mem le-store))))
            (values `(:slot ,(first dest) 128) (c2z-vec-norm e))))))))

(defun c2z-identity-cost (f kind)
  "Price of running guest form F itself as a single-op plan on znver5."
  (let* ((fname (isa.x86:x86f-name f))
         (tl (x86-tile-of fname)))
    (if (and tl (eq (getf tl :rkind) kind))
        (let* ((args (mapcar (lambda (p ok) (if (consp ok) (list :leaf p) (list :leaf (list :reg p))))
                             (getf tl :params) (getf tl :okinds)))
               (id-plan (list* :op (getf tl :op) kind (getf tl :okinds) args)))
          (x86-plan-cost id-plan kind 'isa.x86::znver5))
        (let* ((ops (isa.x86:x86f-operands f))
               (args (loop for o in ops
                           when (member (fifth o) '(:r :rw))
                             collect (cond ((eq (third o) 'isa.x86::imm) (list :leaf (first o)))
                                           ((eq (third o) 'isa.x86::one) (list :leaf 1))
                                           (t (list :leaf (list :reg (first o)))))))
               (okinds (loop for o in ops
                             when (member (fifth o) '(:r :rw))
                               collect (cond ((eq (third o) 'isa.x86::imm)
                                              (list :imm (fourth o)
                                                    (if (getf (nthcdr 5 o) :sext) :sext :zext)))
                                             ((eq (third o) 'isa.x86::one) '(:imm 8 :zext))
                                             (t kind)))))
          (x86-plan-cost (list* :op fname kind okinds args) kind 'isa.x86::znver5)))))

(defun c2z-eval-scalar (f h)
  (multiple-value-bind (target raw) (c2z-scalar-dest f)
    (when target
      (let* ((ops (isa.x86:x86f-operands f))
             (e (c2z-norm raw))
             (reads (c2z-leaves e))
             (fields (mapcar (lambda (o)
                               (cons (first o) (if (eq (third o) 'isa.x86::imm) (fourth o) 4)))
                             ops))
             (flds (append fields
                           (loop for r in reads
                                 unless (assoc (second r) fields)
                                   collect (cons (second r) 4))))
             (assume (let ((fl (remove-if-not #'c2z-flag-leaf-p reads)))
                       (and fl `(and ,@(mapcar (lambda (r) `(< ,r 2)) fl)))))
             (id-c (c2z-identity-cost f :i64)))
        (with-isel-host (h)
          (let* ((*prove-isa* 'isa.x86::x86)
                 (*uwidth-leaf* #'c2z-uwidth)
                 (*field-widths* flds)
                 (*plan-cost-scope* (list (isa.x86:x86f-name f))))
            (multiple-value-bind (c plan) (cover e :i64 nil (make-hash-table :test 'equal))
              (if (null plan)
                  (list (isa.x86:x86f-name f) nil id-c nil :uncovered)
                  (let ((r (prove-write target e plan :host h :fields flds
                                        :assume assume :isa 'isa.x86::x86)))
                    (list (isa.x86:x86f-name f) c id-c (c2z-plan-ops plan) (car r)))))))))))

(defun c2z-eval-vec (f h)
  (multiple-value-bind (target e) (c2z-vec-dest f)
    (when target
      (let* ((ops (isa.x86:x86f-operands f))
             (fields (mapcar (lambda (o)
                               (cons (first o) (if (eq (third o) 'isa.x86::imm) (fourth o) 4)))
                             ops))
             (id-c (c2z-identity-cost f :v128))
             (lanes (x86-form-lanes f))
             (best-c nil) (best-p nil) (best-e e))
        (with-isel-host (h)
          (let* ((*prove-isa* 'isa.x86::x86)
                 (*uwidth-leaf* #'c2z-vec-uwidth)
                 (*field-widths* fields)
                 (*plan-cost-scope* (list (isa.x86:x86f-name f))))
            (multiple-value-setq (best-c best-p) (cover e :v128 nil (make-hash-table :test 'equal)))
            (dolist (l lanes)
              (destructuring-bind (w params body okinds) l
                (declare (ignore okinds))
                (let* ((args (mapcar (lambda (p)
                                       (let ((o (find p ops :key #'first)))
                                         (if (and o (eq (third o) 'isa.x86::imm)) p (list :reg p))))
                                     params))
                       (ve (simp `(vmap ,w (lambda ,params ,body) ,@args))))
                  (unless (equal ve e)
                    (multiple-value-bind (lc lp) (cover ve :v128 nil (make-hash-table :test 'equal))
                      (when (and lp (or (null best-c) (< lc best-c)))
                        (setq best-c lc best-p lp best-e ve)))))))
            (if (null best-p)
                (list (isa.x86:x86f-name f) nil id-c nil :uncovered)
                (let ((r (prove-write target best-e best-p :host h :fields fields :isa 'isa.x86::x86)))
                  (list (isa.x86:x86f-name f) best-c id-c (c2z-plan-ops best-p) (car r))))))))))

(defun c2z-print-section (label rows)
  "Print one section (scalar or vector) in tools/ci/goldplan.py-native format."
  (format t "core2 -> znver5 ~A~%" label)
  (let ((total 0) (covered 0) (cheaper 0) (dearer 0) (uncovered 0)
        (proved 0) (refuted 0) (unknown 0) (unsupported 0)
        (total-cost 0) (excess-cost 0))
    (dolist (row rows)
      (destructuring-bind (nm c id-c ops st) row
        (incf total)
        (if (null c)
            (progn
              (incf uncovered)
              (format t "~(~A~) [NIL] id ~D uncovered~%" nm id-c))
            (let ((rel (cond ((< c id-c) (incf cheaper) (format nil "cheaper (-~D)" (- id-c c)))
                             ((= c id-c) "equal")
                             (t (incf dearer) (incf excess-cost (- c id-c))
                                (format nil "dearer (+~D)" (- c id-c)))))
                  (op-str (if ops
                              (format nil "(~{~A~^ ~})" (mapcar #'c2z-format-op ops))
                              "(leaf)")))
              (incf covered)
              (incf total-cost c)
              (case st
                (:proved (incf proved))
                (:refuted (incf refuted))
                (:unsupported (incf unsupported))
                (t (incf unknown)))
              (format t "~(~A~) [~D] id ~D ~A ~A ~(~A~)~%" nm c id-c rel op-str st)))))
    (format t "core2 -> znver5 ~A: ~D of ~D instructions covered~%" label covered total)
    (format t "core2 -> znver5 ~A: ~D coverings, ~D proved, ~D refuted, ~D unknown, ~D unsupported~%"
            label covered proved refuted unknown unsupported)
    (format t "~A-dearer=~D~%" label dearer)
    (format t "~A-uncovered=~D~%" label uncovered)
    (format t "~A-not-cheaper=~D~%" label (- total cheaper))
    (format t "~A-total-cost=~D~%" label total-cost)
    (format t "~A-excess-cost=~D~%" label excess-cost)))

(let* ((*print-pretty* nil)
       (core::*isa-context* 'isa.x86::x86)
       (core2-kws (c2z-model-cpuid 'isa.x86::core2))
       (zn5-kws (c2z-model-cpuid 'isa.x86::znver5)))
  ;; Pin the host model deterministically to znver5 regardless of the build CPU.
  (core::register-model 'isa.x86::host
    (list :family 'isa.x86::x86 :isa 'isa.x86::x86 :role :host
          :vendor "AuthenticAMD" :cpu-family 26 :cpu-model 68
          :march "znver5" :source "core2-znver5-report" :features zn5-kws))
  (setq *cost-cpu* 'isa.x86::znver5
        *x86-tiles* nil *x86-scalar-tiles* nil *x86-search-tiles* nil *x86-all-tiles* nil
        *x86-vec-tiles* nil *x86-splat-tiles* nil *x86-vec-special-cache* nil
        *x86-byte-lookup-cache* nil *x86-vec-penalties* nil
        *x86-plan-costs* nil *x86-plan-blocks* nil *x86-plan-node-sums* nil)
  (let* ((h (isel-host :x86))
         (ts (x86-tiles))
         (forms (sort (copy-list (isa.x86::x86-form-list)) #'string<
                      :key (lambda (f) (symbol-name (isa.x86:x86f-name f)))))
         (sforms (loop for f in forms
                       for ops = (isa.x86:x86f-operands f)
                       when (and (isa.x86:x86f-body f) (null (isa.x86:x86f-unread f))
                                 (not (isa.x86:x86f-float f)) (not (isa.x86::x86f-absent f))
                                 (every (lambda (c) (member c core2-kws)) (isa.x86::x86f-cpuid f))
                                 (isa.x86::x86-form-cost f 'isa.x86::core2)
                                 (some (lambda (o)
                                         (and (eq (third o) 'isa.x86::gpr)
                                              (member (fourth o) '(32 64))
                                              (member (fifth o) '(:w :rw))))
                                       ops)
                                 (every (lambda (o)
                                          (or (and (eq (third o) 'isa.x86::gpr)
                                                   (or (member (fourth o) '(32 64))
                                                       (eq (second o) :fixed)))
                                              (eq (third o) 'isa.x86::imm)
                                              (eq (third o) 'isa.x86::one)))
                                        ops))
                         collect f))
         (vforms (loop for f in forms
                       for ops = (isa.x86:x86f-operands f)
                       when (and (isa.x86:x86f-body f) (null (isa.x86:x86f-unread f))
                                 (not (isa.x86:x86f-float f)) (not (isa.x86::x86f-absent f))
                                 (every (lambda (c) (member c core2-kws)) (isa.x86::x86f-cpuid f))
                                 (isa.x86::x86-form-cost f 'isa.x86::core2)
                                 (consp ops)
                                 (eq (third (first ops)) 'isa.x86::vec)
                                 (eql (fourth (first ops)) 128)
                                 (every (lambda (o)
                                          (or (and (eq (third o) 'isa.x86::vec) (eql (fourth o) 128))
                                              (and (eq (third o) 'isa.x86::imm) (<= (fourth o) 8))))
                                        ops))
                         collect f)))
    (format t "znver5 tiles: ~D~%" (length ts))
    (let ((sres (remove nil (worker-map (lambda (f) (c2z-eval-scalar f h)) sforms
                                        :what "core2 scalar -> znver5"
                                        :name #'isa.x86:x86f-name)))
          (vres (remove nil (worker-map (lambda (f) (c2z-eval-vec f h)) vforms
                                        :what "core2 vector -> znver5"
                                        :name #'isa.x86:x86f-name))))
      (c2z-print-section "scalar" sres)
      (c2z-print-section "vector" vres))))
