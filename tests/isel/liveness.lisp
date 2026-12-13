;;;; liveness.lisp - universal block-level flag and register liveness analysis (src/isel/liveness.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Verifies backward per-flag-bit and per-register liveness across multiple flag-based
;;;; guest ISAs with zero per-ISA hardcoding:
;;;;   1. MOS 6502 (DEFINSN): SEC; LDA; ADC; STA; BNE, INX; INX; BEQ, CMP; BCS, PHP/PLP, exit-live;
;;;;   2. Z80 (DEFREGS :flags + block descriptors): INC preserving CF across ADD -> ADC -> JR NZ;
;;;;   3. A64 (DEFINSN): ADDS; ORR; ADDS; B.COND (individual N/Z/C/V flag bits);
;;;;   4. PowerPC PPU (DEFINSN): ADD. / CMPW / BC (CR bits and XER);
;;;;   5. PRUNE-DEAD-WRITES: drops dead flag writes while preserving live writes and stores.

(in-package :isel)

(let ((*print-pretty* nil))
  (flet ((show-block (title isa steps &key (exit-live :all) static-flags)
           (let ((res (block-liveness isa steps :exit-live exit-live :static-flags static-flags)))
             (multiple-value-bind (tot live dead) (block-liveness-summary res)
               (format t "~A: ~D flag writes, ~D live, ~D dead (~D% eliminated)~%"
                       title tot live dead (if (> tot 0) (floor (* 100 dead) tot) 0))
               (dolist (e res)
                 (format t "  ~(~A~) reads=~S writes=~S live-flags-out=~S dead-flags=~S~%"
                         (getf e :op)
                         (getf e :reads)
                         (getf e :writes)
                         (getf e :live-flags-out)
                         (getf e :dead-flag-writes)))))))

    ;; 0. Declared flag bits extracted purely from DEFREGS across 4 architectures
    (format t "=== DEFREGS flag bits ===~%")
    (format t "mos6502 P bits: ~S~%" (isa-flag-bits 'isa.m6502::mos6502 :reg 'p))
    (format t "z80 F bits: ~S~%" (isa-flag-bits 'isa.z80::z80 :reg 'f))
    (format t "a64 NZCV bits: ~S~%" (isa-flag-bits 'isa.a64::a64 :reg 'nzcv))
    (format t "ppu CR bit count: ~D, XER bits: ~S~%"
            (length (isa-flag-bits 'isa.ppc::ppu :reg 'cr))
            (isa-flag-bits 'isa.ppc::ppu :reg 'xer))

    ;; 1. Real MOS 6502 blocks from DEFINSN / GUEST-WRITES (binary mode D=0 static)
    (format t "=== MOS 6502 blocks ===~%")
    (let ((d0 '(((:flag p d) . 0))))
      ;; SEC; LDA #$12; ADC #$01; STA $00; BNE L -> 5 of 7 flag writes dead!
      (show-block "6502 SEC; LDA; ADC; STA; BNE (exit-live=nil)"
                  'isa.m6502::mos6502
                  '(isa.m6502::sec-imp isa.m6502::lda-imm isa.m6502::adc-imm
                    isa.m6502::sta-zp isa.m6502::bne-rel)
                  :exit-live nil :static-flags d0)
      ;; INX; INX; BEQ L -> 3 of 4 flag writes dead!
      (show-block "6502 INX; INX; BEQ (exit-live=nil)"
                  'isa.m6502::mos6502
                  '(isa.m6502::inx-imp isa.m6502::inx-imp isa.m6502::beq-rel)
                  :exit-live nil :static-flags d0)
      ;; CMP #$12; BCS L -> 2 of 3 flag writes dead!
      (show-block "6502 CMP; BCS (exit-live=nil)"
                  'isa.m6502::mos6502
                  '(isa.m6502::cmp-imm isa.m6502::bcs-rel)
                  :exit-live nil :static-flags d0)
      ;; Whole-P read (PHP) keeps all flags live before it; whole-P overwrite (PLP) kills prior flags!
      (show-block "6502 LDA; PHP; LDA; PLP; BNE (exit-live=nil)"
                  'isa.m6502::mos6502
                  '(isa.m6502::lda-imm isa.m6502::php-imp isa.m6502::lda-imm
                    isa.m6502::plp-imp isa.m6502::bne-rel)
                  :exit-live nil :static-flags d0)
      ;; Explicit exit-live = ((:flag p c)) keeps ADC's C live at block exit while N, V remain dead
      (show-block "6502 LDA; ADC; STA (exit-live=C)"
                  'isa.m6502::mos6502
                  '(isa.m6502::lda-imm isa.m6502::adc-imm isa.m6502::sta-zp)
                  :exit-live '((:flag p c)) :static-flags d0)
      ;; Conservative exit-live = :all still eliminates LDA's N/Z killed by ADC
      (show-block "6502 LDA; ADC; STA (exit-live=:all)"
                  'isa.m6502::mos6502
                  '(isa.m6502::lda-imm isa.m6502::adc-imm isa.m6502::sta-zp)
                  :exit-live :all :static-flags d0))

    ;; 2. Z80 sequence: INC A updates S/Z/H/PV/N while preserving CF from ADD A,B into ADC A,C!
    (format t "=== Z80 block ===~%")
    (show-block "Z80 LD A,imm; ADD A,B; INC A; ADC A,C; JR NZ (exit-live=nil)"
                'isa.z80::z80
                '((:op ld-a-imm :reads () :writes ((:slot a)))
                  (:op add-a-b  :reads ((:slot a) (:slot b))
                                :writes ((:slot a) (:flag f sf) (:flag f zf) (:flag f hf)
                                         (:flag f pvf) (:flag f nf) (:flag f cf)))
                  (:op inc-a    :reads ((:slot a))
                                :writes ((:slot a) (:flag f sf) (:flag f zf) (:flag f hf)
                                         (:flag f pvf) (:flag f nf)))
                  (:op adc-a-c  :reads ((:slot a) (:slot c) (:flag f cf))
                                :writes ((:slot a) (:flag f sf) (:flag f zf) (:flag f hf)
                                         (:flag f pvf) (:flag f nf) (:flag f cf)))
                  (:op jr-nz    :reads ((:flag f zf)) :writes ()))
                :exit-live nil)

    ;; 3. Real A64 DEFINSN block: ANDS -> ORR -> ANDS -> B.COND (eq: cond=0 reads Z only!)
    (format t "=== A64 block ===~%")
    (show-block "A64 ANDS; ORR; ANDS; B.EQ (exit-live=nil)"
                'isa.a64::a64
                (list (cons 'isa.a64::ands-log-shift-64
                            '((isa.a64::rd . 1) (isa.a64::rn . 2) (isa.a64::rm . 3)
                              (isa.a64::shift . 0) (isa.a64::imm6 . 0)))
                      (cons 'isa.a64::orr-log-shift-64
                            '((isa.a64::rd . 4) (isa.a64::rn . 1) (isa.a64::rm . 3)
                              (isa.a64::shift . 0) (isa.a64::imm6 . 0)))
                      (cons 'isa.a64::ands-log-shift-64
                            '((isa.a64::rd . 5) (isa.a64::rn . 4) (isa.a64::rm . 2)
                              (isa.a64::shift . 0) (isa.a64::imm6 . 0)))
                      (cons 'isa.a64::b-cond '((isa.a64::cond . 0))))
                :exit-live nil)

    ;; 4. Real PowerPC PPU DEFINSN block: ADD. (rc=1) -> ADD. (rc=1) -> BC (CR0.EQ = bit 2)
    (format t "=== PPU block ===~%")
    (show-block "PPU ADD.; ADD.; BC(CR0.EQ) (exit-live=nil)"
                'isa.ppc::ppu
                (list (cons 'isa.ppc::add '((isa.ppc::rt . 3) (isa.ppc::ra . 4) (isa.ppc::rb . 5)
                                            (isa.ppc::oe . 0) (isa.ppc::rc . 1)))
                      (cons 'isa.ppc::add '((isa.ppc::rt . 6) (isa.ppc::ra . 3) (isa.ppc::rb . 5)
                                            (isa.ppc::oe . 0) (isa.ppc::rc . 1)))
                      (cons 'isa.ppc::bc '((isa.ppc::bo . 12) (isa.ppc::bi . 2)
                                           (isa.ppc::aa . 0) (isa.ppc::lk . 0))))
                :exit-live nil)

    ;; 5. PRUNE-DEAD-WRITES: verify dead flag writes are dropped while live writes and stores stay
    (format t "=== PRUNE-DEAD-WRITES ===~%")
    (let* ((analysis (block-liveness 'isa.m6502::mos6502
                                     '(isa.m6502::lda-imm isa.m6502::adc-imm
                                       isa.m6502::sta-zp isa.m6502::bne-rel)
                                     :exit-live nil :static-flags '(((:flag p d) . 0))))
           (lda-out (getf (first analysis) :live-out))
           (adc-out (getf (second analysis) :live-out))
           (sta-out (getf (third analysis) :live-out))
           (lda-writes '(((:reg isa.m6502:+ra+) . a-plan)
                         ((:flag p n) . n-plan)
                         ((:flag p z) . z-plan)))
           (adc-writes '(((:reg isa.m6502:+ra+) . a-plan)
                         ((:flag p n) . n-plan)
                         ((:flag p v) . v-plan)
                         ((:flag p z) . z-plan)
                         ((:flag p c) . c-plan)))
           (sta-writes '(((:store) . store-plan))))
      (format t "LDA pruned writes: ~S~%" (mapcar #'car (prune-dead-writes lda-writes lda-out)))
      (format t "ADC pruned writes: ~S~%" (mapcar #'car (prune-dead-writes adc-writes adc-out)))
      (format t "STA pruned writes: ~S~%" (mapcar #'car (prune-dead-writes sta-writes sta-out))))))
