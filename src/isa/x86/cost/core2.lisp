;;;; core2.lisp - x86-64 cost model core2, Intel Core 2 of 65 nm (Merom, Conroe): SSSE3, CMOVcc of 2 uops.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Written by hand from Agner Fog's tables, not generated: [AGNER], "Intel Core 2 (Merom, 65nm)",
;;;; measured on a T5500 (family 6, model F; page 7): the integer instructions (pages 199-203), the
;;;; integer MMX and XMM instructions (pages 204-207) and the floating point XMM ones (pages 207-209).
;;;; tests/isa/x86/costgen.cmake leaves it out of cost_regen, as a model of tools/x86meas. The same core
;;;; as an IA-32 host is src/isa/x86/ia32/cost/merom.lisp; the columns and how a row takes them are
;;;; that file's (an x under p0, p1 or p5 is a port the p015 uops may take; a p015 count with no port
;;;; is "p0 p1 p5").
;;;;
;;;; A class has one row, the table many: the row of the form a class is named for, the others in the
;;;; comment. Where the table tells 32-bit and 64-bit forms apart (IMUL, MUL, DIV), :imul and :mulx are
;;;; the 64-bit ones, :div32 and :div64 each their own. A range: the high value where the table's note
;;;; says it is the typical one (DIVPS DIVPD, note d: round divisors give low values), else its middle,
;;;; as ia32/cost/i486.lisp takes one.
;;;;
;;;; A value the table does not give is missing: a nil latency, or no row. A class with no row here has
;;;; no price on this model, so x86-form-cost says the core cannot run its forms (src/isa/x86/cost.lisp):
;;;; right for the classes of later extensions (AVX, SSE4, BMI, POPCNT, CRC32, AES, CLMUL; :features
;;;; gives SSE2, SSE3, SSSE3), but these are missing, not absent from the core:
;;;;   :lock    XCHG r, m: 7 uops, latency "high", no throughput (CMPXCHG and XADD are not in the table)
;;;;   :rdtscp  not on Merom (no row in the table)
;;;; The 45 nm Core 2 (Penryn, Wolfdale; [AGNER] pages 209-220) adds SSE4.1 and a faster divider; it is
;;;; not a model of its own: its DIV r32 has no throughput.
;;;;
;;;; The model has no :dispatch, :rob or :sched (the simulated block of isel's x86.lisp): the forms'
;;;; prices are summed. :libm is the x86-64 models' price of a call (skl.lisp's, ucas's estimate), not
;;;; the table's.
;;;;
;;;; A row: (class (width latency reciprocal-throughput uops "ports" source) ...), cycles; width :x
;;;; only (no ymm). Sources: :a [AGNER]; :c the x86-64 models' price of a call.

(in-package :isa.x86)

(defcostmodel core2 :isa :x86 :role :cpu :unit :cycle
  :doc "Intel Core 2 of 65 nm (Merom, Conroe), from Agner Fog's tables: SSSE3, three ALUs, CMOVcc of 2 uops"
  :props (:alias "core2" :features ("sse2" "sse3" "ssse3")
          :ports ("p0" "p1" "p2" "p3" "p4" "p5"))
  :rows
  ((:alu (:x 1 0.33 1 "p0 p1 p5" :a))          ; ADD SUB AND OR XOR CMP TEST r, r/i: 1 uop (x x x), 1, 0.33
   (:lea (:x 1 1 1 "p0" :a))                   ; LEA r, m: 1 uop p0, 1, 1
   (:shift (:x 1 0.5 1 "p0 p5" :a))            ; SHR SHL SAR r, i/cl: 1 uop (x . x), 1, 0.5; ROR ROL: 1, 1
   (:shiftcl (:x 1 0.5 1 "p0 p5" :a))          ; the same row (r, cl); SHLD SHRD r, r, cl: 2 uops, 2, 1
   (:imul (:x 5 2 1 "p0" :a))                  ; IMUL r64, r64: 1 uop p0, 5, 2 (r32, r32: p1, 3, 1)
   (:mulx (:x 7 4 3 "p0 p1 p5" :a))            ; MUL IMUL r64: 3 uops (x x x), 7, 4 (r32: 5, 1.5)
   (:div32 (:x 30 24 4 "p0 p1 p5" :a))         ; DIV IDIV r32: 4 uops p015, 18-42, 12-36
   (:div64 (:x 45 27.5 32 "p0 p1 p5" :a))      ; DIV r64: 32 uops p015, 29-61, 18-37 (IDIV 56 uops)
   (:bitcnt (:x 2 1 2 "p0 p1 p5" :a))          ; BSF BSR r, r: 2 uops (x 1 x), 2, 1
   (:cmov (:x 2 1 2 "p0 p1 p5" :a))            ; CMOVcc r, r: 2 uops (x x x), 2, 1
   (:setcc (:x 1 1 1 "p0 p1 p5" :a))           ; SETcc r: 1 uop (x x x), 1, 1
   (:adc (:x 2 2 2 "p0 p1 p5" :a))             ; ADC SBB r, r/i: 2 uops (x x x), 2, 2
   (:br (:x 0 1 1 "p5" :a))                    ; conditional jump short/near: 1 uop p5, 0, 1
   (:load (:x 2 1 1 "p2" :a))                  ; MOV r, m: 1 uop p2, 2, 1
   (:store (:x 3 1 1 "p3 p4" :a))              ; MOV m, r: 1 fused uop (p3 p4), 3, 1
   (:libm (:x 20 15 20 "p0 p1 p5" :c))
   (:cvti2f (:x 4 3 2 "p0 p1" :a))             ; CVTSI2SD xmm, r32: 1 p0 + 1 p1, 4, 3 (CVTSI2SS: 1 uop p1, 4, 3)
   (:cvtf2i (:x 3 1 1 "p1" :a))                ; CVT(T)SD2SI CVT(T)SS2SI r32, xmm: 1 uop p1, 3, 1
   (:movx2g (:x 2 0.33 1 "p0 p1 p5" :a))       ; MOVD r32/64, mm/x: 1 uop (x x x), 2, 0.33
   (:movg2x (:x 2 0.5 1 "p0 p5" :a))           ; MOVD mm/x, r32/64: 1 uop (x . x), 2, 0.5
   (:pause (:x nil 8 3 "p0 p1 p5" :a))         ; PAUSE: 3 uops (x x x), throughput 8
   (:rdtsc (:x nil 64 29 "" :a))               ; RDTSC: 29 uops, throughput 64
   (:lfence (:x nil 8 2 "p3 p4" :a))           ; LFENCE: 1 p3 + 1 p4, throughput 8
   (:ldmxcsr (:x nil 42 14 "p0 p1 p5 p2" :a))  ; LDMXCSR m32: 14 fused uops (13 p015 + 1 p2), throughput 42
   (:stmxcsr (:x nil 19 6 "p0 p1 p5 p3 p4" :a)) ; STMXCSR m32: 6 fused uops (4 p015 + 1 p3 + 1 p4), throughput 19
   (:valu (:x 1 0.5 1 "p0 p5" :a))             ; PADD PSUB mm/x: 1 uop (x . x), 1, 0.5; PAND POR PXOR,
                                               ; MOVDQA MOVAPS xmm: (x x x), 1, 0.33
   (:valu01 (:x 1 0.5 1 "p0 p5" :a))           ; PCMPEQ PCMPGT PMIN PMAX PAVG PABS PSIGN: 1 uop (x . x), 1, 0.5
   (:vshift (:x 1 1 1 "p0" :a))                ; PSLL PSRL PSRA xmm, i: 1 uop p0, 1, 1
   (:vshiftx (:x 2 1 2 "p0 p1" :a))            ; PSLL PSRL PSRA xmm, xmm: 2 uops (x x .), 2, 1
   (:vshuf (:x 3 2 3 "p0 p1 p5" :a))           ; PUNPCK PACK SHUFPS UNPCKLPS xmm: 3 uops, 3, 2; PSHUFB xmm 4
                                               ; uops, 3, 2; PSHUFD 2 uops, 3, 1; PSHUFLW PSHUFHW 1 uop, 1, 1
   (:vmul (:x 3 1 1 "p1" :a))                  ; PMULLW PMULHW PMULHUW PMULUDQ PMADDWD mm/x: 1 uop p1, 3, 1
   (:vsad (:x 3 1 1 "p1" :a))                  ; PSADBW mm/x: 1 uop p1, 3, 1
   (:vmovmsk (:x 2 1 1 "p0" :a))               ; PMOVMSKB r32, mm/x: 1 uop p0, 2, 1 (MOVMSKPS: 1, 1)
   (:vtest (:x 3 1 1 "p1" :a))                 ; COMISS/D UCOMISS/D xmm, xmm: 1 uop p1, 3, 1
   (:vextr (:x 5 1 3 "p0 p1 p5" :a))           ; PEXTRW r32, xmm, i: 3 uops p015, 5, 1
   (:vinsr (:x 6 1.5 3 "p0 p1 p5" :a))         ; PINSRW xmm, r32, i: 3 uops (x x x), 6, 1.5
   (:vhadd (:x 9 3 6 "p0 p1 p5" :a))           ; HADDPS HSUBPS: 6 uops p015, 9, 3 (HADDPD 3 uops, 5, 2;
                                               ; PHADDW xmm 7 uops, 6, 4)
   (:vfadd (:x 3 1 1 "p1" :a))                 ; ADDPS/D SUBPS/D ADDSS/D, ADDSUBPS/D: 1 uop p1, 3, 1
   (:vfmul (:x 5 1 1 "p0" :a))                 ; MULPD MULSD: 1 uop p0, 5, 1 (MULPS MULSS: 4, 1)
   (:vfdivs (:x 18 17 1 "p0" :a))              ; DIVPS DIVSS: 1 uop p0, 6-18, 5-17
   (:vfdivd (:x 32 31 1 "p0" :a))              ; DIVPD DIVSD: 1 uop p0, 6-32, 5-31
   (:vfsqrts (:x 17.5 17.5 1 "p0" :a))         ; SQRTSS/PS: 1 uop p0, 6-29, 6-29
   (:vfsqrtd (:x 32 32 1 "p0" :a))             ; SQRTSD/PD: 1 uop p0, 6-58, 6-58
   (:vrcp (:x 3 2 1 "p1" :a))                  ; RCPSS/PS RSQRTSS/PS: 1 uop p1, 3, 2
   (:vfminmax (:x 3 1 1 "p1" :a))              ; MAXPS/D MINPS/D MAXSS/D MINSS/D: 1 uop p1, 3, 1
   (:vfcmp (:x 3 1 1 "p1" :a))                 ; CMPccPS/D CMPccSS/D: 1 uop p1, 3, 1
   (:vcvt (:x 3 1 1 "p1" :a))                  ; CVTDQ2PS CVT(T)PS2DQ: 1 uop p1, 3, 1
   (:vcvtw (:x 2 2 2 "p0" :a))                 ; CVTPS2PD: 2 uops p0, 2, 2 (CVTPD2PS 2 uops, 4, 1)
   (:vload (:x 5 2 4 "p0 p5 p2" :a))           ; LDDQU xmm, m128: 2 p015 (x . x) + 2 p2, 2-8, 2
   (:vstore (:x nil 2 1 "p3 p4" :a))           ; MOVNTDQ m128, xmm: 1 fused uop (p3 p4), throughput 2
   (:vmaskst (:x nil 8 10 "" :a))))            ; MASKMOVDQU xmm, xmm: 10 uops, throughput 6-10
