;;;; scoreboard.lisp - unit and golden tests for parallel-unit scoreboard cycle model
;;;;                   and block-level constant hoisting cost model (Gap 14).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (setq *print-pretty* nil)

  (defun assert-sb (cond msg &rest args)
    (unless cond
      (error "isel_scoreboard FAILED: ~?" msg args)))

  ;;; ============================================================================
  ;;; Declarative Host Scoreboard Models (CDC 6600, PowerPC/Cell PPU, x86-64)
  ;;; ============================================================================

  ;; CDC 6600: 1-wide in-order Thornton scoreboard, non-pipelined parallel units:
  ;;   1 boolean (3), 1 shift (3-4), 1 long adder (3), 2 increment (3),
  ;;   2 multiply (10), 1 divide (29), 1 branch (8-9), + 5 minor cycles central memory read.
  ;;   Backed directly by isa.cdc60:cdc60-insn-cost-units for instruction cycle times!
  (let* ((c60-sb
           (make-scoreboard-model
            :name :cdc6600
            :issue-width 1
            :in-order-issue t
            :renamed nil
            :memory-latency 5
            :units (list (make-fu-spec :name :boolean   :count 1 :pipelined nil)
                         (make-fu-spec :name :shift     :count 1 :pipelined nil)
                         (make-fu-spec :name :long-add  :count 1 :pipelined nil)
                         (make-fu-spec :name :increment :count 2 :pipelined nil)
                         (make-fu-spec :name :multiply  :count 2 :pipelined nil)
                         (make-fu-spec :name :divide    :count 1 :pipelined nil)
                         (make-fu-spec :name :branch    :count 1 :pipelined nil))
            :ops (list (cons 'isa.cdc60::bx     (make-scoreboard-op :unit :boolean))
                       (cons 'isa.cdc60::bxand  (make-scoreboard-op :unit :boolean))
                       (cons 'isa.cdc60::bxandn (make-scoreboard-op :unit :boolean))
                       (cons 'isa.cdc60::bxor   (make-scoreboard-op :unit :boolean))
                       (cons 'isa.cdc60::bxxor  (make-scoreboard-op :unit :boolean))
                       (cons 'isa.cdc60::bxnot  (make-scoreboard-op :unit :boolean))
                       (cons 'isa.cdc60::lx     (make-scoreboard-op :unit :shift))
                       (cons 'isa.cdc60::ax     (make-scoreboard-op :unit :shift))
                       (cons 'isa.cdc60::mx     (make-scoreboard-op :unit :shift))
                       (cons 'isa.cdc60::ix     (make-scoreboard-op :unit :long-add))
                       (cons 'isa.cdc60::ixs    (make-scoreboard-op :unit :long-add))
                       (cons 'isa.cdc60::sx-bk  (make-scoreboard-op :unit :increment))
                       (cons 'isa.cdc60::sx-xk  (make-scoreboard-op :unit :increment))
                       (cons 'isa.cdc60::sx-xb  (make-scoreboard-op :unit :increment))
                       (cons 'isa.cdc60::sb-bk  (make-scoreboard-op :unit :increment))
                       (cons 'isa.cdc60::sb-xk  (make-scoreboard-op :unit :increment))
                       (cons 'isa.cdc60::sa-bk  (make-scoreboard-op :unit :increment :mem-read-p t))
                       (cons 'isa.cdc60::sa-xk  (make-scoreboard-op :unit :increment :mem-read-p t))
                       (cons :sa-store          (make-scoreboard-op :unit :increment :lat 3 :mem-write-p t))
                       (cons 'isa.cdc60::fm     (make-scoreboard-op :unit :multiply))
                       (cons 'isa.cdc60::fd     (make-scoreboard-op :unit :divide))
                       (cons 'isa.cdc60::jne    (make-scoreboard-op :unit :branch :branch-p t))
                       (cons 'isa.cdc60::jzr    (make-scoreboard-op :unit :branch :branch-p t)))
            :default-unit :boolean
            :default-lat 3
            :cost-fn (lambda (op) (isa.cdc60::cdc60-insn-cost-units :cdc6600 op))))

         ;; PowerPC / Cell PPU: dual-issue in-order, pipelined FXU/LSU/FPU/VXU/BRU
         (ppu-sb
           (make-scoreboard-model
            :name :ppu
            :issue-width 2
            :in-order-issue t
            :renamed nil
            :memory-latency 3
            :units (list (make-fu-spec :name :fxu :count 1 :pipelined t)
                         (make-fu-spec :name :lsu :count 1 :pipelined t)
                         (make-fu-spec :name :fpu :count 1 :pipelined t)
                         (make-fu-spec :name :vxu :count 1 :pipelined t)
                         (make-fu-spec :name :bru :count 1 :pipelined t))
            :ops (list (cons :add   (make-scoreboard-op :unit :fxu :lat 2))
                       (cons :addi  (make-scoreboard-op :unit :fxu :lat 2))
                       (cons :and   (make-scoreboard-op :unit :fxu :lat 2))
                       (cons :lwz   (make-scoreboard-op :unit :lsu :lat 1 :mem-read-p t)) ; 1+3=4 cyc load
                       (cons :stw   (make-scoreboard-op :unit :lsu :lat 1 :mem-write-p t))
                       (cons :fadd  (make-scoreboard-op :unit :fpu :lat 6))
                       (cons :vadd  (make-scoreboard-op :unit :vxu :lat 4))
                       (cons :bc    (make-scoreboard-op :unit :bru :lat 2 :branch-p t)))
            :default-unit :fxu
            :default-lat 2))

         ;; x86-64: 4-issue out-of-order superscalar, register renamed, pipelined units
         (x86-sb
           (make-scoreboard-model
            :name :x86-64
            :issue-width 4
            :in-order-issue nil
            :renamed t
            :memory-latency 4
            :units (list (make-fu-spec :name :alu   :count 4 :pipelined t)
                         (make-fu-spec :name :shift :count 1 :pipelined t)
                         (make-fu-spec :name :mul   :count 1 :pipelined t)
                         (make-fu-spec :name :agu   :count 3 :pipelined t)
                         (make-fu-spec :name :vec   :count 4 :pipelined t))
            :ops (list (cons :add   (make-scoreboard-op :unit :alu :lat 1))
                       (cons :xor   (make-scoreboard-op :unit :alu :lat 1))
                       (cons :or    (make-scoreboard-op :unit :alu :lat 1))
                       (cons :shl   (make-scoreboard-op :unit :shift :lat 1))
                       (cons :mul   (make-scoreboard-op :unit :mul :lat 3))
                       (cons :load  (make-scoreboard-op :unit :agu :lat 1 :mem-read-p t))
                       (cons :store (make-scoreboard-op :unit :agu :lat 1 :mem-write-p t))
                       (cons :vadd  (make-scoreboard-op :unit :vec :lat 1)))
            :default-unit :alu
            :default-lat 1)))

    ;;; ==========================================================================
    ;;; 1. CDC 6600 Scoreboard: structural hazards, parallel units & 6502 blocks
    ;;; ==========================================================================
    (format t "=== Gap 14a: CDC 6600 parallel-unit scoreboard ===~%")

    ;; 1a. Structural contention: 3 independent BX ops on 1 non-pipelined boolean unit
    (let* ((bx3 (list (make-sb-insn :op 'isa.cdc60::bxand :dst :x1 :srcs '(:x4 :x0))
                      (make-sb-insn :op 'isa.cdc60::bxor  :dst :x2 :srcs '(:x5 :x0))
                      (make-sb-insn :op 'isa.cdc60::bxxor :dst :x3 :srcs '(:x6 :x0))))
           (r (scoreboard-schedule c60-sb bx3)))
      (format t "3 independent BX (1 boolean unit): naive=~D critical-path=~D scoreboard=~D struct-stalls=~D~%"
              (getf r :naive-sum) (getf r :critical-path) (getf r :cycles) (getf r :structural-stalls))
      (assert-sb (= (getf r :naive-sum) 9) "naive sum must be 9")
      (assert-sb (= (getf r :critical-path) 3) "infinite-unit CP must be 3")
      (assert-sb (= (getf r :cycles) 9) "1 non-pipelined boolean unit serializes 3 BX to 9 cycles")
      (assert-sb (> (getf r :structural-stalls) 0) "must report structural stalls"))

    ;; 1b. Parallel overlap across 4 distinct units: 2 increment + 1 boolean + 1 shift
    (let* ((par4 (list (make-sb-insn :op 'isa.cdc60::sx-bk :dst :x1 :srcs '(:b1))
                       (make-sb-insn :op 'isa.cdc60::sb-bk :dst :b2 :srcs '(:b2))
                       (make-sb-insn :op 'isa.cdc60::bxand :dst :x3 :srcs '(:x6 :x0))
                       (make-sb-insn :op 'isa.cdc60::lx    :dst :x4 :srcs '(:x5))))
           (r (scoreboard-schedule c60-sb par4)))
      (format t "4 independent ops across 2xINC+BOOL+SHIFT: naive=~D scoreboard=~D saved=~D~%"
              (getf r :naive-sum) (getf r :cycles) (getf r :overlap-saved))
      (assert-sb (= (getf r :naive-sum) 12) "naive sum must be 12")
      (assert-sb (= (getf r :cycles) 6) "issue 0,1,2,3 -> last finishes at 3+3=6 cycles")
      (assert-sb (= (getf r :overlap-saved) 6) "50% saved via parallel functional units"))

    ;; 1c. 6502 ADC #$12 + INX on CDC 6600 (SX7+SB1 overlap on 2nd INC; BX6+AX7 overlap BOOL/SHIFT)
    (let* ((adc-inx (list (make-sb-insn :op 'isa.cdc60::sx-xk :dst :x7 :srcs '(:x6))        ; SX7 X6+22B (inc 0)
                          (make-sb-insn :op 'isa.cdc60::sb-bk :dst :b1 :srcs '(:b1))        ; SB1 B1+1   (inc 1 - overlaps!)
                          (make-sb-insn :op 'isa.cdc60::sx-xb :dst :x7 :srcs '(:x7 :b4))    ; SX7 X7+B4  (inc 0)
                          (make-sb-insn :op 'isa.cdc60::bxand :dst :x6 :srcs '(:x7 :x0))    ; BX6 X7*X0  (boolean)
                          (make-sb-insn :op 'isa.cdc60::ax    :dst :x7 :srcs '(:x7))        ; AX7 8      (shift - overlaps!)
                          (make-sb-insn :op 'isa.cdc60::sb-xk :dst :b4 :srcs '(:x7))))      ; SB4 X7     (inc)
           (r (scoreboard-schedule c60-sb adc-inx)))
      (format t "6502 ADC #$12 + INX on CDC 6600: naive=~D cp=~D scoreboard=~D saved=~D~%"
              (getf r :naive-sum) (getf r :critical-path) (getf r :cycles) (getf r :overlap-saved))
      (assert-sb (= (getf r :naive-sum) 18) "6 ops * 3 = 18 naive sum")
      (assert-sb (< (getf r :cycles) (getf r :naive-sum)) "scoreboard must beat naive sum")
      (assert-sb (= (getf r :cycles) 12) "ADC+INX Thornton scoreboard hits exact 12-cycle critical path (BX6 & AX7 pre-issue and overlap)"))

    ;; 1d. Full 6502 loop block (LDA abs,X; ADC #$12; STA abs,X; DEX; INX; BNE) + memory latency + rescheduler!
    (let* ((loop-block
             (list (make-sb-insn :op 'isa.cdc60::sa-bk :dst :x1 :srcs '(:b1))               ; LDA $12,X (3 + 5 mem = 8 cyc)
                   (make-sb-insn :op 'isa.cdc60::sx-xk :dst :x7 :srcs '(:x1))               ; ADC part 1: X7 = X1 + imm
                   (make-sb-insn :op 'isa.cdc60::sx-xb :dst :x7 :srcs '(:x7 :b4))           ; ADC part 2: X7 = X7 + C
                   (make-sb-insn :op 'isa.cdc60::bxand :dst :x6 :srcs '(:x7 :x0))           ; mask A -> X6
                   (make-sb-insn :op 'isa.cdc60::ax    :dst :x5 :srcs '(:x7))               ; carry bit 8 -> X5 (overlaps BX6!)
                   (make-sb-insn :op 'isa.cdc60::sb-xk :dst :b4 :srcs '(:x5))               ; C -> B4
                   (make-sb-insn :op :sa-store         :srcs '(:x6 :b1))                    ; STA $34,X
                   (make-sb-insn :op 'isa.cdc60::sb-bk :dst :b2 :srcs '(:b2))               ; independent DEY/inc on B2
                   (make-sb-insn :op 'isa.cdc60::sb-bk :dst :b1 :srcs '(:b1))               ; INX (B1 = B1+1; after STA!)
                   (make-sb-insn :op 'isa.cdc60::jne   :srcs '(:b1 :b7))))                  ; BNE loop
           (orig (scoreboard-schedule c60-sb loop-block)))
      (multiple-value-bind (resched r-new r-old) (scoreboard-reschedule c60-sb loop-block)
        (declare (ignore resched r-old))
        (format t "6502 LDA+ADC+STA+DEY+INX+BNE (mem-lat=5): naive=~D orig-sb=~D resched-sb=~D saved-vs-naive=~D~%"
                (getf orig :naive-sum) (getf orig :cycles) (getf r-new :cycles)
                (- (getf orig :naive-sum) (getf r-new :cycles)))
        (assert-sb (< (getf orig :cycles) (getf orig :naive-sum)) "scoreboard must beat naive sum")
        (assert-sb (<= (getf r-new :cycles) (getf orig :cycles)) "reschedule must not regress")
        ;; Independent DEY (B2) can move right into SA1's 5-cycle memory load shadow!
        (assert-sb (< (getf r-new :cycles) (getf orig :cycles)) "rescheduler must hide DEY under SA1 memory latency")))

    ;;; ==========================================================================
    ;;; 2. PowerPC / Cell PPU dual-issue scoreboard & latency hiding
    ;;; ==========================================================================
    (format t "~%=== Gap 14a: PowerPC / Cell PPU dual-issue scoreboard ===~%")
    (let* ((ppu-block
             (list (make-sb-insn :op :lwz  :dst :r3 :srcs '(:r30))       ; LSU load (4 cyc)
                   (make-sb-insn :op :add  :dst :r4 :srcs '(:r3 :r5))    ; FXU depends on load
                   (make-sb-insn :op :and  :dst :r6 :srcs '(:r4 :r7))    ; FXU
                   (make-sb-insn :op :stw  :srcs '(:r6 :r30))            ; LSU store
                   (make-sb-insn :op :fadd :dst :f1 :srcs '(:f2 :f3))    ; independent FPU (6 cyc)
                   (make-sb-insn :op :vadd :dst :v1 :srcs '(:v2 :v3))    ; independent VXU (4 cyc)
                   (make-sb-insn :op :addi :dst :r8 :srcs '(:r8))))      ; independent FXU counter
           (orig (scoreboard-schedule ppu-sb ppu-block)))
      (multiple-value-bind (resched r-new r-old) (scoreboard-reschedule ppu-sb ppu-block)
        (declare (ignore resched r-old))
        (format t "PPU mixed LSU+FXU+FPU+VXU: naive=~D orig-sb=~D resched-sb=~D saved-vs-naive=~D~%"
                (getf orig :naive-sum) (getf orig :cycles) (getf r-new :cycles)
                (- (getf orig :naive-sum) (getf r-new :cycles)))
        (assert-sb (= (getf orig :naive-sum) 21) "naive sum 4+2+2+1+6+4+2 = 21")
        (assert-sb (< (getf orig :cycles) (getf orig :naive-sum)) "dual-issue PPU overlaps FPU/VXU/FXU")
        (assert-sb (<= (getf r-new :cycles) (getf orig :cycles)) "PPU reschedule improves or matches makespan")))

    ;;; ==========================================================================
    ;;; 3. x86-64 OOO superscalar scoreboard directly on isel plan DAGs
    ;;; ==========================================================================
    (format t "~%=== Gap 14a: x86-64 OOO scoreboard on isel plan DAGs ===~%")
    (let* ((ra '(:leaf (:reg a)))
           (rb '(:leaf (:reg b)))
           (rc '(:leaf (:reg c)))
           (par-plan `(:op :add :i64 (:i64 :i64)
                           (:op :xor :i64 (:i64 :i64) ,ra ,rb)
                           (:op :or  :i64 (:i64 :i64) ,ra ,rc)))
           (ser-plan `(:op :add :i64 (:i64 :i64)
                           (:op :xor :i64 (:i64 :i64)
                                (:op :or :i64 (:i64 :i64) ,ra ,rb)
                                ,rc)
                           ,ra))
           (shl-add  `(:op :add :i64 (:i64 :i64)
                           (:op :shl :i64 (:i64) ,ra)
                           (:op :xor :i64 (:i64 :i64) ,rb ,rc)))
           (shl-shl  `(:op :add :i64 (:i64 :i64)
                           (:op :shl :i64 (:i64) ,ra)
                           (:op :shl :i64 (:i64) ,rb))))
      (multiple-value-bind (c-par r-par) (scoreboard-plan-cycles x86-sb par-plan)
        (multiple-value-bind (c-ser r-ser) (scoreboard-plan-cycles x86-sb ser-plan)
          (multiple-value-bind (c-sa r-sa) (scoreboard-plan-cycles x86-sb shl-add)
            (multiple-value-bind (c-ss r-ss) (scoreboard-plan-cycles x86-sb shl-shl)
              (declare (ignore r-sa r-ss))
              (format t "parallel vs serial 3-op ALU DAG: naive=(~D vs ~D) scoreboard=(~D vs ~D)~%"
                      (getf r-par :naive-sum) (getf r-ser :naive-sum) c-par c-ser)
              (format t "shl+xor vs shl+shl (1 shift unit): scoreboard=(~D vs ~D)~%" c-sa c-ss)
              (assert-sb (= (getf r-par :naive-sum) (getf r-ser :naive-sum)) "naive sum cannot distinguish parallel vs serial")
              (assert-sb (< c-par c-ser) "scoreboard must rank parallel DAG faster than serial chain")
              (assert-sb (< c-sa c-ss) "scoreboard must penalize dual-shift structural contention"))))))

    ;;; ==========================================================================
    ;;; 4. Gap 14b: Block-Level Constant Hoisting Cost Model & Breakeven Proofs
    ;;; ==========================================================================
    (format t "~%=== Gap 14b: Block-level constant hoisting cost model ===~%")

    ;; 4a. CDC 6600 byte mask 377B pinned in X0 via SX0 B0+377B (setup=3) vs inline MX 52 + BX -X*X (6/use)
    (format t "CDC 6600 mask 377B via SX0 B0+377B (setup=3, inline=6/use, hoisted=3/use):~%")
    (dolist (k '(1 2 3 4))
      (let* ((cand (make-hoist-candidate :name :mask-377b-sx :value #o377 :file :gpr
                                         :uses k :inline-cost 6 :hoist-setup-cost 3 :hoisted-use-cost 3))
             (be (constant-hoist-breakeven cand)))
        (format t "  uses=~D: inline=~D hoisted=~D net-saving=~D min-uses=~D profitable=~A~%"
                k (getf be :inline-total) (getf be :hoisted-total)
                (getf be :net-saving) (getf be :min-uses) (getf be :profitable-p))
        (assert-sb (= (getf be :min-uses) 2) "SX0 setup=3, delta=3 -> strict breakeven at 2 uses")
        (assert-sb (eq (getf be :profitable-p) (>= k 2)) "profitable iff uses >= 2")))

    ;; 4b. CDC 6600 mask 377B via MX0 52; BX0 -X0 (setup=6) vs inline (6/use) -> strict breakeven at 3 uses!
    (format t "CDC 6600 mask 377B via MX0+BX0 (setup=6, inline=6/use, hoisted=3/use):~%")
    (dolist (k '(1 2 3 4))
      (let* ((cand (make-hoist-candidate :name :mask-377b-mx :value #o377 :file :gpr
                                         :uses k :inline-cost 6 :hoist-setup-cost 6 :hoisted-use-cost 3))
             (be (constant-hoist-breakeven cand)))
        (format t "  uses=~D: inline=~D hoisted=~D net-saving=~D min-uses=~D profitable=~A~%"
                k (getf be :inline-total) (getf be :hoisted-total)
                (getf be :net-saving) (getf be :min-uses) (getf be :profitable-p))
        (assert-sb (= (getf be :min-uses) 3) "MX0+BX0 setup=6, delta=3 -> strict breakeven at 3 uses")
        (assert-sb (eq (getf be :profitable-p) (>= k 3)) "profitable iff uses >= 3")))

    ;; 4c. End-to-end CDC 6600 scoreboard delta: 4 byte masks inline (MX 52 + BX -X*X) vs hoisted X0 (SX0 + BX *X0)
    (let* ((inline-4
             (list (make-sb-insn :op 'isa.cdc60::mx     :dst :x7)
                   (make-sb-insn :op 'isa.cdc60::bxandn :dst :x1 :srcs '(:x1 :x7))
                   (make-sb-insn :op 'isa.cdc60::mx     :dst :x7)
                   (make-sb-insn :op 'isa.cdc60::bxandn :dst :x2 :srcs '(:x2 :x7))
                   (make-sb-insn :op 'isa.cdc60::mx     :dst :x7)
                   (make-sb-insn :op 'isa.cdc60::bxandn :dst :x3 :srcs '(:x3 :x7))
                   (make-sb-insn :op 'isa.cdc60::mx     :dst :x7)
                   (make-sb-insn :op 'isa.cdc60::bxandn :dst :x4 :srcs '(:x4 :x7))))
           (hoisted-4
             (list (make-sb-insn :op 'isa.cdc60::sx-bk  :dst :x0) ; SX0 B0+377B once
                   (make-sb-insn :op 'isa.cdc60::bxand  :dst :x1 :srcs '(:x1 :x0))
                   (make-sb-insn :op 'isa.cdc60::bxand  :dst :x2 :srcs '(:x2 :x0))
                   (make-sb-insn :op 'isa.cdc60::bxand  :dst :x3 :srcs '(:x3 :x0))
                   (make-sb-insn :op 'isa.cdc60::bxand  :dst :x4 :srcs '(:x4 :x0))))
           (r-inl (scoreboard-schedule c60-sb inline-4))
           (r-hst (scoreboard-schedule c60-sb hoisted-4)))
      (format t "CDC 6600 4-mask block scoreboard: inline=~D cyc (~D insns) vs hoisted-X0=~D cyc (~D insns) saved=~D cyc~%"
              (getf r-inl :cycles) (getf r-inl :insns)
              (getf r-hst :cycles) (getf r-hst :insns)
              (- (getf r-inl :cycles) (getf r-hst :cycles)))
      (assert-sb (< (getf r-hst :cycles) (getf r-inl :cycles)) "hoisting 377B into X0 must reduce scoreboard cycles"))

    ;; 4c2. CDC 6600 3-op ADC-style block (mask + carry-shift AX 8): hoisting 377B frees the single shift unit!
    (let* ((inline-shift
             (list (make-sb-insn :op 'isa.cdc60::mx     :dst :x7)
                   (make-sb-insn :op 'isa.cdc60::bxandn :dst :x1 :srcs '(:x1 :x7))
                   (make-sb-insn :op 'isa.cdc60::ax     :dst :x4 :srcs '(:x1))
                   (make-sb-insn :op 'isa.cdc60::mx     :dst :x7)
                   (make-sb-insn :op 'isa.cdc60::bxandn :dst :x2 :srcs '(:x2 :x7))
                   (make-sb-insn :op 'isa.cdc60::ax     :dst :x5 :srcs '(:x2))
                   (make-sb-insn :op 'isa.cdc60::mx     :dst :x7)
                   (make-sb-insn :op 'isa.cdc60::bxandn :dst :x3 :srcs '(:x3 :x7))
                   (make-sb-insn :op 'isa.cdc60::ax     :dst :x6 :srcs '(:x3))))
           (hoisted-shift
             (list (make-sb-insn :op 'isa.cdc60::sx-bk  :dst :x0)
                   (make-sb-insn :op 'isa.cdc60::bxand  :dst :x1 :srcs '(:x1 :x0))
                   (make-sb-insn :op 'isa.cdc60::ax     :dst :x4 :srcs '(:x1))
                   (make-sb-insn :op 'isa.cdc60::bxand  :dst :x2 :srcs '(:x2 :x0))
                   (make-sb-insn :op 'isa.cdc60::ax     :dst :x5 :srcs '(:x2))
                   (make-sb-insn :op 'isa.cdc60::bxand  :dst :x3 :srcs '(:x3 :x0))
                   (make-sb-insn :op 'isa.cdc60::ax     :dst :x6 :srcs '(:x3))))
           (r-inl (scoreboard-schedule c60-sb inline-shift))
           (r-hst (scoreboard-schedule c60-sb hoisted-shift)))
      (format t "CDC 6600 mask+shift block (shift-unit relief): inline=~D cyc (~D insns) vs hoisted-X0=~D cyc (~D insns) saved=~D cyc~%"
              (getf r-inl :cycles) (getf r-inl :insns)
              (getf r-hst :cycles) (getf r-hst :insns)
              (- (getf r-inl :cycles) (getf r-hst :cycles)))
      (assert-sb (< (getf r-hst :cycles) (getf r-inl :cycles)) "hoisting 377B relieves shift-unit contention with AX"))

    ;; 4d. Register-pressure sensitivity: spare=1 vs spare=0 (spill-penalty=12)
    (let* ((mask-4 (list (make-hoist-candidate :name :mask-377b :value #o377 :file :gpr
                                               :uses 4 :inline-cost 6 :hoist-setup-cost 3 :hoisted-use-cost 3)))
           (mask-8 (list (make-hoist-candidate :name :mask-377b :value #o377 :file :gpr
                                               :uses 8 :inline-cost 6 :hoist-setup-cost 3 :hoisted-use-cost 3)))
           (a-free (analyze-constant-hoisting mask-4 '((:gpr . 1)) :spill-penalty 12))
           (a-pres (analyze-constant-hoisting mask-4 '((:gpr . 0)) :spill-penalty 12))
           (a-hot  (analyze-constant-hoisting mask-8 '((:gpr . 0)) :spill-penalty 12)))
      (format t "Pressure sensitivity (spill-penalty=12):~%")
      (format t "  uses=4 spare=1: hoisted=~D saved=~D spills=~D~%"
              (length (getf a-free :hoisted)) (getf a-free :total-saved) (getf a-free :spills-incurred))
      (format t "  uses=4 spare=0: hoisted=~D saved=~D reason=~(~A~)~%"
              (length (getf a-pres :hoisted)) (getf a-pres :total-saved)
              (getf (first (getf a-pres :kept-inline)) :reason))
      (format t "  uses=8 spare=0: hoisted=~D saved=~D spills=~D~%"
              (length (getf a-hot :hoisted)) (getf a-hot :total-saved) (getf a-hot :spills-incurred))
      (assert-sb (= (length (getf a-free :hoisted)) 1) "uses=4 with 1 spare must hoist")
      (assert-sb (= (getf a-free :total-saved) 9) "uses=4 with 1 spare saves 9 cycles")
      (assert-sb (= (length (getf a-pres :hoisted)) 0) "uses=4 with 0 spares must NOT spill to hoist")
      (assert-sb (eq (getf (first (getf a-pres :kept-inline)) :reason) :pressure-blocked) "must report :pressure-blocked")
      (assert-sb (= (length (getf a-hot :hoisted)) 1) "hot loop uses=8 beats spill-penalty 12")
      (assert-sb (= (getf a-hot :total-saved) 9) "uses=8: 21 - 12 = 9 net cycles saved"))

    ;; 4e. Multi-file, multi-constant selection on PowerPC PPU (GPR + VR)
    (let* ((ppu-cands
             (list (make-hoist-candidate :name :hi64-mask :value #xFFFFFFFF00000000 :file :gpr
                                         :uses 5 :inline-cost 6 :hoist-setup-cost 5 :hoisted-use-cost 1)
                   (make-hoist-candidate :name :small-c   :value #x12345 :file :gpr
                                         :uses 3 :inline-cost 3 :hoist-setup-cost 2 :hoisted-use-cost 1)
                   (make-hoist-candidate :name :vperm-le  :value :rev16 :file :vr
                                         :uses 4 :inline-cost 5 :hoist-setup-cost 4 :hoisted-use-cost 1)))
           (res (analyze-constant-hoisting ppu-cands '((:gpr . 1) (:vr . 1)) :spill-penalty 12)))
      (format t "PowerPC PPU multi-file hoisting (1 spare GPR, 1 spare VR): hoisted=~S kept=~S total-saved=~D~%"
              (mapcar (lambda (h) (getf h :name)) (getf res :hoisted))
              (mapcar (lambda (k) (list (getf k :name) (getf k :reason))) (getf res :kept-inline))
              (getf res :total-saved))
      (assert-sb (= (length (getf res :hoisted)) 2) "must hoist top GPR (:hi64-mask) + VR (:vperm-le)")
      (assert-sb (find :hi64-mask (getf res :hoisted) :key (lambda (x) (getf x :name))) "must pick :hi64-mask over :small-c")
      (assert-sb (find :vperm-le (getf res :hoisted) :key (lambda (x) (getf x :name))) "must hoist :vperm-le in :vr")
      (assert-sb (= (getf res :total-saved) 32) "hi64 saves 20 + vperm saves 12 = 32 cycles")))

  (format t "ALL SCOREBOARD CHECKS PASSED~%"))
