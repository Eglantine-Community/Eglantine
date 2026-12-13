;;;; merom.lisp - IA-32 cost model merom: the Core 2 of 65 nm (Merom, Conroe).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [AGNER], "Intel Core 2 (Merom, 65nm)", measured on a T5500 (family 6, model F, stepping 6, rev.
;;;; B2; page 7): the integer instructions (pages 199-203), the x87 (pages 203-204) and the integer MMX
;;;; and XMM instructions (pages 204-207). This is its IA-32 part; the same core as an x86-64 host is
;;;; src/isa/x86/cost/core2.lisp. The columns are the uops of the fused domain, the uops for ports 0, 1
;;;; and 5 together (p015) and per port (p0 p1 p5 p2 p3 p4), the unit, the latency and the reciprocal
;;;; throughput. An x under p0, p1 or p5 is a port the p015 uops may take; a p015 count with no x and no
;;;; count under them is not known to be on one: its ports here are "p0 p1 p5".
;;;;
;;;; The 45 nm Core 2 (Penryn, Wolfdale; [AGNER] pages 209-220) has the same rows for these classes but
;;;; DIV and FDIV: DIV IDIV r32 7 uops, latency 14-23, no throughput; FDIV latency 6-21, throughput 5-20;
;;;; FSQRT latency 6-20. It is not a model of its own: its DIV has no throughput.
;;;;
;;;; A value the table does not give is missing: a nil latency, or no row. Missing, so priced as :libm:
;;;;   :lock    XCHG r, m: 7 uops, latency "high", no throughput (CMPXCHG and XADD are not in the table)
;;;;   :fsqrt   FSQRT: 1 uop, latency 6-69, no throughput
;;;;   :fscale  FSCALE: 27 uops, latency 41, no throughput
;;;; A range: the high value where the table's note says it is the typical one (FDIV, note d: round
;;;; divisors or low precision give low values), else its middle, as intel486.lisp takes one (DIV r32,
;;;; note c: low values for small results, high for high results: 18-42 is 30, 12-36 is 24).
;;;; There is no simulated block (no :dispatch, :rob, :sched): a nil latency has no place in it, so the
;;;; forms' prices are summed, as the i486's are.
;;;;
;;;; :shiftcl is SHR SHL SAR r, CL (the table's r,i/cl row); SHLD SHRD r, r, CL are 2 uops (latency 2,
;;;; throughput 1), RCR RCL r, CL 6 uops (latency 11, no throughput).
;;;; :libm is the IA-32 models' price of a call (100, intel486.lisp's and p6.lisp's), not the table's.
;;;;
;;;; A row: (class (width latency reciprocal-throughput uops "ports" source)); :a is [AGNER], :c the
;;;; IA-32 models' price of a call.

(in-package :isa.i386)

(defcostmodel merom :isa :i386 :role :cpu :unit :cycle
  :doc "Intel Core 2 of 65 nm (Merom, Conroe): three ALUs, CMOVcc of 2 uops"
  :props (:march "core2" :ports ("p0" "p1" "p2" "p3" "p4" "p5"))
  :rows
  ((:alu (:x 1 0.33 1 "p0 p1 p5" :a))           ; ADD SUB AND OR XOR r, r/i: 1 uop p015 (x x x), 1, 0.33
   (:lea (:x 1 1 1 "p0" :a))                    ; LEA r, m: 1 uop p0, 1, 1
   (:shift (:x 1 0.5 1 "p0 p5" :a))             ; SHR SHL SAR r, i/cl: 1 uop (p0 p5), 1, 0.5
   (:shiftcl (:x 1 0.5 1 "p0 p5" :a))
   (:imul (:x 3 1 1 "p1" :a))                   ; IMUL r32, r32: 1 uop p1, 3, 1
   (:mulx (:x 5 1.5 3 "p0 p1 p5" :a))           ; MUL IMUL r32: 3 uops p015 (x x x), 5, 1.5
   (:div32 (:x 30 24 4 "p0 p1 p5" :a))          ; DIV IDIV r32: 4 uops p015, 18-42, 12-36
   (:adc (:x 2 2 2 "p0 p1 p5" :a))              ; ADC SBB r, r/i: 2 uops p015 (x x x), 2, 2
   (:cmov (:x 2 1 2 "p0 p1 p5" :a))             ; CMOVcc r, r: 2 uops p015 (x x x), 2, 1
   (:setcc (:x 1 1 1 "p0 p1 p5" :a))            ; SETcc r: 1 uop p015 (x x x), 1, 1
   (:br (:x 0 1 1 "p5" :a))                     ; conditional jump short/near: 1 uop p5, 0, 1
   (:load (:x 2 1 1 "p2" :a))                   ; MOV r, m: 1 uop p2, 2, 1
   (:store (:x 3 1 1 "p3 p4" :a))               ; MOV m, r: 1 fused uop (p3 p4), 3, 1
   (:bitcnt (:x 2 1 2 "p0 p1 p5" :a))           ; BSF BSR r, r: 2 uops (1 p1, the other x x), 2, 1
   (:libm (:x 100 100 1 "p0 p1 p5" :c))
   (:fadd (:x 3 1 1 "p1" :a))                   ; FADD(P) FSUB(R)(P) r: 1 uop p1, 3, 1
   (:fmul (:x 5 2 1 "p0" :a))                   ; FMUL(P) r: 1 uop p0, 5, 2
   (:fdiv (:x 38 37 1 "p0" :a))                 ; FDIV(R)(P) r: 1 uop p0, 6-38, 5-37
   (:fld (:x 3 1 1 "p2" :a))                    ; FLD m32/64: 1 uop p2, 3, 1
   (:fst (:x 3 1 1 "p3 p4" :a))                 ; FST(P) m32/m64: 1 fused uop (p3 p4), 3, 1
   (:fldcw (:x nil 10 2 "p0 p1 p5 p2" :a))      ; FLDCW m16: 1 p015 + 1 p2, throughput 10
   (:fnstcw (:x nil 8 3 "p0 p1 p5 p3 p4" :a))   ; FNSTCW m16: 1 p015 + 1 p3 + 1 p4, throughput 8
   (:fxch (:x 0 1 1 "p0 p1 p5" :a))             ; FXCH r: 0, 1; no uop on a port (note f)
   (:mmx (:x 1 0.5 1 "p0 p5" :a))               ; PADD PSUB mm/x: 1 uop (p0 p5), 1, 0.5; PAND POR PXOR
                                                ; and MOVQ mm/x: (x x x), 1, 0.33
   (:mmxmul (:x 3 1 1 "p1" :a))                 ; PMULLW PMULHW PMULHUW mm/x: 1 uop p1, 3, 1
   (:mmxshift (:x 1 1 1 "p0" :a))               ; PSLL PSRL PSRA, PACK, PUNPCK mm: 1 uop p0, 1, 1
   (:mmxsad (:x 3 1 1 "p1" :a))                 ; PSADBW mm/x: 1 uop p1, 3, 1
   (:emms (:x nil 6 11 "p0 p1 p5" :a))))        ; EMMS: 11 uops p015 (x x x), throughput 6
