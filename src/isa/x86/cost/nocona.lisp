;;;; nocona.lisp - x86-64 cost model nocona, Intel Pentium 4 with EM64T (Prescott, Nocona, Cedar Mill): SSE3.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Written by hand from Agner Fog's tables, not generated: [AGNER], "Intel Pentium 4 w. EM64T
;;;; (Prescott)", measured on a Xeon (family F, model 4; page 7): the integer instructions (pages
;;;; 392-396), the integer MMX and XMM instructions (pages 399-400) and the floating point XMM ones
;;;; (pages 400-402). tests/isa/x86/costgen.cmake leaves it out of cost_regen, as a model of
;;;; tools/x86meas. The same core as an IA-32 host is src/isa/x86/ia32/cost/prescott.lisp; the columns
;;;; and how a row takes them are that file's and netburst.lisp's (the uops are the decoder's and the
;;;; microcode's together, the latency is without the additional latency between units, "0/1" is
;;;; "p0 p1"). An XMM form of the MMX and SSE units has the throughput of 128-bit operands (note j: 2).
;;;;
;;;; What the format does not hold: the ALUs are double speed (ADD's throughput 0.25) but AND OR XOR TEST
;;;; NOT NEG run on ALU0 only (latency 1, throughput 0.5), and :alu is ADD's row; the 64-bit forms of
;;;; some classes are much slower than the 32-bit ones, and a class has one row: SHL r, i is 1, 0.5 at
;;;; every width but SHR SAR r64, i are 7, 2 and ROL ROR r64, i 7, 7 (:shift is SHL's row); SHR SAR r64,
;;;; CL have no throughput (:shiftcl is SHL r, CL's). The additional latency between units and the
;;;; subunits' throughputs are not in the rows; there is no simulated block (no :dispatch, :rob, :sched),
;;;; the forms' prices are summed.
;;;;
;;;; A value the table does not give is missing: a nil latency, or no row. A class with no row here has
;;;; no price on this model, so x86-form-cost says the core cannot run its forms (src/isa/x86/cost.lisp):
;;;; right for the classes of later extensions (SSSE3, SSE4, AVX, BMI, POPCNT ...; :features gives SSE2,
;;;; SSE3), but these are missing, not absent from the core:
;;;;   :mulx    MUL IMUL r64: 1 + 5 uops, latency 11, no throughput (r32: 3 uops, 11, none)
;;;;   :lock    XCHG r, m: 2 + 6 uops, latency about 100, no throughput (CMPXCHG and XADD not in the table)
;;;;   :rdtscp  not on this core (no row in the table)
;;;; A range takes its middle, as ia32/cost/i486.lisp does (Jcc's throughput 2-4 is 3, HADDPS's 5-6 is
;;;; 5.5). :libm is the x86-64 models' price of a call (skl.lisp's, ucas's estimate), not the table's.
;;;;
;;;; A row: (class (width latency reciprocal-throughput uops "ports" source) ...), cycles; width :x
;;;; only (no ymm). Sources: :a [AGNER]; :c the x86-64 models' price of a call.

(in-package :isa.x86)

(defcostmodel nocona :isa :x86 :role :cpu :unit :cycle
  :doc "Intel Pentium 4 with EM64T (NetBurst: Prescott, Nocona), from Agner Fog's tables: SSE3, CMOVcc latency 9.5"
  :props (:alias "nocona" :features ("sse2" "sse3")
          :ports ("p0" "p1" "p2" "p3"))
  :rows
  ((:alu (:x 1 0.25 1 "p0 p1" :a))             ; ADD SUB CMP r, r; MOV r, r: 1 uop, 1, 0.25, port 0/1
   (:lea (:x 2.5 0.25 1 "p0 p1" :a))           ; LEA r, [r+r/i]: 1 uop, 2.5, 0.25, port 0/1
   (:shift (:x 1 0.5 1 "p1" :a))               ; SHL r, i: 1 uop, 1, 0.5, port 1 (alu1)
   (:shiftcl (:x 2 2 2 "p1" :a))               ; SHL r, CL: 2 uops, 2, 2
   (:imul (:x 10 2.5 1 "p1" :a))               ; IMUL r64, r64 (and r32, r32): 1 uop, 10, 2.5
   (:div32 (:x 76 34 22 "p1" :a))              ; DIV r32/m32: 1 + 21 uops, 76, 34
   (:div64 (:x 63 52 32 "p1" :a))              ; DIV r64/m64: 1 + 31 uops, 63, 52
   (:bitcnt (:x 16 4 2 "p1" :a))               ; BSF BSR r, r/m: 2 uops, 16, 4
   (:cmov (:x 9.5 3 3 "" :a))                  ; CMOVcc r, r/m: 3 uops, 9.5, 3; no port given
   (:setcc (:x 9 1 2 "p1" :a))                 ; SETcc r: 2 uops, 9, 1, port 1
   (:adc (:x 10 10 3 "p1" :a))                 ; ADC SBB r, r/i: 3 uops, 10, 10
   (:br (:x nil 3 1 "p0" :a))                  ; Jcc short/near: 1 uop, 2-4, port 0; no latency
   (:load (:x 2 1 1 "p2" :a))                  ; MOV r32/64, m: 1 uop, 2, 1, port 2
   (:store (:x nil 2 1 "p0" :a))               ; MOV m, r: 1 uop, throughput 2, port 0
   (:libm (:x 20 15 20 "p0 p1" :c))
   (:cvti2f (:x 20 5 4 "p1" :a))               ; CVTSI2SD xmm, r32: 4 uops, 20, 5 (CVTSI2SS: 3 uops, 20, 4)
   (:cvtf2i (:x 12 4 2 "p1" :a))               ; CVT(T)SD2SI r32, xmm: 2 uops, 12, 4 (SS2SI: 17, 4)
   (:movx2g (:x 7 1 1 "p0" :a))                ; MOVD r32, xmm: 1 uop, 7, 1, port 0
   (:movg2x (:x 4 2 2 "p1" :a))                ; MOVD xmm, r32: 2 uops, 4, 2, port 1
   (:pause (:x nil 50 3 "" :a))                ; PAUSE: 1 + 2 uops, throughput 50
   (:rdtsc (:x nil 100 13 "" :a))              ; RDTSC: 1 + 12 uops, throughput 100
   (:lfence (:x nil 50 3 "" :a))               ; LFENCE: 1 + 2 uops, throughput 50
   (:ldmxcsr (:x nil 13 13 "p1" :a))           ; LDMXCSR m: 2 + 11 uops, port 1, throughput 13
   (:stmxcsr (:x nil 3 3 "p1" :a))             ; STMXCSR m: 3 + 0 uops, port 1, throughput 3
   (:valu (:x 2 2 1 "p1" :a))                  ; PADD PSUB PAND POR PXOR xmm: 1 uop, 2, 2 (mmx, alu); MOVDQA
                                               ; MOVAPS xmm: 1 uop, 7, 1, port 0 (mov)
   (:valu01 (:x 2 2 1 "p1" :a))                ; PCMPEQ PCMPGT PMIN PMAX PAVG xmm: 1 uop, 2, 2 (mmx, alu)
   (:vshift (:x 2 2 1 "p1" :a))                ; PSLL PSRL PSRA xmm, i/xmm: 1 uop, 2, 2 (mmx, shift)
   (:vshiftx (:x 2 2 1 "p1" :a))
   (:vshuf (:x 4 2 1 "p1" :a))                 ; PSHUFD SHUFPS xmm: 1 uop, 4, 2 (mmx, shift); PUNPCKH PACK
                                               ; xmm 4, 4; PUNPCKL UNPCKLPS PSHUFLW 2, 2
   (:vmul (:x 7 2 1 "p1" :a))                  ; PMULLW PMULHW PMULHUW PMULUDQ PMADDWD xmm: 1 uop, 7, 2 (fp, mul)
   (:vsad (:x 4 2 1 "p1" :a))                  ; PSADBW xmm: 1 uop, 4, 2 (mmx, alu)
   (:vmovmsk (:x 7 3 2 "p0 p1" :a))            ; PMOVMSKB r32, xmm: 2 uops, 7, 3, ports 0 and 1 (MOVMSKPS: 5, 3)
   (:vtest (:x 6 3 2 "p1" :a))                 ; COMISS/D UCOMISS/D: 2 uops, 6, 3
   (:vextr (:x 7 3 2 "p1" :a))                 ; PEXTRW r32, xmm, i: 2 uops, 7, 3
   (:vinsr (:x 4 2 2 "p1" :a))                 ; PINSRW xmm, r32, i: 2 uops, 4, 2
   (:vhadd (:x 13 5.5 3 "p1" :a))              ; HADDPS/D HSUBPS/D: 3 uops, 13, 5-6
   (:vfadd (:x 5 2 1 "p1" :a))                 ; ADDPS/D ADDSS/D SUBPS/D ADDSUBPS/D: 1 uop, 5, 2 (fp, add)
   (:vfmul (:x 7 2 1 "p1" :a))                 ; MULPS/D MULSS/D: 1 uop, 7, 2 (fp, mul)
   (:vfdivs (:x 41 41 1 "p1" :a))              ; DIVPS: 1 uop, 41, 41 (DIVSS: 32, 23)
   (:vfdivd (:x 71 71 1 "p1" :a))              ; DIVPD: 1 uop, 71, 71 (DIVSD: 40, 40)
   (:vfsqrts (:x 41 41 1 "p1" :a))             ; SQRTPS: 1 uop, 41, 41 (SQRTSS: 32, 32)
   (:vfsqrtd (:x 71 71 1 "p1" :a))             ; SQRTPD: 1 uop, 71, 71 (SQRTSD: 40, 40)
   (:vrcp (:x 6 4 2 "p1" :a))                  ; RCPPS RSQRTPS: 2 uops, 6, 4 (RCPSS: 6, 4; RSQRTSS: 5, 3)
   (:vfminmax (:x 5 2 1 "p1" :a))              ; MAXPS/D MINPS/D MAXSS/D MINSS/D: 1 uop, 5, 2
   (:vfcmp (:x 5 2 1 "p1" :a))                 ; CMPccPS/D CMPccSS/D: 1 uop, 5, 2
   (:vcvt (:x 5 2 1 "p1" :a))                  ; CVTDQ2PS CVT(T)PS2DQ: 1 uop, 5, 2 (fp)
   (:vcvtw (:x 4 4 1 "p1" :a))                 ; CVTPS2PD: 1 uop, 4, 4 (CVTPD2PS 2 uops, 10, 2; CVTSD2SS 3
                                               ; uops, 14, 6)
   (:vload (:x nil 2.5 4 "p2" :a))             ; LDDQU xmm, m: 4 uops, throughput 2.5, port 2
   (:vstore (:x nil 4 2 "p0" :a))              ; MOVNTDQ m, xmm: 2 uops, throughput 4, port 0
   (:vmaskst (:x nil 12 7 "p0" :a))))          ; MASKMOVDQU xmm, xmm: 1 + 6 uops, throughput 12, port 0
