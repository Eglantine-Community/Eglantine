;;;; regplace.lisp - arch-neutral multi-file register placement model and cost algebra.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Declarative register-file specifications, cross-file move matrices, unary role
;;;; and barrier/clobber costs, binary pair costs, and shared-unit lane-0 write
;;;; preservation costs (used identically by regclass.lisp's search backend and
;;;; placesat.lisp's exact 0-1 SAT backend).

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(+rc-inf+ *rc-write-roles*
            rc-same-name-p make-regfile-spec
            host-file-spec host-file-usable-regs host-file-capacity
            compute-move-matrix make-host-file-model
            host-move-cost native-role-cost role-write-p host-role-cost host-pair-cost
            make-guest-reg-profile profile-unary-cost profile-write-weight
            profile-compatible-files profiles-interfere-p effective-file-capacity
            active-pair-ops unit-share-tier-cost shared-write-cost-of)))

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defconstant +rc-inf+ 1000000000)

  (defparameter *rc-write-roles*
    '(:load-dst :inc :alu-write :logic-write :shift-write :const-small
      :fp-write :vec-write :vec-evex-write :flag-write)
    "operation roles that write back to the guest register (requiring a return cross-file move if executed in another file)")

  (defun rc-same-name-p (a b)
    (and (symbolp a) (symbolp b) (string= (symbol-name a) (symbol-name b))))

  (defun make-regfile-spec (&key name width regs reserved zero roles subclasses default-role-cost)
    "Declarative descriptor of one host register file:
       NAME              file keyword/symbol
       WIDTH             bit width of each register in the file
       REGS              ordered list of register symbols in the file
       RESERVED          list of registers reserved/pinned (excluded from allocatable pool)
       ZERO              optional hard-wired zero register (excluded from allocatable pool)
       ROLES             alist ((role . native-cost) ...) directly supported by this file
       SUBCLASSES        alist ((role-or-class . (reg ...)) ...) preferred registers inside this file
       DEFAULT-ROLE-COST optional fallback native cost for unlisted roles (nil = unsupported)"
    (let* ((excluded (append (and zero (list zero)) reserved))
           (usable (remove-if (lambda (r) (member r excluded :test #'eq)) regs)))
      (list :name name
            :width width
            :regs regs
            :reserved reserved
            :zero zero
            :usable usable
            :capacity (length usable)
            :roles roles
            :subclasses subclasses
            :default-role-cost default-role-cost)))

  (defun host-file-spec (model file-name)
    (find file-name (getf model :files) :key (lambda (f) (getf f :name)) :test #'eq))

  (defun host-file-usable-regs (model file-name)
    (let ((f (host-file-spec model file-name)))
      (and f (getf f :usable))))

  (defun host-file-capacity (model file-name)
    (let ((f (host-file-spec model file-name)))
      (if f (getf f :capacity) 0)))

  (defun compute-move-matrix (file-names moves)
    "Shortest-path directed move-cost table (hash table of (from . to) -> cost) via Floyd-Warshall."
    (let ((dist (make-hash-table :test 'equal)))
      (dolist (a file-names)
        (dolist (b file-names)
          (setf (gethash (cons a b) dist) (if (eq a b) 0 +rc-inf+))))
      (dolist (m moves)
        (destructuring-bind (from to cost) m
          (let* ((k (cons from to))
                 (old (gethash k dist +rc-inf+)))
            (when (< cost old)
              (setf (gethash k dist) cost)))))
      (dolist (mid file-names)
        (dolist (a file-names)
          (let ((da (gethash (cons a mid) dist +rc-inf+)))
            (when (< da +rc-inf+)
              (dolist (b file-names)
                (let ((db (gethash (cons mid b) dist +rc-inf+)))
                  (when (< db +rc-inf+)
                    (let ((cand (+ da db))
                          (cur (gethash (cons a b) dist +rc-inf+)))
                      (when (< cand cur)
                        (setf (gethash (cons a b) dist) cand))))))))))
      dist))

  (defun make-host-file-model (&key name files moves (spill-cost 10) (same-file-copy-cost 1)
                                    pair-costs classes home-groups spill-roles unit-shares)
    "Declarative multi-file host description for register placement."
    (let* ((fnames (mapcar (lambda (f) (getf f :name)) files))
           (mmat (compute-move-matrix fnames moves)))
      (list :name name
            :files files
            :file-names fnames
            :moves moves
            :move-matrix mmat
            :spill-cost spill-cost
            :same-file-copy-cost same-file-copy-cost
            :pair-costs pair-costs
            :classes classes
            :home-groups home-groups
            :spill-roles spill-roles
            :unit-shares unit-shares)))

  (defun host-move-cost (model from-file to-file)
    "Directed transfer cost from FROM-FILE to TO-FILE (+RC-INF+ if unreachable)."
    (if (eq from-file to-file)
        0
        (gethash (cons from-file to-file) (getf model :move-matrix) +rc-inf+)))

  (defun native-role-cost (fspec role)
    (let ((e (assoc role (getf fspec :roles))))
      (if e (cdr e) (getf fspec :default-role-cost))))

  (defun role-write-p (role)
    (member role *rc-write-roles* :test #'eq))

  (defun host-role-cost (model file-name role &key (write-p nil wp))
    "Cost of executing ROLE on a guest register placed in FILE-NAME (or :spill).
     Returns (values cost moved-p exec-file)."
    (let ((is-write (if wp write-p (role-write-p role)))
          (files (getf model :files))
          (spill (getf model :spill-cost)))
      (cond
        ((eq file-name :spill)
         (let ((sr (assoc role (getf model :spill-roles))))
           (if sr
               (values (cdr sr) nil :spill)
               (let ((best +rc-inf+) (best-f nil))
                 (dolist (f files)
                   (let ((nc (native-role-cost f role)))
                     (when (and nc (< nc best))
                       (setq best nc best-f (getf f :name)))))
                 (if (< best +rc-inf+)
                     (values (+ spill best) t best-f)
                     (values (+ spill 1) t nil))))))
        (t
         (let* ((fspec (host-file-spec model file-name))
                (nc (and fspec (native-role-cost fspec role))))
           (if nc
               (values nc nil file-name)
               (let ((best +rc-inf+) (best-f nil))
                 (dolist (f files)
                   (let* ((fname (getf f :name))
                          (tc (native-role-cost f role)))
                     (when tc
                       (let* ((m-to (if (eq role :load-dst) 0 (host-move-cost model file-name fname)))
                              (m-back (if is-write (host-move-cost model fname file-name) 0)))
                         (when (and (< m-to +rc-inf+) (< m-back +rc-inf+))
                           (let ((tot (+ m-to tc m-back)))
                             (when (< tot best)
                               (setq best tot best-f fname))))))))
                 (if (< best +rc-inf+)
                     (values best t best-f)
                     (values (+ spill 2) t nil)))))))))

  (defun host-pair-cost (model op-role file-a file-b)
    "Cost of a binary operation OP-ROLE with operands in FILE-A and FILE-B."
    (let ((explicit (find-if (lambda (e)
                               (and (eq (first e) op-role)
                                    (eq (second e) file-a)
                                    (eq (third e) file-b)))
                             (getf model :pair-costs))))
      (if explicit
          (fourth explicit)
          (let ((best +rc-inf+)
                (spill (getf model :spill-cost)))
            (dolist (e (getf model :pair-costs))
              (when (eq (first e) op-role)
                (let ((ma (if (eq file-a :spill) spill (host-move-cost model file-a (second e))))
                      (mb (if (eq file-b :spill) spill (host-move-cost model file-b (third e)))))
                  (when (and (< ma +rc-inf+) (< mb +rc-inf+))
                    (let ((cand (+ ma mb (fourth e))))
                      (when (< cand best) (setq best cand)))))))
            (if (< best +rc-inf+) best 0)))))

  (defun make-guest-reg-profile (&key name (width 8) uses pinned-file live-start live-end home-role)
    "Declarative weighted use profile for one guest register in a block.
     USES is an alist ((role . weight) ...). Optional LIVE-START/LIVE-END enable
     interval-based register pressure; when omitted, the register is live across the block."
    (list :name name
          :width width
          :uses uses
          :pinned-file pinned-file
          :live-start live-start
          :live-end live-end
          :home-role home-role))

  (defun profile-unary-cost (model prof file-name)
    "Evaluate unary cost and count of cross-file moved uses for PROF placed in FILE-NAME.
     Returns (values cost moved-uses)."
    (let ((tot 0) (moved 0))
      (dolist (u (getf prof :uses))
        (let ((role (car u))
              (w (cdr u)))
          (multiple-value-bind (c mv) (host-role-cost model file-name role)
            (incf tot (* w c))
            (when mv (incf moved w)))))
      (values tot moved)))

  (defun profile-write-weight (prof)
    "Sum of weights of write roles in PROF's :uses."
    (let ((tot 0))
      (dolist (u (getf prof :uses) tot)
        (when (role-write-p (car u))
          (incf tot (cdr u))))))

  (defun profile-compatible-files (model prof)
    "Candidate files (including :spill) that can hold guest register PROF."
    (let ((pin (getf prof :pinned-file))
          (w (getf prof :width)))
      (if pin
          (list pin)
          (let ((cands nil))
            (dolist (f (getf model :files))
              (when (and (>= (getf f :width) w)
                         (> (getf f :capacity) 0))
                (push (getf f :name) cands)))
            (append (nreverse cands) (list :spill))))))

  (defun profiles-interfere-p (p1 p2)
    "Do guest register profiles P1 and P2 overlap in liveness?
     When live intervals are absent on either, conservatively assume simultaneous liveness."
    (let ((s1 (getf p1 :live-start)) (e1 (getf p1 :live-end))
          (s2 (getf p2 :live-start)) (e2 (getf p2 :live-end)))
      (if (and s1 e1 s2 e2)
          (and (<= s1 e2) (<= s2 e1))
          t)))

  (defun effective-file-capacity (model file-name reserve-temps)
    (if (eq file-name :spill)
        +rc-inf+
        (max 0 (- (host-file-capacity model file-name)
                  (or (cdr (assoc file-name reserve-temps)) 0)))))

  (defun active-pair-ops (model pair-ops)
    "Filter PAIR-OPS to positive finite integer weights whose role has pair costs in MODEL;
     refuse negative or non-integer weights."
    (let ((pair-costs (getf model :pair-costs)))
      (loop for po in pair-ops
            for role = (first po)
            for w = (if (cdddr po) (fourth po) 1)
            do (unless (and (integerp w) (>= w 0))
                 (error "pair-ops weight ~S must be a finite non-negative integer" w))
            when (and (> w 0) (find role pair-costs :key #'first :test #'eq))
              collect (list role (second po) (third po) w))))

  (defun unit-share-tier-cost (tiers f0 tier-idx)
    "Lane-0 write preserve cost for file F0 at TIER-IDX (-1 for unshared -> 0)."
    (if (< tier-idx 0)
        0
        (or (cdr (assoc f0 (third (nth tier-idx tiers)) :test #'eq)) 0)))

  (defun shared-write-cost-of (model pvec assign-vec pair-ops)
    "Total lane-0 write preservation cost for ASSIGN-VEC (index -> file name) under MODEL's
     :UNIT-SHARES pools. A lane-0 resident whose wider family unit also holds a live upper-lane
     resident (either forced by PAIR-OPS or by unit pigeonhole at any live point) pays once per
     write at the cost of the widest occupied upper-lane tier sharing its unit."
    (let ((pools (getf model :unit-shares)))
      (unless pools (return-from shared-write-cost-of 0))
      (let* ((n (length pvec))
             (write-w (make-array n :initial-element 0))
             (name-to-idx (make-hash-table :test 'eq))
             (starts nil)
             (total 0))
        (dotimes (i n)
          (let ((p (svref pvec i)))
            (setf (svref write-w i) (profile-write-weight p))
            (setf (gethash (getf p :name) name-to-idx) i)
            (when (and (getf p :live-start) (getf p :live-end))
              (pushnew (getf p :live-start) starts))))
        (let ((times (if starts (sort starts #'<) (list nil))))
          (dolist (pool pools total)
            (let* ((l0-files (getf pool :lane0))
                   (units (getf pool :units))
                   (tiers (getf pool :tiers))
                   (nt (length tiers))
                   (tier-of (make-array n :initial-element -1)))
              ;; 1. Explicit shared-unit pairing from pair-ops
              (dolist (po pair-ops)
                (let ((i1 (gethash (second po) name-to-idx))
                      (i2 (gethash (third po) name-to-idx)))
                  (when (and i1 i2 (/= i1 i2))
                    (let ((f1 (svref assign-vec i1))
                          (f2 (svref assign-vec i2)))
                      (when (member f1 l0-files :test #'eq)
                        (loop for tr in tiers for ti from 0
                              when (eq f2 (first tr))
                                do (when (> ti (svref tier-of i1))
                                     (setf (svref tier-of i1) ti))))
                      (when (member f2 l0-files :test #'eq)
                        (loop for tr in tiers for ti from 0
                              when (eq f1 (first tr))
                                do (when (> ti (svref tier-of i2))
                                     (setf (svref tier-of i2) ti))))))))
              ;; 2. Pigeonhole unit sharing across each live point (highest tier first)
              (dolist (tm times)
                (let ((l0-live nil)
                      (live-all nil))
                  (dotimes (i n)
                    (let ((p (svref pvec i)))
                      (when (or (null tm) (null (getf p :live-start)) (null (getf p :live-end))
                                (<= (getf p :live-start) tm (getf p :live-end)))
                        (push i live-all)
                        (when (member (svref assign-vec i) l0-files :test #'eq)
                          (push i l0-live)))))
                  (loop for ti from (1- nt) downto 0
                        for tr = (nth ti tiers)
                        for fu = (first tr)
                        for lpu = (second tr)
                        for hi-cnt = (count-if (lambda (i) (eq (svref assign-vec i) fu)) live-all)
                        for hi-units = (if (> hi-cnt 0) (ceiling hi-cnt lpu) 0)
                        for need = (- (+ (length l0-live) hi-units) units)
                        when (> need 0) do
                          (let ((have (count-if (lambda (i) (>= (svref tier-of i) ti)) l0-live)))
                            (when (> need have)
                              (let* ((cands (remove-if (lambda (i) (>= (svref tier-of i) ti)) l0-live))
                                     (sorted (sort (copy-list cands) #'<
                                                   :key (lambda (i)
                                                          (let ((f0 (svref assign-vec i)))
                                                            (* (svref write-w i)
                                                               (- (unit-share-tier-cost tiers f0 ti)
                                                                  (unit-share-tier-cost tiers f0 (svref tier-of i)))))))))
                                (loop for i in sorted repeat (- need have)
                                      do (setf (svref tier-of i) ti))))))))
              ;; 3. Accumulate lane-0 write preserve cost once per resident
              (dotimes (i n)
                (let ((ti (svref tier-of i)))
                  (when (>= ti 0)
                    (incf total (* (svref write-w i)
                                   (unit-share-tier-cost tiers (svref assign-vec i) ti)))))))))))))
