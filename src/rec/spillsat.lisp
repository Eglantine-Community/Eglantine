;;;; spillsat.lisp - the spill's choice (gen.lisp, SPILL-SELECT) as regclass.lisp's placement problem, solved
;;;; exactly on satcore.lisp (src/isel/placesat.lisp), and the check that both choose the same.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SPILL-SELECT keeps the fewest repeated subplans of a variant in the spill area, the first computed
;;;; first, so that the rest fit the scratch registers. As a placement problem:
;;;;
;;;;   - a value for each subplan the spill may keep (SPILL-ORDER), with two homes: its class's file (:i64,
;;;;     :v128) or :spill, at the price 1;
;;;;   - capacity at each node SHARED-TEMPS walks: with every value in :spill, the node holds BASE registers
;;;;     of a class; a value in its file adds what the node then holds more (the difference of the counts of
;;;;     *SHARED-TEMPS-TRACE*, with it alone held); the sum at most the class's scratch registers;
;;;;   - SPILL-SELECT's order as ordering constraints: a value goes to :spill only when the one computed
;;;;     before it does.
;;;;
;;;; With the order, the least cost is the shortest prefix that fits: SPILL-SELECT's answer, when the counts
;;;; add up (each prefix's peak is the model's: SPILL-CHECK counts the variants where they do not) and when
;;;; all of the keys kept there fit, the gate SPILL-SELECT asks first. A value held to a later read can need
;;;; fewer registers than one loaded again at each read, so a prefix can fit where all of them do not: the
;;;; check asks the solver there too and counts those. Without the order, the same problem finds any set (not
;;;; yet used: the emitter keeps a prefix).

(in-package :rec)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun spill-trace (writes kinds uses keys class)
    "the counts of CLASS registers WRITES' plans hold at each node, KEYS kept in the spill area: a vector"
    (let ((*shared-temps-trace* (list nil)))
      (let ((u (mapcar (lambda (e) (if (member (car e) keys :test #'equal) (cons (car e) 1) e)) uses)))
        (shared-temps writes kinds u class))
      (coerce (reverse (car *shared-temps-trace*)) 'vector)))

  (defun spill-problem (writes kinds uses roots)
    "-> (:order keys :base ((class . counts) ...) :delta ((class . (counts-of-each-key ...)) ...)), or nil
     when the nodes walked differ with the keys held"
    (let* ((order (spill-order writes kinds uses roots))
           (base nil) (delta nil))
      (dolist (class '(:i64 :v128) (list :order order :base (nreverse base) :delta (nreverse delta)))
        (let ((b (spill-trace writes kinds uses order class)) (ds nil))
          (dolist (k order)
            (let ((h (spill-trace writes kinds uses (remove k order :test #'equal) class)))
              (unless (= (length h) (length b)) (return-from spill-problem nil))
              (let ((d (make-array (length b))))
                (dotimes (i (length b)) (setf (svref d i) (- (svref h i) (svref b i))))
                (push d ds))))
          (push (cons class b) base)
          (push (cons class (nreverse ds)) delta)))))

  (defun spill-value-name (i) (intern (format nil "K~D" i) :keyword))

  (defun spill-key-file (key) (if (eq (car key) :v128) :v128 :i64))

  (defun spill-solve (problem ncap vcap)
    "-> PROBLEM's keys SOLVE-PLACEMENT-SAT keeps in the spill area with NCAP general and VCAP XMM scratch
     registers, and t; nil and nil when none fits"
    (let* ((order (getf problem :order))
           (names (loop for i below (length order) collect (spill-value-name i)))
           (regs (lambda (n) (loop for i below (max 1 n) collect (spill-value-name i))))
           (model (isel:make-host-file-model
                   :name :spill
                   :files (list (isel:make-regfile-spec :name :i64 :width 64 :regs (funcall regs ncap) :roles '((:i64 . 0)))
                                (isel:make-regfile-spec :name :v128 :width 128 :regs (funcall regs vcap) :roles '((:v128 . 0))))
                   :spill-cost 1))
           (profiles (loop for k in order for nm in names
                           collect (isel:make-guest-reg-profile :name nm :width (if (eq (spill-key-file k) :v128) 128 64)
                                                                :uses (list (cons (spill-key-file k) 1)))))
           (points nil)
           (seen (make-hash-table :test 'equal)))
      (dolist (class '(:i64 :v128))
        (let ((b (cdr (assoc class (getf problem :base))))
              (ds (cdr (assoc class (getf problem :delta))))
              (cap (if (eq class :i64) ncap vcap)))
          (dotimes (i (length b))
            (let ((pt (list :cap (- cap (svref b i))
                            :terms (loop for k in order for nm in names for d in ds
                                         unless (= (svref d i) 0) collect (list* nm (spill-key-file k) (svref d i))))))
              (unless (or (gethash pt seen) (and (null (getf pt :terms)) (>= (getf pt :cap) 0)))
                (setf (gethash pt seen) t)
                (push pt points))))))
      (let ((r (isel:solve-placement-sat model profiles :points (nreverse points) :order names)))
        (if r
            (values (loop for k in order for nm in names
                          when (eq (getf (find nm (getf r :assignments) :key (lambda (a) (getf a :name))) :file) :spill)
                            collect k)
                    t)
            (values nil nil)))))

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
                        (when (and fit (> (length keys) 0)) (bump :spilling)))))))))))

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
                  (let ((*plan-temps-memo* (make-hash-table :test 'eq)))
                    (spill-check-writes ws stats))))))))))

  (defun spill-check-say (what stats)
    "print STATS of SPILL-CHECK-PLANS for WHAT"
    (flet ((n (k) (gethash k stats 0)))
      (format t "~A: ~D variants, ~D orders, ~D without the spill; ~D problems, ~D with keys (at most ~D), ~D where the walk differs, ~D where the sum is not the peak~%"
              what (n :variants) (n :orders) (n :no-spill) (n :problems) (n :with-keys) (n :most-keys)
              (n :walk-differs) (n :model-inexact))
      (format t "~A: ~D checks, ~D keeping a key in the spill area: ~D differences; ~D where a prefix fits and all do not~%"
              what (n :checks) (n :spilling) (n :differ) (n :gate-refuses)))))
