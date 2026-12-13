;;;; prescott.lisp - IA-32 cost model prescott: the Pentium 4 of 90 and 65 nm (Prescott, Cedar Mill; P4E).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [AGNER], "Intel Pentium 4 w. EM64T (Prescott)", measured on a Xeon (family F, model 4, stepping 1;
;;;; page 7): the integer instructions (pages 392-396), the x87 (pages 397-398) and the integer MMX and
;;;; XMM instructions (pages 399-400). This is its IA-32 part; the same core as an x86-64 host is
;;;; src/isa/x86/cost/nocona.lisp. The columns, and how a row takes them, are netburst.lisp's: the uops
;;;; are the decoder's and the microcode's together, the latency is without the additional latency, the
;;;; ports are the table's (0/1 is "p0 p1").
;;;;
;;;; What the format does not hold, as in netburst.lisp: the ALUs are double speed (ADD's throughput
;;;; 0.25), but here with a latency of 1; AND OR XOR TEST NOT NEG run on ALU0 only (latency 1, throughput
;;;; 0.5) while :alu is ADD's row; the additional latency between units is not in the rows; there is no
;;;; simulated block (no :dispatch, :rob, :sched), the forms' prices are summed. Prescott's shifts are on
;;;; ALU1 (latency 1, throughput 0.5), not the integer unit as on the older Pentium 4, but its CMOVcc
;;;; (9.5) and SETcc (9) are slower.
;;;;
;;;; A value the table does not give is missing: a nil latency, or no row. Missing, so priced as :libm:
;;;;   :mulx    MUL IMUL r32: 3 uops, latency 11, no throughput
;;;;   :lock    XCHG r, m: 2 + 6 uops, latency about 100, no throughput (no CMPXCHG, XADD in the table)
;;;;   :fscale  FSCALE: 3 + 25 uops, latency 96, no throughput
;;;; CMOVcc's row has no port; its ports here are "". Jcc's throughput 2-4 is 3, its middle, as
;;;; intel486.lisp takes a range. FLDCW's latency is not given (3 when it alternates between two control
;;;; words, note f); its throughput is 10.
;;;; :libm is the IA-32 models' price of a call (100, intel486.lisp's and p6.lisp's), not the table's.
;;;;
;;;; A row: (class (width latency reciprocal-throughput uops "ports" source)); :a is [AGNER], :c the
;;;; IA-32 models' price of a call.

(in-package :isa.i386)

(defcostmodel prescott :isa :i386 :role :cpu :unit :cycle
  :doc "Intel Pentium 4 of 90 and 65 nm (NetBurst: Prescott, Cedar Mill): CMOVcc of 3 uops, latency 9.5"
  :props (:march "prescott" :ports ("p0" "p1" "p2" "p3"))
  :rows
  ((:alu (:x 1 0.25 1 "p0 p1" :a))      ; ADD SUB CMP r, r; MOV r, r: 1 uop, 1, 0.25, port 0/1
   (:lea (:x 2.5 0.25 1 "p0 p1" :a))    ; LEA r, [r+r/i]: 1 uop, 2.5, 0.25, port 0/1
   (:shift (:x 1 0.5 1 "p1" :a))        ; SHL SHR SAR r8/16/32, i: 1 uop, 1, 0.5, port 1 (alu1)
   (:shiftcl (:x 2 2 2 "p1" :a))        ; SHL SHR SAR r8/16/32, CL: 2 uops, 2, 2
   (:imul (:x 10 2.5 1 "p1" :a))        ; IMUL r32, r32: 1 uop, 10, 2.5 (int, mul)
   (:div32 (:x 76 34 22 "p1" :a))       ; DIV r32/m32: 1 + 21 uops, 76, 34 (IDIV 1 + 19, 79, 34)
   (:adc (:x 10 10 3 "p1" :a))          ; ADC SBB r, r/i: 3 uops, 10, 10
   (:cmov (:x 9.5 3 3 "" :a))           ; CMOVcc r, r/m: 3 uops, 9.5, 3; no port given
   (:setcc (:x 9 1 2 "p1" :a))          ; SETcc r: 2 uops, 9, 1, port 1 (int)
   (:br (:x nil 3 1 "p0" :a))           ; Jcc short/near: 1 uop, 2-4, port 0 (alu0, branch); no latency
   (:load (:x 2 1 1 "p2" :a))           ; MOV r32/64, m: 1 uop, 2, 1, port 2
   (:store (:x nil 2 1 "p0" :a))        ; MOV m, r: 1 uop, throughput 2, port 0
   (:bitcnt (:x 16 4 2 "p1" :a))        ; BSF BSR r, r/m: 2 uops, 16, 4 (alu1)
   (:libm (:x 100 100 1 "p0 p1" :c))
   (:fadd (:x 6 1 1 "p1" :a))           ; FADD(P) FSUB(R)(P) r: 1 uop, 6, 1 (fp, add)
   (:fmul (:x 8 2 1 "p1" :a))           ; FMUL(P) r: 1 uop, 8, 2 (fp, mul)
   (:fdiv (:x 45 45 1 "p1" :a))         ; FDIV(R)(P) r: 1 uop, 45, 45 (note g: by the precision)
   (:fsqrt (:x 45 45 1 "p1" :a))        ; FSQRT: 1 uop, 45, 45 (note g)
   (:fld (:x nil 1 1 "p2" :a))          ; FLD m32/64: 1 uop, throughput 1, port 2
   (:fst (:x 7 2 2 "p0" :a))            ; FST(P) m32/64: 2 uops, 7, 2, port 0
   (:fldcw (:x nil 10 9 "p0 p2" :a))    ; FLDCW m16: 3 + 6 uops, throughput 10, ports 0 and 2
   (:fnstcw (:x nil 3 4 "p0" :a))       ; FNSTCW m16: 4 uops, throughput 3, port 0
   (:fxch (:x 0 1 1 "p0" :a))           ; FXCH r: 1 uop, 0, 1, port 0 (mov)
   (:mmx (:x 2 1 1 "p1" :a))            ; PADD PSUB PCMP PAND POR PXOR mm: 1 uop, 2, 1 (mmx, alu; 2 for xmm);
                                        ; MOVQ mm, mm: 1 uop, 7, 1, port 0 (mov)
   (:mmxmul (:x 7 1 1 "p1" :a))         ; PMULLW PMULHW PMULHUW PMADDWD mm: 1 uop, 7, 1 (fp, mul)
   (:mmxshift (:x 2 1 1 "p1" :a))       ; PSLL PSRL PSRA, PSHUFW mm: 1 uop, 2, 1 (mmx, shift); PACK PUNPCK
                                        ; mm: 2, 2
   (:mmxsad (:x 4 1 1 "p1" :a))         ; PSADBW mm: 1 uop, 4, 1 (mmx, alu)
   (:emms (:x nil 12 20 "p0" :a))))     ; EMMS: 10 + 10 uops, throughput 12, port 0
