;;;; flagfuse.lisp - unit, golden, and SAT-verified tests for universal lazy flags
;;;;                 and producer-reader flag fusion (Gap 3, src/isel/flagfuse.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Covers four guest x host ISA pairs plus cost-model sanity checks:
;;;;   1. DEFREGS-derived host flag capability models (PPU, A64, RV64, CDC 6600, x86-64);
;;;;   2. Full SAT-proved lazy-flag formula matrix across x86-64, MOS 6502, and A64;
;;;;   3. x86-64 -> PowerPC/Cell PPU (CMP+Jcc, TEST+JZ/JNZ, SUB+Jcc, SETcc, CMOVcc,
;;;;      64-bit ADDC/ADDE & SUBFC/SUBFE chains, 32-bit SW carry, ADD;INC;ADC;JNZ,
;;;;      multi-branch lazy CR0 reuse & signed/unsigned split, block-exit lazy state);
;;;;   4. x86-64 -> A64 (CBZ, SUBS+B.LO, ADDS+ADCS 32/64, CSET, CSEL, unified NZCV);
;;;;   5. x86-64 -> RV64 (zero-flags BLT/BLTU/BEQ/SLTU, SW carry chain, multi-branch lazy);
;;;;   6. 6502 -> CDC 6600 (CMP+BEQ/BCC/BCS, LDA+BNE, CLC+ADC, CLC+ADC+BNE, ADC+ADC);
;;;;   7. A64 -> RV64 (ANDS+B.EQ) and x86-64 -> x86-64 (native eager selection).

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (setq *print-pretty* nil)

  (let ((total-sat-proofs 0)
        (total-sat-proved 0)
        (total-fused 0)
        (total-base-insns 0)
        (total-opt-insns 0)
        (total-base-fm 0)
        (total-elim-fm 0))

    (labels ((assert-ff (cond msg &rest args)
               (unless cond
                 (error "isel_flagfuse FAILED: ~?" msg args)))
             (record-opt (title isa steps host &key (exit-live nil) static-flags (lazy-exit-p t))
               (let ((res (optimize-block-flags isa steps host
                                                :exit-live exit-live
                                                :static-flags static-flags
                                                :verify t
                                                :lazy-exit-p lazy-exit-p)))
                 (assert-ff (= (getf res :sat-proved) (getf res :sat-proofs))
                            "~A: SAT proofs ~D/~D failed!"
                            title (getf res :sat-proved) (getf res :sat-proofs))
                 (incf total-sat-proofs (getf res :sat-proofs))
                 (incf total-sat-proved (getf res :sat-proved))
                 (incf total-fused (length (getf res :fused-pairs)))
                 (incf total-base-insns (getf res :baseline-insns))
                 (incf total-opt-insns (getf res :optimized-insns))
                 (incf total-base-fm (getf res :baseline-flag-mats))
                 (incf total-elim-fm (getf res :eliminated-flag-mats))
                 (flagfuse-report title res)
                 res))
             (record-lazy-suite (title isa step queries &key static-flags)
               (multiple-value-bind (proved total details)
                   (verify-lazy-flag-suite isa step queries :static-flags static-flags)
                 (assert-ff (= proved total)
                            "~A: lazy flag proofs ~D/~D failed: ~S" title proved total details)
                 (incf total-sat-proofs total)
                 (incf total-sat-proved proved)
                 (format t "  ~A: ~D/~D lazy formulas SAT-proved~%" title proved total))))

      (let ((ppu (standard-host-flag-model :ppu))
            (a64 (standard-host-flag-model :a64))
            (rv64 (standard-host-flag-model :rv64))
            (c60 (standard-host-flag-model :cdc6600))
            (x86 (standard-host-flag-model :x86-64))
            (d0 '(((:flag p d) . 0))))

        ;;; ====================================================================
        ;;; 1. DEFREGS-Derived Host Flag Capability Models
        ;;; ====================================================================
        (format t "=== 1. Declarative Host Flag Models (DEFREGS-derived) ===~%")
        (dolist (h (list ppu a64 rv64 c60 x86))
          (format t "  ~(~A~): gpr=~Db flags=~(~A~) cmp-br=~(~A~) cbz=~(~A~) rec-alu=~(~A~) hw-carry=~S~%"
                  (getf h :name) (getf h :gpr-width) (getf h :has-flags-p)
                  (getf h :has-cmp-branch-p) (getf h :has-cbz-p)
                  (getf h :has-record-alu-p) (getf h :hw-carry-widths)))
        (assert-ff (and (= (getf ppu :gpr-width) 64) (getf ppu :has-flags-p)) "PPU model mismatch")
        (assert-ff (and (= (getf a64 :gpr-width) 64) (getf a64 :has-flags-p)) "A64 model mismatch")
        (assert-ff (and (= (getf rv64 :gpr-width) 64) (not (getf rv64 :has-flags-p))) "RV64 model mismatch")
        (assert-ff (and (= (getf c60 :gpr-width) 60) (not (getf c60 :has-flags-p))) "CDC 6600 model mismatch")
        (assert-ff (and (= (getf x86 :gpr-width) 64) (getf x86 :has-flags-p)) "x86-64 model mismatch")

        ;;; ====================================================================
        ;;; 2. SAT-Proved Lazy Flag Materialisation Matrix (x86-64, 6502, A64)
        ;;; ====================================================================
        (format t "=== 2. SAT-Proved Deferred Lazy Flag Formulas ===~%")
        (let ((cmp-queries '(:zf :sf :cf :of :pf :af :e :ne :l :ge :le :g :b :ae :be :a))
              (add-queries '(:zf :sf :cf :of :pf :af :e :ne))
              (log-queries '(:zf :sf :cf :of :pf :e :ne :l :ge))
              (inc-queries '(:zf :sf :of :pf :af)))
          (record-lazy-suite "x86 CMP64" 'isa.x86::x86 '(:form isa.x86::cmp.r/m64.r64) cmp-queries)
          (record-lazy-suite "x86 CMP32" 'isa.x86::x86 '(:form isa.x86::cmp.r/m32.r32) cmp-queries)
          (record-lazy-suite "x86 SUB64" 'isa.x86::x86 '(:form isa.x86::sub.r/m64.r64) cmp-queries)
          (record-lazy-suite "x86 ADD64" 'isa.x86::x86 '(:form isa.x86::add.r/m64.r64) add-queries)
          (record-lazy-suite "x86 TEST64" 'isa.x86::x86 '(:form isa.x86::test.r/m64.r64) log-queries)
          (record-lazy-suite "x86 AND64" 'isa.x86::x86 '(:form isa.x86::and.r/m64.r64) log-queries)
          (record-lazy-suite "x86 INC64" 'isa.x86::x86 '(:form isa.x86::inc.r/m64) inc-queries)
          (record-lazy-suite "x86 DEC64" 'isa.x86::x86 '(:form isa.x86::dec.r/m64) inc-queries)
          (record-lazy-suite "6502 CMP-IMM" 'isa.m6502::mos6502 'isa.m6502::cmp-imm
                             '(:z :n :c :e :ne) :static-flags d0)
          (record-lazy-suite "6502 ADC-IMM (D=0)" 'isa.m6502::mos6502 'isa.m6502::adc-imm
                             '(:z :n :c :v) :static-flags d0)
          (record-lazy-suite "A64 ADDS-64" 'isa.a64::a64
                             (cons 'isa.a64::adds-addsub-shift-64
                                   '((isa.a64::rd . 1) (isa.a64::rn . 2) (isa.a64::rm . 3)
                                     (isa.a64::shift . 0) (isa.a64::imm6 . 0)))
                             '(:n :z :c :v)))

        ;;; ====================================================================
        ;;; 3. x86-64 -> PowerPC / Cell PPU (Primary Gap 3 Target)
        ;;; ====================================================================
        (format t "=== 3. x86-64 -> PowerPC/Cell PPU ===~%")
        (let ((r (record-opt "x86 CMP64; JL" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::jl.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :slt)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(cmpd bc)))
                     "CMP64;JL on PPU expected (cmpd bc), cost 2"))
        (let ((r (record-opt "x86 CMP64; JGE" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::jge.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :sge))
                     "CMP64;JGE on PPU failed"))
        (let ((r (record-opt "x86 CMP64; JB" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::jb.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :ult)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(cmpld bc)))
                     "CMP64;JB on PPU expected (cmpld bc)"))
        (let ((r (record-opt "x86 CMP64; JAE" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::jae.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :uge))
                     "CMP64;JAE on PPU failed"))
        (let ((r (record-opt "x86 CMP64; JE" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::je.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :eq))
                     "CMP64;JE on PPU failed"))
        (let ((r (record-opt "x86 CMP64; JNE" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::jne.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :ne))
                     "CMP64;JNE on PPU failed"))
        (let ((r (record-opt "x86 CMP32; JL" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m32.r32) (:form isa.x86::jl.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(cmpw bc)))
                     "CMP32;JL on PPU expected (cmpw bc)"))
        (let ((r (record-opt "x86 TEST64 r,r; JZ" 'isa.x86::x86
                             '((:form isa.x86::test.r/m64.r64 :same-reg t) (:form isa.x86::jz.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :self-eq0)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(cmpdi bc)))
                     "TEST r,r;JZ on PPU expected (cmpdi bc)"))
        (let ((r (record-opt "x86 TEST64 a,b; JNZ" 'isa.x86::x86
                             '((:form isa.x86::test.r/m64.r64) (:form isa.x86::jnz.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :and-ne0)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(and. bc)))
                     "TEST a,b;JNZ on PPU expected (and. bc)"))
        (let ((r (record-opt "x86 SUB64; JB" 'isa.x86::x86
                             '((:form isa.x86::sub.r/m64.r64) (:form isa.x86::jb.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 3)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :ult))
                     "SUB64;JB on PPU failed"))
        (let ((r (record-opt "x86 SUB64; JZ" 'isa.x86::x86
                             '((:form isa.x86::sub.r/m64.r64) (:form isa.x86::jz.rel8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :res-eq0))
                     "SUB64;JZ on PPU expected 2 insns (subf. + bc)"))
        (let ((r (record-opt "x86 CMP64; SETL" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::setl.r/m8)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 3)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-setcc))
                     "CMP64;SETL on PPU failed"))
        (let ((r (record-opt "x86 CMP64; CMOVL" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::cmovl.r64.r/m64)) ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-cmov)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(isel)))
                     "CMP64;CMOVL on PPU expected isel fusion"))
        ;; 64-bit hardware carry chain: ADDC + ADDE (2 insns total!)
        (let ((r (record-opt "x86 ADD64; ADC64 (HW carry)" 'isa.x86::x86
                             '((:form isa.x86::add.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::adc.r/m64.r64 :regs (("DEST" . 2) ("SRC" . 3))))
                             ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-hw-carry-chain)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(addc adde)))
                     "ADD64;ADC64 on PPU expected (addc adde)"))
        ;; 64-bit hardware borrow chain: SUBFC + SUBFE (inverted borrow SAT-proved!)
        (let ((r (record-opt "x86 SUB64; SBB64 (HW borrow)" 'isa.x86::x86
                             '((:form isa.x86::sub.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::sbb.r/m64.r64 :regs (("DEST" . 2) ("SRC" . 3))))
                             ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-hw-carry-chain)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(subfc subfe)))
                     "SUB64;SBB64 on PPU expected (subfc subfe)"))
        ;; 32-bit carry on 64-bit PPU: PPU XER[CA] is 64-bit, so solver selects SW carry (srdi 32 + add)!
        (let ((r (record-opt "x86 ADD32; ADC32 (SW carry)" 'isa.x86::x86
                             '((:form isa.x86::add.r/m32.r32 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::adc.r/m32.r32 :regs (("DEST" . 2) ("SRC" . 3))))
                             ppu)))
          (assert-ff (and (= (getf r :optimized-insns) 4)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-sw-carry-chain))
                     "ADD32;ADC32 on PPU expected SW carry chain"))
        ;; Non-adjacent carry chain across INC (preserves CF!) + trailing JNZ fusion!
        (let ((r (record-opt "x86 ADD64; INC64; ADC64; JNZ" 'isa.x86::x86
                             '((:form isa.x86::add.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::inc.r/m64     :regs (("DEST" . 4)))
                               (:form isa.x86::adc.r/m64.r64 :regs (("DEST" . 2) ("SRC" . 3)))
                               (:form isa.x86::jnz.rel8))
                             ppu)))
          (assert-ff (and (= (length (getf r :fused-pairs)) 2)
                          (= (getf r :optimized-insns) 4))
                     "ADD;INC;ADC;JNZ on PPU expected 2 fused pairs and 4 insns"))
        ;; Multi-branch lazy flags: CMP; JE; JL reuses CR0 (3 insns total!)
        (let ((r (record-opt "x86 CMP64; JE; JL (lazy CR0 reuse)" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64)
                               (:form isa.x86::je.rel8)
                               (:form isa.x86::jl.rel8))
                             ppu)))
          (assert-ff (and (= (length (getf r :lazy-states)) 1)
                          (= (getf r :optimized-insns) 3))
                     "CMP64;JE;JL on PPU expected lazy CR0 reuse = 3 insns"))
        ;; Multi-branch signed + unsigned on PPU: needs separate cmpd + cmpld (4 insns)
        (let ((r (record-opt "x86 CMP64; JL; JB (signed+unsigned)" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64)
                               (:form isa.x86::jl.rel8)
                               (:form isa.x86::jb.rel8))
                             ppu)))
          (assert-ff (and (= (length (getf r :lazy-states)) 1)
                          (= (getf r :optimized-insns) 4))
                     "CMP64;JL;JB on PPU expected 4 insns (cmpd+bc, cmpld+bc)"))
        ;; Escaping block-exit flags: ADD elided, SUB deferred to lazy exit state (3 stores vs 19 eager!)
        (let ((r (record-opt "x86 ADD64; SUB64 (exit-live=:all)" 'isa.x86::x86
                             '((:form isa.x86::add.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::sub.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 2))))
                             ppu :exit-live :all)))
          (assert-ff (and (= (length (getf r :lazy-states)) 1)
                          (< (getf r :optimized-insns) (getf r :liveness-only-insns)))
                     "ADD64;SUB64 exit-live on PPU expected lazy deferral win"))

        ;;; ====================================================================
        ;;; 4. x86-64 -> A64 (ADDS / SUBS / ADCS / CBZ / CSET / CSEL / B.cond)
        ;;; ====================================================================
        (format t "=== 4. x86-64 -> A64 ===~%")
        (let ((r (record-opt "x86 TEST64 r,r; JZ" 'isa.x86::x86
                             '((:form isa.x86::test.r/m64.r64 :same-reg t) (:form isa.x86::jz.rel8)) a64)))
          (assert-ff (and (= (getf r :optimized-insns) 1)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(cbz-x)))
                     "TEST r,r;JZ on A64 expected 1 insn (cbz)"))
        (let ((r (record-opt "x86 SUB64; JB" 'isa.x86::x86
                             '((:form isa.x86::sub.r/m64.r64) (:form isa.x86::jb.rel8)) a64)))
          (assert-ff (= (getf r :optimized-insns) 2)
                     "SUB64;JB on A64 expected 2 insns (subs + b.lo)"))
        (let ((r (record-opt "x86 CMP64; SETL" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::setl.r/m8)) a64)))
          (assert-ff (= (getf r :optimized-insns) 2) "CMP64;SETL on A64 expected 2 insns"))
        (let ((r (record-opt "x86 CMP64; CMOVL" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::cmovl.r64.r/m64)) a64)))
          (assert-ff (= (getf r :optimized-insns) 2) "CMP64;CMOVL on A64 expected 2 insns"))
        (let ((r (record-opt "x86 ADD64; ADC64" 'isa.x86::x86
                             '((:form isa.x86::add.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::adc.r/m64.r64 :regs (("DEST" . 2) ("SRC" . 3))))
                             a64)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(adds adcs)))
                     "ADD64;ADC64 on A64 expected (adds adcs)"))
        (let ((r (record-opt "x86 ADD32; ADC32" 'isa.x86::x86
                             '((:form isa.x86::add.r/m32.r32 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::adc.r/m32.r32 :regs (("DEST" . 2) ("SRC" . 3))))
                             a64)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-hw-carry-chain))
                     "ADD32;ADC32 on A64 expected native 32-bit adds/adcs"))
        (let ((r (record-opt "x86 CMP64; JL; JB (unified NZCV)" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64)
                               (:form isa.x86::jl.rel8)
                               (:form isa.x86::jb.rel8))
                             a64)))
          (assert-ff (= (getf r :optimized-insns) 3)
                     "CMP64;JL;JB on A64 expected unified NZCV = 3 insns"))

        ;;; ====================================================================
        ;;; 5. x86-64 -> RV64 (Zero Hardware Flags Register!)
        ;;; ====================================================================
        (format t "=== 5. x86-64 -> RV64 (zero flags register) ===~%")
        (let ((r (record-opt "x86 CMP64; JL" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::jl.rel8)) rv64)))
          (assert-ff (and (= (getf r :optimized-insns) 1)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(blt)))
                     "CMP64;JL on RV64 expected 1 insn (blt)"))
        (let ((r (record-opt "x86 CMP64; JB" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::jb.rel8)) rv64)))
          (assert-ff (and (= (getf r :optimized-insns) 1)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(bltu)))
                     "CMP64;JB on RV64 expected 1 insn (bltu)"))
        (let ((r (record-opt "x86 TEST64 r,r; JZ" 'isa.x86::x86
                             '((:form isa.x86::test.r/m64.r64 :same-reg t) (:form isa.x86::jz.rel8)) rv64)))
          (assert-ff (and (= (getf r :optimized-insns) 1)
                          (equal (getf (first (getf r :fused-pairs)) :host-ops) '(beq-x0)))
                     "TEST r,r;JZ on RV64 expected 1 insn (beq x0)"))
        (let ((r (record-opt "x86 CMP64; SETL" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64) (:form isa.x86::setl.r/m8)) rv64)))
          (assert-ff (= (getf r :optimized-insns) 1) "CMP64;SETL on RV64 expected 1 insn (slt)"))
        (let ((r (record-opt "x86 ADD64; ADC64 (SW carry)" 'isa.x86::x86
                             '((:form isa.x86::add.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::adc.r/m64.r64 :regs (("DEST" . 2) ("SRC" . 3))))
                             rv64)))
          (assert-ff (and (= (getf r :optimized-insns) 4)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-sw-carry-chain))
                     "ADD64;ADC64 on RV64 expected 4-insn SW carry chain"))
        (let ((r (record-opt "x86 CMP64; JE; JL (lazy, 0 flags)" 'isa.x86::x86
                             '((:form isa.x86::cmp.r/m64.r64)
                               (:form isa.x86::je.rel8)
                               (:form isa.x86::jl.rel8))
                             rv64)))
          (assert-ff (and (= (length (getf r :lazy-states)) 1)
                          (= (getf r :optimized-insns) 2))
                     "CMP64;JE;JL on RV64 expected 2 insns (beq + blt)"))

        ;;; ====================================================================
        ;;; 6. MOS 6502 -> CDC 6600 (Real DEFINSN 6502 on 60-bit Flagless Host)
        ;;; ====================================================================
        (format t "=== 6. MOS 6502 -> CDC 6600 ===~%")
        (let ((r (record-opt "6502 CMP; BEQ" 'isa.m6502::mos6502
                             '(isa.m6502::cmp-imm isa.m6502::beq-rel) c60 :static-flags d0)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :eq))
                     "6502 CMP;BEQ on CDC 6600 failed"))
        (let ((r (record-opt "6502 CMP; BCC" 'isa.m6502::mos6502
                             '(isa.m6502::cmp-imm isa.m6502::bcc-rel) c60 :static-flags d0)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :ult))
                     "6502 CMP;BCC on CDC 6600 expected :ult"))
        (let ((r (record-opt "6502 CMP; BCS" 'isa.m6502::mos6502
                             '(isa.m6502::cmp-imm isa.m6502::bcs-rel) c60 :static-flags d0)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :uge))
                     "6502 CMP;BCS on CDC 6600 expected :uge"))
        (let ((r (record-opt "6502 LDA; BNE" 'isa.m6502::mos6502
                             '(isa.m6502::lda-imm isa.m6502::bne-rel) c60 :static-flags d0)))
          (assert-ff (and (= (getf r :optimized-insns) 2)
                          (eq (getf (first (getf r :fused-pairs)) :pred-kind) :res-ne0))
                     "6502 LDA;BNE on CDC 6600 expected 2 insns (load + jnz)"))
        (let ((r (record-opt "6502 CLC; ADC" 'isa.m6502::mos6502
                             '(isa.m6502::clc-imp isa.m6502::adc-imm) c60 :static-flags d0)))
          (assert-ff (and (= (getf r :optimized-insns) 1)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-const-carry))
                     "6502 CLC;ADC on CDC 6600 expected 1 insn (plain ix, CLC eliminated)"))
        (let ((r (record-opt "6502 CLC; ADC; BNE (chained)" 'isa.m6502::mos6502
                             '(isa.m6502::clc-imp isa.m6502::adc-imm isa.m6502::bne-rel)
                             c60 :static-flags d0)))
          (assert-ff (and (= (length (getf r :fused-pairs)) 2)
                          (= (getf r :optimized-insns) 2))
                     "6502 CLC;ADC;BNE on CDC 6600 expected 2 fused pairs, 2 insns"))
        (let ((r (record-opt "6502 ADC; ADC (carry chain)" 'isa.m6502::mos6502
                             '(isa.m6502::adc-imm isa.m6502::adc-imm) c60 :static-flags d0)))
          (assert-ff (and (= (length (getf r :fused-pairs)) 1)
                          (eq (getf (first (getf r :fused-pairs)) :fusion-kind) :fused-sw-carry-chain))
                     "6502 ADC;ADC on CDC 6600 expected SW carry chain"))

        ;;; ====================================================================
        ;;; 7. Cross-ISA Generality: A64 -> RV64 & x86-64 -> x86-64 Native Eager
        ;;; ====================================================================
        (format t "=== 7. Cross-ISA Generality & Native Eager Selection ===~%")
        (let ((r (record-opt "A64 ANDS; B.EQ" 'isa.a64::a64
                             (list (cons 'isa.a64::ands-log-shift-64
                                         '((isa.a64::rd . 1) (isa.a64::rn . 2) (isa.a64::rm . 3)
                                           (isa.a64::shift . 0) (isa.a64::imm6 . 0)))
                                   (cons 'isa.a64::b-cond '((isa.a64::cond . 0))))
                             rv64)))
          (assert-ff (and (= (length (getf r :fused-pairs)) 1)
                          (= (getf r :optimized-insns) 2))
                     "A64 ANDS;B.EQ on RV64 expected 2 insns (and + beq)"))
        (let ((r (record-opt "x86 ADD64; SUB64 (native eager)" 'isa.x86::x86
                             '((:form isa.x86::add.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 1)))
                               (:form isa.x86::sub.r/m64.r64 :regs (("DEST" . 0) ("SRC" . 2))))
                             x86 :exit-live :all)))
          (assert-ff (and (= (length (getf r :lazy-states)) 0)
                          (= (getf r :optimized-insns) 2)
                          (eq (getf (second (getf r :decisions)) :strategy) :eager))
                     "x86->x86 ADD;SUB exit-live expected native :eager (2 insns)"))

        ;;; ====================================================================
        ;;; 8. Soundness: Invalid Fusions & Width Mismatches Refuted by SAT
        ;;; ====================================================================
        (format t "=== 8. Soundness: Invalid Fusions Refuted by SAT ===~%")
        (let* ((cmp64 (extract-step-semantics 'isa.x86::x86 '(:form isa.x86::cmp.r/m64.r64)))
               (jl-guest (guest-compound-flag-expr (getf cmp64 :flag-writes) :l))
               (r-sign (prove-same jl-guest '(b2i (< (wrap 64 (:reg 0)) (wrap 64 (:reg 1))))
                                   :reg-width 64 :isa 'isa.x86::x86))
               ;; 32-bit ADD;ADC using 64-bit carry-out (PPU XER[CA] misuse): MUST be refuted!
               (r-width (prove-same '(wrap 32 (+ (wrap 32 (:reg 2)) (wrap 32 (:reg 3))
                                                 (carry-out 32 (wrap 32 (:reg 0)) (wrap 32 (:reg 1)))))
                                    '(wrap 32 (+ (wrap 32 (:reg 2)) (wrap 32 (:reg 3))
                                                 (carry-out 64 (:reg 0) (:reg 1))))
                                    :reg-width 64 :isa 'isa.x86::x86))
               ;; x86 SUB;SBB using un-inverted add carry instead of borrow: MUST be refuted!
               (r-borrow (prove-same '(wrap 64 (- (:reg 2) (+ (:reg 3) (borrow-out 64 (:reg 0) (:reg 1)))))
                                     '(wrap 64 (- (:reg 2) (+ (:reg 3) (carry-out 64 (:reg 0) (:reg 1)))))
                                     :reg-width 64 :isa 'isa.x86::x86)))
          (format t "  signed JL vs unsigned < : ~(~A~)~%" (car r-sign))
          (format t "  32-bit ADC with 64-bit XER[CA] : ~(~A~)~%" (car r-width))
          (format t "  x86 SBB with add-carry : ~(~A~)~%" (car r-borrow))
          (assert-ff (eq (car r-sign) :refuted) "signed vs unsigned should be refuted")
          (assert-ff (eq (car r-width) :refuted) "32-bit vs 64-bit carry should be refuted")
          (assert-ff (eq (car r-borrow) :refuted) "borrow vs carry should be refuted"))

        ;;; ====================================================================
        ;;; Summary
        ;;; ====================================================================
        (format t "=== Summary ===~%")
        (format t "Total SAT proofs: ~D/~D proved | Fused pairs: ~D | Insns: ~D -> ~D (-~D%) | Flag-mats: ~D -> ~D (-~D%)~%"
                total-sat-proved total-sat-proofs total-fused
                total-base-insns total-opt-insns
                (floor (* 100 (- total-base-insns total-opt-insns)) total-base-insns)
                total-base-fm (- total-base-fm total-elim-fm)
                (floor (* 100 total-elim-fm) total-base-fm))
        (assert-ff (= total-sat-proved total-sat-proofs) "Not all SAT proofs succeeded")
        (assert-ff (> total-sat-proved 100) "Expected >100 SAT proofs across matrix")))))
