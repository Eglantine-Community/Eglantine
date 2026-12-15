;;;; spillsat.lisp - the check that the spill's exact placement (gen.lisp, SPILL-SOLVE and SPILL-CHOOSE, on
;;;; satcore.lisp through src/isel/placesat.lisp) chooses what SPILL-SELECT's search chooses.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SPILL-SELECT keeps the fewest repeated subplans of a variant in the spill area, the first computed
;;;; first, so that the rest fit the scratch registers. gen.lisp states that as a placement problem
;;;; (SPILL-PROBLEM): a value for each key with the homes :i64 or :v128 and :spill at the price 1, capacity at
;;;; each node SHARED-TEMPS walks (the all-spilled count plus each held key's difference), SPILL-SELECT's
;;;; order as ordering constraints. The emitter takes SPILL-CHOOSE's answer: SPILL-SELECT's gate (all of
;;;; them kept there must fit), then the solver's least cost.
;;;;
;;;; With the order, the least cost is the shortest prefix that fits: SPILL-SELECT's answer, when the counts
;;;; add up (each prefix's peak is the model's: the check counts the variants where they do not) and when
;;;; all of the keys kept there fit. A value held to a later read can need fewer registers than one loaded
;;;; again at each read, so a prefix can fit where all of them do not: the check asks the solver there too
;;;; and counts those.

(in-package :rec)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun spill-model-exact-p (writes kinds uses problem)
    "does PROBLEM's sum give each prefix of its keys kept in the spill area the peak SPILL-NEEDS gives?"
    (let ((order (getf problem :order)))
      (dotimes (k (1+ (length order)) t)
        (unless (equal (spill-needs writes kinds uses (subseq order 0 k))
                          (mapcar (lambda (class)
                                    (let ((b (cdr (assoc class (getf problem :base))))
                                          (ds (nthcdr k (cdr (assoc class (getf problem :delta))))))
                                      (let ((peak 0))
                                        (dotimes (i (length b) peak)
                                          (setq peak (max peak (+ (svref b i) (reduce #'+ (mapcar (lambda (d) (svref d i)) ds)))))))))
                                  '(:i64 :v128)))
          (return nil)))))

  (defun spill-check-writes (writes stats)
    "SPILL-SELECT and SPILL-SOLVE on WRITES (in the operand order bound), at the map's scratch registers and
     at each count between all the keys kept in the spill area and none, of either class; STATS, a
     hash table of counts, updated"
    (flet ((bump (k) (incf (gethash k stats 0))))
      (if (not (spill-applies-p writes))
          (bump :no-spill)
          (let* ((writes (writes-pool-operands writes))
                 (kinds (spill-kinds writes))
                 (uses (spill-uses writes kinds))
                 (roots (spill-roots writes kinds))
                 (problem (spill-problem writes kinds uses roots)))
            (bump :problems)
            (if (null problem)
                (bump :walk-differs)
                (let* ((order (getf problem :order))
                       (none (spill-needs writes kinds uses nil))
                       (all (spill-needs writes kinds uses order))
                       (caps (list (list +rec-nscratch+ +rec-nvscratch+))))
                  (when order (bump :with-keys))
                  ;; the keys a tied form reads before their last read: held in a register, each such read
                  ;; is a copy (SPILL-KEY-COST)
                  (dolist (c (spill-tied-copies writes kinds order))
                    (when (> c 0) (bump :tied-keys) (incf (gethash :tied-copies stats 0) c)))
                  (setf (gethash :most-keys stats) (max (length order) (gethash :most-keys stats 0)))
                  (unless (spill-model-exact-p writes kinds uses problem) (bump :model-inexact))
                  (loop for v from (max 0 (1- (second all))) to (second none)
                        do (pushnew (list +rec-nscratch+ v) caps :test #'equal))
                  (loop for n from (max 0 (1- (first all))) to (first none)
                        do (pushnew (list n +rec-nvscratch+) caps :test #'equal))
                  (dolist (c caps)
                    (bump :checks)
                    (multiple-value-bind (keys temps vtemps fit) (spill-select writes kinds uses roots (first c) (second c))
                      (multiple-value-bind (skeys sfit)
                          (if (and (<= (first all) (first c)) (<= (second all) (second c)))
                              (spill-solve problem (first c) (second c))
                              ;; SPILL-SELECT's gate: nothing fits unless all of them kept there do. The
                              ;; solver counts where a prefix fits all the same (a key read again takes a
                              ;; register at each read when kept there, so fewer may need fewer)
                              (multiple-value-bind (gk gfit) (spill-solve problem (first c) (second c))
                                (declare (ignore gk))
                                (when gfit (bump :gate-refuses))
                                (values nil nil)))
                        (unless (if fit
                                    (and sfit (equal keys skeys)
                                         (equal (list temps vtemps) (spill-needs writes kinds uses skeys)))
                                    (not sfit))
                          (bump :differ)
                          (format t "differ: caps ~S, spill-select ~D keys (fit ~A), solver ~D keys (fit ~A)~%"
                                  c (length keys) fit (length skeys) sfit))
                        ;; and what the emitter takes (gen.lisp, SPILL-CHOOSE), any set at the least price: it
                        ;; fits where SPILL-SELECT's does, its needs are the counts', and it costs no more
                        (multiple-value-bind (ck ct cv cf) (spill-choose writes kinds uses roots (first c) (second c))
                          (let* ((copies (mapcar #'cons (getf problem :order)
                                                 (spill-tied-copies writes kinds (getf problem :order))))
                                 (price (lambda (ks) (reduce #'+ (mapcar (lambda (k) (spill-key-cost k uses (cdr (assoc k copies :test #'equal)))) ks)))))
                            (cond ((and fit (not cf)) (bump :dearer) (format t "dearer: caps ~S, spill-choose does not fit~%" c))
                                  ((and cf (not (and (<= ct (first c)) (<= cv (second c))
                                                     (equal (list ct cv) (spill-needs writes kinds uses ck)))))
                                   (bump :dearer) (format t "dearer: caps ~S, spill-choose's set does not fit~%" c))
                                  ((and fit (> (funcall price ck) (funcall price keys)))
                                   (bump :dearer) (format t "dearer: caps ~S, ~D > ~D~%" c (funcall price ck) (funcall price keys)))
                                  ((and fit (< (funcall price ck) (funcall price keys)))
                                   (bump :cheaper)
                                   (incf (gethash :saved stats 0) (- (funcall price keys) (funcall price ck)))
                                   (when (equal c (list +rec-nscratch+ +rec-nvscratch+)) (bump :map-cheaper)))
                                  ((and cf (not fit))
                                   (bump :fits-now)
                                   (when (equal c (list +rec-nscratch+ +rec-nvscratch+)) (bump :map-fits-now))))))
                        (when (and fit (> (length keys) 0))
                          (bump :spilling)
                          (when (equal c (list +rec-nscratch+ +rec-nvscratch+)) (bump :map-spilling))))))))))))

  (defun spill-check-plans (plans)
    "SPILL-CHECK-WRITES on every variant of PLANS ((name variant ...) ...), as REC-GUEST-EMITTERS takes them
     (split on their static choices when none fits), in each write order and operand order the emitter
     tries -> the counts: :variants, :orders, :no-spill (the spill does not apply), :problems,
     :walk-differs, :with-keys, :most-keys, :model-inexact, :checks, :spilling (checks where the spill
     keeps a key), :differ"
    (let ((stats (make-hash-table :test 'eq)))
      (dolist (x plans stats)
        (let ((variants (rest x)))
          (when (and variants (notany #'variant-fits-p variants))
            (setq variants (variants-static-split variants)))
          (dolist (v variants)
            (incf (gethash :variants stats 0))
            (dolist (ws (write-orders (third v)))
              (dolist (o *operand-orders*)
                (incf (gethash :orders stats 0))
                (with-operand-order (o)
                  (let ((*plan-temps-memo* (make-hash-table :test 'eq))
                        (*spill-problem-memo* (list nil)))
                    (spill-check-writes ws stats))))))))))

  (defun spill-plan-needs (variant)
    "(general XMM keys): the scratch registers gen.lisp counts for VARIANT as the emitter writes it
     (WRITES-ORDER, WRITES-PLAN: shared, as trees or under the spill) and the keys the spill keeps in the
     spill area, or nil when nothing fits"
    (multiple-value-bind (o ws fits) (writes-order (third variant))
      (and fits
           (with-operand-order (o)
             (let* ((*plan-temps-memo* (make-hash-table :test 'eq))
                    (plan (writes-plan ws))
                    (w (writes-pool-operands ws)))
               (if plan
                   (list (getf (cdr plan) :temps) (getf (cdr plan) :vtemps) (getf (cdr plan) :spill-keys))
                   (list (+ (writes-temps w) (if (find :field w :key #'caar) 1 0)) (writes-temps w :v128) nil)))))))

  (defun spill-peak-check (plans emit)
    "each instruction of PLANS emitted alone ((EMIT name), as rec_spuenc does), and the scratch registers it
     took (*REC-NTEMP*, *REC-NVTEMP*) against the most gen.lisp counts for its variants (SPILL-PLAN-NEEDS)
     -> (instructions equal below above spilling spilling-above): above is an emitter that holds more than its
     count; spilling, one whose variants keep a key in the spill area"
    (let ((n 0) (eq 0) (below 0) (above 0) (spilling 0) (spilling-above 0))
      (dolist (x plans (list n eq below above spilling spilling-above))
        (let ((needs (remove nil (mapcar #'spill-plan-needs (rest x)))))
          (when needs
            (funcall emit (first x))
            (let ((want (list (reduce #'max (mapcar #'first needs)) (reduce #'max (mapcar #'second needs))))
                  (got (list *rec-ntemp* *rec-nvtemp*)))
              (incf n)
              (when (some #'third needs) (incf spilling))
              (cond ((or (> (first got) (first want)) (> (second got) (second want)))
                     (incf above)
                     (when (some #'third needs) (incf spilling-above))
                     (format t "above its count: ~(~A~) takes ~S, counted ~S~%" (first x) got want))
                    ((equal got want) (incf eq))
                    (t (incf below)))))))))

  (defun spill-check-say (what stats)
    "print STATS of SPILL-CHECK-PLANS for WHAT"
    (flet ((n (k) (gethash k stats 0)))
      (format t "~A: ~D variants, ~D orders, ~D without the spill; ~D problems, ~D with keys (at most ~D), ~D where the walk differs, ~D where the sum is not the peak~%"
              what (n :variants) (n :orders) (n :no-spill) (n :problems) (n :with-keys) (n :most-keys)
              (n :walk-differs) (n :model-inexact))
      (format t "~A: ~D checks, ~D keeping a key in the spill area: ~D differences; ~D where a prefix fits and all do not~%"
              what (n :checks) (n :spilling) (n :differ) (n :gate-refuses))
      (format t "~A: at the map's scratch registers, ~D variant orders keep a key there: the solver places them~%"
              what (n :map-spilling))
      (format t "~A: any set at the least price (SPILL-CHOOSE): ~D checks dearer, ~D cheaper (~D units saved), ~D fit where SPILL-SELECT's does not; at the map's, ~D cheaper, ~D fit~%"
              what (n :dearer) (n :cheaper) (n :saved) (n :fits-now) (n :map-cheaper) (n :map-fits-now))
      (format t "~A: ~D keys that a tied form reads before their last read, ~D copies in a register (priced in SPILL-KEY-COST)~%"
              what (n :tied-keys) (n :tied-copies)))))
