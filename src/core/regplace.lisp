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
            active-pair-ops unit-share-tier-cost shared-write-cost-of
            choose-preferred-home choose-paired-home build-placement-result
            evaluate-single-file-placement
            ;; lowered-C static-subset table-driven placement chooser
            +rp-max-regs+ +rp-max-files+ +rp-max-roles+ +rp-max-proles+ +rp-max-pairs+ +rp-max-tiers+
            *rp-nfiles* *rp-nroles* *rp-nproles* *rp-ntiers* *rp-share-units*
            *rp-fcap* *rp-role-cost* *rp-pair-cost* *rp-is-l0* *rp-tier-fu* *rp-tier-lpu* *rp-tier-cost*
            *rp-nregs* *rp-npairs* *rp-cap* *rp-uses* *rp-writes*
            *rp-pair-role* *rp-pair-a* *rp-pair-b* *rp-pair-w*
            *rp-assign* *rp-used*
            rp-rt-reset-block rp-rt-precompute rp-rt-shared-cost rp-rt-total-cost rp-rt-choose
            rp-compile-model rp-run-rt-chooser define-regplace-rt-table
            ;; lowered-C static-subset block/loop execution weight collector
            +rp-wt-max-scale+ +rp-wt-max-count+
            *rp-wt-nregs* *rp-wt-npairs* *rp-wt-scale*
            *rp-wt-reads* *rp-wt-writes* *rp-wt-calls* *rp-wt-uclobs* *rp-wt-first* *rp-wt-dirty*
            *rp-wt-pair-role* *rp-wt-pair-a* *rp-wt-pair-b* *rp-wt-pair-w*
            rp-wt-loop-scale rp-wt-add-sat rp-wt-begin
            rp-wt-read rp-wt-write rp-wt-call rp-wt-upper-clobber rp-wt-fusion
            rp-wt-emit-to-chooser rp-wt-to-profiles)))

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
                                    pair-costs classes home-groups spill-roles unit-shares fusions)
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
            :unit-shares unit-shares
            :fusions fusions)))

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
                                   (unit-share-tier-cost tiers (svref assign-vec i) ti))))))))))))

  (defun choose-preferred-home (model file-name prof used-homes)
    "Select the best concrete physical home register in FILE-NAME for guest register PROF,
     honouring declared subclass affinities."
    (when (eq file-name :spill)
      (return-from choose-preferred-home :spill))
    (let* ((fspec (host-file-spec model file-name))
           (usable (getf fspec :usable))
           (subs (getf fspec :subclasses))
           (avail (remove-if (lambda (r) (member r used-homes :test #'eq)) usable))
           (hrole (getf prof :home-role)))
      (unless avail (return-from choose-preferred-home nil))
      (when hrole
        (let ((sregs (cdr (assoc hrole subs))))
          (dolist (r sregs)
            (when (member r avail :test #'eq)
              (return-from choose-preferred-home r)))))
      (let ((best-r (first avail)) (best-score -1) (n-usable (max 1 (length usable))))
        (dolist (r avail)
          (let ((score 0))
            (dolist (u (getf prof :uses))
              (let ((sregs (cdr (assoc (car u) subs))))
                (when (and sregs (member r sregs :test #'eq))
                  (incf score (floor (* (cdr u) n-usable 100) (max 1 (length sregs)))))))
            (when (> score best-score)
              (setq best-score score best-r r))))
        best-r)))

  (defun choose-paired-home (model fn prof used-homes partners homes assign-vec home-group group-free)
    "Select a concrete physical home in FN for PROF, preferring family-unit HOME-GROUPs shared with
     its pair-op PARTNERS (already placed or still having free slots in their assigned files)."
    (when (eq fn :spill)
      (return-from choose-paired-home :spill))
    (let* ((fspec (host-file-spec model fn))
           (avail (remove-if (lambda (r) (member r used-homes :test #'eq)) (getf fspec :usable))))
      (unless avail (return-from choose-paired-home nil))
      (let ((best-r (first avail)) (best-score -1))
        (dolist (r avail)
          (let ((g (gethash r home-group))
                (score 0))
            (when g
              (dolist (pw partners)
                (let* ((j (car pw))
                       (w (cdr pw))
                       (hj (svref homes j))
                       (fnj (svref assign-vec j)))
                  (cond ((and hj (not (eq hj :spill)))
                         (when (eql (gethash hj home-group) g)
                           (incf score (* 1000 w))))
                        ((not (eq fnj :spill))
                         (when (> (gethash (cons g fnj) group-free 0) 0)
                           (incf score w)))))))
            (when (> score best-score)
              (setq best-score score best-r r))))
        (if (<= best-score 0)
            (choose-preferred-home model fn prof used-homes)
            best-r))))

  (defun build-placement-result (model profiles assign-vec pair-ops reserve-temps method nodes)
    "Package solved assignment vector ASSIGN-VEC (index -> file-name) into a rich report."
    (let* ((pair-ops (active-pair-ops model pair-ops))
           (home-groups (getf model :home-groups))
           (n (length profiles))
           (pvec (coerce profiles 'vector))
           (unary-tot 0)
           (pair-tot 0)
           (cross-moves 0)
           (spills 0)
           (used-by-file (make-hash-table :test 'eq))
           (count-by-file (make-hash-table :test 'eq))
           (assignments nil)
           (name-to-idx (make-hash-table :test 'eq)))
      (dotimes (i n)
        (setf (gethash (getf (svref pvec i) :name) name-to-idx) i))
      (let ((order (loop for i from 0 below n collect i))
            (reg-pair-adj (make-array n :initial-element nil))
            (pair-weight (make-array n :initial-element 0))
            (home-group (and pair-ops home-groups (make-hash-table :test 'eq)))
            (group-free (and pair-ops home-groups (make-hash-table :test 'equal))))
        (when (and pair-ops home-groups)
          (dolist (po pair-ops)
            (let ((i1 (gethash (second po) name-to-idx))
                  (i2 (gethash (third po) name-to-idx))
                  (w (fourth po)))
              (when (and i1 i2 (/= i1 i2))
                (push (cons i2 w) (svref reg-pair-adj i1))
                (push (cons i1 w) (svref reg-pair-adj i2))
                (incf (svref pair-weight i1) w)
                (incf (svref pair-weight i2) w))))
          (loop for grp in home-groups for gi from 0
                do (dolist (h grp) (setf (gethash h home-group) gi)))
          (dolist (f (getf model :files))
            (let ((fn (getf f :name)))
              (dolist (h (getf f :usable))
                (let ((gi (gethash h home-group)))
                  (when gi (incf (gethash (cons gi fn) group-free 0))))))))
        (setq order
              (stable-sort order #'>
                           :key (lambda (i)
                                  (let* ((p (svref pvec i))
                                         (fn (svref assign-vec i))
                                         (fspec (host-file-spec model fn))
                                         (subs (and fspec (getf fspec :subclasses)))
                                         (score (+ (if (> (svref pair-weight i) 0) 1000000 0)
                                                   (* 1000 (svref pair-weight i))
                                                   (if (getf p :home-role) 1000 0))))
                                    (dolist (u (getf p :uses) score)
                                      (when (assoc (car u) subs)
                                        (incf score (cdr u))))))))
        (let ((homes (make-array n :initial-element nil)))
          (dolist (i order)
            (let* ((p (svref pvec i))
                   (fn (svref assign-vec i))
                   (h (if (and home-group (svref reg-pair-adj i))
                          (choose-paired-home model fn p (gethash fn used-by-file)
                                              (svref reg-pair-adj i) homes assign-vec home-group group-free)
                          (choose-preferred-home model fn p (gethash fn used-by-file)))))
              (setf (svref homes i) h)
              (when (and h (not (eq fn :spill)))
                (push h (gethash fn used-by-file))
                (when home-group
                  (let ((gi (gethash h home-group)))
                    (when gi (decf (gethash (cons gi fn) group-free 0))))))))
          (dotimes (i n)
            (let* ((p (svref pvec i))
                   (fn (svref assign-vec i)))
              (multiple-value-bind (uc mv) (profile-unary-cost model p fn)
                (incf unary-tot uc)
                (incf cross-moves mv)
                (if (eq fn :spill)
                    (incf spills)
                    (incf (gethash fn count-by-file 0)))
                (push (list :name (getf p :name)
                            :file fn
                            :home (svref homes i)
                            :cost uc
                            :moved-uses mv
                            :width (getf p :width))
                      assignments))))))
      (dolist (po pair-ops)
        (destructuring-bind (op-role r1 r2 &optional (w 1)) po
          (let ((i1 (gethash r1 name-to-idx))
                (i2 (gethash r2 name-to-idx)))
            (when (and i1 i2)
              (incf pair-tot (* w (host-pair-cost model op-role
                                                  (svref assign-vec i1)
                                                  (svref assign-vec i2))))))))
      (let ((shared-tot (shared-write-cost-of model pvec assign-vec pair-ops))
            (usage (mapcar (lambda (f)
                             (let ((fn (getf f :name)))
                               (list fn
                                     (gethash fn count-by-file 0)
                                     (effective-file-capacity model fn reserve-temps))))
                           (getf model :files))))
        (list :method method
              :total-cost (+ unary-tot pair-tot shared-tot)
              :unary-cost unary-tot
              :pair-cost pair-tot
              :shared-write-cost shared-tot
              :cross-moves cross-moves
              :spills spills
              :assignments (nreverse assignments)
              :file-usage usage
              :nodes-explored nodes))))

  (defun evaluate-single-file-placement (model profiles primary-file &key pair-ops reserve-temps)
    "Evaluate the naive single-file regmap baseline: place as many guest registers as fit
     into PRIMARY-FILE (ordered by highest total use weight, honouring width limits), and
     spill any remaining guest registers."
    (let* ((n (length profiles))
           (pvec (coerce profiles 'vector))
           (cap (effective-file-capacity model primary-file reserve-temps))
           (fspec (host-file-spec model primary-file))
           (fw (if fspec (getf fspec :width) 0))
           (assign (make-array n :initial-element :spill))
           (order (sort (loop for i from 0 below n collect i)
                        #'>
                        :key (lambda (i)
                               (let ((tot 0))
                                 (dolist (u (getf (svref pvec i) :uses) tot)
                                   (incf tot (cdr u))))))))
      (dolist (i order)
        (let ((p (svref pvec i)))
          (when (<= (getf p :width) fw)
            (let ((used 0))
              (dotimes (j n)
                (when (and (eq (svref assign j) primary-file)
                           (profiles-interfere-p p (svref pvec j)))
                  (incf used)))
              (when (< used cap)
                (setf (svref assign i) primary-file))))))
      (build-placement-result model profiles assign pair-ops reserve-temps :single-file-baseline 1))))

;;; ============================================================================
;;; Lowered-C Static-Subset Table-Driven Placement Chooser (ctil --emit to C99)
;;; Zero conses, zero closures, fixed typed arrays driven by host-model tables.
;;; ============================================================================

(defconstant +rp-max-regs+ 64)
(defconstant +rp-max-files+ 8)
(defconstant +rp-max-roles+ 8)
(defconstant +rp-max-proles+ 8)
(defconstant +rp-max-pairs+ 64)
(defconstant +rp-max-tiers+ 4)
(defconstant +rp-inf+ 1000000000)

(declaim (type u8 *rp-nfiles* *rp-nroles* *rp-nproles* *rp-ntiers* *rp-share-units*
               *rp-nregs* *rp-npairs*)
         (type (simple-array u8 (8)) *rp-fcap* *rp-cap* *rp-is-l0* *rp-used*)
         (type (simple-array u8 (4)) *rp-tier-fu* *rp-tier-lpu*)
         (type (simple-array u32 (64)) *rp-role-cost*)
         (type (simple-array u32 (512)) *rp-pair-cost* *rp-ucost*)
         (type (simple-array u32 (32)) *rp-tier-cost*)
         (type (simple-array u16 (512)) *rp-uses*)
         (type (simple-array u16 (64)) *rp-writes* *rp-pair-w*)
         (type (simple-array u8 (64)) *rp-pair-role* *rp-pair-a* *rp-pair-b*
               *rp-assign* *rp-tier-of* *rp-chosen* *rp-order*))

;; Host model table (populated from MAKE-HOST-FILE-MODEL at build/load time)
(defparameter *rp-nfiles* 1)
(defparameter *rp-nroles* 0)
(defparameter *rp-nproles* 0)
(defparameter *rp-ntiers* 0)
(defparameter *rp-share-units* 0)
(defparameter *rp-fcap* (make-array 8 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-role-cost* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *rp-pair-cost* (make-array 512 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *rp-is-l0* (make-array 8 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-tier-fu* (make-array 4 :element-type '(unsigned-byte 8) :initial-element 255))
(defparameter *rp-tier-lpu* (make-array 4 :element-type '(unsigned-byte 8) :initial-element 1))
(defparameter *rp-tier-cost* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))

;; Per-block input & scratch arrays
(defparameter *rp-nregs* 0)
(defparameter *rp-npairs* 0)
(defparameter *rp-cap* (make-array 8 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-uses* (make-array 512 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *rp-writes* (make-array 64 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *rp-pair-role* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-pair-a* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-pair-b* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-pair-w* (make-array 64 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *rp-ucost* (make-array 512 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *rp-assign* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-used* (make-array 8 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-tier-of* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-chosen* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-order* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))

(defun rp-rt-reset-block (nregs)
  "Reset per-block inputs for NREGS live registers and restore default file capacities."
  (declare (type u8 nregs))
  (setq *rp-nregs* nregs *rp-npairs* 0)
  (let ((nf *rp-nfiles*))
    (declare (type u8 nf))
    (dotimes (f nf)
      (setf (aref *rp-cap* f) (aref *rp-fcap* f))))
  (dotimes (i nregs)
    (setf (aref *rp-writes* i) 0)
    (dotimes (r 8)
      (setf (aref *rp-uses* (+ (* i 8) r)) 0)))
  nil)

(defun rp-rt-precompute ()
  "Precompute per-(register, file) unary costs in *RP-UCOST*."
  (let ((n *rp-nregs*) (nf *rp-nfiles*) (nr *rp-nroles*))
    (declare (type u8 n nf nr))
    (dotimes (i n)
      (dotimes (f nf)
        (let ((tot 0))
          (declare (type u32 tot))
          (dotimes (r nr)
            (let ((w (aref *rp-uses* (+ (* i 8) r))))
              (declare (type u16 w))
              (when (> w 0)
                (let ((rc (aref *rp-role-cost* (+ (* f 8) r))))
                  (declare (type u32 rc))
                  (if (>= rc +rp-inf+)
                      (setq tot +rp-inf+)
                      (let ((add (* (the u32 w) rc)))
                        (declare (type u32 add))
                        (if (>= (+ tot add) +rp-inf+)
                            (setq tot +rp-inf+)
                            (setq tot (+ tot add)))))))))
          (setf (aref *rp-ucost* (+ (* i 8) f)) tot)))))
  nil)

(defun rp-rt-tier-cost-at (f t1)
  "Lane-0 preserve cost for file F at 1-based tier T1 (0 = unshared -> 0)."
  (declare (type u8 f t1))
  (if (= t1 0) 0 (aref *rp-tier-cost* (+ (* f 4) (- t1 1)))))

(defun rp-rt-shared-cost ()
  "Exact lowered-C shared-unit lane-0 write preserve cost matching SHARED-WRITE-COST-OF."
  (let ((nt *rp-ntiers*))
    (declare (type u8 nt))
    (if (= nt 0)
        0
        (let ((n *rp-nregs*) (np *rp-npairs*) (units *rp-share-units*) (l0-cnt 0) (tot 0))
          (declare (type u8 n np units l0-cnt) (type u32 tot))
          (dotimes (i n)
            (setf (aref *rp-tier-of* i) 0)
            (when (/= (aref *rp-is-l0* (aref *rp-assign* i)) 0)
              (setq l0-cnt (+ l0-cnt 1))))
          ;; 1. Pair-op forced upper-lane sharing
          (dotimes (k np)
            (let* ((a (aref *rp-pair-a* k))
                   (b (aref *rp-pair-b* k))
                   (fa (aref *rp-assign* a))
                   (fb (aref *rp-assign* b)))
              (declare (type u8 a b fa fb))
              (when (/= (aref *rp-is-l0* fa) 0)
                (dotimes (ti nt)
                  (when (= fb (aref *rp-tier-fu* ti))
                    (let ((t1 (+ ti 1)))
                      (declare (type u8 t1))
                      (when (> t1 (aref *rp-tier-of* a))
                        (setf (aref *rp-tier-of* a) t1))))))
              (when (/= (aref *rp-is-l0* fb) 0)
                (dotimes (ti nt)
                  (when (= fa (aref *rp-tier-fu* ti))
                    (let ((t1 (+ ti 1)))
                      (declare (type u8 t1))
                      (when (> t1 (aref *rp-tier-of* b))
                        (setf (aref *rp-tier-of* b) t1))))))))
          ;; 2. Pigeonhole unit sharing (highest tier down)
          (dotimes (rev nt)
            (let* ((ti (- (- nt 1) rev))
                   (t1 (+ ti 1))
                   (fu (aref *rp-tier-fu* ti))
                   (lpu (aref *rp-tier-lpu* ti))
                   (hi-cnt 0)
                   (have 0))
              (declare (type u8 ti t1 fu lpu hi-cnt have))
              (dotimes (i n)
                (when (= (aref *rp-assign* i) fu) (setq hi-cnt (+ hi-cnt 1)))
                (when (and (/= (aref *rp-is-l0* (aref *rp-assign* i)) 0)
                           (>= (aref *rp-tier-of* i) t1))
                  (setq have (+ have 1))))
              (let* ((hi-units (if (> hi-cnt 0) (truncate (+ hi-cnt (- lpu 1)) lpu) 0))
                     (sum-u (+ l0-cnt hi-units)))
                (declare (type u8 hi-units sum-u))
                (when (> sum-u units)
                  (let ((need (- sum-u units)))
                    (declare (type u8 need))
                    (when (> need have)
                      (let ((rem (- need have)))
                        (declare (type u8 rem))
                        (dotimes (step rem)
                          (let ((best-i 255) (best-d +rp-inf+))
                            (declare (type u8 best-i) (type u32 best-d))
                            (dotimes (i n)
                              (let ((fi (aref *rp-assign* i)))
                                (declare (type u8 fi))
                                (when (and (/= (aref *rp-is-l0* fi) 0)
                                           (< (aref *rp-tier-of* i) t1))
                                  (let* ((c-new (rp-rt-tier-cost-at fi t1))
                                         (c-old (rp-rt-tier-cost-at fi (aref *rp-tier-of* i)))
                                         (d (* (the u32 (aref *rp-writes* i))
                                               (if (> c-new c-old) (- c-new c-old) 0))))
                                    (declare (type u32 c-new c-old d))
                                    (when (< d best-d)
                                      (setq best-d d best-i i))))))
                            (when (< best-i n)
                              (setf (aref *rp-tier-of* best-i) t1)))))))))))
          ;; 3. Sum write-preserve cost once per lane-0 resident
          (dotimes (i n)
            (let ((t1 (aref *rp-tier-of* i)))
              (declare (type u8 t1))
              (when (> t1 0)
                (setq tot (+ tot (* (the u32 (aref *rp-writes* i))
                                    (rp-rt-tier-cost-at (aref *rp-assign* i) t1)))))))
          tot))))

(defun rp-rt-total-cost ()
  "Exact total placement cost (unary + pair + shared-unit lane-0 write preserve) for *RP-ASSIGN*."
  (let ((n *rp-nregs*) (np *rp-npairs*) (tot 0))
    (declare (type u8 n np) (type u32 tot))
    (dotimes (i n)
      (setq tot (+ tot (aref *rp-ucost* (+ (* i 8) (aref *rp-assign* i))))))
    (dotimes (k np)
      (let* ((pr (aref *rp-pair-role* k))
             (fa (aref *rp-assign* (aref *rp-pair-a* k)))
             (fb (aref *rp-assign* (aref *rp-pair-b* k)))
             (w (aref *rp-pair-w* k)))
        (declare (type u8 pr fa fb) (type u16 w))
        (setq tot (+ tot (* (the u32 w) (aref *rp-pair-cost* (+ (* pr 64) (* fa 8) fb)))))))
    (+ tot (rp-rt-shared-cost))))

(defun rp-rt-choose ()
  "Table-driven lowered-C register placement chooser: regret-ordered greedy initialization
   followed by 1-opt move, 2-opt swap, and pair-joint-move local search to fixpoint.
   Leaves optimal file indices in *RP-ASSIGN* and returns the total cost."
  (let ((n *rp-nregs*) (nf *rp-nfiles*) (np *rp-npairs*) (spill (- *rp-nfiles* 1)))
    (declare (type u8 n nf np spill))
    (when (= n 0) (return-from rp-rt-choose 0))
    (rp-rt-precompute)
    (dotimes (f nf) (setf (aref *rp-used* f) 0))
    (dotimes (i n)
      (setf (aref *rp-assign* i) spill
            (aref *rp-chosen* i) 0))
    (setf (aref *rp-used* spill) n)
    ;; Compute descending regret order (2nd-best feasible unary minus best feasible unary)
    (dotimes (step n)
      (let ((best-i 0) (best-reg 0) (found 0))
        (declare (type u8 best-i found) (type u32 best-reg))
        (dotimes (i n)
          (when (= (aref *rp-chosen* i) 0)
            (let ((c1 +rp-inf+) (c2 +rp-inf+))
              (declare (type u32 c1 c2))
              (dotimes (f nf)
                (when (or (= f spill) (> (aref *rp-cap* f) 0))
                  (let ((c (aref *rp-ucost* (+ (* i 8) f))))
                    (declare (type u32 c))
                    (cond ((< c c1) (setq c2 c1 c1 c))
                          ((< c c2) (setq c2 c))))))
              (let ((reg (if (< c2 +rp-inf+) (- c2 c1) 0)))
                (declare (type u32 reg))
                (when (or (= found 0) (> reg best-reg))
                  (setq found 1 best-reg reg best-i i))))))
        (setf (aref *rp-order* step) best-i
              (aref *rp-chosen* best-i) 1)))
    ;; Phase 1: Regret-ordered greedy placement using exact total cost
    (dotimes (step n)
      (let* ((i (aref *rp-order* step))
             (best-f spill)
             (best-c (rp-rt-total-cost)))
        (declare (type u8 i best-f) (type u32 best-c))
        (dotimes (f spill)
          (when (< (aref *rp-used* f) (aref *rp-cap* f))
            (setf (aref *rp-assign* i) f
                  (aref *rp-used* spill) (- (aref *rp-used* spill) 1)
                  (aref *rp-used* f) (+ (aref *rp-used* f) 1))
            (let ((c (rp-rt-total-cost)))
              (declare (type u32 c))
              (when (< c best-c)
                (setq best-c c best-f f)))
            (setf (aref *rp-assign* i) spill
                  (aref *rp-used* f) (- (aref *rp-used* f) 1)
                  (aref *rp-used* spill) (+ (aref *rp-used* spill) 1))))
        (when (/= best-f spill)
          (setf (aref *rp-assign* i) best-f
                (aref *rp-used* spill) (- (aref *rp-used* spill) 1)
                (aref *rp-used* best-f) (+ (aref *rp-used* best-f) 1)))))
    ;; Phase 2: 1-opt moves, 2-opt swaps, and pair-joint moves to fixpoint
    (let ((base-c (rp-rt-total-cost)))
      (declare (type u32 base-c))
      (loop
        (let ((improved 0))
          (declare (type u8 improved))
          ;; 1-opt moves
          (dotimes (i n)
            (let ((old (aref *rp-assign* i)))
              (declare (type u8 old))
              (dotimes (f nf)
                (when (and (/= f old)
                           (or (= f spill) (< (aref *rp-used* f) (aref *rp-cap* f))))
                  (setf (aref *rp-assign* i) f
                        (aref *rp-used* old) (- (aref *rp-used* old) 1)
                        (aref *rp-used* f) (+ (aref *rp-used* f) 1))
                  (let ((c (rp-rt-total-cost)))
                    (declare (type u32 c))
                    (if (< c base-c)
                        (setq base-c c old f improved 1)
                        (setf (aref *rp-assign* i) old
                              (aref *rp-used* f) (- (aref *rp-used* f) 1)
                              (aref *rp-used* old) (+ (aref *rp-used* old) 1))))))))
          ;; 2-opt swaps
          (dotimes (i n)
            (let ((j (+ i 1)))
              (declare (type u8 j))
              (loop
                (when (>= j n) (return))
                (let ((fi (aref *rp-assign* i)) (fj (aref *rp-assign* j)))
                  (declare (type u8 fi fj))
                  (when (/= fi fj)
                    (setf (aref *rp-assign* i) fj (aref *rp-assign* j) fi)
                    (let ((c (rp-rt-total-cost)))
                      (declare (type u32 c))
                      (if (< c base-c)
                          (setq base-c c improved 1)
                          (setf (aref *rp-assign* i) fi (aref *rp-assign* j) fj)))))
                (setq j (+ j 1)))))
          ;; Pair-joint moves for active fusion pairs
          (dotimes (k np)
            (let* ((a (aref *rp-pair-a* k))
                   (b (aref *rp-pair-b* k))
                   (oa (aref *rp-assign* a))
                   (ob (aref *rp-assign* b)))
              (declare (type u8 a b oa ob))
              (when (/= a b)
                (setf (aref *rp-used* oa) (- (aref *rp-used* oa) 1)
                      (aref *rp-used* ob) (- (aref *rp-used* ob) 1))
                (let ((best-fa oa) (best-fb ob))
                  (declare (type u8 best-fa best-fb))
                  (dotimes (fa nf)
                    (when (or (= fa spill) (< (aref *rp-used* fa) (aref *rp-cap* fa)))
                      (setf (aref *rp-assign* a) fa
                            (aref *rp-used* fa) (+ (aref *rp-used* fa) 1))
                      (dotimes (fb nf)
                        (when (or (= fb spill) (< (aref *rp-used* fb) (aref *rp-cap* fb)))
                          (setf (aref *rp-assign* b) fb
                                (aref *rp-used* fb) (+ (aref *rp-used* fb) 1))
                          (let ((c (rp-rt-total-cost)))
                            (declare (type u32 c))
                            (when (< c base-c)
                              (setq base-c c best-fa fa best-fb fb improved 1)))
                          (setf (aref *rp-used* fb) (- (aref *rp-used* fb) 1))))
                      (setf (aref *rp-used* fa) (- (aref *rp-used* fa) 1))))
                  (setf (aref *rp-assign* a) best-fa
                        (aref *rp-assign* b) best-fb
                        (aref *rp-used* best-fa) (+ (aref *rp-used* best-fa) 1)
                        (aref *rp-used* best-fb) (+ (aref *rp-used* best-fb) 1)))))
            ;; Pair-with-eviction: when a file FA is full, evict resident C to free a slot for pair (A, B)
            (let ((a (aref *rp-pair-a* k))
                  (b (aref *rp-pair-b* k)))
              (declare (type u8 a b))
              (when (/= a b)
                (dotimes (side 2)
                  (let* ((u (if (= side 0) a b))
                         (v (if (= side 0) b a))
                         (ou (aref *rp-assign* u))
                         (ov (aref *rp-assign* v)))
                    (declare (type u8 u v ou ov))
                    (dotimes (c n)
                      (when (and (/= c u) (/= c v))
                        (let ((oc (aref *rp-assign* c)))
                          (declare (type u8 oc))
                          (when (and (/= oc spill) (/= oc ou)
                                     (= (aref *rp-used* oc) (aref *rp-cap* oc)))
                            (setf (aref *rp-used* ou) (- (aref *rp-used* ou) 1)
                                  (aref *rp-used* ov) (- (aref *rp-used* ov) 1)
                                  (aref *rp-used* oc) (- (aref *rp-used* oc) 1))
                            (let ((best-fu ou) (best-fv ov) (best-fc oc))
                              (declare (type u8 best-fu best-fv best-fc))
                              ;; Put u into c's freed file oc, move c to fc, move v to fv
                              (setf (aref *rp-assign* u) oc
                                    (aref *rp-used* oc) (+ (aref *rp-used* oc) 1))
                              (dotimes (fc nf)
                                (when (and (/= fc oc)
                                           (or (= fc spill) (< (aref *rp-used* fc) (aref *rp-cap* fc))))
                                  (setf (aref *rp-assign* c) fc
                                        (aref *rp-used* fc) (+ (aref *rp-used* fc) 1))
                                  (dotimes (fv nf)
                                    (when (or (= fv spill) (< (aref *rp-used* fv) (aref *rp-cap* fv)))
                                      (setf (aref *rp-assign* v) fv
                                            (aref *rp-used* fv) (+ (aref *rp-used* fv) 1))
                                      (let ((cost (rp-rt-total-cost)))
                                        (declare (type u32 cost))
                                        (when (< cost base-c)
                                          (setq base-c cost best-fu oc best-fv fv best-fc fc improved 1)))
                                      (setf (aref *rp-used* fv) (- (aref *rp-used* fv) 1))))
                                  (setf (aref *rp-used* fc) (- (aref *rp-used* fc) 1))))
                              (setf (aref *rp-used* oc) (- (aref *rp-used* oc) 1)
                                    (aref *rp-assign* u) best-fu
                                    (aref *rp-assign* v) best-fv
                                    (aref *rp-assign* c) best-fc
                                    (aref *rp-used* best-fu) (+ (aref *rp-used* best-fu) 1)
                                    (aref *rp-used* best-fv) (+ (aref *rp-used* best-fv) 1)
                                    (aref *rp-used* best-fc) (+ (aref *rp-used* best-fc) 1))
                              (setq ou best-fu ov best-fv)))))))))))
          (when (= improved 0) (return))))
      base-c)))

;;; ============================================================================
;;; Lowered-C Static-Subset Block/Loop Execution Weight Collector
;;; Zero allocation: accumulates weighted read, write, call-barrier,
;;; upper-clobber, and fusion-pair counts across straight-line blocks and loops
;;; and emits them directly into RP-RT-CHOOSE.
;;; ============================================================================

(defconstant +rp-wt-max-scale+ 1000)
(defconstant +rp-wt-max-count+ 10000)

(declaim (type u8 *rp-wt-nregs* *rp-wt-npairs*)
         (type u16 *rp-wt-scale*)
         (type (simple-array u16 (64)) *rp-wt-reads* *rp-wt-writes* *rp-wt-calls* *rp-wt-uclobs* *rp-wt-pair-w*)
         (type (simple-array u8 (64)) *rp-wt-first* *rp-wt-dirty* *rp-wt-pair-role* *rp-wt-pair-a* *rp-wt-pair-b*))

(defparameter *rp-wt-nregs* 0)
(defparameter *rp-wt-npairs* 0)
(defparameter *rp-wt-scale* 1)
(defparameter *rp-wt-reads* (make-array 64 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *rp-wt-writes* (make-array 64 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *rp-wt-calls* (make-array 64 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *rp-wt-uclobs* (make-array 64 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *rp-wt-first* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-wt-dirty* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-wt-pair-role* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-wt-pair-a* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-wt-pair-b* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *rp-wt-pair-w* (make-array 64 :element-type '(unsigned-byte 16) :initial-element 0))

(defun rp-wt-loop-scale (depth back-edge)
  "Static execution weight multiplier for loop nesting DEPTH and self/backward-branch BACK-EDGE (0 or 1):
   1 for straight-line, 8 for a single back-edge self-loop, 10^DEPTH (capped at +RP-WT-MAX-SCALE+)."
  (declare (type u8 depth back-edge))
  (cond ((= depth 0) (if (/= back-edge 0) 8 1))
        ((= depth 1) 10)
        ((= depth 2) 100)
        (t +rp-wt-max-scale+)))

(defun rp-wt-add-sat (cur delta)
  "Saturating u16 addition capped at +RP-WT-MAX-COUNT+ so weighted cost sums never overflow u32."
  (declare (type u16 cur delta))
  (let ((s (+ (the u32 cur) (the u32 delta))))
    (declare (type u32 s))
    (if (> s +rp-wt-max-count+) +rp-wt-max-count+ s)))

(defun rp-wt-begin (nregs scale)
  "Reset weight accumulators for NREGS active guest registers at execution weight SCALE."
  (declare (type u8 nregs) (type u16 scale))
  (let ((n (if (> nregs +rp-max-regs+) +rp-max-regs+ nregs)))
    (declare (type u8 n))
    (setq *rp-wt-nregs* n *rp-wt-npairs* 0 *rp-wt-scale* (if (= scale 0) 1 scale))
    (dotimes (i n)
      (setf (aref *rp-wt-reads* i) 0
            (aref *rp-wt-writes* i) 0
            (aref *rp-wt-calls* i) 0
            (aref *rp-wt-uclobs* i) 0
            (aref *rp-wt-first* i) 0
            (aref *rp-wt-dirty* i) 0)))
  nil)

(defun rp-wt-read (reg weight)
  "Record a read of active guest register REG with execution weight WEIGHT."
  (declare (type u8 reg) (type u16 weight))
  (when (and (< reg *rp-wt-nregs*) (> weight 0))
    (setf (aref *rp-wt-reads* reg) (rp-wt-add-sat (aref *rp-wt-reads* reg) weight))
    (when (= (aref *rp-wt-first* reg) 0)
      (setf (aref *rp-wt-first* reg) 1)))
  nil)

(defun rp-wt-write (reg weight)
  "Record a write of active guest register REG with execution weight WEIGHT."
  (declare (type u8 reg) (type u16 weight))
  (when (and (< reg *rp-wt-nregs*) (> weight 0))
    (setf (aref *rp-wt-writes* reg) (rp-wt-add-sat (aref *rp-wt-writes* reg) weight)
          (aref *rp-wt-dirty* reg) 1)
    (when (= (aref *rp-wt-first* reg) 0)
      (setf (aref *rp-wt-first* reg) 2)))
  nil)

(defun rp-wt-call (live-mask weight)
  "Record a call/helper barrier of execution weight WEIGHT across every register bit in LIVE-MASK."
  (declare (type u64 live-mask) (type u16 weight))
  (when (> weight 0)
    (let ((n *rp-wt-nregs*))
      (declare (type u8 n))
      (dotimes (i n)
        (when (logbitp i live-mask)
          (setf (aref *rp-wt-calls* i) (rp-wt-add-sat (aref *rp-wt-calls* i) weight))))))
  nil)

(defun rp-wt-upper-clobber (live-mask weight)
  "Record an upper-lane-zeroing barrier of execution weight WEIGHT across LIVE-MASK."
  (declare (type u64 live-mask) (type u16 weight))
  (when (> weight 0)
    (let ((n *rp-wt-nregs*))
      (declare (type u8 n))
      (dotimes (i n)
        (when (logbitp i live-mask)
          (setf (aref *rp-wt-uclobs* i) (rp-wt-add-sat (aref *rp-wt-uclobs* i) weight))))))
  nil)

(defun rp-wt-fusion (prole a b weight)
  "Record a fusible pair operation (PROLE, A, B) with execution weight WEIGHT (symmetric, summing duplicates)."
  (declare (type u8 prole a b) (type u16 weight))
  (when (and (< a *rp-wt-nregs*) (< b *rp-wt-nregs*) (/= a b) (> weight 0))
    (let ((lo (if (< a b) a b))
          (hi (if (< a b) b a))
          (np *rp-wt-npairs*)
          (found 0))
      (declare (type u8 lo hi np found))
      (dotimes (k np)
        (when (and (= (aref *rp-wt-pair-role* k) prole)
                   (= (aref *rp-wt-pair-a* k) lo)
                   (= (aref *rp-wt-pair-b* k) hi))
          (setf (aref *rp-wt-pair-w* k) (rp-wt-add-sat (aref *rp-wt-pair-w* k) weight))
          (setq found 1)))
      (when (and (= found 0) (< np +rp-max-pairs+))
        (setf (aref *rp-wt-pair-role* np) prole
              (aref *rp-wt-pair-a* np) lo
              (aref *rp-wt-pair-b* np) hi
              (aref *rp-wt-pair-w* np) (rp-wt-add-sat 0 weight)
              *rp-wt-npairs* (+ np 1)))))
  nil)

(defun rp-wt-emit-to-chooser (read-role write-role call-role uclob-role)
  "Transfer collected block/loop weights from *RP-WT-* into *RP-* inputs for RP-RT-CHOOSE.
   Pass 255 for any unused role index."
  (declare (type u8 read-role write-role call-role uclob-role))
  (let ((n *rp-wt-nregs*) (np *rp-wt-npairs*))
    (declare (type u8 n np))
    (rp-rt-reset-block n)
    (dotimes (i n)
      (when (< read-role 8)
        (setf (aref *rp-uses* (+ (* i 8) read-role)) (aref *rp-wt-reads* i)))
      (when (< write-role 8)
        (setf (aref *rp-uses* (+ (* i 8) write-role)) (aref *rp-wt-writes* i)))
      (when (< call-role 8)
        (setf (aref *rp-uses* (+ (* i 8) call-role)) (aref *rp-wt-calls* i)))
      (when (< uclob-role 8)
        (setf (aref *rp-uses* (+ (* i 8) uclob-role)) (aref *rp-wt-uclobs* i)))
      (setf (aref *rp-writes* i) (aref *rp-wt-writes* i)))
    (dotimes (k np)
      (setf (aref *rp-pair-role* k) (aref *rp-wt-pair-role* k)
            (aref *rp-pair-a* k) (aref *rp-wt-pair-a* k)
            (aref *rp-pair-b* k) (aref *rp-wt-pair-b* k)
            (aref *rp-pair-w* k) (aref *rp-wt-pair-w* k)))
    (setq *rp-npairs* np))
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun rp-compile-model (model roles pair-roles)
    "Compile declarative HOST-FILE-MODEL into the lowered-C static tables (*RP-*).
     Returns (values file-vec role-vec pair-role-vec)."
    (let* ((fnames (append (getf model :file-names) (list :spill)))
           (nf (length fnames))
           (nr (length roles))
           (npr (length pair-roles))
           (fvec (coerce fnames 'vector))
           (rvec (coerce roles 'vector))
           (prvec (coerce pair-roles 'vector)))
      (when (> nf +rp-max-files+) (error "rp-compile-model: ~D files exceeds +rp-max-files+" nf))
      (when (> nr +rp-max-roles+) (error "rp-compile-model: ~D roles exceeds +rp-max-roles+" nr))
      (when (> npr +rp-max-proles+) (error "rp-compile-model: ~D pair-roles exceeds +rp-max-proles+" npr))
      (setq *rp-nfiles* nf *rp-nroles* nr *rp-nproles* npr *rp-ntiers* 0 *rp-share-units* 0)
      (dotimes (f +rp-max-files+)
        (setf (aref *rp-fcap* f) 0 (aref *rp-is-l0* f) 0))
      (dotimes (f nf)
        (let ((fn (svref fvec f)))
          (setf (aref *rp-fcap* f) (if (eq fn :spill) 255 (min 254 (host-file-capacity model fn))))
          (dotimes (r nr)
            (multiple-value-bind (c mv) (host-role-cost model fn (svref rvec r))
              (declare (ignore mv))
              (setf (aref *rp-role-cost* (+ (* f 8) r)) (min c +rp-inf+))))))
      (dotimes (pr npr)
        (let ((prole (svref prvec pr)))
          (dotimes (fa nf)
            (dotimes (fb nf)
              (setf (aref *rp-pair-cost* (+ (* pr 64) (* fa 8) fb))
                    (min (host-pair-cost model prole (svref fvec fa) (svref fvec fb)) +rp-inf+))))))
      (let ((pool (first (getf model :unit-shares))))
        (when pool
          (let* ((l0s (getf pool :lane0))
                 (tiers (getf pool :tiers))
                 (nt (length tiers)))
            (when (> nt +rp-max-tiers+) (error "rp-compile-model: ~D tiers exceeds +rp-max-tiers+" nt))
            (setq *rp-ntiers* nt *rp-share-units* (getf pool :units))
            (dotimes (f nf)
              (when (member (svref fvec f) l0s :test #'eq)
                (setf (aref *rp-is-l0* f) 1)))
            (dotimes (ti nt)
              (let* ((tr (nth ti tiers))
                     (fu-idx (position (first tr) fvec :test #'eq)))
                (setf (aref *rp-tier-fu* ti) (or fu-idx 255)
                      (aref *rp-tier-lpu* ti) (second tr))
                (dotimes (f nf)
                  (setf (aref *rp-tier-cost* (+ (* f 4) ti))
                        (unit-share-tier-cost tiers (svref fvec f) ti))))))))
      (values fvec rvec prvec)))

  (defun rp-run-rt-chooser (model profiles &key pair-ops reserve-temps)
    "Run the lowered-C table-driven chooser RP-RT-CHOOSE on MODEL and PROFILES (single live-block
     scope) and package its assignments via BUILD-PLACEMENT-RESULT for direct differential checks
     against SOLVE-REGISTER-PLACEMENT."
    (let* ((pair-ops (active-pair-ops model pair-ops))
           (roles nil)
           (proles nil))
      (dolist (p profiles)
        (dolist (u (getf p :uses)) (pushnew (car u) roles :test #'eq)))
      (dolist (po pair-ops) (pushnew (first po) proles :test #'eq))
      (setq roles (nreverse roles) proles (nreverse proles))
      (multiple-value-bind (fvec rvec prvec) (rp-compile-model model roles proles)
        (let* ((n (length profiles))
               (nf (length fvec))
               (pvec (coerce profiles 'vector))
               (name-to-idx (make-hash-table :test 'eq)))
          (when (> n +rp-max-regs+) (error "rp-run-rt-chooser: ~D regs exceeds +rp-max-regs+" n))
          (setq *rp-nregs* n)
          (dotimes (f nf)
            (let ((fn (svref fvec f)))
              (setf (aref *rp-cap* f)
                    (if (eq fn :spill) 255 (min 254 (effective-file-capacity model fn reserve-temps))))))
          (dotimes (i n)
            (let ((p (svref pvec i)))
              (setf (gethash (getf p :name) name-to-idx) i
                    (aref *rp-writes* i) (profile-write-weight p))
              (dotimes (r (length rvec))
                (setf (aref *rp-uses* (+ (* i 8) r))
                      (or (cdr (assoc (svref rvec r) (getf p :uses) :test #'eq)) 0)))))
          (let ((np 0))
            (dolist (po pair-ops)
              (let ((i1 (gethash (second po) name-to-idx))
                    (i2 (gethash (third po) name-to-idx))
                    (pri (position (first po) prvec :test #'eq)))
                (when (and i1 i2 (/= i1 i2) pri (< np +rp-max-pairs+))
                  (setf (aref *rp-pair-role* np) pri
                        (aref *rp-pair-a* np) i1
                        (aref *rp-pair-b* np) i2
                        (aref *rp-pair-w* np) (fourth po))
                  (incf np))))
            (setq *rp-npairs* np))
          (rp-rt-choose)
          (let ((assign (make-array n)))
            (dotimes (i n) (setf (svref assign i) (svref fvec (aref *rp-assign* i))))
            (build-placement-result model profiles assign pair-ops reserve-temps :rt-table 1))))))

  (defun rp-wt-to-profiles (read-role write-role call-role uclob-role pair-role-names &key (width 128))
    "Convert the current *RP-WT-* weight accumulators into (VALUES profiles pair-ops) for
     differential checking against SOLVE-REGISTER-PLACEMENT :backend :sat."
    (let* ((n *rp-wt-nregs*)
           (np *rp-wt-npairs*)
           (prvec (coerce pair-role-names 'vector))
           (names (loop for i below n collect (intern (format nil "G~D" i) :keyword)))
           (nvec (coerce names 'vector))
           (profiles nil)
           (pair-ops nil))
      (dotimes (i n)
        (let ((u nil)
              (rd (aref *rp-wt-reads* i))
              (wr (aref *rp-wt-writes* i))
              (cl (aref *rp-wt-calls* i))
              (uc (aref *rp-wt-uclobs* i)))
          (when (and read-role (> rd 0)) (push (cons read-role rd) u))
          (when (and write-role (> wr 0)) (push (cons write-role wr) u))
          (when (and call-role (> cl 0)) (push (cons call-role cl) u))
          (when (and uclob-role (> uc 0)) (push (cons uclob-role uc) u))
          (push (make-guest-reg-profile :name (svref nvec i) :width width :uses (nreverse u)) profiles)))
      (dotimes (k np)
        (let ((pri (aref *rp-wt-pair-role* k))
              (a (aref *rp-wt-pair-a* k))
              (b (aref *rp-wt-pair-b* k))
              (w (aref *rp-wt-pair-w* k)))
          (when (and (< pri (length prvec)) (> w 0))
            (push (list (svref prvec pri) (svref nvec a) (svref nvec b) w) pair-ops))))
      (values (nreverse profiles) (nreverse pair-ops)))))

(defmacro define-regplace-rt-table (fn-name model-form roles pair-roles)
  "Compile declarative HOST-FILE-MODEL (evaluated at macroexpand time) into a zero-allocation
   static-subset initializer function FN-NAME that populates *RP-* tables in lowered C99."
  (let* ((model (eval model-form))
         (fnames (append (getf model :file-names) (list :spill)))
         (nf (length fnames))
         (nr (length roles))
         (npr (length pair-roles))
         (pool (first (getf model :unit-shares)))
         (l0s (and pool (getf pool :lane0)))
         (tiers (and pool (getf pool :tiers)))
         (nt (length tiers))
         (units (if pool (getf pool :units) 0))
         (forms nil))
    (when (> nf +rp-max-files+) (error "define-regplace-rt-table: ~D files exceeds +rp-max-files+" nf))
    (when (> nr +rp-max-roles+) (error "define-regplace-rt-table: ~D roles exceeds +rp-max-roles+" nr))
    (when (> npr +rp-max-proles+) (error "define-regplace-rt-table: ~D pair-roles exceeds +rp-max-proles+" npr))
    (when (> nt +rp-max-tiers+) (error "define-regplace-rt-table: ~D tiers exceeds +rp-max-tiers+" nt))
    (push `(setq *rp-nfiles* ,nf *rp-nroles* ,nr *rp-nproles* ,npr *rp-ntiers* ,nt *rp-share-units* ,units) forms)
    (dotimes (f +rp-max-files+)
      (push `(setf (aref *rp-fcap* ,f) 0 (aref *rp-cap* ,f) 0 (aref *rp-is-l0* ,f) 0) forms))
    (loop for fn in fnames for f from 0
          for cap = (if (eq fn :spill) 255 (min 254 (host-file-capacity model fn)))
          do (push `(setf (aref *rp-fcap* ,f) ,cap (aref *rp-cap* ,f) ,cap) forms)
             (when (member fn l0s :test #'eq)
               (push `(setf (aref *rp-is-l0* ,f) 1) forms))
             (loop for rl in roles for r from 0
                   for c = (min (nth-value 0 (host-role-cost model fn rl)) +rp-inf+)
                   do (push `(setf (aref *rp-role-cost* ,(+ (* f 8) r)) ,c) forms)))
    (loop for prole in pair-roles for pr from 0
          do (loop for fa in fnames for ia from 0
                   do (loop for fb in fnames for ib from 0
                            for c = (min (host-pair-cost model prole fa fb) +rp-inf+)
                            do (push `(setf (aref *rp-pair-cost* ,(+ (* pr 64) (* ia 8) ib)) ,c) forms))))
    (loop for tr in tiers for ti from 0
          for fu-idx = (or (position (first tr) fnames :test #'eq) 255)
          do (push `(setf (aref *rp-tier-fu* ,ti) ,fu-idx (aref *rp-tier-lpu* ,ti) ,(second tr)) forms)
             (loop for fn in fnames for f from 0
                   for tc = (unit-share-tier-cost tiers fn ti)
                   do (push `(setf (aref *rp-tier-cost* ,(+ (* f 4) ti)) ,tc) forms)))
    `(defun ,fn-name ()
       ,@(nreverse forms)
       nil)))
