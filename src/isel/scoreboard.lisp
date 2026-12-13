;;;; scoreboard.lisp - parallel-unit scoreboard cycle model and block-level constant
;;;;                   hoisting cost model (Gap 14).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Host-neutral, declarative microarchitectural timing and constant hoisting:
;;;;
;;;;   1. Parallel-unit scoreboard (Gap 14a):
;;;;      A host declares its functional unit pools (count, pipelined vs non-pipelined),
;;;;      issue width, in-order vs out-of-order issue, register renaming flag, default
;;;;      memory read latency, and per-op unit/latency/occupancy bindings (with optional
;;;;      ISA cost-fn fallback). SCOREBOARD-SCHEDULE computes true scoreboarded block
;;;;      cycles accounting for:
;;;;        - RAW data dependencies (including memory load latency),
;;;;        - WAW and WAR register hazards on non-renamed scoreboards (e.g. CDC 6600),
;;;;        - structural functional-unit contention (e.g. 1 boolean, 1 shift, 1 long
;;;;          adder, 2 increment, 2 multiply units on CDC 6600; FXU/LSU/FPU/VXU on
;;;;          Cell PPU; multi-port superscalar ALU/AGU/MUL/VEC on x86-64 and A64),
;;;;        - issue-width bandwidth and parallel unit overlap.
;;;;      SCOREBOARD-PLAN-CYCLES prices any isel plan DAG directly, and
;;;;      SCOREBOARD-RESCHEDULE performs dependency-preserving critical-path list
;;;;      scheduling to hide load and long-unit latencies.
;;;;
;;;;   2. Block-level constant hoisting cost model (Gap 14b):
;;;;      CONSTANT-HOIST-BREAKEVEN and ANALYZE-CONSTANT-HOISTING price pinning
;;;;      recurring constants (e.g. CDC 6600 byte mask 377B in X0, PowerPC 64-bit
;;;;      constants, x86 vector masks) in spare registers vs inline materialisation,
;;;;      proving the exact breakeven use threshold as a function of setup cost,
;;;;      per-use saving, and register pressure (spare registers vs spill penalty).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(;; Gap 14a: parallel-unit scoreboard & list scheduler
            make-fu-spec make-scoreboard-op make-scoreboard-model
            scoreboard-op-info make-sb-insn
            scoreboard-schedule scoreboard-plan-cycles scoreboard-reschedule
            ;; Gap 14b: block-level constant hoisting cost model
            make-hoist-candidate constant-hoist-breakeven analyze-constant-hoisting)))

(eval-when (:compile-toplevel :load-toplevel :execute)

  ;;; ============================================================================
  ;;; Part 1: Declarative Parallel-Unit Scoreboard (Gap 14a)
  ;;; ============================================================================

  (defun make-fu-spec (&key name (count 1) (pipelined t))
    "Declarative functional-unit pool:
       NAME      unit pool keyword (e.g. :boolean, :shift, :increment, :fxu, :lsu, :alu)
       COUNT     number of parallel instances in this pool
       PIPELINED T if a new instruction can enter every BUSY cycles (typically 1),
                 NIL if the unit instance is held busy until execution/writeback finishes."
    (list :name name :count count :pipelined pipelined))

  (defun make-scoreboard-op (&key unit lat busy (mem-lat 0) mem-read-p mem-write-p branch-p)
    "Declarative per-op binding for a scoreboard model."
    (list :unit unit :lat lat :busy busy :mem-lat mem-lat
          :mem-read-p mem-read-p :mem-write-p mem-write-p :branch-p branch-p))

  (defun make-scoreboard-model (&key name (issue-width 1) (in-order-issue t) (renamed nil)
                                     units ops (memory-latency 0)
                                     default-unit (default-lat 1) cost-fn)
    "Declarative host scoreboard/pipeline model:
       NAME           host model identifier (e.g. :cdc6600, :ppu, :x86-64, :a64)
       ISSUE-WIDTH    maximum instructions issued per cycle
       IN-ORDER-ISSUE T for in-order issue (CDC 6600 Thornton scoreboard, Cell PPU),
                      NIL for out-of-order superscalar issue
       RENAMED        T if hardware register renaming eliminates WAW/WAR hazards
       UNITS          list of FU specs (MAKE-FU-SPEC)
       OPS            alist ((op-name . scoreboard-op) ...)
       MEMORY-LATENCY default extra latency (cycles) for memory loads
       DEFAULT-UNIT   fallback unit pool for unlisted ops
       DEFAULT-LAT    fallback latency when COST-FN and OPS lack an op
       COST-FN        optional (lambda (op) cycles) fallback into ISA cost tables"
    (let ((unit-tab (make-hash-table :test 'eq))
          (op-tab (make-hash-table :test 'eq)))
      (dolist (u units)
        (setf (gethash (getf u :name) unit-tab) u))
      (dolist (e ops)
        (setf (gethash (car e) op-tab) (cdr e)))
      (list :name name
            :issue-width issue-width
            :in-order-issue in-order-issue
            :renamed renamed
            :units units
            :unit-tab unit-tab
            :op-tab op-tab
            :memory-latency memory-latency
            :default-unit (or default-unit (and units (getf (first units) :name)))
            :default-lat default-lat
            :cost-fn cost-fn)))

  (defun scoreboard-unit-spec (model unit-name)
    (or (gethash unit-name (getf model :unit-tab))
        (gethash (getf model :default-unit) (getf model :unit-tab))
        (error "scoreboard: unknown unit ~S in model ~S" unit-name (getf model :name))))

  (defun scoreboard-op-info (model op &key unit lat busy mem-lat mem-read-p mem-write-p branch-p)
    "Resolve effective (unit lat busy mem-lat mem-read-p mem-write-p branch-p) for OP on MODEL."
    (let* ((base (gethash op (getf model :op-tab)))
           (u (or unit (and base (getf base :unit)) (getf model :default-unit)))
           (uspec (scoreboard-unit-spec model u))
           (piped (getf uspec :pipelined))
           (l (or lat
                  (and base (getf base :lat))
                  (and (getf model :cost-fn) (funcall (getf model :cost-fn) op))
                  (getf model :default-lat)))
           (mr (or mem-read-p (and base (getf base :mem-read-p))))
           (mw (or mem-write-p (and base (getf base :mem-write-p))))
           (br (or branch-p (and base (getf base :branch-p))))
           (ml (cond (mem-lat mem-lat)
                     ((and base (getf base :mem-lat) (> (getf base :mem-lat) 0)) (getf base :mem-lat))
                     (mr (getf model :memory-latency))
                     (t 0)))
           (b (or busy
                  (and base (getf base :busy))
                  (if piped 1 l))))
      (list :unit u :lat l :busy b :mem-lat ml
            :total-lat (+ l ml) :pipelined piped
            :mem-read-p mr :mem-write-p mw :branch-p br)))

  (defun make-sb-insn (&key op unit lat busy mem-lat dst dsts srcs deps
                            mem-read-p mem-write-p branch-p)
    "Declarative instruction entry for scoreboard scheduling."
    (let ((dlist (cond (dsts dsts)
                       (dst (list dst))
                       (t nil))))
      (list :op op :unit unit :lat lat :busy busy :mem-lat mem-lat
            :dsts dlist :srcs srcs :deps deps
            :mem-read-p mem-read-p :mem-write-p mem-write-p :branch-p branch-p)))

  (defun scoreboard-schedule (model insns)
    "Cycle-accurate parallel-unit scoreboard simulation of INSNS on MODEL.
     Returns a report plist containing :cycles, :naive-sum, :critical-path,
     :overlap-saved, :structural-stalls, :data-stalls, :unit-busy, and :trace."
    (let* ((n (length insns))
           (width (max 1 (getf model :issue-width)))
           (in-order (getf model :in-order-issue))
           (renamed (getf model :renamed))
           ;; Functional unit instance release times: unit-name -> vector of length count
           (fu-free (make-hash-table :test 'eq))
           (fu-busy-sum (make-hash-table :test 'eq))
           ;; Architectural register scoreboard state
           (reg-ready (make-hash-table :test 'eq))      ; RAW: cycle result is ready
           (reg-last-write (make-hash-table :test 'eq)) ; WAW: cycle last write finishes
           (reg-last-read (make-hash-table :test 'eq))  ; WAR: latest exec-start reading reg
           ;; Pure DAG critical-path tracker (infinite units)
           (cp-reg (make-hash-table :test 'eq))
           (cp-done (make-array n :initial-element 0))
           ;; Per-instruction completion cycles and per-cycle issue counts
           (done-cyc (make-array n :initial-element 0))
           (issued-at (make-hash-table :test 'eql))
           (issue-cursor 0)
           (naive-sum 0)
           (max-cp 0)
           (max-done 0)
           (struct-stalls 0)
           (data-stalls 0)
           (trace nil))
      (dolist (u (getf model :units))
        (let ((un (getf u :name))
              (cnt (max 1 (getf u :count))))
          (setf (gethash un fu-free) (make-array cnt :initial-element 0))
          (setf (gethash un fu-busy-sum) 0)))
      (let ((idx 0))
        (dolist (ins insns)
          (let* ((op (getf ins :op))
                 (info (scoreboard-op-info model op
                                           :unit (getf ins :unit)
                                           :lat (getf ins :lat)
                                           :busy (getf ins :busy)
                                           :mem-lat (getf ins :mem-lat)
                                           :mem-read-p (getf ins :mem-read-p)
                                           :mem-write-p (getf ins :mem-write-p)
                                           :branch-p (getf ins :branch-p)))
                 (u (getf info :unit))
                 (lat (getf info :lat))
                 (busy (getf info :busy))
                 (total-lat (getf info :total-lat))
                 (piped (getf info :pipelined))
                 (mr (getf info :mem-read-p))
                 (srcs (getf ins :srcs))
                 (dsts (getf ins :dsts))
                 (deps (getf ins :deps))
                 (uvec (gethash u fu-free))
                 (ucnt (length uvec)))
            (incf naive-sum total-lat)
            ;; 1. Pure DAG critical path (infinite units, RAW + explicit deps only)
            (let ((cp-s 0))
              (dolist (s srcs)
                (setq cp-s (max cp-s (gethash s cp-reg 0))))
              (dolist (d deps)
                (when (and (integerp d) (>= d 0) (< d idx))
                  (setq cp-s (max cp-s (svref cp-done d)))))
              (let ((cp-d (+ cp-s total-lat)))
                (setf (svref cp-done idx) cp-d)
                (when (> cp-d max-cp) (setq max-cp cp-d))
                (dolist (dst dsts)
                  (setf (gethash dst cp-reg) cp-d))))
            ;; 2. Scoreboard RAW, WAW, WAR readiness
            (let ((raw-cyc 0)
                  (waw-cyc 0)
                  (war-cyc 0))
              (dolist (s srcs)
                (setq raw-cyc (max raw-cyc (gethash s reg-ready 0))))
              (dolist (d deps)
                (when (and (integerp d) (>= d 0) (< d idx))
                  (setq raw-cyc (max raw-cyc (svref done-cyc d)))))
              (unless renamed
                (dolist (dst dsts)
                  (setq waw-cyc (max waw-cyc (gethash dst reg-last-write 0)))
                  (setq war-cyc (max war-cyc (gethash dst reg-last-read 0)))))
              ;; 3. Earliest cycle an instance of unit pool U is free
              (let ((best-inst 0)
                    (best-free (svref uvec 0)))
                (dotimes (k ucnt)
                  (when (< (svref uvec k) best-free)
                    (setq best-free (svref uvec k) best-inst k)))
                ;; 4. Compute issue cycle IC
                (let* ((base-ic (if in-order
                                    (max issue-cursor waw-cyc)
                                    (max raw-cyc waw-cyc)))
                       (ic (max base-ic best-free)))
                  ;; Advance IC until issue-width slot available at IC
                  (loop while (>= (gethash ic issued-at 0) width) do
                    (incf ic))
                  ;; Prefer a unit instance already free at IC (lowest index)
                  (dotimes (k ucnt)
                    (when (<= (svref uvec k) ic)
                      (setq best-inst k best-free (svref uvec k))
                      (return)))
                  ;; Structural stall = wait caused specifically by unit busy past base-ic
                  (when (> best-free base-ic)
                    (incf struct-stalls (- best-free base-ic)))
                  ;; 5. Execution start SC (Thornton scoreboard: issued op waits at FU for RAW operands)
                  (let* ((sc (max ic raw-cyc))
                         ;; Writeback completion WC (waits for WAR on non-renamed scoreboard)
                         (wc (max (+ sc total-lat) war-cyc))
                         ;; Unit release cycle:
                         ;; - pipelined: occupied for BUSY cycles starting at SC
                         ;; - non-pipelined memory address op: FU released after address phase (SC + BUSY)
                         ;; - non-pipelined compute op: FU held until writeback (WC) or SC + BUSY
                         (unit-rel (cond (piped (+ sc busy))
                                         (mr (+ sc busy))
                                         (t (max (+ sc busy) wc)))))
                    (when (> sc ic)
                      (incf data-stalls (- sc ic)))
                    (when (and in-order (> waw-cyc issue-cursor))
                      (incf data-stalls (- waw-cyc issue-cursor)))
                    ;; Record issue, unit occupancy, and register state
                    (incf (gethash ic issued-at 0))
                    (when in-order
                      (setq issue-cursor
                            (if (>= (gethash ic issued-at 0) width) (1+ ic) ic)))
                    (setf (svref uvec best-inst) unit-rel)
                    (incf (gethash u fu-busy-sum 0) (- unit-rel sc))
                    (setf (svref done-cyc idx) wc)
                    (when (> wc max-done) (setq max-done wc))
                    (dolist (s srcs)
                      (when (> sc (gethash s reg-last-read 0))
                        (setf (gethash s reg-last-read) sc)))
                    (dolist (dst dsts)
                      (setf (gethash dst reg-ready) wc)
                      (setf (gethash dst reg-last-write) wc))
                    (push (list :index idx :op op :unit u :instance best-inst
                                :issue ic :start sc :done wc :lat total-lat)
                          trace)))))
            (incf idx))))
      (let* ((saved (- naive-sum max-done))
             (unit-util
               (mapcar (lambda (u)
                         (let* ((un (getf u :name))
                                (cnt (max 1 (getf u :count)))
                                (b (gethash un fu-busy-sum 0))
                                (cap (* cnt (max 1 max-done))))
                           (list un b cap)))
                       (getf model :units))))
        (list :model (getf model :name)
              :insns n
              :cycles max-done
              :naive-sum naive-sum
              :critical-path max-cp
              :overlap-saved saved
              :structural-stalls struct-stalls
              :data-stalls data-stalls
              :unit-busy unit-util
              :trace (nreverse trace)))))

  (defun plan-to-sb-insns (plan &key op-map)
    "Lower an isel plan tree (:op OP KIND OKINDS CHILD...) — or list of plan trees —
     into a flat list of MAKE-SB-INSN descriptors preserving exact DAG dependencies."
    (let ((insns nil)
          (next-v 0)
          (memo (make-hash-table :test 'eq)))
      (labels ((fresh-v ()
                 (incf next-v)
                 (intern (format nil "V~D" next-v) :keyword))
               (walk (node)
                 (cond
                   ((null node) nil)
                   ((atom node) nil)
                   ((eq (car node) :leaf)
                    (let ((v (second node)))
                      (cond ((and (consp v) (eq (car v) :reg))
                             (intern (format nil "REG-~A" (second v)) :keyword))
                            ((symbolp v) v)
                            (t nil))))
                   ((eq (car node) :op)
                    (or (gethash node memo)
                        (let* ((raw-op (second node))
                               (mapped-op (if op-map
                                              (or (and (functionp op-map) (funcall op-map raw-op))
                                                  (and (consp op-map) (cdr (assoc raw-op op-map :test #'equal)))
                                                  raw-op)
                                              raw-op))
                               (kind (third node))
                               (children (cddddr node))
                               (srcs (remove nil (mapcar #'walk children)))
                               (dst (unless (eq kind :effect) (fresh-v)))
                               (mr (and (consp raw-op) (member (car raw-op) '(:word-load :mem-load :load))))
                               (mw (and (eq kind :effect) t)))
                          (push (make-sb-insn :op mapped-op
                                              :dst dst
                                              :srcs srcs
                                              :mem-read-p mr
                                              :mem-write-p mw)
                                insns)
                          (setf (gethash node memo) dst)
                          dst)))
                   (t nil))))
        (if (and (consp plan) (eq (car plan) :op))
            (walk plan)
            (dolist (p plan) (walk p)))
        (nreverse insns))))

  (defun scoreboard-plan-cycles (model plan &key op-map)
    "Price an isel plan DAG (or list of plan trees) under MODEL's parallel-unit scoreboard.
     Returns (values cycles summary-plist)."
    (let* ((sb-insns (plan-to-sb-insns plan :op-map op-map))
           (res (scoreboard-schedule model sb-insns)))
      (values (getf res :cycles) res)))

  (defun scoreboard-reschedule (model insns)
    "Dependency-preserving critical-path list scheduler for MODEL's scoreboard.
     Preserves all RAW, WAW, WAR, explicit :deps, and memory/branch ordering edges,
     then prioritises ready instructions by longest bottom-up critical-path height
     (hiding memory load and long-unit latencies beneath independent work).
     Returns (values rescheduled-insns new-summary orig-summary)."
    (let* ((orig-sum (scoreboard-schedule model insns))
           (n (length insns)))
      (when (<= n 1)
        (return-from scoreboard-reschedule (values insns orig-sum orig-sum)))
      (let* ((ivec (coerce insns 'vector))
             (infos (make-array n))
             (succs (make-array n :initial-element nil))
             (preds (make-array n :initial-element nil))
             (last-def (make-hash-table :test 'eq))
             (last-reads (make-hash-table :test 'eq))
             (last-mem-write -1)
             (last-mem-ops nil)
             (last-branch -1))
        (dotimes (i n)
          (let ((ins (svref ivec i)))
            (setf (svref infos i)
                  (scoreboard-op-info model (getf ins :op)
                                      :unit (getf ins :unit) :lat (getf ins :lat)
                                      :busy (getf ins :busy) :mem-lat (getf ins :mem-lat)
                                      :mem-read-p (getf ins :mem-read-p)
                                      :mem-write-p (getf ins :mem-write-p)
                                      :branch-p (getf ins :branch-p)))))
        (labels ((add-edge (u v)
                   (when (and (>= u 0) (< u v))
                     (pushnew v (svref succs u))
                     (pushnew u (svref preds v)))))
          ;; Build dependence DAG
          (dotimes (i n)
            (let* ((ins (svref ivec i))
                   (info (svref infos i))
                   (srcs (getf ins :srcs))
                   (dsts (getf ins :dsts))
                   (mr (getf info :mem-read-p))
                   (mw (getf info :mem-write-p))
                   (br (getf info :branch-p)))
              ;; Explicit deps
              (dolist (d (getf ins :deps))
                (when (and (integerp d) (>= d 0) (< d i))
                  (add-edge d i)))
              ;; RAW edges
              (dolist (s srcs)
                (let ((ld (gethash s last-def)))
                  (when ld (add-edge ld i))))
              ;; WAW and WAR edges
              (dolist (d dsts)
                (let ((ld (gethash d last-def)))
                  (when ld (add-edge ld i)))
                (dolist (r (gethash d last-reads))
                  (add-edge r i)))
              ;; Memory ordering: never reorder loads/stores past stores, nor anything past a branch
              (when (>= last-branch 0)
                (add-edge last-branch i))
              (when (and mr (>= last-mem-write 0))
                (add-edge last-mem-write i))
              (when mw
                (dolist (m last-mem-ops) (add-edge m i))
                (setq last-mem-write i))
              (when (or mr mw) (push i last-mem-ops))
              (when br
                ;; Branch stays after all prior instructions
                (dotimes (k i) (add-edge k i))
                (setq last-branch i))
              ;; Update last def / reads
              (dolist (s srcs) (push i (gethash s last-reads)))
              (dolist (d dsts)
                (setf (gethash d last-def) i)
                (setf (gethash d last-reads) nil)))))
        ;; Bottom-up critical-path heights (including memory latency)
        (let ((height (make-array n :initial-element 0)))
          (loop for i from (1- n) downto 0 do
            (let ((h 0))
              (dolist (s (svref succs i))
                (when (> (svref height s) h) (setq h (svref height s))))
              (setf (svref height i) (+ (getf (svref infos i) :total-lat) h))))
          ;; List scheduling: track in-degrees and approximate earliest ready time per node
          (let ((indeg (make-array n :initial-element 0))
                (est (make-array n :initial-element 0))
                (fu-free (make-hash-table :test 'eq))
                (ready nil)
                (order nil))
            (dolist (u (getf model :units))
              (setf (gethash (getf u :name) fu-free)
                    (make-array (max 1 (getf u :count)) :initial-element 0)))
            (dotimes (i n)
              (let ((d (length (svref preds i))))
                (setf (svref indeg i) d)
                (when (= d 0) (push i ready))))
            (dotimes (step n)
              (declare (ignore step))
              ;; Pick ready instruction minimising (start-time), breaking ties by highest height then orig index
              (let ((best nil) (best-sc 1000000000) (best-h -1))
                (dolist (i ready)
                  (let* ((info (svref infos i))
                         (uvec (gethash (getf info :unit) fu-free))
                         (uf (svref uvec 0)))
                    (dotimes (k (length uvec))
                      (when (< (svref uvec k) uf) (setq uf (svref uvec k))))
                    (let ((sc (max (svref est i) uf))
                          (h (svref height i)))
                      (when (or (null best)
                                (< sc best-sc)
                                (and (= sc best-sc) (> h best-h))
                                (and (= sc best-sc) (= h best-h) (< i best)))
                        (setq best i best-sc sc best-h h)))))
                (setq ready (remove best ready :test #'eql))
                (push best order)
                (let* ((info (svref infos best))
                       (uvec (gethash (getf info :unit) fu-free))
                       (bi 0))
                  (dotimes (k (length uvec))
                    (when (< (svref uvec k) (svref uvec bi)) (setq bi k)))
                  (let ((done (+ best-sc (getf info :total-lat))))
                    (setf (svref uvec bi)
                          (if (or (getf info :pipelined) (getf info :mem-read-p))
                              (+ best-sc (getf info :busy))
                              done))
                    (dolist (s (svref succs best))
                      (when (> done (svref est s)) (setf (svref est s) done))
                      (decf (svref indeg s))
                      (when (= (svref indeg s) 0)
                        (push s ready)))))))
            (let* ((new-insns (mapcar (lambda (i) (svref ivec i)) (nreverse order)))
                   (new-sum (scoreboard-schedule model new-insns)))
              (if (<= (getf new-sum :cycles) (getf orig-sum :cycles))
                  (values new-insns new-sum orig-sum)
                  (values insns orig-sum orig-sum))))))))

  ;;; ============================================================================
  ;;; Part 2: Block-Level Constant Hoisting Cost Model (Gap 14b)
  ;;; ============================================================================

  (defun make-hoist-candidate (&key name value file uses inline-cost hoist-setup-cost hoisted-use-cost)
    "Declarative candidate constant for block/loop-level register hoisting:
       NAME             symbolic label (e.g. :mask-377b, :ppc-hi64, :x86-vshuffle)
       VALUE            constant value (integer or descriptor)
       FILE             host register file that would hold the pinned constant (e.g. :x, :gpr, :vr)
       USES             dynamic use count in the block or loop (static-uses * trip-count)
       INLINE-COST      cost per use when materialised/applied inline without pinning
       HOIST-SETUP-COST one-time cost to materialise the constant into a register at entry
       HOISTED-USE-COST cost per use once the constant is pinned in a register"
    (list :name name
          :value value
          :file file
          :uses uses
          :inline-cost inline-cost
          :hoist-setup-cost hoist-setup-cost
          :hoisted-use-cost hoisted-use-cost))

  (defun constant-hoist-breakeven (cand &key (spill-penalty 0))
    "Compute exact breakeven threshold and net cycle savings for hoisting CAND
     under optional SPILL-PENALTY (0 when a spare register is available, >0 when
     hoisting would displace a live value)."
    (let* ((uses (getf cand :uses))
           (ic (getf cand :inline-cost))
           (sc (getf cand :hoist-setup-cost))
           (hc (getf cand :hoisted-use-cost))
           (delta (- ic hc))
           (fixed (+ sc spill-penalty))
           (inline-tot (* uses ic))
           (hoisted-tot (+ fixed (* uses hc)))
           (saving (- inline-tot hoisted-tot))
           (min-uses (if (> delta 0) (1+ (floor fixed delta)) nil))
           (exact-be (if (> delta 0) (/ fixed delta) nil)))
      (list :name (getf cand :name)
            :value (getf cand :value)
            :file (getf cand :file)
            :uses uses
            :per-use-saving delta
            :fixed-overhead fixed
            :breakeven exact-be
            :min-uses min-uses
            :inline-total inline-tot
            :hoisted-total hoisted-tot
            :net-saving saving
            :profitable-p (and (> delta 0) (> saving 0)))))

  (defun analyze-constant-hoisting (candidates spare-regs-alist &key (spill-penalty 12))
    "Select the optimal subset of block/loop constants to hoist per host register file,
     balancing per-use materialisation savings against setup cost and register pressure
     (SPARE-REGS-ALIST: ((file . spare-count) ...), e.g. from Gap 9/10 solver output).
     Constants up to SPARE-COUNT pay 0 spill penalty; additional constants are hoisted
     only if their savings strictly exceed SETUP + SPILL-PENALTY."
    (let ((by-file (make-hash-table :test 'eq))
          (spares (make-hash-table :test 'eq))
          (hoisted nil)
          (kept nil)
          (tot-inline 0)
          (tot-after 0)
          (spills 0))
      (dolist (e spare-regs-alist)
        (setf (gethash (car e) spares) (max 0 (cdr e))))
      (dolist (c candidates)
        (push c (gethash (getf c :file) by-file)))
      (let ((file-keys nil))
        (maphash (lambda (file clist) (declare (ignore clist)) (push file file-keys)) by-file)
        (setq file-keys (sort file-keys #'string< :key #'symbol-name))
        (dolist (file file-keys)
          (let* ((clist (gethash file by-file))
                 (rem (gethash file spares 0))
                 (scored (mapcar (lambda (c) (cons c (constant-hoist-breakeven c :spill-penalty 0)))
                                 (reverse clist)))
                 ;; Highest no-spill net saving first (stable tie-break by original order)
                 (sorted (stable-sort scored #'> :key (lambda (x) (getf (cdr x) :net-saving)))))
            (dolist (entry sorted)
              (let* ((c (car entry))
                     (be-free (cdr entry))
                     (inl (getf be-free :inline-total)))
                (incf tot-inline inl)
                (cond
                  ((not (getf be-free :profitable-p))
                   (incf tot-after inl)
                   (push (append be-free (list :reason :below-breakeven)) kept))
                  ((> rem 0)
                   (decf rem)
                   (incf tot-after (getf be-free :hoisted-total))
                   (push (append be-free (list :used-spare-p t :spill-penalty 0)) hoisted))
                  (t
                   (let ((be-spill (constant-hoist-breakeven c :spill-penalty spill-penalty)))
                     (if (getf be-spill :profitable-p)
                         (progn
                           (incf spills)
                           (incf tot-after (getf be-spill :hoisted-total))
                           (push (append be-spill (list :used-spare-p nil :spill-penalty spill-penalty))
                                 hoisted))
                         (progn
                           (incf tot-after inl)
                           (push (append be-spill (list :reason :pressure-blocked)) kept))))))))
            (setf (gethash file spares) rem))))
      (let ((rem-alist nil))
        (maphash (lambda (f r) (push (cons f r) rem-alist)) spares)
        (setq rem-alist (sort rem-alist #'string< :key (lambda (e) (symbol-name (car e)))))
        (list :hoisted (nreverse hoisted)
              :kept-inline (nreverse kept)
              :total-inline-cost tot-inline
              :total-after-cost tot-after
              :total-saved (- tot-inline tot-after)
              :spills-incurred spills
              :remaining-spares rem-alist)))))
