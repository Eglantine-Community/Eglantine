;;;; netburst.lisp - IA-32 cost model netburst: the Pentium 4 of 180 and 130 nm (Willamette, Northwood).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From [AGNER], "Intel Pentium 4", measured on a Pentium 4 model 2 (stepping 4, rev. B0; page 7): the
;;;; integer instructions (pages 382-385), the x87 (pages 385-387) and the integer MMX and XMM instructions
;;;; (pages 388-389). The 90 nm Pentium 4 (Prescott) has its own table and model, prescott.lisp. The
;;;; table's columns are not the P6's: the uops from the decoder, the uops from the microcode ROM, the
;;;; latency in the same execution unit, the additional latency into another unit, the reciprocal
;;;; throughput, the port, the unit and its subunit. Here:
;;;;   uops     the decoder's and the microcode's together
;;;;   latency  the table's, without the additional latency
;;;;   ports    the table's port: 0 and 1 (ALU0 and ALU1, each double speed; port 0 also the moves and the
;;;;            stores, port 1 the integer unit, the x87, MMX and SSE), 2 the loads, 3 the store addresses;
;;;;            "0/1" is "p0 p1"
;;;;
;;;; What the format does not hold:
;;;; - The double-speed ALUs: ADD, SUB, CMP, MOV r, r have a latency of 0.5 and a throughput of 0.25. The
;;;;   numbers are kept, but COST-UNITS rounds the latency to an integer (round half to even: 0.5 is 0),
;;;;   so only the throughput tells these forms apart.
;;;; - The ALU forms are not one price: AND OR XOR TEST NOT NEG run on ALU0 only (latency 0.5,
;;;;   throughput 0.5), INC DEC are 2 uops (0.5, 0.5); :alu is ADD's row, the dearer ones cost more than
;;;;   it says. The shifts and rotates, BT and SETcc go to the integer unit (latency 4 to 6), not to the
;;;;   fast ALUs.
;;;; - The additional latency (0.5 to 1 between the ALUs and the integer unit, 1 into the x87 and MMX
;;;;   units) depends on the next form's unit; it is not in the rows.
;;;; - The subunits' throughputs (an MMX shift and an MMX add may start in one clock on port 1) are not
;;;;   modelled: there is no simulated block (no :dispatch, :rob, :sched), the forms' prices are summed.
;;;;
;;;; A value the table does not give is missing: a nil latency, or no row. Missing, so priced as :libm:
;;;;   :lock    XCHG r, m: 4 + 8 uops, latency ">100", no throughput (CMPXCHG and XADD are not in the table)
;;;; CMOVcc's row has no port; its ports here are "". A range: the high value where a note says it is
;;;; typical, else its middle, as intel486.lisp takes one: Jcc's throughput 2-4 is 3; FST m's 2-3 is 2.5.
;;;; FLDCW is the table's (3, 8) when it alternates between two control words (note f), which is what a
;;;; truncating conversion does; in all other cases both are 143.
;;;; :libm is the IA-32 models' price of a call (100, intel486.lisp's and p6.lisp's), not the table's.
;;;;
;;;; A row: (class (width latency reciprocal-throughput uops "ports" source)); :a is [AGNER], :c the
;;;; IA-32 models' price of a call.

(in-package :isa.i386)

(defcostmodel netburst :isa :i386 :role :cpu :unit :cycle
  :doc "Intel Pentium 4 (NetBurst: Willamette, Northwood): double-speed ALUs, slow shifts, CMOVcc of 3 uops"
  :props (:march "pentium4" :ports ("p0" "p1" "p2" "p3"))
  :rows
  ((:alu (:x 0.5 0.25 1 "p0 p1" :a))   ; ADD SUB CMP r, r; MOV r, r/i: 1 uop, 0.5, 0.25, port 0/1
   (:lea (:x 0.5 0.25 1 "p0 p1" :a))   ; LEA r, [r+r/i]: 1 uop, 0.5, 0.25; [r+r*i]: 2 uops, 4, 1, port 1
   (:shift (:x 4 1 1 "p1" :a))         ; SHL SHR SAR ROL ROR r, i: 1 uop, 4, 1, port 1 (int, mmxsh)
   (:shiftcl (:x 6 1 2 "p1" :a))       ; SHL SHR SAR ROL ROR r, CL: 2 uops, 6, 1
   (:imul (:x 14 4.5 4 "p1" :a))       ; IMUL r32, r: 4 uops, 14, 4.5 (int, fpmul)
   (:mulx (:x 16 8 10 "p1" :a))        ; MUL IMUL r8/32: 4 + 6 uops, 16, 8
   (:div32 (:x 50 23 25 "p1" :a))      ; DIV r32/m32: 4 + 21 uops, 50, 23 (IDIV 4 + 20)
   (:adc (:x 6 6 8 "p1" :a))           ; ADC SBB r, r: 4 + 4 uops, 6, 6 (r, i: 3 uops, 6, 6)
   (:cmov (:x 6 3 3 "" :a))            ; CMOVcc r, r/m: 3 uops, 6, 3; no port given
   (:setcc (:x 5 1 3 "p1" :a))         ; SETcc r: 3 uops, 5, 1, port 1 (int)
   (:br (:x 0 3 1 "p0" :a))            ; Jcc short/near: 1 uop, 0, 2-4, port 0 (alu0, branch)
   (:load (:x 2 1 1 "p2" :a))          ; MOV r32, m: 1 uop, 2, 1, port 2
   (:store (:x 1 2 1 "p0" :a))         ; MOV m, r: 1 uop, 1, 2, port 0 (an extra uop on port 3 with a SIB byte)
   (:bitcnt (:x 4 2 2 "p1" :a))        ; BSF BSR r, r: 2 uops, 4, 2
   (:libm (:x 100 100 1 "p0 p1" :c))
   (:fadd (:x 5 1 1 "p1" :a))          ; FADD(P) FSUB(R)(P) r: 1 uop, 5, 1 (fp, add)
   (:fmul (:x 7 2 1 "p1" :a))          ; FMUL(P) r: 1 uop, 7, 2 (fp, mul)
   (:fdiv (:x 43 43 1 "p1" :a))        ; FDIV(R)(P) r: 1 uop, 43, 43 at long double precision (note g: 23
                                       ; single, 38 double)
   (:fsqrt (:x 43 43 1 "p1" :a))       ; FSQRT: 1 uop, 43, 43 (note g as FDIV)
   (:fld (:x 7 1 1 "p2" :a))           ; FLD m32/64: 1 uop, about 7, 1, port 2
   (:fst (:x 7 2.5 2 "p0" :a))         ; FST(P) m32/64: 2 uops, about 7, 2-3, port 0
   (:fldcw (:x 3 8 11 "p0 p2" :a))     ; FLDCW m16: 4 + 7 uops, (3), (8), ports 0 and 2 (note f)
   (:fnstcw (:x nil 6 8 "p0" :a))      ; FNSTCW m16: 4 + 4 uops, throughput 6, port 0
   (:fxch (:x 0 1 1 "p0" :a))          ; FXCH r: 1 uop, 0, 1, port 0 (mov)
   (:fscale (:x 57 66 27 "p1" :a))     ; FSCALE: 3 + 24 uops, 57, 66
   (:mmx (:x 2 1 1 "p1" :a))           ; PADD PSUB PCMP PAND POR PXOR mm: 1 uop, 2, 1 (mmx, alu; 2 for xmm);
                                       ; MOVQ mm, mm: 1 uop, 6, 1, port 0 (mov)
   (:mmxmul (:x 6 1 1 "p1" :a))        ; PMULLW PMULHW PMULHUW PMADDWD mm: 1 uop, 6, 1 (fp, mul)
   (:mmxshift (:x 2 1 1 "p1" :a))      ; PSLL PSRL PSRA, PACK, PUNPCK, PSHUFW mm: 1 uop, 2, 1 (mmx, shift)
   (:mmxsad (:x 4 1 1 "p1" :a))        ; PSADBW mm: 1 uop, 4, 1 (mmx, alu)
   (:emms (:x 12 12 15 "p0" :a))))     ; EMMS: 4 + 11 uops, 12, 12, port 0
