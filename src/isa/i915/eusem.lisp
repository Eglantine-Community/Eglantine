;;;; eusem.lisp - what gen 9's integer EU instructions compute on one 32-bit lane, in core's vocabulary, with their price.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A form is one instruction with its types and modifiers, as the code generator writes it (euenc.lisp),
;;;; on one channel of SIMD8 or SIMD16: its sources are :u32 lanes (a D or UD register's dword) or :bool
;;;; lanes (a flag bit: 0 or 1). The isel host layer (src/isel/i915.lisp) makes a tile of each; grv's kinds
;;;; are planned on them, each plan proved by SAT (grvrules.lisp), and SPIR-V's operations through grv.
;;;;
;;;;   (defi915-sem name (params) rkind (okinds) :cost n :emit (op cmod src1-negate src-type [dst-type])
;;;;                [:max-exec n] [:approx t] body)
;;;;
;;;; :emit says how euenc.lisp writes the form: the opcode, the condition modifier (0 none, 1 z, 2 nz,
;;;; 3 g, 4 ge, 5 l, 6 le: Mesa's gen_enums.h; for math, its function), the last source negated (an add
;;;; that subtracts, a mov that negates), and the
;;;; sources' type ("ud" or "d"; the comparisons and sel's minimum and maximum read it). A :bool result
;;;; is the flag that a cmp writes; a :bool source is a predicate.
;;;;
;;;; Facts ([MESAINTEL] 26.3.1, src/intel/compiler/brw/brw_from_nir.cpp): shl, shr and asr read the low 5
;;;; bits of a 32-bit shift count (the comment on nir_op_ishl: 0x1f for all types but Q and UQ); the
;;;; minimum and maximum are sel with the condition modifier l and ge (emit_minmax); a 32-bit integer
;;;; product is mul (nir_op_imul; gen 9 has integer dword multiplication, intel_device_info.c's
;;;; GFX8_FEATURES); the quotient is math INT DIV QUOTIENT (function 12; the remainder 13, gen_enums.h),
;;;; whose signed remainder takes the dividend's sign ("the sign table for INT DIV in the Ivy Bridge
;;;; PRM"). A division by 0 or INT_MIN / -1 is undefined here, as in SPIR-V.
;;;;
;;;; :max-exec is the widest execution size the hardware takes the form in (no limit when absent): integer
;;;; division is SIMD8 only ([MESAINTEL] brw_lower_simd_width.cpp: "Integer division is limited to SIMD8 on
;;;; all generations"; a SIMD16 one gave lanes 8 to 15 other lanes' quotients on the UHD 630). A code
;;;; generator splits a wider one into SIMD8 halves; the EU guest refuses it (euexec.lisp).
;;;;
;;;; The price is the cycles the EU is busy issuing the instruction, from Mesa's model of gen 9
;;;; (brw_analysis_performance.cpp, instruction_desc for ver < 11, 32-bit types: db_1 + db_sx for one
;;;; SIMD8 instruction): 2 for the ALU forms, 26 for INT DIV.

(in-package :isa.i915)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *i915-sems* nil "((name :params ... :rkind ... :okinds ... :cost ... :emit ... :body ...) ...)")

  (defun i915-sem-list () (reverse *i915-sems*))

  (defun i915-sem (name)
    (or (find name *i915-sems* :key #'first :test #'string=) (error "no EU semantics ~A (eusem.lisp)" name))))

(defmacro defi915-sem (name params rkind okinds &rest rest)
  (let* ((cost (getf rest :cost 2)) (emit (getf rest :emit)) (max-exec (getf rest :max-exec 32))
         (approx (getf rest :approx))
         (host (if (member :host rest) (getf rest :host) (not (null emit))))
         (body (car (last rest))))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (setq *i915-sems* (cons '(,name :params ,params :rkind ,rkind :okinds ,okinds :cost ,cost :emit ,emit
                                       :max-exec ,max-exec :approx ,approx :host ,host :body ,body)
                               (remove ,name *i915-sems* :key #'first :test #'string=)))
       ,name)))

;;; ---- arithmetic and logic
(defi915-sem "add" (a b) :u32 (:u32 :u32) :emit ("add" 0 0 "ud") (wrap 32 (+ a b)))
(defi915-sem "add.neg" (a b) :u32 (:u32 :u32) :emit ("add" 0 1 "ud") (wrap 32 (- a b)))
(defi915-sem "mov.neg" (a) :u32 (:u32) :emit ("mov" 0 1 "d") (wrap 32 (- (sext 32 a))))
(defi915-sem "mul" (a b) :u32 (:u32 :u32) :emit ("mul" 0 0 "ud") (wrap 32 (* a b)))
(defi915-sem "and" (a b) :u32 (:u32 :u32) :emit ("and" 0 0 "ud") (logand a b))
(defi915-sem "or" (a b) :u32 (:u32 :u32) :emit ("or" 0 0 "ud") (logior a b))
(defi915-sem "xor" (a b) :u32 (:u32 :u32) :emit ("xor" 0 0 "ud") (logxor a b))
(defi915-sem "not" (a) :u32 (:u32) :emit ("not" 0 0 "ud") (wrap 32 (lognot a)))
(defi915-sem "shl" (a b) :u32 (:u32 :u32) :emit ("shl" 0 0 "ud") (wrap 32 (ash a (logand b 31))))
(defi915-sem "shr" (a b) :u32 (:u32 :u32) :emit ("shr" 0 0 "ud") (ash a (- (logand b 31))))
(defi915-sem "asr" (a b) :u32 (:u32 :u32) :emit ("asr" 0 0 "d") (wrap 32 (ash (sext 32 a) (- (logand b 31)))))

;;; ---- bits: CBIT counts the bits set (nir_op_bit_count), LZD the leading zeros, 32 of 0 (nir_op_uclz):
;;; [MESAINTEL] brw_from_nir.cpp; brw_analysis_performance.cpp prices them as the other ALU forms
(defi915-sem "cbit" (a) :u32 (:u32) :emit ("cbit" 0 0 "ud") (logcount a))
(defi915-sem "lzd" (a) :u32 (:u32) :emit ("lzd" 0 0 "ud") (- 32 (integer-length a)))

;;; ---- minimum and maximum: sel with a condition modifier
(defi915-sem "sel.l.ud" (a b) :u32 (:u32 :u32) :emit ("sel" 5 0 "ud") (if (< a b) a b))
(defi915-sem "sel.ge.ud" (a b) :u32 (:u32 :u32) :emit ("sel" 4 0 "ud") (if (>= a b) a b))
(defi915-sem "sel.l.d" (a b) :u32 (:u32 :u32) :emit ("sel" 5 0 "d") (if (< (sext 32 a) (sext 32 b)) a b))
(defi915-sem "sel.ge.d" (a b) :u32 (:u32 :u32) :emit ("sel" 4 0 "d") (if (>= (sext 32 a) (sext 32 b)) a b))

;;; ---- division: math INT DIV
(defi915-sem "math.quot.ud" (a b) :u32 (:u32 :u32) :cost 26 :max-exec 8 :emit ("math" 12 0 "ud")
  (if (= b 0) (undefined-behavior) (floor a b)))
(defi915-sem "math.rem.ud" (a b) :u32 (:u32 :u32) :cost 26 :max-exec 8 :emit ("math" 13 0 "ud")
  (if (= b 0) (undefined-behavior) (mod a b)))
(defi915-sem "math.quot.d" (a b) :u32 (:u32 :u32) :cost 26 :max-exec 8 :emit ("math" 12 0 "d")
  (if (or (= b 0) (and (= a #x80000000) (= b #xFFFFFFFF))) (undefined-behavior)
      (wrap 32 (truncate (sext 32 a) (sext 32 b)))))
(defi915-sem "math.rem.d" (a b) :u32 (:u32 :u32) :cost 26 :max-exec 8 :emit ("math" 13 0 "d")
  (if (or (= b 0) (and (= a #x80000000) (= b #xFFFFFFFF))) (undefined-behavior)
      (wrap 32 (rem (sext 32 a) (sext 32 b)))))

;;; ---- comparisons: cmp to a flag
(defi915-sem "cmp.z" (a b) :bool (:u32 :u32) :emit ("cmp" 1 0 "ud") (b2i (= a b)))
(defi915-sem "cmp.nz" (a b) :bool (:u32 :u32) :emit ("cmp" 2 0 "ud") (b2i (/= a b)))
(defi915-sem "cmp.l.ud" (a b) :bool (:u32 :u32) :emit ("cmp" 5 0 "ud") (b2i (< a b)))
(defi915-sem "cmp.le.ud" (a b) :bool (:u32 :u32) :emit ("cmp" 6 0 "ud") (b2i (<= a b)))
(defi915-sem "cmp.g.ud" (a b) :bool (:u32 :u32) :emit ("cmp" 3 0 "ud") (b2i (> a b)))
(defi915-sem "cmp.ge.ud" (a b) :bool (:u32 :u32) :emit ("cmp" 4 0 "ud") (b2i (>= a b)))
(defi915-sem "cmp.l.d" (a b) :bool (:u32 :u32) :emit ("cmp" 5 0 "d") (b2i (< (sext 32 a) (sext 32 b))))
(defi915-sem "cmp.le.d" (a b) :bool (:u32 :u32) :emit ("cmp" 6 0 "d") (b2i (<= (sext 32 a) (sext 32 b))))
(defi915-sem "cmp.g.d" (a b) :bool (:u32 :u32) :emit ("cmp" 3 0 "d") (b2i (> (sext 32 a) (sext 32 b))))
(defi915-sem "cmp.ge.d" (a b) :bool (:u32 :u32) :emit ("cmp" 4 0 "d") (b2i (>= (sext 32 a) (sext 32 b))))

;;; ---- predicates (flags) and a predicated sel
(defi915-sem "and.f" (a b) :bool (:bool :bool) :emit ("and" 0 0 "uw") (logand a b))
(defi915-sem "or.f" (a b) :bool (:bool :bool) :emit ("or" 0 0 "uw") (logior a b))
(defi915-sem "xor.f" (a b) :bool (:bool :bool) :emit ("xor" 0 0 "uw") (logxor a b))
(defi915-sem "not.f" (a) :bool (:bool) :emit ("xor" 0 0 "uw") (logxor a 1))
(defi915-sem "sel" (a b c) :u32 (:u32 :u32 :bool) :emit ("sel" 0 0 "ud") (if (= c 1) a b))

;;; ---- floats (F, binary32): core's IEEE primitives, as grv.lisp's float kinds mean them
;;;
;;; The EU in IEEE mode ([KBLPRM7] "IEEE Floating Point Mode"): add, mul and mad round to nearest even,
;;; mad fused ("FMA (fused multiply add, mad instruction)" among the operations precise to 0.5 ulp), the
;;; rounding mode cr0.0[5:4] (00 RTNE, set by the thread's dispatch). Denormals are flushed unless cr0.0
;;; bit 7 (Single Precision Denorm Mode) is set: the back end sets it, and bit 10 (Half Precision Denorm
;;; Mode), first in every kernel (grvi915.lisp's prologue). Float to integer: toward zero (cr0.0 bit 12 0),
;;; saturated, a NaN 0 ("Floating-Point to Integer Conversion"); integer to float in the rounding mode.
;;; The comparisons' conditions on F: ordered but ne, which is true where either is a NaN ("Normal
;;; comparison of NE ... returns TRUE"): cmp.nz.f is not grv's fne. min and max are sel.l and sel.ge on F
;;; ([MESAINTEL] brw_from_nir.cpp: nir_op_fmin, emit_minmax with BRW_CONDITIONAL_L): a quiet NaN gives the
;;; other. rndd and rndz round to an integral float in their own mode, signs and zeros kept.
;;; The fifth of :emit is the destination's type (the source's when absent): a mov that converts.
;;; A form's body is what the device computes as far as tests/isa/i915/grvf*.lisp measured it; a form of
;;; :approx t (gen 9's MATH on F) computes only near its body: it is offered for a kind of :approx-ok
;;; under the unsafe float model only (src/isel/grvrules.lisp).
(defi915-sem "add.f" (a b) :u32 (:u32 :u32) :emit ("add" 0 0 "f") (fadd :f32 :rne a b))
(defi915-sem "add.neg.f" (a b) :u32 (:u32 :u32) :emit ("add" 0 1 "f") (fsub :f32 :rne a b))
(defi915-sem "mul.f" (a b) :u32 (:u32 :u32) :emit ("mul" 0 0 "f") (fmul :f32 :rne a b))
;; mad: dst = src0 + src1 * src2, three sources in Align16; the plan's operands A B C are src1 src2 src0
(defi915-sem "mad.f" (a b c) :u32 (:u32 :u32 :u32) :cost 2 :emit ("mad" 0 0 "f") (ffma :f32 :rne a b c))
(defi915-sem "sel.l.f" (a b) :u32 (:u32 :u32) :emit ("sel" 5 0 "f") (fminnum :f32 a b))
(defi915-sem "sel.ge.f" (a b) :u32 (:u32 :u32) :emit ("sel" 4 0 "f") (fmaxnum :f32 a b))
(defi915-sem "rndd.f" (a) :u32 (:u32) :emit ("rndd" 0 0 "f") (fround-int :f32 :rdn a))
(defi915-sem "rndz.f" (a) :u32 (:u32) :emit ("rndz" 0 0 "f") (fround-int :f32 :rtz a))
(defi915-sem "rnde.f" (a) :u32 (:u32) :emit ("rnde" 0 0 "f") (fround-int :f32 :rne a))
(defi915-sem "cmp.l.f" (a b) :bool (:u32 :u32) :emit ("cmp" 5 0 "f") (flt :f32 a b))
(defi915-sem "cmp.le.f" (a b) :bool (:u32 :u32) :emit ("cmp" 6 0 "f") (fle :f32 a b))
(defi915-sem "cmp.z.f" (a b) :bool (:u32 :u32) :emit ("cmp" 1 0 "f") (feq :f32 a b))
(defi915-sem "cmp.nz.f" (a b) :bool (:u32 :u32) :emit ("cmp" 2 0 "f") (logxor (feq :f32 a b) 1))
(defi915-sem "cmp.g.f" (a b) :bool (:u32 :u32) :emit ("cmp" 3 0 "f") (flt :f32 b a))
(defi915-sem "cmp.ge.f" (a b) :bool (:u32 :u32) :emit ("cmp" 4 0 "f") (fle :f32 b a))
(defi915-sem "mov.f.d" (a) :u32 (:u32) :emit ("mov" 0 0 "d" "f") (int-to-f :f32 :rne (sext 32 a)))
(defi915-sem "mov.f.ud" (a) :u32 (:u32) :emit ("mov" 0 0 "ud" "f") (int-to-f :f32 :rne a))
(defi915-sem "mov.d.f" (a) :u32 (:u32) :emit ("mov" 0 0 "f" "d")
  (wrap 32 (fcvt-to-int :f32 :rtz a -2147483648 2147483647)))
(defi915-sem "mov.ud.f" (a) :u32 (:u32) :emit ("mov" 0 0 "f" "ud") (fcvt-to-int :f32 :rtz a 0 4294967295))
;; binary16 in a dword's low half (the high half 0): mov of F to HF at a stride of 2, the dword cleared
;; first; HF to F reads the low halves (<16;8,2>:hf)
(defi915-sem "mov.hf.f" (a) :u32 (:u32) :emit ("mov" 0 0 "f" "hf") (fcvt :f16 :f32 :rne a))
(defi915-sem "mov.f.hf" (a) :u32 (:u32) :emit ("mov" 0 0 "hf" "f") (fcvt :f32 :f16 :rne (logand a #xFFFF)))

;;; ---- gen 9's extended math on F ([KBLPRM7] "math - Extended Math Function": function codes, precision,
;;; special values; a denormal source is a zero there): the unsafe float model's forms only
(defi915-sem "math.inv" (a) :u32 (:u32) :approx t :cost 8 :emit ("math" 1 0 "f") (fdiv :f32 :rne #x3F800000 a))
(defi915-sem "math.log" (a) :u32 (:u32) :approx t :cost 8 :emit ("math" 2 0 "f") (flog2 :f32 a))
(defi915-sem "math.exp" (a) :u32 (:u32) :approx t :cost 8 :emit ("math" 3 0 "f") (fexp2 :f32 a))
(defi915-sem "math.sqrt" (a) :u32 (:u32) :approx t :cost 8 :emit ("math" 4 0 "f") (fsqrt :f32 :rne a))
(defi915-sem "math.rsq" (a) :u32 (:u32) :approx t :cost 8 :emit ("math" 5 0 "f")
  (fdiv :f32 :rne #x3F800000 (fsqrt :f32 :rne a)))
(defi915-sem "math.sin" (a) :u32 (:u32) :approx t :cost 8 :emit ("math" 6 0 "f") (fsin :f32 a))
(defi915-sem "math.cos" (a) :u32 (:u32) :approx t :cost 8 :emit ("math" 7 0 "f") (fcos :f32 a))
(defi915-sem "math.fdiv" (a b) :u32 (:u32 :u32) :approx t :cost 16 :emit ("math" 9 0 "f") (fdiv :f32 :rne a b))
;; POW: [KBLPRM7] gives 8192 ULP; the kind's meaning is core's fpow
(defi915-sem "math.pow" (a b) :u32 (:u32 :u32) :approx t :cost 16 :emit ("math" 10 0 "f") (fpow :f32 a b))

;;; ---- remaining single-lane integer, bit, and float ALU opcodes ([KBLPRM7], [MESAINTEL] brw/elk)
;;; Forms with :host nil document full EU ISA semantics (and execute on euexec where Pre_Xe has the
;;; opcode) without altering the verified Gen 9 scalar host tile set in src/isel/i915.lisp.

;; Bit manipulation: BFREV, FBL, FBH (unsigned/signed), ROL, ROR, BFI1, BFI2, BFE (unsigned/signed)
(defi915-sem "bfrev" (a) :u32 (:u32) :host nil :emit ("bfrev" 0 0 "ud") (bitrev 32 a))
(defi915-sem "fbl" (a) :u32 (:u32) :host nil :emit ("fbl" 0 0 "ud") (if (= a 0) #xFFFFFFFF (ctz 32 a)))
(defi915-sem "fbh.ud" (a) :u32 (:u32) :host nil :emit ("fbh" 0 0 "ud") (if (= a 0) #xFFFFFFFF (clz 32 a)))
(defi915-sem "fbh.d" (a) :u32 (:u32) :host nil :emit ("fbh" 0 0 "d")
  (let ((x (if (logbitp 31 a) (logxor a #xFFFFFFFF) a)))
    (if (= x 0) #xFFFFFFFF (clz 32 x))))
(defi915-sem "rol" (a b) :u32 (:u32 :u32) :host nil :emit ("rol" 0 0 "ud") (rotl 32 a (logand b 31)))
(defi915-sem "ror" (a b) :u32 (:u32 :u32) :host nil :emit ("ror" 0 0 "ud") (rotr 32 a (logand b 31)))
(defi915-sem "bfi1" (a b) :u32 (:u32 :u32) :host nil :emit ("bfi1" 0 0 "ud")
  (let ((w (logand a 31)) (o (logand b 31)))
    (if (= w 0) 0 (wrap 32 (ash (- (ash 1 w) 1) o)))))
(defi915-sem "bfi2" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("bfi2" 0 0 "ud")
  (logior (logand b a) (logand c (wrap 32 (lognot a)))))
(defi915-sem "bfe.ud" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("bfe" 0 0 "ud")
  (let ((w (logand a 31)) (o (logand b 31)))
    (if (= w 0) 0 (logand (ash c (- o)) (- (ash 1 w) 1)))))
(defi915-sem "bfe.d" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("bfe" 0 0 "d")
  (let ((w (logand a 31)) (o (logand b 31)))
    (if (= w 0) 0
        (let ((raw (logand (ash c (- o)) (- (ash 1 w) 1))))
          (if (logbitp (- w 1) raw) (logior raw (wrap 32 (ash -1 w))) raw)))))

;; Float rounding / fraction / interpolation / NaN-propagating compare / 3-src conditional select
(defi915-sem "frc.f" (a) :u32 (:u32) :host nil :emit ("frc" 0 0 "f") (fsub :f32 :rne a (fround-int :f32 :rdn a)))
(defi915-sem "rndu.f" (a) :u32 (:u32) :host nil :emit ("rndu" 0 0 "f") (fround-int :f32 :rup a))
(defi915-sem "lrp.f" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("lrp" 0 0 "f")
  (fadd :f32 :rne (fmul :f32 :rne a b) (fmul :f32 :rne (fsub :f32 :rne #x3F800000 a) c)))
(defi915-sem "madm.f" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("madm" 0 0 "f") (ffma :f32 :rne b c a))
(defi915-sem "cmpn.z.f" (a b) :bool (:u32 :u32) :host nil :emit ("cmpn" 1 0 "f")
  (if (or (fnan-p :f32 a) (fnan-p :f32 b)) 1 (feq :f32 a b)))
(defi915-sem "cmpn.nz.f" (a b) :bool (:u32 :u32) :host nil :emit ("cmpn" 2 0 "f")
  (if (or (fnan-p :f32 a) (fnan-p :f32 b)) 1 (logxor (feq :f32 a b) 1)))
(defi915-sem "cmpn.g.f" (a b) :bool (:u32 :u32) :host nil :emit ("cmpn" 3 0 "f")
  (if (or (fnan-p :f32 a) (fnan-p :f32 b)) 1 (flt :f32 b a)))
(defi915-sem "cmpn.ge.f" (a b) :bool (:u32 :u32) :host nil :emit ("cmpn" 4 0 "f")
  (if (or (fnan-p :f32 a) (fnan-p :f32 b)) 1 (fle :f32 b a)))
(defi915-sem "cmpn.l.f" (a b) :bool (:u32 :u32) :host nil :emit ("cmpn" 5 0 "f")
  (if (or (fnan-p :f32 a) (fnan-p :f32 b)) 1 (flt :f32 a b)))
(defi915-sem "cmpn.le.f" (a b) :bool (:u32 :u32) :host nil :emit ("cmpn" 6 0 "f")
  (if (or (fnan-p :f32 a) (fnan-p :f32 b)) 1 (fle :f32 a b)))
(defi915-sem "csel.z.ud" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("csel" 1 0 "ud") (if (= c 0) a b))
(defi915-sem "csel.nz.ud" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("csel" 2 0 "ud") (if (/= c 0) a b))
(defi915-sem "csel.g.d" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("csel" 3 0 "d") (if (> (sext 32 c) 0) a b))
(defi915-sem "csel.ge.d" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("csel" 4 0 "d") (if (>= (sext 32 c) 0) a b))
(defi915-sem "csel.l.d" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("csel" 5 0 "d") (if (< (sext 32 c) 0) a b))
(defi915-sem "csel.le.d" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("csel" 6 0 "d") (if (<= (sext 32 c) 0) a b))
(defi915-sem "csel.l.f" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("csel" 5 0 "f") (if (= (flt :f32 c 0) 1) a b))
(defi915-sem "csel.ge.f" (a b c) :u32 (:u32 :u32 :u32) :host nil :emit ("csel" 4 0 "f") (if (= (fle :f32 0 c) 1) a b))

;; Integer rounding average, carry/borrow, accumulator multiply-accumulate, Xe/Xe2/Xe3P ALU
(defi915-sem "avg.ud" (a b) :u32 (:u32 :u32) :host nil :emit ("avg" 0 0 "ud") (ash (+ a b 1) -1))
(defi915-sem "avg.d" (a b) :u32 (:u32 :u32) :host nil :emit ("avg" 0 0 "d")
  (wrap 32 (ash (+ (sext 32 a) (sext 32 b) 1) -1)))
(defi915-sem "addc.ud" (a b) :u32 (:u32 :u32) :host nil :emit ("addc" 0 0 "ud") (wrap 32 (+ a b)))
(defi915-sem "subb.ud" (a b) :u32 (:u32 :u32) :host nil :emit ("subb" 0 0 "ud") (wrap 32 (- a b)))
(defi915-sem "mac.f" (acc a b) :u32 (:u32 :u32 :u32) :host nil (fadd :f32 :rne acc (fmul :f32 :rne a b)))
(defi915-sem "mac.d" (acc a b) :u32 (:u32 :u32 :u32) :host nil (wrap 32 (+ (sext 32 acc) (* (sext 32 a) (sext 32 b)))))
(defi915-sem "mach.ud" (a b) :u32 (:u32 :u32) :host nil :emit ("mach" 0 0 "ud") (wrap 32 (ash (* a b) -32)))
(defi915-sem "mach.d" (a b) :u32 (:u32 :u32) :host nil :emit ("mach" 0 0 "d")
  (wrap 32 (ash (* (sext 32 a) (sext 32 b)) -32)))
(defi915-sem "macl.ud" (acc a b) :u32 (:u32 :u32 :u32) :host nil (wrap 32 (+ acc (* a b))))
(defi915-sem "mullh.lo.ud" (a b) :u32 (:u32 :u32) :host nil (wrap 32 (* a b)))
(defi915-sem "mullh.hi.ud" (a b) :u32 (:u32 :u32) :host nil (wrap 32 (ash (* a b) -32)))
(defi915-sem "add3.ud" (a b c) :u32 (:u32 :u32 :u32) :host nil (wrap 32 (+ a b c)))
(defi915-sem "bfn.ud" (a b c lut) :u32 (:u32 :u32 :u32 :u32) :host nil
  (let ((na (wrap 32 (lognot a))) (nb (wrap 32 (lognot b))) (nc (wrap 32 (lognot c))))
    (logior (if (logbitp 0 lut) (logand na nb nc) 0)
            (if (logbitp 1 lut) (logand na nb c) 0)
            (if (logbitp 2 lut) (logand na b nc) 0)
            (if (logbitp 3 lut) (logand na b c) 0)
            (if (logbitp 4 lut) (logand a nb nc) 0)
            (if (logbitp 5 lut) (logand a nb c) 0)
            (if (logbitp 6 lut) (logand a b nc) 0)
            (if (logbitp 7 lut) (logand a b c) 0))))
(defi915-sem "dp4a.ud" (acc a b) :u32 (:u32 :u32 :u32) :host nil
  (wrap 32 (+ acc
              (* (ldb (byte 8 0) a) (ldb (byte 8 0) b))
              (* (ldb (byte 8 8) a) (ldb (byte 8 8) b))
              (* (ldb (byte 8 16) a) (ldb (byte 8 16) b))
              (* (ldb (byte 8 24) a) (ldb (byte 8 24) b)))))
(defi915-sem "dp4a.d" (acc a b) :u32 (:u32 :u32 :u32) :host nil
  (wrap 32 (+ (sext 32 acc)
              (* (sext 8 (ldb (byte 8 0) a)) (sext 8 (ldb (byte 8 0) b)))
              (* (sext 8 (ldb (byte 8 8) a)) (sext 8 (ldb (byte 8 8) b)))
              (* (sext 8 (ldb (byte 8 16) a)) (sext 8 (ldb (byte 8 16) b)))
              (* (sext 8 (ldb (byte 8 24) a)) (sext 8 (ldb (byte 8 24) b))))))
(defi915-sem "srnd.hf.f" (a r) :u32 (:u32 :u32) :host nil
  ;; stochastic rounding f32 -> f16: add low 13 random bits to f32 significand before truncation (finite)
  (if (or (finf-p :f32 a) (fnan-p :f32 a))
      (fcvt :f16 :f32 :rtz a)
      (fcvt :f16 :f32 :rtz (wrap 32 (+ a (logand r #x1FFF))))))
(defi915-sem "dpas.f" (acc a b) :u32 (:u32 :u32 :u32) :host nil
  ;; systolic dot-product accumulate (one dword pair of packed fp16 lanes into fp32 accumulator)
  (fadd :f32 :rne
        (fadd :f32 :rne acc
              (fmul :f32 :rne (fcvt :f32 :f16 :rne (ldb (byte 16 0) a)) (fcvt :f32 :f16 :rne (ldb (byte 16 0) b))))
        (fmul :f32 :rne (fcvt :f32 :f16 :rne (ldb (byte 16 16) a)) (fcvt :f32 :f16 :rne (ldb (byte 16 16) b)))))

;; Vector dot products, line/plane interpolation, indexed/system moves, and legacy ELK arithmetic/conv
(defi915-sem "dp2.f" (ax ay bx by) :u32 (:u32 :u32 :u32 :u32) :host nil
  (fadd :f32 :rne (fmul :f32 :rne ax bx) (fmul :f32 :rne ay by)))
(defi915-sem "dp3.f" (ax ay az bx by bz) :u32 (:u32 :u32 :u32 :u32 :u32 :u32) :host nil
  (fadd :f32 :rne (fadd :f32 :rne (fmul :f32 :rne ax bx) (fmul :f32 :rne ay by)) (fmul :f32 :rne az bz)))
(defi915-sem "dp4.f" (ax ay az aw bx by bz bw) :u32 (:u32 :u32 :u32 :u32 :u32 :u32 :u32 :u32) :host nil
  (fadd :f32 :rne (fadd :f32 :rne (fmul :f32 :rne ax bx) (fmul :f32 :rne ay by))
        (fadd :f32 :rne (fmul :f32 :rne az bz) (fmul :f32 :rne aw bw))))
(defi915-sem "dph.f" (ax ay az bx by bz bw) :u32 (:u32 :u32 :u32 :u32 :u32 :u32 :u32) :host nil
  (fadd :f32 :rne (fadd :f32 :rne (fmul :f32 :rne ax bx) (fmul :f32 :rne ay by))
        (fadd :f32 :rne (fmul :f32 :rne az bz) bw)))
(defi915-sem "line.f" (p q x) :u32 (:u32 :u32 :u32) :host nil (fadd :f32 :rne (fmul :f32 :rne p x) q))
(defi915-sem "pln.f" (p q c x y) :u32 (:u32 :u32 :u32 :u32 :u32) :host nil
  (fadd :f32 :rne (fadd :f32 :rne (fmul :f32 :rne p x) (fmul :f32 :rne q y)) c))
(defi915-sem "movi" (a off) :u32 (:u32 :u32) :host nil (progn off a))
(defi915-sem "smov" (a mask) :u32 (:u32 :u32) :host nil (logand a mask))
(defi915-sem "dim" (a) :u32 (:u32) :host nil a)
(defi915-sem "f32to16" (a) :u32 (:u32) :host nil (fcvt :f16 :f32 :rne a))
(defi915-sem "f16to32" (a) :u32 (:u32) :host nil (fcvt :f32 :f16 :rne (logand a #xFFFF)))
(defi915-sem "sad2.ud" (a b) :u32 (:u32 :u32) :host nil
  (wrap 32 (+ (abs (- (ldb (byte 8 0) a) (ldb (byte 8 0) b)))
              (abs (- (ldb (byte 8 8) a) (ldb (byte 8 8) b))))))
(defi915-sem "sada2.ud" (acc a b) :u32 (:u32 :u32 :u32) :host nil
  (wrap 32 (+ acc
              (abs (- (ldb (byte 8 0) a) (ldb (byte 8 0) b)))
              (abs (- (ldb (byte 8 8) a) (ldb (byte 8 8) b))))))

;;; ---- control flow, sends, synchronization, nop, illegal, and legacy ELK flow ([KBLPRM7], [MESAINTEL])
;;; Control-flow forms model per-channel execution mask (emask) and instruction pointer (ip) transitions;
;;; Gen 9's euexec.lisp executes if/else/endif/while/break/continue/send/nop directly on a SIMD thread.

(defi915-sem "nop" () :u32 () :cost 2 :host nil 0)
(defi915-sem "nenop" () :u32 () :cost 2 :host nil 0)
(defi915-sem "illegal" () :u32 () :cost 2 :host nil (undefined-behavior))
(defi915-sem "sync" (fc) :u32 (:u32) :cost 2 :host nil (progn fc 0))
(defi915-sem "wait" (nreg) :u32 (:u32) :cost 2 :host nil (if (> nreg 0) (- nreg 1) 0))

;; Shared-function messages: send / sendc / sends / sendsc / sendg / sendgc
(defi915-sem "send" (sfid desc) :u32 (:u32 :u32) :cost 20 :host nil (logior (ash sfid 28) (logand desc #x0FFFFFFF)))
(defi915-sem "sendc" (sfid desc) :u32 (:u32 :u32) :cost 20 :host nil (logior (ash sfid 28) (logand desc #x0FFFFFFF)))
(defi915-sem "sends" (sfid desc) :u32 (:u32 :u32) :cost 20 :host nil (logior (ash sfid 28) (logand desc #x0FFFFFFF)))
(defi915-sem "sendsc" (sfid desc) :u32 (:u32 :u32) :cost 20 :host nil (logior (ash sfid 28) (logand desc #x0FFFFFFF)))
(defi915-sem "sendg" (sfid desc) :u32 (:u32 :u32) :cost 20 :host nil (logior (ash sfid 28) (logand desc #x0FFFFFFF)))
(defi915-sem "sendgc" (sfid desc) :u32 (:u32 :u32) :cost 20 :host nil (logior (ash sfid 28) (logand desc #x0FFFFFFF)))

;; Structured and unstructured per-channel control flow (returns updated channel mask or target IP)
(defi915-sem "if" (emask pred) :u32 (:u32 :u32) :cost 4 :host nil (logand emask pred))
(defi915-sem "else" (outer taken) :u32 (:u32 :u32) :cost 4 :host nil (logand outer (wrap 32 (lognot taken))))
(defi915-sem "endif" (outer) :u32 (:u32) :cost 4 :host nil outer)
(defi915-sem "while" (emask ip jip) :u32 (:u32 :u32 :u32) :cost 4 :host nil (if (/= emask 0) (wrap 32 (+ ip jip)) (wrap 32 (+ ip 16))))
(defi915-sem "break" (emask pred) :u32 (:u32 :u32) :cost 4 :host nil (logand emask (wrap 32 (lognot pred))))
(defi915-sem "continue" (emask pred) :u32 (:u32 :u32) :cost 4 :host nil (logand emask (wrap 32 (lognot pred))))
(defi915-sem "goto" (emask pred) :u32 (:u32 :u32) :cost 4 :host nil (logand emask (wrap 32 (lognot pred))))
(defi915-sem "join" (emask waitmask) :u32 (:u32 :u32) :cost 4 :host nil (logior emask waitmask))
(defi915-sem "halt" (emask pred) :u32 (:u32 :u32) :cost 4 :host nil (logand emask (wrap 32 (lognot pred))))
(defi915-sem "jmpi" (ip off) :u32 (:u32 :u32) :cost 4 :host nil (wrap 32 (+ ip off)))
(defi915-sem "brd" (emask pred ip jip) :u32 (:u32 :u32 :u32 :u32) :cost 4 :host nil
  (if (/= (logand emask pred) 0) (wrap 32 (+ ip jip)) (wrap 32 (+ ip 16))))
(defi915-sem "brc" (emask pred ip jip uip) :u32 (:u32 :u32 :u32 :u32 :u32) :cost 4 :host nil
  (let ((taken (logand emask pred)))
    (cond ((= taken 0) (wrap 32 (+ ip uip)))
          ((/= taken emask) (wrap 32 (+ ip jip)))
          (t (wrap 32 (+ ip 16))))))
(defi915-sem "call" (ip jip) :u32 (:u32 :u32) :cost 4 :host nil (wrap 32 (+ ip jip)))
(defi915-sem "calla" (target) :u32 (:u32) :cost 4 :host nil target)
(defi915-sem "ret" (ret-ip) :u32 (:u32) :cost 4 :host nil ret-ip)

;; Legacy Gen4-Gen6 ELK control-flow mask ops
(defi915-sem "iff" (emask pred) :u32 (:u32 :u32) :cost 4 :host nil (logand emask pred))
(defi915-sem "do" (emask) :u32 (:u32) :cost 4 :host nil emask)
(defi915-sem "case" (emask pred) :u32 (:u32 :u32) :cost 4 :host nil (logand emask pred))
(defi915-sem "msave" (emask) :u32 (:u32) :cost 4 :host nil emask)
(defi915-sem "mrest" (saved) :u32 (:u32) :cost 4 :host nil saved)
(defi915-sem "push" (emask) :u32 (:u32) :cost 4 :host nil emask)
(defi915-sem "fork" (emask pred) :u32 (:u32 :u32) :cost 4 :host nil (logand emask pred))
(defi915-sem "pop" (saved n) :u32 (:u32 :u32) :cost 4 :host nil (progn n saved))
