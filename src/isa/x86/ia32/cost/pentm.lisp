;;;; pentm.lisp - IA-32 cost model pentm: the Pentium M (Banias, Dothan), Core Solo and Core Duo.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [AGNER], "Intel Pentium M, Core Solo and Core Duo", measured on a Dothan (stepping 6, rev. B1;
;;;; page 7): the integer instructions (pages 189-191), the x87 (pages 192-193) and the integer MMX and
;;;; XMM instructions (pages 194-196). Banias has no table of its own; this is Dothan's. Its columns are
;;;; the uops of the fused domain, the uops per port (p0 p1 p01 p2 p3 p4), the latency and the reciprocal
;;;; throughput; the table's p01 (either of p0 and p1) is "p0 p1" here, as in p6.lisp.
;;;;
;;;; A value the table does not give is missing: a nil latency, or no row. Where it gives neither the
;;;; latency nor the throughput of a form of one or two uops on the ALU, load or store ports (SETcc, BSF,
;;;; FLD, FST), the row has a nil latency and the throughput of its ports (one uop on one port: 1), as p6.lisp
;;;; does; their source is :ap. Missing, so priced as :libm, the class's forms with no row:
;;;;   :lock    XCHG r, m: 7 uops, latency "high", no throughput (CMPXCHG and XADD are not in the table)
;;;;   :fsqrt   FSQRT: latency "9 h)", throughput 8, but note h is not in the table; so not taken
;;;;   :fscale  FSCALE: 28 uops on p0, latency 43, no throughput
;;;; A range takes its high value where the table's note says it is the typical one (DIV, FDIV: note c).
;;;;
;;;; The model has no :dispatch, :rob or :sched: a nil latency has no place in the simulated block
;;;; (isel's I386-MCA-ENTRY needs a number), so a plan is priced as the sum of its forms (I386-PLAN-COST),
;;;; as the i486's is.
;;;;
;;;; :shiftcl is SHR SHL SAR ROR ROL r, CL (the table's r,i/CL row), as p6.lisp takes it; the class's other
;;;; forms cost more: RCR RCL r, CL 6 uops (latency 9, throughput 9), SHLD SHRD 2 uops on p0 (2, 2).
;;;; :libm is the IA-32 models' price of a call (100, intel486.lisp's and p6.lisp's), not the table's.
;;;;
;;;; A row: (class (width latency reciprocal-throughput uops "ports" source)); :a is [AGNER], :ap the
;;;; throughput of [AGNER]'s ports (above), :c the IA-32 models' price of a call.

(in-package :isa.i386)

(defcostmodel pentm :isa :i386 :role :cpu :unit :cycle
  :doc "Intel Pentium M (Banias, Dothan), Core Solo and Core Duo: P6 ports, CMOVcc of 2 uops"
  :props (:march "pentium-m" :ports ("p0" "p1" "p2" "p3" "p4"))
  :rows
  ((:alu (:x 1 0.5 1 "p0 p1" :a))       ; ADD SUB AND OR XOR r, r/i: 1 uop p01, 1, 0.5
   (:lea (:x 1 1 1 "p0" :a))            ; LEA r, m: 1 uop p0, 1, 1
   (:shift (:x 1 1 1 "p0" :a))          ; SHR SHL SAR ROR ROL r, i/CL: 1 uop p0, 1, 1
   (:shiftcl (:x 1 1 1 "p0" :a))
   (:imul (:x 4 1 1 "p0" :a))           ; IMUL r, r: 1 uop p0, 4, 1
   (:mulx (:x 5 1 3 "p0" :a))           ; MUL IMUL r16/r32: 3 uops p0, 5, 1
   (:div32 (:x 39 20 4 "p0 p1" :a))     ; DIV IDIV r32: 3 p0 + 1 p01, 15-39, 12-20
   (:adc (:x 2 2 2 "p0 p1" :a))         ; ADC SBB r, r/i: 1 p1 + 1 p01, 2, 2
   (:cmov (:x 2 1.5 2 "p0 p1" :a))      ; CMOVcc r, r: 1 p0 + 1 p01, 2, 1.5
   (:setcc (:x nil 1 1 "p1" :ap))       ; SETcc r: 1 uop p1
   (:br (:x nil 1 1 "p1" :a))           ; conditional jump short/near: 1 uop p1, throughput 1
   (:load (:x nil 1 1 "p2" :a))         ; MOV r, m: 1 uop p2, throughput 1
   (:store (:x nil 1 1 "p3 p4" :a))     ; MOV m, r: 1 p3 + 1 p4 (one fused uop), throughput 1
   (:bitcnt (:x nil 1 2 "p0 p1" :ap))   ; BSF BSR r, r: 1 p1 + 1 p01
   (:libm (:x 100 100 1 "p0 p1" :c))
   (:fadd (:x 3 1 1 "p0 p1" :a))        ; FADD(P) FSUB(R)(P) r: 1 uop p01, 3, 1
   (:fmul (:x 5 2 1 "p0" :a))           ; FMUL(P) r: 1 uop p0, 5, 2
   (:fdiv (:x 38 37 1 "p0" :a))         ; FDIV(R)(P) r: 1 uop p0, 9-38, 8-37
   (:fld (:x 1 1 1 "p2" :ap))           ; FLD m32/64: 1 uop p2, latency 1
   (:fst (:x 1 1 1 "p3 p4" :ap))        ; FST(P) m32/m64: 1 p3 + 1 p4, latency 1
   (:fldcw (:x nil 19 3 "p0 p1 p2" :a)) ; FLDCW m16: 1 p0 + 1 p01 + 1 p2, throughput 19
   (:fnstcw (:x nil 3 3 "p0 p3 p4" :a)) ; FNSTCW m16: 1 p0 + 1 p3 + 1 p4, throughput 3
   (:fxch (:x 0 0.33 1 "p0 p1" :a))     ; FXCH r: 0, 0.33; renamed, no port (note f): "p0 p1" as p6.lisp
   (:mmx (:x 1 0.5 1 "p0 p1" :a))       ; PADD PSUB PCMP PAND POR PXOR mm, mm: 1 uop p01, 1, 0.5
   (:mmxmul (:x 3 1 1 "p0 p1" :a))      ; PMULLW PMULHW PMULHUW PMADDWD mm, mm: 1 uop p01, 3, 1
   (:mmxshift (:x 1 1 1 "p0" :a))       ; PSLL PSRL PSRA, PUNPCK, PACK, PSHUFW mm: 1 uop p0, 1, 1
   (:mmxsad (:x 4 1 2 "p0 p1" :a))      ; PSADBW mm, mm: 2 uops p01, 4, 1
   (:emms (:x 6 6 11 "p0 p1" :a))))     ; EMMS: 11 uops p01, 6, 6
