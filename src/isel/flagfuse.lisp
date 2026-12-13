;;;; flagfuse.lisp - universal lazy flags and producer-reader flag fusion (Gap 3).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Host-neutral and guest-neutral flag optimisation derived strictly from
;;;; declarative ISA semantics (DEFREGS, DEFINSN, DEFX86), block-level per-flag
;;;; liveness (src/isel/liveness.lisp), declarative host flag/branch capability
;;;; costs, and bit-exact SAT verification (src/isel/prove.lisp).
;;;;
;;;; Two universal solver-backed mechanisms:
;;;;
;;;;   1. Producer-Reader Flag Fusion:
;;;;      Given a guest basic block and its backward liveness (BLOCK-LIVENESS),
;;;;      identifies (producer, consumer) def-use chains where a flag-setting
;;;;      instruction (ALU, CMP, TEST, ADD, SUB, AND, INC, DEC, LDA, CLC, SEC,
;;;;      ADDS, SUBS...) writes flags whose ONLY consumer is a branch, setcc,
;;;;      cmov/csel, or carry-in arithmetic op (ADC/SBB/ADCS/SBCS).
;;;;      Symbolically substitutes the producer's exact flag expressions into
;;;;      the consumer, canonicalises the composed semantics into a fused
;;;;      predicate or carry-chain IR node, lowers it according to the target
;;;;      host's declarative capability model, and proves bit-exact equivalence
;;;;      by SAT (PROVE-SAME).
;;;;
;;;;   2. Lazy Flag Materialisation (Deferred Flag Representation):
;;;;      When flags are live across multiple consumers (e.g. CMP; JE; JL or
;;;;      SUB; JZ; JB) or escape at block exit, compares eager flag computation
;;;;      against deferred lazy representations (:lazy-res for Z/N/P-only live
;;;;      sets, :lazy-op storing (op, width, lhs, rhs, [cin]) for full flag
;;;;      sets), tracking per-flag provenance across partial flag updates (such
;;;;      as INC/DEC preserving CF). Every deferred individual flag formula
;;;;      (ZF, SF, CF, OF, PF, AF) and direct compound predicate (E, NE, L, GE,
;;;;      LE, G, B, AE, BE, A) is SAT-proved against the guest instruction's
;;;;      exact symbolic semantics.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(;; Declarative host flag/branch capability models
            make-host-flag-model derive-host-flag-model standard-host-flag-model
            host-eager-flag-cost host-fused-op-cost
            ;; Universal guest step semantic extraction
            extract-step-semantics extract-block-semantics
            ;; Producer-reader flag fusion & carry-chain fusion (SAT-proved)
            flag-fusion-candidates fuse-flag-predicate fuse-carry-chain
            ;; Lazy flag representation, deferred formulas & SAT verification
            make-lazy-flag-state lazy-flag-formula prove-lazy-flag-formula
            verify-lazy-flag-suite
            ;; Block-level cost-driven optimiser & reporting
            trace-flag-consumers optimize-block-flags flagfuse-report)))

(eval-when (:compile-toplevel :load-toplevel :execute)

  ;;; ============================================================================
  ;;; Part 1: Declarative Host Flag & Branch Capability Model
  ;;; ============================================================================

  (defun make-host-flag-model (&key name (gpr-width 64)
                                    has-flags-p
                                    has-cmp-branch-p
                                    has-cbz-p
                                    has-record-alu-p
                                    has-record-cmp-alu-p
                                    separate-signed-unsigned-cmp-p
                                    has-cmov-p
                                    has-setcc-p
                                    native-flag-isa
                                    (hw-carry-widths nil)
                                    (native-compare-widths '(32 64))
                                    (eager-flag-costs nil)
                                    (fused-costs nil)
                                    (lazy-costs nil)
                                    (lower-ops nil))
    "Declarative description of a host ISA's flag, comparison, branch, select,
     and carry capabilities and costs (in host instructions). The core optimiser
     reads only these facts and weights — never host ISA names."
    (list :name name
          :gpr-width gpr-width
          :has-flags-p has-flags-p
          :has-cmp-branch-p has-cmp-branch-p
          :has-cbz-p has-cbz-p
          :has-record-alu-p has-record-alu-p
          :has-record-cmp-alu-p has-record-cmp-alu-p
          :separate-signed-unsigned-cmp-p separate-signed-unsigned-cmp-p
          :has-cmov-p has-cmov-p
          :has-setcc-p has-setcc-p
          :native-flag-isa native-flag-isa
          :hw-carry-widths hw-carry-widths
          :native-compare-widths native-compare-widths
          :eager-flag-costs eager-flag-costs
          :fused-costs fused-costs
          :lazy-costs lazy-costs
          :lower-ops lower-ops))

  (defun derive-host-flag-model (host-isa &key name
                                          has-cmp-branch-p has-cbz-p
                                          has-record-alu-p has-record-cmp-alu-p
                                          separate-signed-unsigned-cmp-p
                                          has-cmov-p has-setcc-p
                                          native-flag-isa
                                          hw-carry-widths native-compare-widths
                                          eager-flag-costs fused-costs lazy-costs
                                          lower-ops)
    "Derive a host flag capability model from HOST-ISA's DEFREGS declarations
     (GPR width and presence of hardware flag/condition registers) combined with
     declarative capability weights."
    (let* ((regs (and host-isa (core::find-regs host-isa nil)))
           (gpr-f (and regs (find :gpr regs :key #'core::rf-role)))
           (gpr-w (or (and gpr-f
                           (let ((core::*isa-context* host-isa))
                             (core::static-value (core::rf-width gpr-f) nil)))
                      64))
           (flag-regs (and host-isa (isa-flag-registers host-isa :include-fielded t)))
           (has-flags (not (null flag-regs))))
      (make-host-flag-model
       :name (or name host-isa)
       :gpr-width gpr-w
       :has-flags-p has-flags
       :has-cmp-branch-p has-cmp-branch-p
       :has-cbz-p has-cbz-p
       :has-record-alu-p has-record-alu-p
       :has-record-cmp-alu-p has-record-cmp-alu-p
       :separate-signed-unsigned-cmp-p separate-signed-unsigned-cmp-p
       :has-cmov-p has-cmov-p
       :has-setcc-p has-setcc-p
       :native-flag-isa native-flag-isa
       :hw-carry-widths hw-carry-widths
       :native-compare-widths (or native-compare-widths (list gpr-w))
       :eager-flag-costs eager-flag-costs
       :fused-costs fused-costs
       :lazy-costs lazy-costs
       :lower-ops lower-ops)))

  (defun find-loaded-isa (pkg-name isa-name)
    "Return the ISA symbol PKG-NAME::ISA-NAME if its package and DEFREGS are loaded, else nil."
    (let ((pkg (find-package pkg-name)))
      (when pkg
        (let ((sym (find-symbol isa-name pkg)))
          (when (and sym (core::find-regs sym nil))
            sym)))))

  (defun standard-host-flag-model (kind)
    "Return a declarative host flag/branch capability model for KIND
     (:ppu, :a64, :rv64, :x86-64, :i386, or :cdc6600), deriving DEFREGS facts whenever
     the host ISA is loaded."
    (ecase kind
      (:ppu
       (let ((isa (find-loaded-isa "ISA.PPC" "PPU")))
         (derive-host-flag-model
          isa :name :ppu
          :has-cmp-branch-p nil
          :has-cbz-p nil
          :has-record-alu-p t
          :has-record-cmp-alu-p nil       ; Rc=1 compares result vs 0 only, not unsigned a vs b
          :separate-signed-unsigned-cmp-p t ; cmpd/cmpw vs cmpld/cmplw set distinct CR0 orders
          :has-cmov-p t
          :has-setcc-p nil
          :hw-carry-widths '(64)          ; PPU XER[CA] is 64-bit carry in 64-bit mode
          :native-compare-widths '(32 64)
          :eager-flag-costs '((zf . 3) (z . 3) (sf . 1) (n . 1)
                              (cf . 3) (c . 3) (of . 4) (v . 4)
                              (pf . 5) (af . 3) (:default . 3))
          :fused-costs '((:cmp-branch . 2)         ; cmpw/cmpd/cmplw/cmpld + bc
                         (:test-self-branch . 2)   ; cmpwi/cmpdi r, 0 + bc
                         (:test-and-branch . 2)    ; and. tmp, a, b + bc
                         (:alu-z-branch . 1)       ; alu. (Rc=1) + bc (1 extra insn)
                         (:alu-cmp-branch . 2)     ; cmp/cmpl + bc
                         (:cmp-setcc . 3)          ; cmp + mfcr + rlwinm (+ xori for negated)
                         (:cmp-cmov . 2)           ; cmp + isel
                         (:hw-carry-extra . 0)     ; addc + adde / subfc + subfe (0 extra)
                         (:sw-carry-extra . 2)     ; srdi 32 + add (for 32-bit carry on 64-bit PPU)
                         (:const-carry-extra . 0)) ; clc+adc -> add (eliminates clc)
          :lazy-costs '((:save-res . 0)
                        (:save-operand . 1)
                        (:exit-store-state . 3)
                        (:reuse-hw-cc . 1)         ; second bc reuses CR0 (1 insn)
                        (:branch-from-cc . 1))
          :lower-ops '((:cmp-s32 . cmpw) (:cmp-s64 . cmpd)
                       (:cmp-u32 . cmplw) (:cmp-u64 . cmpld)
                       (:cmp-z32 . cmpwi) (:cmp-z64 . cmpdi)
                       (:test-and . and.) (:record-add . add.) (:record-sub . subf.)
                       (:branch-cc . bc) (:setcc . cmp+mfcr+rlwinm) (:cmov . isel)
                       (:carry-add-lo . addc) (:carry-add-hi . adde)
                       (:carry-sub-lo . subfc) (:carry-sub-hi . subfe)
                       (:sw-carry-lo . add) (:sw-carry-extract . srdi) (:sw-carry-hi . add)
                       (:add-plain . add) (:sub-plain . subf)))))
      (:a64
       (let ((isa (find-loaded-isa "ISA.A64" "A64")))
         (derive-host-flag-model
          isa :name :a64
          :has-cmp-branch-p nil
          :has-cbz-p t
          :has-record-alu-p t
          :has-record-cmp-alu-p t         ; ADDS/SUBS set full NZCV (signed + unsigned)
          :separate-signed-unsigned-cmp-p nil
          :has-cmov-p t
          :has-setcc-p t
          :hw-carry-widths '(32 64)
          :native-compare-widths '(32 64)
          :eager-flag-costs '((zf . 2) (z . 2) (sf . 1) (n . 1)
                              (cf . 2) (c . 2) (of . 3) (v . 3)
                              (pf . 5) (af . 3) (:default . 3))
          :fused-costs '((:cmp-branch . 2)         ; subs xzr, a, b + b.cond
                         (:test-self-branch . 1)   ; cbz / cbnz
                         (:test-and-branch . 2)    ; tst a, b + b.eq/b.ne
                         (:alu-z-branch . 1)       ; cbz/cbnz or adds/subs + b.cond
                         (:alu-cmp-branch . 1)     ; adds/subs + b.cond (native NZCV!)
                         (:cmp-setcc . 2)          ; cmp + cset
                         (:cmp-cmov . 2)           ; cmp + csel
                         (:hw-carry-extra . 0)     ; adds + adcs / subs + sbcs
                         (:sw-carry-extra . 2)
                         (:const-carry-extra . 0))
          :lazy-costs '((:save-res . 0)
                        (:save-operand . 1)
                        (:exit-store-state . 3)
                        (:reuse-hw-cc . 1)         ; second b.cond reuses NZCV
                        (:branch-from-cc . 1))
          :lower-ops '((:cmp-s32 . subs-w) (:cmp-s64 . subs-x)
                       (:cmp-u32 . subs-w) (:cmp-u64 . subs-x)
                       (:cmp-z32 . cbz-w) (:cmp-z64 . cbz-x)
                       (:test-and . tst) (:record-add . adds) (:record-sub . subs)
                       (:branch-cc . b.cond) (:setcc . cset) (:cmov . csel)
                       (:carry-add-lo . adds) (:carry-add-hi . adcs)
                       (:carry-sub-lo . subs) (:carry-sub-hi . sbcs)
                       (:sw-carry-lo . add) (:sw-carry-extract . lsr) (:sw-carry-hi . add)
                       (:add-plain . add) (:sub-plain . sub)))))
      (:rv64
       (let ((isa (find-loaded-isa "ISA.RV64" "RV64")))
         (derive-host-flag-model
          isa :name :rv64
          :has-cmp-branch-p t
          :has-cbz-p t
          :has-record-alu-p nil
          :has-cmov-p nil
          :has-setcc-p t
          :hw-carry-widths '()            ; RV64 has NO hardware flags/carry register
          :native-compare-widths '(64)
          :eager-flag-costs '((zf . 2) (z . 2) (sf . 1) (n . 1)
                              (cf . 2) (c . 2) (of . 4) (v . 4)
                              (pf . 6) (af . 3) (:default . 3))
          :fused-costs '((:cmp-branch . 1)         ; beq / bne / blt / bge / bltu / bgeu
                         (:test-self-branch . 1)   ; beq / bne r, x0
                         (:test-and-branch . 2)    ; and tmp, a, b + beq/bne tmp, x0
                         (:alu-z-branch . 1)       ; beq/bne res, x0
                         (:alu-cmp-branch . 1)     ; blt/bltu/beq on operands
                         (:cmp-setcc . 1)          ; slt / sltu / seqz / snez
                         (:cmp-cmov . 3)           ; bcc + mv
                         (:hw-carry-extra . 2)
                         (:sw-carry-extra . 2)     ; sltu carry, lo, a + add hi, hi, carry
                         (:const-carry-extra . 0))
          :lazy-costs '((:save-res . 0)
                        (:save-operand . 1)
                        (:exit-store-state . 3)
                        (:reuse-hw-cc . 1)         ; direct beq/blt per branch (1 insn each)
                        (:branch-from-cc . 1))
          :lower-ops '((:cmp-s32 . blt) (:cmp-s64 . blt)
                       (:cmp-u32 . bltu) (:cmp-u64 . bltu)
                       (:cmp-z32 . beq-x0) (:cmp-z64 . beq-x0)
                       (:test-and . and) (:record-add . add) (:record-sub . sub)
                       (:branch-cc . bcc) (:setcc . sltu) (:cmov . bcc+mv)
                       (:sw-carry-lo . add) (:sw-carry-extract . sltu) (:sw-carry-hi . add)
                       (:add-plain . add) (:sub-plain . sub)))))
      (:x86-64
       (let ((isa (find-loaded-isa "ISA.X86" "X86")))
         (derive-host-flag-model
          isa :name :x86-64
          :has-cmp-branch-p nil
          :has-cbz-p nil
          :has-record-alu-p t
          :has-record-cmp-alu-p t
          :separate-signed-unsigned-cmp-p nil
          :has-cmov-p t
          :has-setcc-p t
          :native-flag-isa isa
          :hw-carry-widths '(8 16 32 64)
          :native-compare-widths '(8 16 32 64)
          :eager-flag-costs '((zf . 0) (z . 1) (sf . 0) (n . 1)
                              (cf . 0) (c . 1) (of . 0) (v . 1)
                              (pf . 0) (af . 0) (:default . 1))
          :fused-costs '((:cmp-branch . 2)
                         (:test-self-branch . 2)
                         (:test-and-branch . 2)
                         (:alu-z-branch . 1)
                         (:alu-cmp-branch . 1)
                         (:cmp-setcc . 2)
                         (:cmp-cmov . 2)
                         (:hw-carry-extra . 0)
                         (:sw-carry-extra . 2)
                         (:const-carry-extra . 0))
          :lazy-costs '((:save-res . 0)
                        (:save-operand . 1)
                        (:exit-store-state . 3)
                        (:reuse-hw-cc . 1)
                        (:branch-from-cc . 1))
          :lower-ops '((:cmp-s32 . cmp) (:cmp-s64 . cmp)
                       (:cmp-u32 . cmp) (:cmp-u64 . cmp)
                       (:cmp-z32 . test) (:cmp-z64 . test)
                       (:test-and . test) (:record-add . add) (:record-sub . sub)
                       (:branch-cc . jcc) (:setcc . setcc) (:cmov . cmovcc)
                       (:carry-add-lo . add) (:carry-add-hi . adc)
                       (:carry-sub-lo . sub) (:carry-sub-hi . sbb)
                       (:add-plain . add) (:sub-plain . sub)))))
      (:i386
       (let ((isa (find-loaded-isa "ISA.I386" "I386")))
         (derive-host-flag-model
          isa :name :i386
          :has-cmp-branch-p nil
          :has-cbz-p nil
          :has-record-alu-p t
          :has-record-cmp-alu-p t
          :separate-signed-unsigned-cmp-p nil
          :has-cmov-p nil
          :has-setcc-p t
          :native-flag-isa isa
          :hw-carry-widths '(8 16 32)
          :native-compare-widths '(8 16 32)
          :eager-flag-costs '((zf . 1) (z . 1) (sf . 1) (n . 1)
                              (cf . 2) (c . 2) (of . 2) (v . 2)
                              (pf . 1) (af . 1) (:default . 2))
          :fused-costs '((:cmp-branch . 2)
                         (:test-self-branch . 2)
                         (:test-and-branch . 2)
                         (:alu-z-branch . 1)
                         (:alu-cmp-branch . 1)
                         (:cmp-setcc . 2)
                         (:cmp-cmov . 3)
                         (:hw-carry-extra . 0)
                         (:sw-carry-extra . 2)
                         (:const-carry-extra . 0))
          :lazy-costs '((:save-res . 0)
                        (:save-operand . 1)
                        (:exit-store-state . 3)
                        (:reuse-hw-cc . 1)
                        (:branch-from-cc . 1))
          :lower-ops '((:cmp-s32 . cmp) (:cmp-u32 . cmp)
                       (:cmp-z32 . test)
                       (:test-and . test) (:record-add . add) (:record-sub . sub)
                       (:branch-cc . jcc) (:setcc . setcc) (:cmov . jcc+mov)
                       (:carry-add-lo . add) (:carry-add-hi . adc)
                       (:carry-sub-lo . sub) (:carry-sub-hi . sbb)
                       (:dshift-left . shld) (:dshift-right . shrd)
                       (:add-plain . add) (:sub-plain . sub)))))
      (:cdc6600
       (let ((isa (find-loaded-isa "ISA.CDC60" "CDC6600")))
         (derive-host-flag-model
          isa :name :cdc6600
          :has-cmp-branch-p t
          :has-cbz-p t
          :has-record-alu-p nil
          :has-cmov-p nil
          :has-setcc-p nil
          :hw-carry-widths '()            ; CDC 6600 has NO hardware flags/carry register
          :native-compare-widths '(18 60)
          :eager-flag-costs '((zf . 2) (z . 2) (sf . 2) (n . 2)
                              (cf . 3) (c . 3) (of . 4) (v . 4)
                              (pf . 7) (af . 4) (:default . 3))
          :fused-costs '((:cmp-branch . 2)         ; ixs diff, a, b + jzr/jng (or jeq/jlt on B regs)
                         (:cmp-eq-branch . 1)      ; jeq/jne on B-regs or ixs+jzr
                         (:test-self-branch . 1)   ; jzr / jnz / jpl / jng
                         (:test-and-branch . 2)    ; bxand tmp, a, b + jzr/jnz
                         (:alu-z-branch . 1)       ; jzr / jnz directly on result Xj
                         (:alu-cmp-branch . 2)     ; ixs + jng/jpl
                         (:cmp-setcc . 3)
                         (:cmp-cmov . 3)
                         (:hw-carry-extra . 2)
                         (:sw-carry-extra . 2)     ; ax carry, sum, 8 + ix hi, hi, carry
                         (:const-carry-extra . 0)) ; clc+adc -> ix (0 extra, eliminates clc!)
          :lazy-costs '((:save-res . 0)
                        (:save-operand . 1)
                        (:exit-store-state . 3)
                        (:reuse-hw-cc . 2)
                        (:branch-from-cc . 1))
          :lower-ops '((:cmp-s8 . ixs+jng) (:cmp-u8 . ixs+jng)
                       (:cmp-z8 . jzr) (:cmp-z60 . jzr)
                       (:test-and . bxand) (:record-add . ix) (:record-sub . ixs)
                       (:branch-cc . jzr/jnz/jng/jpl) (:setcc . ixs+ax) (:cmov . jzr+bx)
                       (:sw-carry-lo . ix) (:sw-carry-extract . ax) (:sw-carry-hi . ix)
                       (:add-plain . ix) (:sub-plain . ixs)))))))

  (defun flag-atom-name (atom)
    "Canonical flag field symbol (in :isel) of ATOM (:flag R f [i]), or nil."
    (when (and (consp atom) (eq (car atom) :flag) (third atom))
      (liveness-sym (third atom))))

  (defun host-eager-flag-cost (host flag-atom &optional guest-isa)
    "Cost (in host instructions) of eagerly materialising FLAG-ATOM on HOST."
    (let* ((native (getf host :native-flag-isa))
           (fname (flag-atom-name flag-atom))
           (table (getf host :eager-flag-costs)))
      (if (and native guest-isa (eq native guest-isa))
          0
          (or (cdr (assoc fname table :test #'core::same-name-p))
              (cdr (assoc :default table))
              3))))

  (defun host-fused-op-cost (host kind &optional width)
    "Cost (in host instructions) of a fused host lowering KIND at WIDTH on HOST."
    (let* ((table (getf host :fused-costs))
           (base (or (cdr (assoc kind table)) 2)))
      (cond ((eq kind :carry-chain)
             (if (and width (member width (getf host :hw-carry-widths)))
                 (or (cdr (assoc :hw-carry-extra table)) 0)
                 (or (cdr (assoc :sw-carry-extra table)) 2)))
            (t base))))

  ;;; ============================================================================
  ;;; Part 2: Universal Guest Step Semantic Extractor (DEFINSN + DEFX86 + Plists)
  ;;; ============================================================================

  (defun expr-contains-flag-p (expr)
    "True when EXPR references any (:flag ...) atom."
    (cond ((atom expr) nil)
          ((eq (car expr) 'quote) nil)
          ((eq (car expr) :flag) t)
          (t (some #'expr-contains-flag-p (cdr expr)))))

  (defun canon-flag-atom (x)
    "Canonicalize a (:flag R f [i]) form into :isel symbols so cross-package flag
     references (e.g. ISA.M6502::P vs ISEL::P) match uniformly."
    (when (and (consp x) (eq (car x) :flag))
      (if (fourth x)
          (list :flag (liveness-sym (second x)) (liveness-sym (third x)) (fourth x))
          (list :flag (liveness-sym (second x)) (liveness-sym (third x))))))

  (defun expr-flag-atoms (expr)
    "List of unique canonical (:flag ...) atoms referenced in EXPR."
    (let ((out nil))
      (labels ((walk (x)
                 (when (and (consp x) (not (eq (car x) 'quote)))
                   (if (eq (car x) :flag)
                       (pushnew (canon-flag-atom x) out :test #'equal)
                       (dolist (sub (cdr x)) (walk sub))))))
        (walk expr)
        (nreverse out))))

  (defun expr-reg-leaves (expr)
    "List of unique (:reg ...) leaves referenced in EXPR."
    (let ((out nil))
      (labels ((walk (x)
                 (when (and (consp x) (not (eq (car x) 'quote)))
                   (if (eq (car x) :reg)
                       (pushnew x out :test #'equal)
                       (dolist (sub (cdr x)) (walk sub))))))
        (walk expr)
        (nreverse out))))

  (defun expr-field-symbols (expr known-fields)
    "List of unique symbols in EXPR belonging to KNOWN-FIELDS alist ((sym . width) ...)."
    (let ((out nil))
      (labels ((walk (x)
                 (cond ((symbolp x)
                        (when (assoc x known-fields)
                          (pushnew x out :test #'eq)))
                       ((and (consp x) (not (eq (car x) 'quote)))
                        (dolist (sub (cdr x)) (walk sub))))))
        (walk expr)
        (nreverse out))))

  (defun dissect-flag-or-expr (isa reg-sym expr bmap)
    "Dissect a whole-flag-register write EXPR built from (logior (ash v pos) ...)
     into ((flag-atom . bit-expr) ...) using BMAP, or nil if not of that shape."
    (labels ((flatten-or (x)
               (if (and (consp x) (eq (car x) 'logior))
                   (loop for a in (cdr x) append (flatten-or a))
                   (list x)))
             (term-bit (x)
               (cond ((and (consp x) (eq (car x) 'ash) (= (length x) 3) (integerp (third x)) (>= (third x) 0))
                      (values (third x) (second x)))
                     (t (values 0 x)))))
      (when (and (consp expr) (eq (car expr) 'logior))
        (let ((out nil) (ok t))
          (dolist (term (flatten-or expr))
            (multiple-value-bind (pos val) (term-bit term)
              (let ((atoms (atoms-for-bit-range reg-sym pos 1 bmap)))
                (if (= (length atoms) 1)
                    (push (cons (first atoms) (simp val)) out)
                    (setq ok nil)))))
          (when (and ok out) (nreverse out))))))

  (defun dissect-flag-dpb-values (isa reg-sym expr bmap)
    "Like DISSECT-FLAG-DPB in liveness.lisp, returning ((flag-atom . val-expr) ...)
     for each 1-bit field written by a DPB chain rooted at REG-SYM (or a constant),
     or nil when not a clean DPB chain."
    (let ((pairs nil) (cur expr) (any nil))
      (loop while (and (consp cur) (eq (car cur) 'dpb) (= (length cur) 4)
                       (consp (third cur)) (eq (car (third cur)) 'byte)
                       (integerp (second (third cur))) (integerp (third (third cur))))
            do (let* ((v (simp (second cur)))
                      (w (second (third cur)))
                      (pos (third (third cur)))
                      (atoms (atoms-for-bit-range reg-sym pos w bmap)))
                 (setq any t)
                 (when (= (length atoms) 1)
                   (unless (assoc (first atoms) pairs :test #'equal)
                     (push (cons (first atoms) v) pairs)))
                 (setq cur (fourth cur))))
      (when (and any (or (place-expr-match-p cur reg-sym isa) (integerp cur)))
        (nreverse pairs))))

  (defun find-x86-form-safe (name)
    "Look up a DEFX86 form by symbol NAME without requiring isa.x86 at compile time."
    (let ((pkg (find-package "ISA.X86")))
      (when pkg
        (let ((fn (find-symbol "FIND-X86-FORM" pkg)))
          (when (and fn (fboundp fn))
            (let ((sym (if (eq (symbol-package name) pkg)
                           name
                           (find-symbol (symbol-name name) pkg))))
              (and sym (funcall fn sym))))))))

  (defun x86-form-accessor (name)
    "Look up accessor NAME in ISA.X86."
    (let ((pkg (find-package "ISA.X86")))
      (and pkg (find-symbol name pkg))))

  (defun infer-x86-op-kind (form-name)
    "Classify an x86 form name's semantic operation class from its mnemonic prefix."
    (let* ((s (symbol-name form-name))
           (dot (position #\. s))
           (mnem (if dot (subseq s 0 dot) s)))
      (cond ((string= mnem "ADD") :add)
            ((string= mnem "ADC") :adc)
            ((string= mnem "SUB") :sub)
            ((string= mnem "SBB") :sbb)
            ((string= mnem "CMP") :cmp)
            ((string= mnem "TEST") :test)
            ((string= mnem "AND") :and)
            ((string= mnem "OR") :or)
            ((string= mnem "XOR") :xor)
            ((string= mnem "INC") :inc)
            ((string= mnem "DEC") :dec)
            ((string= mnem "CLC") :clc)
            ((string= mnem "STC") :stc)
            ((and (>= (length mnem) 3) (string= (subseq mnem 0 3) "SET")) :setcc)
            ((and (>= (length mnem) 4) (string= (subseq mnem 0 4) "CMOV")) :cmov)
            ((and (>= (length mnem) 2) (char= (char mnem 0) #\J)) :jcc)
            (t :other))))

  (defun infer-definsn-op-kind (insn-name)
    "Classify a DEFINSN name's general operation family (used only as metadata for lazy-state labels)."
    (let ((s (symbol-name insn-name)))
      (cond ((or (search "CMP" s) (search "CPX" s) (search "CPY" s)) :cmp)
            ((search "SUBS" s) :sub)
            ((search "ADDS" s) :add)
            ((search "ANDS" s) :and)
            ((search "ADC" s) :adc)
            ((search "SBC" s) :sbc)
            ((search "SUB" s) :sub)
            ((search "ADD" s) :add)
            ((search "AND" s) :and)
            ((or (search "ORA" s) (search "ORR" s)) :or)
            ((or (search "EOR" s) (search "XOR" s)) :xor)
            ((or (search "INC" s) (search "INX" s) (search "INY" s)) :inc)
            ((or (search "DEC" s) (search "DEX" s) (search "DEY" s)) :dec)
            ((search "CLC" s) :clc)
            ((search "SEC" s) :sec)
            ((or (search "LDA" s) (search "LDX" s) (search "LDY" s)) :mov-nz)
            ((search "CSEL" s) :cmov)
            (t :other))))

  (defun extract-if-cond (expr)
    "If EXPR is (if cond then else), (wrap w (if cond then else)), or (b2i cond),
     return (values cond then else kind)."
    (cond ((and (consp expr) (eq (car expr) 'wrap) (= (length expr) 3))
           (extract-if-cond (third expr)))
          ((and (consp expr) (eq (car expr) 'if) (= (length expr) 4))
           (values (second expr) (third expr) (fourth expr) :if))
          ((and (consp expr) (eq (car expr) 'b2i) (= (length expr) 2))
           (values (second expr) 1 0 :b2i))
          (t (values nil nil nil nil))))

  (defun extract-x86-step-semantics (form &key regs same-reg imm-val op-label)
    "Extract uniform semantic descriptor from a DEFX86 FORM via SYMEXEC.
     REGS: optional alist mapping operand symbol-name (e.g. \"DEST\" \"SRC\") to
     guest register index (0..15). SAME-REG: if true, binds both operands to the
     same register leaf (e.g. TEST rax, rax)."
    (let* ((isa (find-loaded-isa "ISA.X86" "X86"))
           (name-fn (x86-form-accessor "X86F-NAME"))
           (ops-fn (x86-form-accessor "X86F-OPERANDS"))
           (body-fn (x86-form-accessor "X86F-BODY"))
           (opsize-fn (x86-form-accessor "X86F-OPSIZE"))
           (fname (funcall name-fn form))
           (ops (funcall ops-fn form))
           (body (funcall body-fn form))
           (opsize (funcall opsize-fn form))
           (op-kind (infer-x86-op-kind fname))
           (pkg (find-package "ISA.X86"))
           (flag-names '("CF" "PF" "AF" "ZF" "SF" "OF"))
           (env nil)
           (fields nil)
           (op-leaves nil)
           (width (or (and ops (> (fourth (first ops)) 0) (fourth (first ops)))
                      (and (> opsize 0) opsize)
                      64))
           (first-reg-leaf nil))
      ;; Bind instruction operands in SYMEXEC env
      (loop for o in ops
            for idx from 0
            do (let* ((osym (first o))
                      (oclass (third o))
                      (ow (fourth o))
                      (reg-hit (cdr (assoc (symbol-name osym) regs :test #'string=))))
                 (cond
                   ((member (symbol-name oclass) '("IMM" "REL") :test #'string=)
                    (if (and imm-val (= idx (1- (length ops))))
                        (progn
                          (push (cons osym imm-val) env)
                          (push (cons osym imm-val) op-leaves))
                        (progn
                          (push (cons osym osym) env)
                          (push (cons osym ow) fields)
                          (push (cons osym osym) op-leaves))))
                   (t
                    (let* ((rleaf (cond (reg-hit (list :reg reg-hit))
                                        ((and same-reg first-reg-leaf) first-reg-leaf)
                                        (t (list :reg idx))))
                           (val (if (< ow 64) `(wrap ,ow ,rleaf) rleaf)))
                      (unless first-reg-leaf (setq first-reg-leaf rleaf))
                      (push (cons osym val) env)
                      (push (cons osym rleaf) op-leaves))))))
      ;; Bind architectural RFLAGS bits and RIP
      (dolist (fn flag-names)
        (let ((fsym (find-symbol fn pkg)))
          (when fsym
            (push (cons fsym (list :flag 'rflags (intern fn :isel))) env))))
      (let ((rip-sym (find-symbol "RIP" pkg)))
        (when rip-sym (push (cons rip-sym '(:slot rip)) env)))
      (let* ((env (nreverse env))
             (fields (nreverse fields))
             (op-leaves (nreverse op-leaves))
             (reads nil) (writes nil) (clobbers nil)
             (flag-writes nil) (reg-writes nil)
             (consumer-kind nil) (cond-expr nil)
             (select-true nil) (select-false nil)
             (carry-flag nil) (carry-write nil))
        (multiple-value-bind (ws final-env) (symexec body env)
          (let ((all-pairs nil)
                (seen-k nil))
            (dolist (e final-env)
              (push (cons (first e) (second e)) all-pairs)
              (push (first e) seen-k))
            (dolist (p ws)
              (unless (member (car p) seen-k :test #'equal)
                (push p all-pairs)
                (push (car p) seen-k)))
            (setq all-pairs (nreverse all-pairs))
            (flet ((add-r (a) (pushnew a reads :test #'equal))
                   (add-w (a) (pushnew a writes :test #'equal))
                   (add-c (a) (pushnew a clobbers :test #'equal)))
              ;; Extract writes & reads from SYMEXEC final-env + writes
              (dolist (pair all-pairs)
                (let* ((k (car pair))
                       (raw-v (cdr pair))
                       (v (simp raw-v))
                       (kname (and (symbolp k) (symbol-name k)))
                       (init-v (cdr (assoc k env))))
                  (cond
                    ;; Flag write
                    ((and kname (member kname flag-names :test #'string=))
                     (let ((fatom (list :flag 'rflags (intern kname :isel))))
                       (unless (equal v fatom)
                         (push (cons fatom v) flag-writes)
                         (add-w fatom)
                         (add-c fatom)
                         (dolist (fa (expr-flag-atoms v)) (add-r fa))
                         (dolist (ra (expr-reg-leaves v)) (add-r ra)))))
                    ;; Control write (RIP -> conditional branch!)
                    ((and kname (string= kname "RIP"))
                     (unless (equal v init-v)
                       (dolist (fa (expr-flag-atoms v)) (add-r fa))
                       (dolist (ra (expr-reg-leaves v)) (add-r ra))
                       (multiple-value-bind (c th el) (extract-if-cond v)
                         (declare (ignore th el))
                         (when (and c (expr-contains-flag-p c))
                           (setq consumer-kind :branch cond-expr c)))))
                    ;; Operand register write
                    ((and kname (assoc k op-leaves))
                     (let ((rleaf (cdr (assoc k op-leaves))))
                       (unless (equal v init-v)
                         (push (cons rleaf v) reg-writes)
                         (add-w rleaf)
                         (dolist (fa (expr-flag-atoms v)) (add-r fa))
                         (dolist (ra (expr-reg-leaves v)) (add-r ra))
                         ;; Check if SETcc / CMOVcc / carry-in op
                         (multiple-value-bind (c th el) (extract-if-cond v)
                           (cond
                             ((and c (expr-contains-flag-p c)
                                   (eql th 1) (eql el 0))
                              (setq consumer-kind :setcc cond-expr c)
                              (add-c rleaf))
                             ((and c (expr-contains-flag-p c))
                              (setq consumer-kind :cmov cond-expr c
                                    select-true th select-false el))
                             (t
                              (add-c rleaf)
                              (let ((fas (expr-flag-atoms v)))
                                (when (and (= (length fas) 1)
                                           (member op-kind '(:adc :sbb)))
                                  (setq consumer-kind :carry-op
                                        carry-flag (first fas)
                                        carry-write (cons rleaf v)))))))))))))
              ;; Also ensure read-only register operands (e.g. CMP, TEST) are in READS
              (dolist (ol op-leaves)
                (when (and (consp (cdr ol)) (eq (car (cdr ol)) :reg))
                  (add-r (cdr ol))))
              ;; Extract lhs / rhs expressions for binary ops
              (let* ((lhs-expr (and (>= (length op-leaves) 1) (cdr (assoc (car (first op-leaves)) env))))
                     (rhs-expr (and (>= (length op-leaves) 2) (cdr (assoc (car (second op-leaves)) env))))
                     (primary-res (and reg-writes (cdr (first reg-writes)))))
                (list :op (or op-label fname)
                      :isa isa
                      :op-kind op-kind
                      :width width
                      :reg-width 64
                      :reads (nreverse reads)
                      :writes (nreverse writes)
                      :clobbers (nreverse clobbers)
                      :flag-writes (nreverse flag-writes)
                      :reg-writes (nreverse reg-writes)
                      :lhs lhs-expr
                      :rhs rhs-expr
                      :result primary-res
                      :operands op-leaves
                      :fields fields
                      :consumer-kind consumer-kind
                      :cond-expr cond-expr
                      :select-true select-true
                      :select-false select-false
                      :carry-flag carry-flag
                      :carry-write carry-write
                      :borrow-inverted nil
                      :base-insns (if (member op-kind '(:cmp :test :jcc :clc :stc)) 0 1)))))))))

  (defun extract-definsn-step-semantics (isa insn &key assume static-flags extra-readers op-label)
    "Extract uniform semantic descriptor from any DEFINSN instruction of ISA via
     GUEST-WRITES and INSN-LIVENESS-INFO."
    (let* ((bmap (isa-flag-bit-map isa :include-fielded t))
           (scratch (liveness-scratch-names isa))
           (ctrl-places (liveness-control-places isa))
           (asm (or assume (guest-assumptions insn)))
           (rfields (guest-register-fields insn))
           (field-subs (remove-if (lambda (a) (or (member (car a) rfields) (not (integerp (cdr a))))) asm))
           (pure (guest-readers isa :extra extra-readers))
           (w0 (let ((*pure-fns* pure))
                 (latest-writes (guest-writes insn asm :static-pc t))))
           (gpr-w (or (gpr-slot-width insn) 64))
           (op-kind (infer-definsn-op-kind (insn-name insn)))
           (flag-writes nil)
           (reg-writes nil)
           (consumer-kind nil)
           (cond-expr nil)
           (select-true nil)
           (select-false nil)
           (carry-flag nil)
           (carry-write nil)
           (fields (loop for f in (insn-fields insn)
                         unless (or (member (first f) rfields) (assoc (first f) field-subs))
                           collect (cons (first f) (third f)))))
      (multiple-value-bind (reads writes clobbers)
          (insn-liveness-info isa insn :assume asm :static-flags static-flags
                              :extra-readers extra-readers :include-fielded t)
        (dolist (p w0)
          (let* ((raw-place (car p))
                 (raw-val (cdr p))
                 (place (if (and (consp raw-place) (eq (car raw-place) :place))
                            (second raw-place)
                            raw-place)))
            (cond
              ((eq raw-place :unsupported) nil)
              ((and (consp place) (member (car place) '(:rf :flag))
                    (member (second place) scratch :test #'core::same-name-p))
               nil)
              ((and (consp raw-place) (eq (car raw-place) :effect)
                    (not (member (second raw-place) '(mem-write wmem-write smem-write))))
               nil)
              (t
               (let* ((sub-val (if field-subs (sublis field-subs raw-val) raw-val))
                      (val (fold-static-flags isa (simp sub-val) static-flags bmap)))
                 (cond
                   ;; Control write (branch)
                   ((or (member place ctrl-places :test #'equal)
                        (and (consp place) (eq (car place) :slot) (eq (liveness-sym (second place)) 'npc)))
                    (multiple-value-bind (c th el) (extract-if-cond val)
                      (declare (ignore th el))
                      (when (and c (expr-contains-flag-p c))
                        (setq consumer-kind :branch cond-expr c))))
                   ;; Memory store
                   ((and (consp raw-place) (eq (car raw-place) :effect))
                    nil)
                   ;; Individual flag write
                   ((and (consp place) (eq (car place) :flag))
                    (let ((atoms (canonicalize-flag-place isa place bmap)))
                      (when (= (length atoms) 1)
                        (push (cons (first atoms) val) flag-writes))))
                   ;; Whole flag register write (DPB chain or logior/ash)
                   ((and (consp place) (eq (car place) :rf) (null (cddr place))
                         (assoc (liveness-sym (second place)) bmap))
                    (let* ((rsym (liveness-sym (second place)))
                           (dpb-vals (dissect-flag-dpb-values isa rsym val bmap))
                           (or-vals (or dpb-vals (dissect-flag-or-expr isa rsym val bmap))))
                      (dolist (fv or-vals)
                        (push fv flag-writes))))
                   ;; Register write
                   (t
                    (let ((atoms (canonicalize-place isa raw-place bmap)))
                      (when (= (length atoms) 1)
                        (push (cons (first atoms) val) reg-writes)
                        (multiple-value-bind (c th el) (extract-if-cond val)
                          (cond
                            ((and c (expr-contains-flag-p c) (eql th 1) (eql el 0))
                             (setq consumer-kind :setcc cond-expr c))
                            ((and c (expr-contains-flag-p c))
                             (setq consumer-kind :cmov cond-expr c
                                   select-true th select-false el))
                            (t
                             (let ((fas (expr-flag-atoms val)))
                               (when (and (= (length fas) 1)
                                          (member op-kind '(:adc :sbc)))
                                 (setq consumer-kind :carry-op
                                       carry-flag (first fas)
                                       carry-write (cons (first atoms) val))))))))))))))))
        (setq flag-writes (nreverse flag-writes)
              reg-writes (nreverse reg-writes))
        ;; Infer operands & width for candidate generation
        (let* ((all-exprs (append (mapcar #'cdr flag-writes) (mapcar #'cdr reg-writes)))
               (op-width (or (loop for e in all-exprs
                                   thereis (cond ((and (consp e) (eq (car e) 'wrap) (integerp (second e))) (second e))
                                                 ((and (consp e) (member (car e) '(carry-out borrow-out add-overflow sub-overflow))
                                                       (integerp (second e)))
                                                  (second e))
                                                 ((and (consp e) (eq (car e) 'bit-at) (integerp (third e)))
                                                  (1+ (third e)))
                                                 (t nil)))
                             gpr-w))
               (rleaves (remove-duplicates (loop for e in all-exprs append (expr-reg-leaves e)) :test #'equal))
               (fleaves (remove-duplicates (loop for e in all-exprs append (expr-field-symbols e fields)) :test #'eq))
               (in-operands (append rleaves fleaves))
               (lhs (first in-operands))
               (rhs (second in-operands))
               (primary-res (and reg-writes (cdr (first reg-writes))))
               ;; Detect carry-not-borrow convention (e.g. 6502/A64: CMP sets C=(>= a b), SBC uses (- 1 C))
               (borrow-inv (some (lambda (fw)
                                   (let ((v (cdr fw)))
                                     (and (member (flag-atom-name (car fw)) '(c cf))
                                          (or (mentions-p v '(>=))
                                              (and (consp v) (eq (car v) '-) (eql (second v) 1)
                                                   (mentions-p (third v) '(borrow-out)))))))
                                 flag-writes)))
          (list :op (or op-label (insn-name insn))
                :isa isa
                :op-kind op-kind
                :width op-width
                :reg-width gpr-w
                :reads reads
                :writes writes
                :clobbers clobbers
                :flag-writes flag-writes
                :reg-writes reg-writes
                :lhs lhs
                :rhs rhs
                :result primary-res
                :operands (mapcar (lambda (x) (cons x x)) in-operands)
                :fields fields
                :consumer-kind consumer-kind
                :cond-expr cond-expr
                :select-true select-true
                :select-false select-false
                :carry-flag carry-flag
                :carry-write carry-write
                :borrow-inverted borrow-inv
                :base-insns (if (or (member op-kind '(:cmp :clc :sec))
                                    (eq consumer-kind :branch))
                                0 1))))))

  (defun extract-step-semantics (isa step &key static-flags extra-readers)
    "Normalize one guest block STEP into a uniform semantic plist.
     STEP may be:
       - a plist (:form x86-form-name [:regs ...] [:same-reg t] [:imm ...] [:op label])
       - a plist (:op label :reads ... :writes ... :flag-writes ... ...) (abstract / Z80)
       - a symbol naming a DEFINSN instruction in ISA or a DEFX86 form
       - an INSN-INFO struct
       - (insn-or-name . assume-alist)"
    (cond
      ((and (consp step) (keywordp (car step)) (getf step :form))
       (let ((f (find-x86-form-safe (getf step :form))))
         (unless f (error "flagfuse: unknown x86 form ~S" (getf step :form)))
         (extract-x86-step-semantics f
                                     :regs (getf step :regs)
                                     :same-reg (getf step :same-reg)
                                     :imm-val (getf step :imm)
                                     :op-label (getf step :op))))
      ((and (consp step) (keywordp (car step)))
       ;; Already an explicit descriptor plist: fill sensible defaults
       (let ((w (getf step :writes)))
         (append step
                 (unless (member :clobbers step) (list :clobbers w))
                 (unless (member :reg-width step) (list :reg-width (or (getf step :width) 64)))
                 (unless (member :base-insns step)
                   (list :base-insns (if (or (member (getf step :op-kind) '(:cmp :test :clc :sec))
                                             (eq (getf step :consumer-kind) :branch))
                                         0 1))))))
      ((and (consp step) (not (keywordp (car step))))
       (let* ((head (car step))
              (insn (if (symbolp head) (find-insn isa head) head)))
         (extract-definsn-step-semantics isa insn :assume (cdr step)
                                         :static-flags static-flags
                                         :extra-readers extra-readers)))
      (t
       (let ((insn (and isa (symbolp step) (find-insn isa step))))
         (cond
           (insn
            (extract-definsn-step-semantics isa insn :static-flags static-flags
                                            :extra-readers extra-readers))
           ((and (not (symbolp step)) (typep step 'insn-info))
            (extract-definsn-step-semantics isa step :static-flags static-flags
                                            :extra-readers extra-readers))
           ((and (symbolp step) (find-x86-form-safe step))
            (extract-x86-step-semantics (find-x86-form-safe step)))
           (t
            (error "flagfuse: cannot resolve step ~S in ISA ~S" step isa)))))))

  (defun extract-block-semantics (isa steps &key (exit-live :all) static-flags extra-readers)
    "Extract semantics for every step in STEPS and attach backward liveness from
     BLOCK-LIVENESS (src/isel/liveness.lisp). Returns (values sem-steps liveness)."
    (let* ((sems (mapcar (lambda (st)
                           (extract-step-semantics isa st
                                                   :static-flags static-flags
                                                   :extra-readers extra-readers))
                         steps))
           (live-steps (mapcar (lambda (s)
                                 (list :op (getf s :op)
                                       :reads (getf s :reads)
                                       :writes (getf s :writes)
                                       :clobbers (getf s :clobbers)))
                               sems))
           (liveness (block-liveness isa live-steps
                                     :exit-live exit-live
                                     :static-flags static-flags
                                     :extra-readers extra-readers)))
      (values sems liveness)))

  ;;; ============================================================================
  ;;; Part 3: Producer-Reader Flag Fusion & Carry-Chain Fusion (SAT-Proved)
  ;;; ============================================================================

  (defun subst-flag-exprs (expr flag-writes)
    "Substitute producer's FLAG-WRITES alist (((:flag R f) . expr) ...) into EXPR,
     matching canonical cross-package flag atoms."
    (cond ((atom expr) expr)
          ((eq (car expr) 'quote) expr)
          ((eq (car expr) :flag)
           (let ((hit (assoc (canon-flag-atom expr) flag-writes :test #'equal)))
             (if hit (cdr hit) expr)))
          (t (cons (car expr) (mapcar (lambda (sub) (subst-flag-exprs sub flag-writes)) (cdr expr))))))

  (defun normalize-bool-expr (expr)
    "Normalize a boolean predicate expression into (b2i pred) for SAT equivalence."
    (cond ((and (consp expr) (eq (car expr) 'b2i)) expr)
          ((and (consp expr) (eq (car expr) 'if) (= (length expr) 4)
                (eql (third expr) 1) (eql (fourth expr) 0))
           `(b2i ,(second expr)))
          (t `(b2i ,expr))))

  (defun flag-fusion-candidates (w lhs rhs &optional res)
    "Universal ordered list of (kind . canonical-predicate-expr) candidates at width W
     over producer operands LHS, RHS and optional result RES. Ordered simplest-first
     so the SAT-verified matcher always selects the cleanest canonical form."
    (let* ((ua (and lhs `(wrap ,w ,lhs)))
           (ub (and rhs `(wrap ,w ,rhs)))
           (sa (and ua `(sext ,w ,ua)))
           (sb (and ub `(sext ,w ,ub)))
           (ur (and res `(wrap ,w ,res)))
           (sr (and ur `(sext ,w ,ur)))
           (same-op (and lhs rhs (equal lhs rhs)))
           (out nil))
      (flet ((add (kind pred) (push (cons kind pred) out)))
        ;; 1. Simplest zero/sign tests on result or self-operand (e.g. TEST a,a; JZ -> (= a 0))
        (when ur
          (add :res-eq0 `(= ,ur 0))
          (add :res-ne0 `(/= ,ur 0))
          (add :res-lt0 `(< ,sr 0))
          (add :res-ge0 `(>= ,sr 0)))
        (when (and ua (or same-op (null ub)))
          (add :self-eq0 `(= ,ua 0))
          (add :self-ne0 `(/= ,ua 0))
          (add :self-lt0 `(< ,sa 0))
          (add :self-ge0 `(>= ,sa 0)))
        ;; 2. Direct binary equality and signed/unsigned comparisons
        (when (and ua ub (not same-op))
          (add :eq `(= ,ua ,ub))
          (add :ne `(/= ,ua ,ub))
          (add :slt `(< ,sa ,sb))
          (add :sge `(>= ,sa ,sb))
          (add :sle `(<= ,sa ,sb))
          (add :sgt `(> ,sa ,sb))
          (add :ult `(< ,ua ,ub))
          (add :uge `(>= ,ua ,ub))
          (add :ule `(<= ,ua ,ub))
          (add :ugt `(> ,ua ,ub))
          ;; 3. Bitwise AND test predicates (TEST a, b; JZ/JNZ/JS/JNS)
          (let ((ab `(logand ,ua ,ub)))
            (add :and-eq0 `(= ,ab 0))
            (add :and-ne0 `(/= ,ab 0))
            (add :and-lt0 `(< (sext ,w ,ab) 0))
            (add :and-ge0 `(>= (sext ,w ,ab) 0)))
          ;; 4. Direct carry / borrow / overflow predicates
          (add :carry1 `(= (carry-out ,w ,ua ,ub) 1))
          (add :carry0 `(= (carry-out ,w ,ua ,ub) 0))
          (add :borrow1 `(= (borrow-out ,w ,ua ,ub) 1))
          (add :borrow0 `(= (borrow-out ,w ,ua ,ub) 0))
          (add :add-ov1 `(= (add-overflow ,w ,ua ,ub) 1))
          (add :add-ov0 `(= (add-overflow ,w ,ua ,ub) 0))
          (add :sub-ov1 `(= (sub-overflow ,w ,ua ,ub) 1))
          (add :sub-ov0 `(= (sub-overflow ,w ,ua ,ub) 0)))
        ;; 5. Constant predicates (e.g. TEST; JC -> false, CLC; BCC -> true)
        (add :const-true '(= 0 0))
        (add :const-false '(= 0 1)))
      (nreverse out)))

  (defun collect-proof-leaves (expr fields)
    "Collect unique (:reg ...) and field-symbol leaves in EXPR for quick sample filtering."
    (let ((regs (expr-reg-leaves expr))
          (fs (expr-field-symbols expr fields)))
      (append regs fs)))

  (defun quick-sample-vals (w)
    "Small deterministic set of corner values for fast candidate pre-filtering at width W."
    (let* ((mask (1- (ash 1 w)))
           (sign (ash 1 (1- w)))
           (smax (1- sign)))
      (remove-duplicates (list 0 1 2 smax sign (1+ sign) (logand (- mask 1) mask) mask))))

  (defun eval-sample-expr (expr env)
    "Evaluate core expression EXPR with leaf bindings ENV (alist leaf -> int)."
    (labels ((subst-leaves (x)
               (let ((hit (assoc x env :test #'equal)))
                 (cond (hit (cdr hit))
                       ((atom x) x)
                       ((eq (car x) 'quote) x)
                       (t (cons (car x) (mapcar #'subst-leaves (cdr x))))))))
      (let ((form (subst-leaves expr)))
        (eval form))))

  (defun candidate-agrees-samples-p (composed-b2i cand-b2i leaves w)
    "Fast pre-filter on corner samples before invoking SAT PROVE-SAME.
     If evaluation cannot run (e.g. symbolic memory or unsupported leaf), returns T
     so SAT decides authoritatively."
    (when (> (length leaves) 3) (return-from candidate-agrees-samples-p t))
    (when (or (mentions-p composed-b2i '(mem-read wmem-read smem-read :slot :rf :flag undefined))
              (mentions-p cand-b2i '(mem-read wmem-read smem-read :slot :rf :flag undefined)))
      (return-from candidate-agrees-samples-p t))
    (let ((vals (quick-sample-vals (min w 16))))
      (labels ((check (rem env)
                 (if (null rem)
                     (eql (eval-sample-expr composed-b2i env)
                          (eval-sample-expr cand-b2i env))
                     (every (lambda (v) (check (cdr rem) (cons (cons (car rem) v) env))) vals))))
        (check leaves nil))))

  (defun prove-flag-expr-same (guest-expr fused-expr &key fields (reg-width 64) isa)
    "Prove bit-exact equivalence of GUEST-EXPR and FUSED-EXPR via SAT PROVE-SAME."
    (prove-same guest-expr fused-expr
                :fields fields
                :reg-width reg-width
                :isa isa))

  (defun fuse-flag-predicate (producer consumer &key (verify t))
    "Symbolically compose PRODUCER's flag writes into CONSUMER's predicate condition,
     discover the simplest canonical fused predicate, and SAT-prove equivalence.
     Returns a fused-predicate plist (:kind :pred :composed :canonical :proved :proof)
     or NIL if no fusion applies."
    (let* ((cond-expr (getf consumer :cond-expr))
           (fwrites (getf producer :flag-writes)))
      (when (and cond-expr fwrites)
        (let* ((composed (simp (subst-flag-exprs cond-expr fwrites)))
               (w (or (getf producer :width) 64))
               (reg-w (or (getf producer :reg-width) 64))
               (isa (or (getf producer :isa) (getf consumer :isa)))
               (fields (append (getf producer :fields) (getf consumer :fields)))
               (lhs (getf producer :lhs))
               (rhs (getf producer :rhs))
               (res (getf producer :result))
               (composed-b2i (normalize-bool-expr composed))
               (leaves (collect-proof-leaves composed-b2i fields)))
          ;; Only fuse when every flag read by CONSUMER is supplied by PRODUCER's flag writes!
          ;; (PRODUCER's own result expression may still mention its own carry-in flag, e.g. ADC; JNZ,
          ;;  which PROVE-SAME blasts identically on both sides via *PROVE-ISA*.)
          (when (every (lambda (fa) (assoc fa fwrites :test #'equal)) (expr-flag-atoms cond-expr))
            (dolist (cand (flag-fusion-candidates w lhs rhs res) nil)
              (let* ((ckind (car cand))
                     (cpred (cdr cand))
                     (cand-b2i (normalize-bool-expr cpred)))
                (when (candidate-agrees-samples-p composed-b2i cand-b2i leaves w)
                  (let ((proof (if verify
                                   (prove-flag-expr-same composed-b2i cand-b2i
                                                         :fields fields :reg-width reg-w :isa isa)
                                   '(:proved))))
                    (when (eq (car proof) :proved)
                      (return (list :fusion-kind (ecase (getf consumer :consumer-kind)
                                                   (:branch :fused-branch)
                                                   (:setcc :fused-setcc)
                                                   (:cmov :fused-cmov))
                                    :pred-kind ckind
                                    :width w
                                    :lhs lhs
                                    :rhs rhs
                                    :result res
                                    :composed composed-b2i
                                    :canonical cand-b2i
                                    :pred cpred
                                    :proved (eq (car proof) :proved)
                                    :proof proof))))))))))))

  (defun fuse-carry-chain (producer consumer host &key (verify t))
    "Fuse a carry/borrow producer P (ADD, SUB, CLC, SEC, ADC, SBB, ADDS, SUBS...)
     with a carry-in consumer C (ADC, SBB, SBC, ADCS, SBCS...).
     Selects constant-carry fold, native hardware carry chain (e.g. PPU ADDC/ADDE
     or SUBFC/SUBFE for 64-bit; A64 ADDS/ADCS or SUBS/SBCS for 32/64-bit), or
     software carry chain (e.g. RV64 ADD+SLTU+ADD, PPU 32-bit ADD+SRDI+ADD,
     CDC 6600 8-bit IX+AX+IX) purely from HOST's declarative :hw-carry-widths,
     and SAT-proves bit-exact equivalence of the host carry lowering against the
     composed guest semantics!"
    (let* ((cflag (getf consumer :carry-flag))
           (cwrite (getf consumer :carry-write))
           (fwrites (getf producer :flag-writes))
           (cprod (and cflag (assoc cflag fwrites :test #'equal))))
      (when (and cprod cwrite)
        (let* ((c-expr (cdr cprod))
               (raw-hi (cdr cwrite))
               (composed-hi (simp (subst-flag-exprs raw-hi (list cprod))))
               (w (or (getf consumer :width) (getf producer :width) 64))
               (reg-w (or (getf consumer :reg-width) (getf producer :reg-width) 64))
               (isa (or (getf consumer :isa) (getf producer :isa)))
               (fields (append (getf producer :fields) (getf consumer :fields)))
               (op-c (getf consumer :op-kind))
               (op-p (getf producer :op-kind))
               (hi-a (getf consumer :lhs))
               (hi-b (getf consumer :rhs))
               (lo-a (getf producer :lhs))
               (lo-b (getf producer :rhs))
               (hw-p (member w (getf host :hw-carry-widths)))
               (lops (getf host :lower-ops)))
          (cond
            ;; Case 1: Constant carry producer (CLC; ADC -> plain ADD; SEC; SBC -> plain SUB)
            ((integerp c-expr)
             (let* ((simp-expr (cond
                                 ((and (= c-expr 0) (eq op-c :adc) hi-a hi-b)
                                  `(wrap ,w (+ ,hi-a ,hi-b)))
                                 ((and (= c-expr 1) (eq op-c :sbc) (getf consumer :borrow-inverted) hi-a hi-b)
                                  `(wrap ,w (- ,hi-a ,hi-b)))
                                 ((and (= c-expr 0) (eq op-c :sbb) hi-a hi-b)
                                  `(wrap ,w (- ,hi-a ,hi-b)))
                                 (t composed-hi)))
                    (proof (if verify
                               (prove-flag-expr-same composed-hi simp-expr
                                                     :fields fields :reg-width reg-w :isa isa)
                               '(:proved))))
               (when (eq (car proof) :proved)
                 (list :fusion-kind :fused-const-carry
                       :width w
                       :const-carry c-expr
                       :composed composed-hi
                       :canonical simp-expr
                       :host-ops (list (if (member op-c '(:sbc :sbb))
                                           (or (cdr (assoc :sub-plain lops)) 'sub)
                                           (or (cdr (assoc :add-plain lops)) 'add)))
                       :extra-cost (or (cdr (assoc :const-carry-extra (getf host :fused-costs))) 0)
                       :eliminates-producer t
                       :proved t
                       :proof proof))))
            ;; Case 2: Binary carry/borrow chain (ADD+ADC, SUB+SBB, ADC+ADC, ADDS+ADCS)
            ((and lo-a lo-b hi-a hi-b)
             (let* ((is-sub (or (eq op-c :sbb) (eq op-c :sbc) (eq op-p :sub)))
                    (lo-cin (or (getf producer :carry-flag) 0))
                    ;; Express the exact host carry-chain semantics in core vocabulary for SAT proof!
                    ;; For hardware carry-sub (PPU subfc/subfe, A64 subs/sbcs):
                    ;;   hw-ca = (carry-out w (lognot lo-b) lo-a 1)  [= 1 - borrow(lo-a, lo-b)]
                    ;;   hi    = (wrap w (+ (lognot hi-b) hi-a hw-ca)) [= hi-a - hi-b - borrow]
                    ;; For hardware carry-add (PPU addc/adde, A64 adds/adcs):
                    ;;   hw-ca = (carry-out w lo-a lo-b lo-cin)
                    ;;   hi    = (wrap w (+ hi-a hi-b hw-ca))
                    ;; For software carry-add:
                    ;;   on wider host (w < gpr-w, e.g. 32-bit on 64-bit PPU or 8-bit on 60-bit CDC 6600):
                    ;;     carry = (ash (+ (wrap w lo-a) (wrap w lo-b) lo-cin) (- w))
                    ;;   on same-width host (e.g. 64-bit on RV64):
                    ;;     carry = (b2i (< (wrap w (+ lo-a lo-b)) (wrap w lo-a))) (when lo-cin=0)
                    (gpr-w (getf host :gpr-width))
                    (host-hi-expr
                      (cond
                        ((and hw-p (not is-sub))
                         `(wrap ,w (+ ,hi-a ,hi-b (carry-out ,w ,lo-a ,lo-b ,lo-cin))))
                        ((and hw-p is-sub (eql lo-cin 0))
                         `(wrap ,w (+ (lognot ,hi-b) ,hi-a (carry-out ,w (lognot ,lo-b) ,lo-a 1))))
                        ((and (not is-sub) (< w gpr-w))
                         (if (eql lo-cin 0)
                             `(wrap ,w (+ ,hi-a ,hi-b (ash (+ (wrap ,w ,lo-a) (wrap ,w ,lo-b)) ,(- w))))
                             `(wrap ,w (+ ,hi-a ,hi-b (ash (+ (wrap ,w ,lo-a) (wrap ,w ,lo-b) ,lo-cin) ,(- w))))))
                        ((and (not is-sub) (eql lo-cin 0))
                         `(wrap ,w (+ ,hi-a ,hi-b (b2i (< (wrap ,w (+ ,lo-a ,lo-b)) (wrap ,w ,lo-a))))))
                        ((not is-sub)
                         `(wrap ,w (+ ,hi-a ,hi-b (carry-out ,w ,lo-a ,lo-b ,lo-cin))))
                        ((eql lo-cin 0)
                         `(wrap ,w (- ,hi-a ,hi-b (b2i (< (wrap ,w ,lo-a) (wrap ,w ,lo-b))))))
                        (t
                         `(wrap ,w (- ,hi-a ,hi-b (borrow-out ,w ,lo-a ,lo-b ,lo-cin))))))
                    (host-ops
                      (cond
                        ((and hw-p (not is-sub))
                         (list (or (cdr (assoc :carry-add-lo lops)) 'addc)
                               (or (cdr (assoc :carry-add-hi lops)) 'adde)))
                        ((and hw-p is-sub)
                         (list (or (cdr (assoc :carry-sub-lo lops)) 'subfc)
                               (or (cdr (assoc :carry-sub-hi lops)) 'subfe)))
                        (t
                         (list (or (cdr (assoc :sw-carry-lo lops)) 'add)
                               (or (cdr (assoc :sw-carry-extract lops)) 'sltu)
                               (or (cdr (assoc :sw-carry-hi lops)) 'add)
                               (or (cdr (assoc :add-plain lops)) 'add)))))
                    (proof (if verify
                               (prove-flag-expr-same composed-hi host-hi-expr
                                                     :fields fields :reg-width reg-w :isa isa)
                               '(:proved))))
                (when (eq (car proof) :proved)
                  (let* ((hname (getf host :name))
                         (derived-ch (and hw-p (fboundp 'host-carry-chains)
                                          (find-if (lambda (ch)
                                                     (and (eq (getf ch :kind) (if is-sub :sub :add))
                                                          (= (getf ch :width) w)
                                                          (not (getf ch :chained-in))))
                                                   (host-carry-chains hname)))))
                    (list :fusion-kind (if hw-p :fused-hw-carry-chain :fused-sw-carry-chain)
                          :width w
                          :is-sub is-sub
                          :composed composed-hi
                          :canonical host-hi-expr
                          :host-ops host-ops
                          :derived-chain (when derived-ch
                                           (list (getf derived-ch :lo-op) (getf derived-ch :hi-op)))
                          :extra-cost (host-fused-op-cost host :carry-chain w)
                          :eliminates-producer nil
                          :proved t
                          :proof proof)))))
            (t nil))))))

  ;;; ============================================================================
  ;;; Part 4: Lazy Flag Representation, Deferred Formulas & SAT Verification
  ;;; ============================================================================

  (defun make-lazy-flag-state (&key mode op-kind width lhs rhs (cin 0) result borrow-inverted)
    "Construct a deferred lazy flag state:
       MODE: :lazy-res (keeps RESULT only; sufficient for ZF/SF/PF/N/Z)
             :lazy-op  (keeps (op-kind, width, lhs, rhs, cin); sufficient for ALL flags)"
    (list :mode mode
          :op-kind op-kind
          :width width
          :lhs lhs
          :rhs rhs
          :cin cin
          :result result
          :borrow-inverted borrow-inverted))

  (defun result-only-flag-p (flag-atom)
    "True when FLAG-ATOM depends solely on the operation result (ZF/Z, SF/N, PF)."
    (member (flag-atom-name flag-atom) '(zf z sf n pf) :test #'core::same-name-p))

  (defun lazy-state-result-expr (state)
    "Compute or return the W-bit result expression of lazy STATE."
    (or (getf state :result)
        (let ((op (getf state :op-kind))
              (w (getf state :width))
              (a (getf state :lhs))
              (b (getf state :rhs))
              (c (or (getf state :cin) 0)))
          (ecase op
            (:add `(wrap ,w (+ ,a ,b)))
            (:adc `(wrap ,w (+ ,a ,b ,c)))
            ((:sub :cmp) `(wrap ,w (- ,a ,b)))
            (:sbb `(wrap ,w (- ,a (+ ,b ,c))))
            (:sbc `(wrap ,w (- ,a ,b (- 1 ,c))))
            ((:and :test) `(wrap ,w (logand ,a ,b)))
            (:or `(wrap ,w (logior ,a ,b)))
            (:xor `(wrap ,w (logxor ,a ,b)))
            (:inc `(wrap ,w (+ ,a 1)))
            (:dec `(wrap ,w (- ,a 1)))
            (:mov-nz `(wrap ,w ,a))))))

  (defun lazy-flag-formula (state query)
    "Return the bit-exact core-vocabulary expression (0/1 integer) for QUERY
     materialised on demand from lazy flag STATE.
     QUERY may be:
       - individual flag keyword/symbol: :zf/:z, :sf/:n, :cf/:c, :of/:v, :pf, :af
       - a (:flag R f) atom
       - compound relational predicate: :e, :ne, :l, :ge, :le, :g, :b, :ae, :be, :a"
    (let* ((q (if (and (consp query) (eq (car query) :flag))
                  (intern (symbol-name (third query)) :keyword)
                  (intern (symbol-name query) :keyword)))
           (op (getf state :op-kind))
           (w (getf state :width))
           (a (getf state :lhs))
           (b (getf state :rhs))
           (c (or (getf state :cin) 0))
           (inv (getf state :borrow-inverted))
           (res (lazy-state-result-expr state))
           (ua (and a `(wrap ,w ,a)))
           (ub (and b `(wrap ,w ,b)))
           (sa (and ua `(sext ,w ,ua)))
           (sb (and ub `(sext ,w ,ub))))
      (case q
        ((:zf :z)
         (if (and (member op '(:cmp :sub)) ua ub)
             `(b2i (= ,ua ,ub))
             `(b2i (= (wrap ,w ,res) 0))))
        ((:sf :n)
         `(bit-at (wrap ,w ,res) ,(1- w)))
        (:pf
         `(even-parity 8 (wrap 8 ,res)))
        ((:cf :c)
         (case op
           (:add `(carry-out ,w ,a ,b))
           (:adc `(carry-out ,w ,a ,b ,c))
           ((:sub :cmp)
            (if inv
                `(b2i (>= ,ua ,ub))
                `(borrow-out ,w ,a ,b)))
           (:sbb `(borrow-out ,w ,a ,b ,c))
           (:sbc `(- 1 (borrow-out ,w ,a ,b (- 1 ,c))))
           ((:and :or :xor :test) 0)
           (:clc 0)
           (:sec 1)
           (t (error "flagfuse: no lazy CF formula for op ~S" op))))
        ((:of :v)
         (case op
           (:add `(add-overflow ,w ,a ,b))
           (:adc `(add-overflow ,w ,a ,b ,c))
           (:inc `(add-overflow ,w ,a 1))
           ((:sub :cmp) `(sub-overflow ,w ,a ,b))
           (:sbb `(sub-overflow ,w ,a ,b ,c))
           (:sbc `(sub-overflow ,w ,a ,b (- 1 ,c)))
           (:dec `(sub-overflow ,w ,a 1))
           ((:and :or :xor :test) 0)
           (t (error "flagfuse: no lazy OF formula for op ~S" op))))
        (:af
         (case op
           (:add `(carry-out 4 ,a ,b))
           (:adc `(carry-out 4 ,a ,b ,c))
           (:inc `(carry-out 4 ,a 1))
           ((:sub :cmp) `(borrow-out 4 ,a ,b))
           (:sbb `(borrow-out 4 ,a ,b ,c))
           (:dec `(borrow-out 4 ,a 1))
           (t (error "flagfuse: no lazy AF formula for op ~S" op))))
        ;; Compound relational predicates directly from lazy operands (no SF/OF/CF materialisation!)
        (:e  (if (and (member op '(:cmp :sub)) ua ub) `(b2i (= ,ua ,ub)) `(b2i (= (wrap ,w ,res) 0))))
        (:ne (if (and (member op '(:cmp :sub)) ua ub) `(b2i (/= ,ua ,ub)) `(b2i (/= (wrap ,w ,res) 0))))
        (:l  (cond ((and (member op '(:cmp :sub)) sa sb) `(b2i (< ,sa ,sb)))
                   ((member op '(:and :or :xor :test)) `(bit-at (wrap ,w ,res) ,(1- w)))
                   (t `(b2i (/= ,(lazy-flag-formula state :sf) ,(lazy-flag-formula state :of))))))
        (:ge (cond ((and (member op '(:cmp :sub)) sa sb) `(b2i (>= ,sa ,sb)))
                   ((member op '(:and :or :xor :test)) `(logxor 1 (bit-at (wrap ,w ,res) ,(1- w))))
                   (t `(b2i (= ,(lazy-flag-formula state :sf) ,(lazy-flag-formula state :of))))))
        (:le (cond ((and (member op '(:cmp :sub)) sa sb) `(b2i (<= ,sa ,sb)))
                   (t `(b2i (or (= ,(lazy-flag-formula state :zf) 1)
                                (/= ,(lazy-flag-formula state :sf) ,(lazy-flag-formula state :of)))))))
        (:g  (cond ((and (member op '(:cmp :sub)) sa sb) `(b2i (> ,sa ,sb)))
                   (t `(b2i (and (= ,(lazy-flag-formula state :zf) 0)
                                 (= ,(lazy-flag-formula state :sf) ,(lazy-flag-formula state :of)))))))
        (:b  (cond ((and (member op '(:cmp :sub)) ua ub) `(b2i (< ,ua ,ub)))
                   (t `(b2i (= ,(lazy-flag-formula state :cf) 1)))))
        (:ae (cond ((and (member op '(:cmp :sub)) ua ub) `(b2i (>= ,ua ,ub)))
                   (t `(b2i (= ,(lazy-flag-formula state :cf) 0)))))
        (:be (cond ((and (member op '(:cmp :sub)) ua ub) `(b2i (<= ,ua ,ub)))
                   (t `(b2i (or (= ,(lazy-flag-formula state :cf) 1)
                                (= ,(lazy-flag-formula state :zf) 1))))))
        (:a  (cond ((and (member op '(:cmp :sub)) ua ub) `(b2i (> ,ua ,ub)))
                   (t `(b2i (and (= ,(lazy-flag-formula state :cf) 0)
                                 (= ,(lazy-flag-formula state :zf) 0))))))
        (t (error "flagfuse: unknown lazy flag query ~S" query)))))

  (defun step-lazy-state (step &optional (mode :lazy-op))
    "Build the lazy flag state descriptor from an extracted guest STEP."
    (let* ((op-kind (getf step :op-kind))
           (w (getf step :width))
           (lhs (getf step :lhs))
           (rhs (getf step :rhs))
           (res (getf step :result))
           (cin (or (getf step :carry-flag) 0)))
      (make-lazy-flag-state
       :mode mode
       :op-kind op-kind
       :width w
       :lhs lhs
       :rhs rhs
       :cin cin
       :result res
       :borrow-inverted (getf step :borrow-inverted))))

  (defun guest-compound-flag-expr (fwrites query)
    "Build the architectural flag-bit boolean expression for compound QUERY from
     FWRITES (((:flag R f) . expr) ...), as defined by x86/6502/A64 condition semantics."
    (flet ((fval (names)
             (let ((hit (find-if (lambda (fw)
                                   (member (flag-atom-name (car fw)) names :test #'core::same-name-p))
                                 fwrites)))
               (and hit (cdr hit)))))
      (let ((zf (fval '(zf z)))
            (sf (fval '(sf n)))
            (cf (fval '(cf c)))
            (of (fval '(of v)))
            (pf (fval '(pf)))
            (af (fval '(af))))
        (case query
          ((:zf :z) zf)
          ((:sf :n) sf)
          ((:cf :c) cf)
          ((:of :v) of)
          (:pf pf)
          (:af af)
          (:e  (and zf `(b2i (= ,zf 1))))
          (:ne (and zf `(b2i (= ,zf 0))))
          (:l  (and sf of `(b2i (/= ,sf ,of))))
          (:ge (and sf of `(b2i (= ,sf ,of))))
          (:le (and zf sf of `(b2i (or (= ,zf 1) (/= ,sf ,of)))))
          (:g  (and zf sf of `(b2i (and (= ,zf 0) (= ,sf ,of)))))
          (:b  (and cf `(b2i (= ,cf 1))))
          (:ae (and cf `(b2i (= ,cf 0))))
          (:be (and cf zf `(b2i (or (= ,cf 1) (= ,zf 1)))))
          (:a  (and cf zf `(b2i (and (= ,cf 0) (= ,zf 0)))))))))

  (defun prove-lazy-flag-formula (step query)
    "SAT-prove that LAZY-FLAG-FORMULA for QUERY matches STEP's exact extracted
     ISA semantics (individual flag write or compound condition over flag writes).
     Returns (values proved-p proof-result lazy-expr guest-expr)."
    (let* ((fwrites (getf step :flag-writes))
           (guest-expr (guest-compound-flag-expr fwrites query))
           (state (step-lazy-state step :lazy-op))
           (lazy-expr (lazy-flag-formula state query)))
      (unless guest-expr
        (return-from prove-lazy-flag-formula (values nil '(:missing-flag) lazy-expr nil)))
      ;; Wrap single-bit flags cleanly in (b2i (= x 1)) if needed so both are 0/1 ints
      (let* ((r (prove-flag-expr-same guest-expr lazy-expr
                                      :fields (getf step :fields)
                                      :reg-width (or (getf step :reg-width) 64)
                                      :isa (getf step :isa))))
        (values (eq (car r) :proved) r lazy-expr guest-expr))))

  (defun verify-lazy-flag-suite (isa step queries &key static-flags)
    "SAT-prove every query in QUERIES for guest instruction STEP of ISA.
     Returns (values proved-count total-count details)."
    (let* ((sem (extract-step-semantics isa step :static-flags static-flags))
           (proved 0) (total 0) (details nil))
      (dolist (q queries (values proved total (nreverse details)))
        (incf total)
        (multiple-value-bind (ok proof lazy-e guest-e)
            (prove-lazy-flag-formula sem q)
          (declare (ignore lazy-e guest-e))
          (when ok (incf proved))
          (push (list :query q :proved ok :proof (car proof)) details)))))

  ;;; ============================================================================
  ;;; Part 5: Def-Use Flag Provenance & Block-Level Cost-Driven Optimiser
  ;;; ============================================================================

  (defun trace-flag-consumers (sem-steps liveness)
    "Trace per-flag def-use chains across a basic block.
     For each producer step index I that writes at least one flag bit, computes:
       :live-flags      flag bits written by I that are live in LIVE-OUT(I)
       :dead-flags      flag bits written by I that are dead in LIVE-OUT(I)
       :consumers       alist ((consumer-idx . (flag-atom ...)) ...) of downstream
                        instructions reading I's live flags before overwrite
       :escapes         list of I's flag bits live at block exit without overwrite
       :clobbered-ops   true if any intervening instruction before the last consumer
                        modifies one of I's input operands
     Handles partial flag updates (e.g. INC preserving CF from an earlier ADD)!"
    (let* ((n (length sem-steps))
           (vec-sem (coerce sem-steps 'vector))
           (vec-live (coerce liveness 'vector))
           (last-live-out (if (> n 0) (getf (aref vec-live (1- n)) :live-flags-out) nil))
           (info (make-array n :initial-element nil)))
      (dotimes (i n info)
        (let* ((st (aref vec-sem i))
               (lv (aref vec-live i))
               (f-written (remove-if-not #'flag-atom-p (getf st :writes)))
               (f-live (remove-if-not (lambda (f) (member f (getf lv :live-flags-out) :test #'equal))
                                      f-written))
               (f-dead (getf lv :dead-flag-writes))
               (active (copy-list f-live))
               (consumers nil)
               (in-regs (remove-if-not (lambda (a) (and (consp a) (eq (car a) :reg)))
                                       (getf st :reads)))
               (op-clobbered nil))
          (when f-written
            ;; Walk forward from i+1..n-1 tracking surviving bits of producer i
            (loop for j from (1+ i) below n
                  while active
                  do (let* ((sj (aref vec-sem j))
                            (rj (getf sj :reads))
                            (cj (getf sj :clobbers))
                            (wj (getf sj :writes))
                            (used (remove-if-not (lambda (f) (member f rj :test #'equal)) active)))
                       (when used
                         (push (cons j used) consumers))
                       ;; Check if producer's input regs were overwritten BEFORE a later consumer
                       (when (and (not used)
                                  (some (lambda (r) (member r wj :test #'equal)) in-regs))
                         (setq op-clobbered t))
                       ;; Kill any flags overwritten unconditionally by j
                       (setq active (set-diff-eq active cj))))
            ;; Surviving active flags that are in block exit live-out escape the block
            (let ((escapes (remove-if-not (lambda (f) (member f last-live-out :test #'equal)) active)))
              (setf (aref info i)
                    (list :index i
                          :op (getf st :op)
                          :written-flags f-written
                          :live-flags f-live
                          :dead-flags f-dead
                          :consumers (nreverse consumers)
                          :escapes escapes
                          :in-place-clobber (some (lambda (r) (member r (getf st :writes) :test #'equal))
                                                  in-regs)
                          :intervening-clobber op-clobbered))))))))

  (defun select-fused-host-ops (host fusion)
    "Select host instruction sequence and exact instruction count for a verified FUSION
     using HOST's declarative capability & cost model."
    (let* ((fkind (getf fusion :fusion-kind))
           (pkind (getf fusion :pred-kind))
           (w (getf fusion :width))
           (lops (getf host :lower-ops)))
      (ecase fkind
        (:fused-branch
         (cond
           ((member pkind '(:self-eq0 :self-ne0 :self-lt0 :self-ge0))
            (let ((c (host-fused-op-cost host :test-self-branch w)))
              (values c (if (= c 1)
                            (list (or (cdr (assoc (if (= w 32) :cmp-z32 :cmp-z64) lops))
                                      (cdr (assoc :cmp-z8 lops))
                                      'cbz))
                            (list (or (cdr (assoc (if (= w 32) :cmp-z32 :cmp-z64) lops)) 'cmpi)
                                  (or (cdr (assoc :branch-cc lops)) 'bc))))))
           ((member pkind '(:res-eq0 :res-ne0 :res-lt0 :res-ge0))
            (let ((c (host-fused-op-cost host :alu-z-branch w)))
              (values c (list (if (getf host :has-cbz-p)
                                  (or (cdr (assoc (if (= w 32) :cmp-z32 :cmp-z64) lops))
                                      (cdr (assoc :cmp-z8 lops))
                                      'cbz)
                                  (or (cdr (assoc :branch-cc lops)) 'bc))))))
           ((member pkind '(:and-eq0 :and-ne0 :and-lt0 :and-ge0))
            (values (host-fused-op-cost host :test-and-branch w)
                    (list (or (cdr (assoc :test-and lops)) 'and.)
                          (or (cdr (assoc :branch-cc lops)) 'bc))))
           ((member pkind '(:const-true :const-false))
            (values (if (eq pkind :const-true) 1 0)
                    (if (eq pkind :const-true) '(b-uncond) nil)))
           (t
            ;; General relational compare + branch (CMP/SUB + Jcc / 6502 CMP + BCC/BCS/BEQ)
            (let* ((unsigned-p (member pkind '(:ult :uge :ule :ugt :carry1 :carry0 :borrow1 :borrow0)))
                   (cmp-key (cond ((and unsigned-p (= w 32)) :cmp-u32)
                                  ((and unsigned-p (= w 64)) :cmp-u64)
                                  ((= w 32) :cmp-s32)
                                  ((= w 64) :cmp-s64)
                                  (unsigned-p :cmp-u8)
                                  (t :cmp-s8)))
                   (c (host-fused-op-cost host :cmp-branch w)))
              (values c (if (= c 1)
                            (list (or (cdr (assoc cmp-key lops)) 'bcc))
                            (list (or (cdr (assoc cmp-key lops)) 'cmp)
                                  (or (cdr (assoc :branch-cc lops)) 'bc))))))))
        (:fused-setcc
         (values (host-fused-op-cost host :cmp-setcc w)
                 (list (or (cdr (assoc :setcc lops)) 'setcc))))
        (:fused-cmov
         (values (host-fused-op-cost host :cmp-cmov w)
                 (list (or (cdr (assoc :cmov lops)) 'cmov))))
        ((:fused-hw-carry-chain :fused-sw-carry-chain :fused-const-carry)
         (values (getf fusion :extra-cost)
                 (getf fusion :host-ops))))))

  (defun producer-has-alu-result-p (step)
    "True when STEP computes a non-flag GPR result (e.g. ADD/SUB/AND/LDA), false for pure CMP/TEST/CLC."
    (not (null (getf step :reg-writes))))

  (defun step-baseline-flag-cost (host step guest-isa)
    "Cost (in host instructions) of eagerly materialising ALL flags written by STEP on HOST."
    (let ((fw (remove-if-not #'flag-atom-p (getf step :writes))))
      (loop for f in fw sum (host-eager-flag-cost host f guest-isa))))

  (defun step-live-flag-cost (host live-flags guest-isa)
    "Cost (in host instructions) of eagerly materialising LIVE-FLAGS on HOST."
    (loop for f in live-flags sum (host-eager-flag-cost host f guest-isa)))

  (defun step-consumer-baseline-cost (host step)
    "Baseline instruction cost of a flag consumer STEP when flags were already
     materialised eagerly into architectural flag slots."
    (case (getf step :consumer-kind)
      (:branch
       ;; Read 1 or 2 flag bits (e.g. SF ^ OF for JL, or ZF | (SF ^ OF) for JLE) + branch
       (let ((nf (length (remove-if-not #'flag-atom-p (getf step :reads)))))
         (+ (max 1 nf) (if (getf host :has-cmp-branch-p) 1 2))))
      (:setcc
       (max 1 (length (remove-if-not #'flag-atom-p (getf step :reads)))))
      (:cmov
       (+ (max 1 (length (remove-if-not #'flag-atom-p (getf step :reads)))) 2))
      (:carry-op 2) ; read carry bit + add carry
      (t 0)))

  (defun optimize-block-flags (guest-isa steps host &key (exit-live :all) static-flags
                                         extra-readers (verify t) (lazy-exit-p t))
    "Universal block-level Gap 3 flag optimiser (Lazy Flags + Producer-Reader Fusion).
     Integrates:
       1. Semantic extraction from DEFINSN / DEFX86 / descriptors (EXTRACT-BLOCK-SEMANTICS);
       2. Backward per-flag-bit liveness (BLOCK-LIVENESS, src/isel/liveness.lisp);
       3. Single-consumer producer-reader fusion (FUSE-FLAG-PREDICATE, FUSE-CARRY-CHAIN)
          with mandatory SAT verification (PROVE-SAME);
       4. Cost-driven lazy flag deferral (:lazy-res vs :lazy-op vs :eager) for multi-consumer
          and escaping flags, with SAT verification of every deferred materialisation!
     Returns a complete result plist with exact before/after instruction counts,
     flag-materialisation counts, fused pairs, lazy states, lowered host ops, and SAT counts."
    (multiple-value-bind (sems liveness)
        (extract-block-semantics guest-isa steps
                                 :exit-live exit-live
                                 :static-flags static-flags
                                 :extra-readers extra-readers)
      (let* ((n (length sems))
             (vec-sem (coerce sems 'vector))
             (du (trace-flag-consumers sems liveness))
             (consumed-by-fusion (make-array n :initial-element nil))
             (carry-consumed-in (make-array n :initial-element nil))
             (decisions nil)
             (fused-pairs nil)
             (lazy-states nil)
             (lowered-ops nil)
             (baseline-insns 0)
             (liveness-only-insns 0)
             (optimized-insns 0)
             (baseline-flag-mats 0)
             (eliminated-flag-mats 0)
             (sat-proofs 0)
             (sat-proved 0))
        ;; Step 1: Compute baseline (no liveness, no fusion, eager all flags) and
        ;; liveness-only (Gap 11 dead-flag elimination only, still eager for live flags)
        (dotimes (i n)
          (let* ((st (aref vec-sem i))
                 (di (aref du i))
                 (base-alu (getf st :base-insns))
                 (eager-all (step-baseline-flag-cost host st guest-isa))
                 (eager-live (if di (step-live-flag-cost host (getf di :live-flags) guest-isa) 0))
                 (cons-base (step-consumer-baseline-cost host st))
                 (n-fw (if di (length (getf di :written-flags)) 0)))
            (incf baseline-flag-mats n-fw)
            (incf baseline-insns (+ base-alu eager-all cons-base))
            (incf liveness-only-insns (+ base-alu eager-live cons-base))))

        ;; Step 2: Decide strategy for every instruction in program order
        (dotimes (i n)
          (let* ((st (aref vec-sem i))
                 (di (aref du i))
                 ;; If this step's ALU op was already emitted as the consumer half of a carry chain,
                 ;; its base-alu cost is 0 here, while its OWN outgoing flags still optimise normally!
                 (base-alu (if (aref carry-consumed-in i) 0 (getf st :base-insns))))
            (cond
              ;; Already absorbed as the consumer half of an earlier fused pair
              ((aref consumed-by-fusion i)
               (push (list :index i :op (getf st :op) :strategy :fused-consumer) decisions))

              ;; Non-flag-producing instruction (e.g. STA, MOV, standalone consumer)
              ((null di)
               (let ((c-cost (if (aref carry-consumed-in i) 0 (step-consumer-baseline-cost host st))))
                 (incf optimized-insns (+ base-alu c-cost))
                 (when (> (+ base-alu c-cost) 0)
                   (push (list :index i :op (getf st :op) :host-ops (list (getf st :op))) lowered-ops))
                 (push (list :index i :op (getf st :op) :strategy :passthrough
                             :cost (+ base-alu c-cost))
                       decisions)))

              ;; Producer whose flags are 100% dead (Gap 11 elision)
              ((null (getf di :live-flags))
               (incf eliminated-flag-mats (length (getf di :written-flags)))
               (incf optimized-insns base-alu)
               (when (> base-alu 0)
                 (push (list :index i :op (getf st :op) :host-ops (list (getf st :op))) lowered-ops))
               (push (list :index i :op (getf st :op) :strategy :elide
                           :dead-flags (getf di :dead-flags)
                           :cost base-alu)
                     decisions))

              ;; Producer with live flags: try single-consumer fusion first, else lazy vs eager!
              (t
               (let* ((live-flags (getf di :live-flags))
                      (dead-flags (getf di :dead-flags))
                      (consumers (getf di :consumers))
                      (escapes (getf di :escapes))
                      (single-consumer-p (and (= (length consumers) 1) (null escapes)))
                      (eager-cost (+ base-alu
                                     (step-live-flag-cost host live-flags guest-isa)
                                     (loop for (ci . nil) in consumers
                                           sum (step-consumer-baseline-cost host (aref vec-sem ci)))))
                      (fused nil))
                 ;; Attempt Producer-Reader Fusion when single exclusive consumer exists
                 (when single-consumer-p
                   (let* ((ci (car (first consumers)))
                          (cst (aref vec-sem ci))
                          (ckind (getf cst :consumer-kind)))
                     (cond
                       ((member ckind '(:branch :setcc :cmov))
                        (let ((fp (fuse-flag-predicate st cst :verify verify)))
                          (when fp
                            (when verify
                              (incf sat-proofs)
                              (when (getf fp :proved) (incf sat-proved)))
                            (multiple-value-bind (fcost hops) (select-fused-host-ops host fp)
                              (let* ((is-alu-res (and (producer-has-alu-result-p st)
                                                      (member (getf fp :pred-kind)
                                                              '(:res-eq0 :res-ne0 :res-lt0 :res-ge0))))
                                     (needs-save (and (producer-has-alu-result-p st)
                                                      (not is-alu-res)
                                                      (getf di :in-place-clobber)
                                                      (not (getf host :has-record-cmp-alu-p))
                                                      (not (getf host :has-flags-p))
                                                      (not (getf host :has-cmp-branch-p))))
                                     ;; If host has full compare-setting ALU (e.g. A64 SUBS/ADDS, x86 ADD/SUB),
                                     ;; ALU+branch shares the compare; otherwise emit ALU + fused compare/branch
                                     (alu-extra (cond ((not (producer-has-alu-result-p st)) 0)
                                                      ((and (getf host :has-record-cmp-alu-p)
                                                            (eq (getf fp :fusion-kind) :fused-branch))
                                                       0)
                                                      (t base-alu)))
                                     (save-cost (if needs-save
                                                    (or (cdr (assoc :save-operand (getf host :lazy-costs))) 1)
                                                    0))
                                     (total-fused (+ alu-extra fcost save-cost)))
                                (when (<= total-fused eager-cost)
                                  (setq fused t)
                                  (setf (aref consumed-by-fusion ci) t)
                                  (incf optimized-insns total-fused)
                                  (incf eliminated-flag-mats (length (getf di :written-flags)))
                                  (push (list :producer i :consumer ci
                                              :producer-op (getf st :op)
                                              :consumer-op (getf cst :op)
                                              :fusion-kind (getf fp :fusion-kind)
                                              :pred-kind (getf fp :pred-kind)
                                              :canonical (getf fp :canonical)
                                              :host-ops hops
                                              :cost total-fused
                                              :proved (getf fp :proved))
                                        fused-pairs)
                                  (push (list :index i :fused-with ci :op (getf st :op)
                                              :host-ops hops)
                                        lowered-ops)
                                  (push (list :index i :op (getf st :op)
                                              :strategy :fuse
                                              :consumer ci
                                              :pred-kind (getf fp :pred-kind)
                                              :host-ops hops
                                              :cost total-fused)
                                        decisions)))))))
                       ((eq ckind :carry-op)
                        (let ((fc (fuse-carry-chain st cst host :verify verify)))
                          (when fc
                            (when verify
                              (incf sat-proofs)
                              (when (getf fc :proved) (incf sat-proved)))
                            (let* ((extra (getf fc :extra-cost))
                                   (elim-p (getf fc :eliminates-producer))
                                   (p-base (if elim-p 0 base-alu))
                                   (c-base (getf cst :base-insns))
                                   (total-fused (+ p-base c-base extra))
                                   (pair-eager (+ eager-cost c-base)))
                              (when (<= total-fused pair-eager)
                                (setq fused t)
                                ;; Mark consumer's carry-in + ALU as emitted, while letting its OWN
                                ;; outgoing flag writes still optimise when the loop reaches ci!
                                (setf (aref carry-consumed-in ci) t)
                                (incf optimized-insns total-fused)
                                (incf eliminated-flag-mats (length (getf di :written-flags)))
                                (push (list :producer i :consumer ci
                                            :producer-op (getf st :op)
                                            :consumer-op (getf cst :op)
                                            :fusion-kind (getf fc :fusion-kind)
                                            :canonical (getf fc :canonical)
                                            :host-ops (getf fc :host-ops)
                                            :derived-chain (getf fc :derived-chain)
                                            :cost total-fused
                                            :proved (getf fc :proved))
                                      fused-pairs)
                                (push (list :index i :fused-with ci :op (getf st :op)
                                            :host-ops (getf fc :host-ops))
                                      lowered-ops)
                                (push (list :index i :op (getf st :op)
                                            :strategy :fuse
                                            :consumer ci
                                            :fusion-kind (getf fc :fusion-kind)
                                            :host-ops (getf fc :host-ops)
                                            :derived-chain (getf fc :derived-chain)
                                            :cost total-fused)
                                      decisions)))))))))

                 ;; If not fused into a single consumer: compare Lazy Flags vs Eager Flags!
                 (unless fused
                   (let* ((res-only-p (and (every #'result-only-flag-p live-flags)
                                           (producer-has-alu-result-p st)))
                          (lazy-mode (if res-only-p :lazy-res :lazy-op))
                          (lcosts (getf host :lazy-costs))
                          ;; Save cost: 0 for CMP/TEST or :lazy-res; 1 if in-place overwrite needs operand copy
                          (save-cost (cond (res-only-p (or (cdr (assoc :save-res lcosts)) 0))
                                           ((getf di :in-place-clobber)
                                            (or (cdr (assoc :save-operand lcosts)) 1))
                                           (t 0)))
                          ;; On-demand materialisation cost for each consumer reading this producer's flags
                          (cons-lazy-info nil)
                          (cons-lazy-cost 0)
                          (hw-cc-modes nil))
                     (dolist (c-entry consumers)
                       (let* ((ci (car c-entry))
                              (cst (aref vec-sem ci))
                              (ckind (getf cst :consumer-kind)))
                         (cond
                           ((member ckind '(:branch :setcc :cmov))
                            (let ((fp (fuse-flag-predicate st cst :verify verify)))
                              (when fp
                                (when verify
                                  (incf sat-proofs)
                                  (when (getf fp :proved) (incf sat-proved)))
                                (multiple-value-bind (fcost hops) (select-fused-host-ops host fp)
                                  ;; On hosts with a hardware CC register, a subsequent branch reuses the CC
                                  ;; if the host uses one unified compare OR the comparison signedness matches!
                                  (let* ((pk (getf fp :pred-kind))
                                         (cmp-mode (cond ((member pk '(:slt :sge :sle :sgt)) :signed)
                                                         ((member pk '(:ult :uge :ule :ugt :carry1 :carry0 :borrow1 :borrow0))
                                                          :unsigned)
                                                         (t :any)))
                                         (can-reuse (and (getf host :has-flags-p)
                                                         (eq ckind :branch)
                                                         hw-cc-modes
                                                         (or (not (getf host :separate-signed-unsigned-cmp-p))
                                                             (eq cmp-mode :any)
                                                             (member cmp-mode hw-cc-modes)
                                                             (equal hw-cc-modes '(:any)))))
                                         (this-cost
                                           (if can-reuse
                                               (or (cdr (assoc :reuse-hw-cc lcosts)) 1)
                                               (progn
                                                 (pushnew cmp-mode hw-cc-modes)
                                                 fcost))))
                                    (incf cons-lazy-cost this-cost)
                                    (push (list :consumer ci :op (getf cst :op)
                                                :pred-kind pk
                                                :host-ops hops :cost this-cost
                                                :proved (getf fp :proved))
                                          cons-lazy-info))))))
                           (t
                            (let ((cc (step-consumer-baseline-cost host cst)))
                              (incf cons-lazy-cost cc)
                              (push (list :consumer ci :op (getf cst :op) :cost cc) cons-lazy-info))))))
                     ;; Exit cost if flags escape the block
                     (let* ((exit-eager-cost (if escapes (step-live-flag-cost host escapes guest-isa) 0))
                            (exit-lazy-cost (cond ((null escapes) 0)
                                                  ((and lazy-exit-p (not res-only-p))
                                                   (min exit-eager-cost
                                                        (or (cdr (assoc :exit-store-state lcosts)) 3)))
                                                  ((and lazy-exit-p res-only-p)
                                                   (min exit-eager-cost 1))
                                                  (t exit-eager-cost)))
                            (lazy-total (+ base-alu save-cost cons-lazy-cost exit-lazy-cost))
                            (eager-only-self (+ base-alu (step-live-flag-cost host live-flags guest-isa))))
                       ;; Verify deferred formulas for escaping flags too when verify=t
                       (when (and verify escapes (< lazy-total eager-cost)
                                  (member (getf st :op-kind) '(:add :sub :cmp :test :and :or :xor :inc :dec :adc :sbb :sbc)))
                         (dolist (ef escapes)
                           (let ((qk (intern (symbol-name (flag-atom-name ef)) :keyword)))
                             (when (member qk '(:zf :z :sf :n :cf :c :of :v :pf :af))
                               (multiple-value-bind (ok proof) (prove-lazy-flag-formula st qk)
                                 (declare (ignore proof))
                                 (incf sat-proofs)
                                 (when ok (incf sat-proved)))))))
                       (if (< lazy-total eager-cost)
                           ;; Choose Lazy Flag deferral!
                           (progn
                             (dolist (c-entry consumers)
                               (setf (aref consumed-by-fusion (car c-entry)) t))
                             (incf optimized-insns lazy-total)
                             ;; Count flag materialisations avoided: dead flags + deferred/fused bits
                             (let ((saved-bits (+ (length dead-flags)
                                                  (if (and escapes (not lazy-exit-p))
                                                      (- (length live-flags) (length escapes))
                                                      (length live-flags)))))
                               (incf eliminated-flag-mats saved-bits))
                             (push (list :producer i :op (getf st :op)
                                         :mode lazy-mode
                                         :live-flags live-flags
                                         :escapes escapes
                                         :queries (nreverse cons-lazy-info)
                                         :save-cost save-cost
                                         :exit-cost exit-lazy-cost
                                         :cost lazy-total
                                         :eager-cost eager-cost)
                                   lazy-states)
                             (push (list :index i :op (getf st :op)
                                         :strategy lazy-mode
                                         :cost lazy-total)
                                   lowered-ops)
                             (push (list :index i :op (getf st :op)
                                         :strategy lazy-mode
                                         :live-flags live-flags
                                         :escapes escapes
                                         :cost lazy-total
                                         :eager-cost eager-cost)
                                   decisions))
                           ;; Choose Eager (cheaper on this host, e.g. x86-64 -> x86-64!)
                           (progn
                             (incf optimized-insns eager-only-self)
                             (incf eliminated-flag-mats (length dead-flags))
                             (push (list :index i :op (getf st :op)
                                         :host-ops (list (getf st :op)))
                                   lowered-ops)
                             (push (list :index i :op (getf st :op)
                                         :strategy :eager
                                         :live-flags live-flags
                                         :cost eager-only-self)
                                   decisions)))))))))))

        (list :guest-isa guest-isa
              :host (getf host :name)
              :steps n
              :liveness liveness
              :decisions (nreverse decisions)
              :fused-pairs (nreverse fused-pairs)
              :lazy-states (nreverse lazy-states)
              :lowered-ops (nreverse lowered-ops)
              :baseline-insns baseline-insns
              :liveness-only-insns liveness-only-insns
              :optimized-insns optimized-insns
              :baseline-flag-mats baseline-flag-mats
              :eliminated-flag-mats eliminated-flag-mats
              :sat-proofs sat-proofs
              :sat-proved sat-proved))))

  (defun flagfuse-report (title res)
    "Format a deterministic summary of OPTIMIZE-BLOCK-FLAGS result RES."
    (let* ((base (getf res :baseline-insns))
           (live (getf res :liveness-only-insns))
           (opt (getf res :optimized-insns))
           (pct (if (> base 0) (floor (* 100 (- base opt)) base) 0))
           (fm-base (getf res :baseline-flag-mats))
           (fm-elim (getf res :eliminated-flag-mats))
           (fm-pct (if (> fm-base 0) (floor (* 100 fm-elim) fm-base) 0)))
      (format t "~A [~(~A~)]: insns ~D -> ~D (live-only ~D, -~D%) | flag-mats ~D -> ~D (-~D%) | fused=~D lazy=~D | SAT ~D/~D~%"
              title (getf res :host)
              base opt live pct
              fm-base (- fm-base fm-elim) fm-pct
              (length (getf res :fused-pairs))
              (length (getf res :lazy-states))
              (getf res :sat-proved) (getf res :sat-proofs)))))
