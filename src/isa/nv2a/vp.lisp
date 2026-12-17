;;;; vp.lisp - the NV2A vertex program: encodings, semantics on the shading machine, the interpreter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The program lives in the transform engine: 136 slots of four 32-bit words
;;;; W0..W3 (NV2A-PROGRAM, uploaded with NV097_SET_TRANSFORM_PROGRAM), run from
;;;; TRANSFORM_PROGRAM_START until a slot with its FINAL bit. One slot issues a
;;;; MAC operation (the multiply-accumulate unit) and an ILU operation (the
;;;; inverse/logarithm unit) together, so the word is two ISAs over the same 128
;;;; bits (W0 the most significant, as the RSX's vertex program, the NV2A's
;;;; successor, in src/isa/rsx/vp.lisp), each ignoring the other's opcode:
;;;;
;;;;   NV2A-VPM  the MAC slot, W1 bits 21-24  (MOV MUL ADD MAD DP3 DPH DP4 DST MIN MAX SLT SGE ARL)
;;;;   NV2A-VPI  the ILU slot, W1 bits 25-27  (MOV RCP RCC RSQ EXP LOG LIT)
;;;;
;;;; Fields [NV2AVSH] (nv2a_vsh_disassembler.c; the same table as [XEMU]'s
;;;; vsh-prog.c, read for facts only):
;;;;   W0  not used
;;;;   W1  ilu:3 (25), mac:4 (21), const:8 (13) the constant, vin:4 (9) the input,
;;;;       aneg:1 (8), aswz:8 (0: x the highest two bits, w the lowest)
;;;;   W2  ar:4 (28) amux:2 (26) bneg:1 (25) bswz:8 (17) br:4 (13) bmux:2 (11) cneg:1 (10)
;;;;       cswz:8 (2) crh:2 (0)
;;;;   W3  crl:2 (30) cmux:2 (28) macm:4 (24) outr:4 (20) ilum:4 (16) outm:4 (12) orb:1 (11)
;;;;       outa:8 (3) omux:1 (2) a0x:1 (1) final:1 (0)
;;;; Three source operands A B C: MUX 1 a temporary (R0-R11; R12 reads the
;;;; position output oPos), 2 the input VIN, 3 the constant CONST (plus a0.x
;;;; when A0X). The MAC reads A, B and C as its operation needs (ADD: A and C);
;;;; the ILU reads C, and RCP RCC RSQ EXP LOG its x only. A write mask has x at
;;;; bit 3 and w at bit 0. Results: the MAC to temporary OUTR (MACM); the ILU to
;;;; temporary OUTR (ILUM), or to R1 when a MAC operation is paired with it (a
;;;; paired MAC's write to R1 is dropped: [XEMU]); one more write (OUTM) of the
;;;; unit OMUX names (0 MAC, 1 ILU) to output OUTA (ORB 1) or to constant OUTA
;;;; (ORB 0, a program that writes constants: [NV2AVSH] *(unverified on hardware)*).
;;;; ARL writes a0 instead of a temporary. Both units read their sources before
;;;; either writes ([NV2AVSH] prepare_inputs).
;;;;
;;;; Arithmetic [NV2AVSH] (nv2a_vsh_cpu.c), in the lane vocabulary of
;;;; src/core/shade.lisp so that src/isel/guest-nv2a.lisp can lower it:
;;;;  - a product that is infinite although neither factor is (an overflow) is
;;;;    the largest finite float of its sign with the same top exponent bits
;;;;    (bits & #xFF000000) + #x7FFFFF (fix_inf_mult); MUL, MAD, the dot
;;;;    products and DST multiply so; a dot product's infinite sum is fixed the same way;
;;;;  - SLT and SGE take -0 < +0;
;;;;  - RCP: 1 of 1, a signed infinity of a zero; RCC clamps |1/x| to
;;;;    [5.42101e-20, 1.884467e19] (the upper bound as bits #x5F800000);
;;;;    RSQ of |x|, of 0 +inf;
;;;;  - LOG: (exponent, mantissa in [1, 2), log2 |x|, 1) from |x|'s bits; the
;;;;    exponent is signed here ([NV2AVSH] converts it as unsigned, which its
;;;;    comment marks to be checked on hardware) *(unverified)*;
;;;;  - LIT: the power clamped to +-127.9961;
;;;;  - ARL: a0 := floor(x + 0.001).

(in-package :isa.nv2a)

(defisa nv2a-vpm :width 128 :endian :big :state shade :doc "The NV2A vertex program, MAC slot")
(defisa nv2a-vpi :width 128 :endian :big :state shade :doc "The NV2A vertex program, ILU slot")

(defconstant +nvp-slots+ 136)
(defconstant +nvp-temps+ 12)
(defconstant +nvp-outputs+ 13)
(defconstant +nvp-constants+ 192)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun nvp-encoding (mac ilu)
    "the 128-bit encoding with the MAC opcode MAC and the ILU opcode ILU (nil: not decoded)"
    (concatenate 'string
                 "-------------------------------- "
                 "---- " (if ilu (format nil "~3,'0B" ilu) "---") " " (if mac (format nil "~4,'0B" mac) "----")
                 " const:8 vin:4 aneg:1 aswz:8 "
                 "ar:4 amux:2 bneg:1 bswz:8 br:4 bmux:2 cneg:1 cswz:8 crh:2 "
                 "crl:2 cmux:2 macm:4 outr:4 ilum:4 outm:4 orb:1 outa:8 omux:1 a0x:1 final:1")))

;; (defnvp mac|ilu name opcode doc body...): one operation of a slot
(defmacro defnvp (slot name opcode doc &body body)
  (ecase slot
    (mac `(definsn nv2a-vpm ,name ,(nvp-encoding opcode nil) (:doc ,doc) ,@body))
    (ilu `(definsn nv2a-vpi ,name ,(nvp-encoding nil opcode) (:doc ,doc) ,@body))))

;;; ---- operands ------------------------------------------------------------------------------------

(defun nvp-sel (swz)
  "core's swizzle selector (component k from bits 2k) of an 8-bit swizzle field (x the highest two bits)"
  (declare (type u8 swz))
  (logior (ldb (byte 2 6) swz) (ash (ldb (byte 2 4) swz) 2) (ash (ldb (byte 2 2) swz) 4) (ash (ldb (byte 2 0) swz) 6)))

(defun nvp-mask (m)
  "a write mask (x bit 3) as core's mask (x bit 0)"
  (declare (type (unsigned-byte 4) m))
  (logior (ldb (byte 1 3) m) (ash (ldb (byte 1 2) m) 1) (ash (ldb (byte 1 1) m) 2) (ash (ldb (byte 1 0) m) 3)))

(defvec nvp-operand-value ((raw vec4) (sel (unsigned-byte 8)) (neg (unsigned-byte 1)))
  "a source's register RAW swizzled by SEL, negated (NEG)"
  (fmap (x) (if (= neg 1) (fneg :f32 x) x) (vec4-swizzle raw sel)))

(defun nvp-register (sh mux r vin const a0x)
  "the register a source reads: MUX 1 temporary R (12 the position output), 2 input VIN, 3 constant CONST
   (plus a0.x when A0X; an index outside 0-191 reads 0 *(unverified)*)"
  (declare (type shade sh) (type (unsigned-byte 2) mux) (type (unsigned-byte 4) r vin) (type u8 const)
           (type (unsigned-byte 1) a0x))
  (case mux
    (1 (cond ((< r 12) (shade-temp sh r)) ((= r 12) (shade-out sh 0)) (t 0)))
    (2 (shade-in sh vin))
    (3 (let ((i (if (= a0x 1) (+ const (sext 32 (vec4-ref (shade-addr sh 0) 0))) const)))
         (declare (type (signed-byte 64) i))
         (if (and (>= i 0) (< i 192)) (shade-const sh i) 0)))
    (otherwise 0)))

(defun nvp-source (sh insn k)
  "source K (0 A, 1 B, 2 C) of INSN, swizzled and negated"
  (declare (type shade sh) (type (unsigned-byte 128) insn) (type (unsigned-byte 2) k))
  (let ((vin (ldb (byte 4 73) insn)) (const (ldb (byte 8 77) insn)) (a0x (ldb (byte 1 1) insn)))
    (case k
      (0 (nvp-operand-value (nvp-register sh (ldb (byte 2 58) insn) (ldb (byte 4 60) insn) vin const a0x)
                            (nvp-sel (ldb (byte 8 64) insn)) (ldb (byte 1 72) insn)))
      (1 (nvp-operand-value (nvp-register sh (ldb (byte 2 43) insn) (ldb (byte 4 45) insn) vin const a0x)
                            (nvp-sel (ldb (byte 8 49) insn)) (ldb (byte 1 57) insn)))
      (otherwise
       (nvp-operand-value (nvp-register sh (ldb (byte 2 28) insn)
                                        (logior (ash (ldb (byte 2 32) insn) 2) (ldb (byte 2 30) insn)) vin const a0x)
                          (nvp-sel (ldb (byte 8 34) insn)) (ldb (byte 1 42) insn))))))

;; inside a DEFNVP body: source A B or C; its x in every lane
(defmacro nvp-src (k) `(nvp-source cpu insn ,(ecase k (a 0) (b 1) (c 2))))
(defmacro nvp-srcx (k) `(vec4-swizzle (nvp-src ,k) 0))

;;; ---- results: staged, written after both units read --------------------------------------------------

;; The MAC's result waits in condition register 0, the ILU's in 1 (the NV2A has no condition
;; registers); NVP-STEP writes both after both ran.
(defmacro nvp-mac (v) `(shade-set-cc cpu 0 ,v))
(defmacro nvp-ilu (v) `(shade-set-cc cpu 1 ,v))

;;; ---- arithmetic ----------------------------------------------------------------------------------

(deflane nvp-fix-inf (x)
  "an infinity as the largest finite float with the same sign and top exponent bits; other values as they are"
  (if (= (logand x #x7FFFFFFF) #x7F800000) (+ (logand x #xFF000000) #x7FFFFF) x))

(deflane nvp-mul-lane (a b)
  "A * B as the NV2A multiplies: an infinite product of finite factors is fixed (NVP-FIX-INF)"
  (if (= (logand a #x7FFFFFFF) #x7F800000)
      (fmul :f32 :rne a b)
      (if (= (logand b #x7FFFFFFF) #x7F800000)
          (fmul :f32 :rne a b)
          (nvp-fix-inf (fmul :f32 :rne a b)))))

(deflane nvp-lt-lane (a b)
  "1 when A < B, or A is -0 and B +0 (the NV2A's SLT)"
  (if (= (flt :f32 a b) 1) 1 (if (= a #x80000000) (if (= b 0) 1 0) 0)))

(defun nvp-dot (n a b homogeneous)
  "the sum of the first N products (HOMOGENEOUS: plus B's w), in order, the infinite sum fixed"
  (declare (type (unsigned-byte 3) n) (type vec4 a b) (type (unsigned-byte 1) homogeneous))
  (let ((s (nvp-mul-lane (vec4-ref a 0) (vec4-ref b 0))))
    (declare (type u32 s))
    (dotimes (k (- n 1))
      (setq s (fadd :f32 :rne s (nvp-mul-lane (vec4-ref a (+ k 1)) (vec4-ref b (+ k 1))))))
    (nvp-fix-inf (if (= homogeneous 1) (fadd :f32 :rne s (vec4-ref b 3)) s))))

;;; ---- MAC operations ------------------------------------------------------------------------------

(defnvp mac mnop 0 "No operation")
(defnvp mac mmov 1 "Move A" (nvp-mac (fmap (a) a (nvp-src a))))
(defnvp mac mmul 2 "A * B" (nvp-mac (fmap (a b) (nvp-mul-lane a b) (nvp-src a) (nvp-src b))))
(defnvp mac madd 3 "A + C" (nvp-mac (fmap (a c) (fadd :f32 :rne a c) (nvp-src a) (nvp-src c))))
(defnvp mac mmad 4 "A * B + C, rounded twice"
  (nvp-mac (fmap (a b c) (fadd :f32 :rne (nvp-mul-lane a b) c) (nvp-src a) (nvp-src b) (nvp-src c))))
(defnvp mac mdp3 5 "A.xyz . B.xyz in every component"
  (nvp-mac (vec4-splat (nvp-dot 3 (nvp-src a) (nvp-src b) 0))))
(defnvp mac mdph 6 "A.xyz . B.xyz + B.w in every component"
  (nvp-mac (vec4-splat (nvp-dot 3 (nvp-src a) (nvp-src b) 1))))
(defnvp mac mdp4 7 "A . B in every component"
  (nvp-mac (vec4-splat (nvp-dot 4 (nvp-src a) (nvp-src b) 0))))
(defnvp mac mdst 8 "The distance vector (1, A.y * B.y, A.z, B.w)"
  (let ((a (nvp-src a)) (b (nvp-src b)))
    (nvp-mac (vec4-bits (fconst :f32 1.0) (nvp-mul-lane (vec4-ref a 1) (vec4-ref b 1)) (vec4-ref a 2) (vec4-ref b 3)))))
(defnvp mac mmin 9 "A < B ? A : B" (nvp-mac (fmap (a b) (if (= (flt :f32 a b) 1) a b) (nvp-src a) (nvp-src b))))
(defnvp mac mmax 10 "A > B ? A : B" (nvp-mac (fmap (a b) (if (= (flt :f32 b a) 1) a b) (nvp-src a) (nvp-src b))))
(defnvp mac mslt 11 "1.0 where A < B (-0 < +0), else 0.0"
  (nvp-mac (fmap (a b) (if (= (nvp-lt-lane a b) 1) (fconst :f32 1.0) 0) (nvp-src a) (nvp-src b))))
(defnvp mac msge 12 "0.0 where A < B (-0 < +0), else 1.0"
  (nvp-mac (fmap (a b) (if (= (nvp-lt-lane a b) 1) 0 (fconst :f32 1.0)) (nvp-src a) (nvp-src b))))
(defnvp mac marl 13 "a0.x := floor(A.x + 0.001), an integer"
  (nvp-mac (vec4-splat (wrap 32 (fcvt-to-int :f32 :rdn (fadd :f32 :rne (vec4-ref (nvp-src a) 0) (fconst :f32 0.001))
                                             -2147483648 2147483647)))))

;;; ---- ILU operations (source C) -------------------------------------------------------------------

(defnvp ilu inop 0 "No operation")
(defnvp ilu imov 1 "Move C" (nvp-ilu (fmap (c) c (nvp-src c))))
(defnvp ilu ircp 2 "1 / C.x: 1 of 1, a signed infinity of a zero"
  (nvp-ilu (fmap (c) (if (= (feq :f32 c (fconst :f32 1.0)) 1) (fconst :f32 1.0) (fdiv :f32 :rne (fconst :f32 1.0) c))
                 (nvp-srcx c))))
(defnvp ilu ircc 3 "1 / C.x, its magnitude clamped to [5.42101e-20, 1.884467e19]"
  (nvp-ilu (fmap (c) (if (= (feq :f32 c (fconst :f32 1.0)) 1)
                         (fconst :f32 1.0)
                         (let ((r (fdiv :f32 :rne (fconst :f32 1.0) c)))
                           (if (= (flt :f32 0 r) 1)
                               (if (= (flt :f32 r (fconst :f32 5.42101e-20)) 1) (fconst :f32 5.42101e-20)
                                   (if (= (flt :f32 (fconst :f32 1.884467e19) r) 1) #x5F800000 r))
                               (if (= (flt :f32 r (fconst :f32 -1.884467e19)) 1) #xDF800000
                                   (if (= (flt :f32 (fconst :f32 -5.42101e-20) r) 1) (fconst :f32 -5.42101e-20) r)))))
                 (nvp-srcx c))))
(defnvp ilu irsq 4 "1 / sqrt(|C.x|): 1 of 1, +inf of 0"
  (nvp-ilu (fmap (c) (if (= (feq :f32 (fabs :f32 c) (fconst :f32 1.0)) 1)
                         (fconst :f32 1.0)
                         (fdiv :f32 :rne (fconst :f32 1.0) (fsqrt :f32 :rne (fabs :f32 c))))
                 (nvp-srcx c))))
(defnvp ilu iexp 5 "(2^floor(x), x - floor(x), 2^x, 1) of C.x"
  (let* ((x (vec4-ref (nvp-src c) 0)) (f (fround-int :f32 :rdn x)))
    (nvp-ilu (vec4-bits (fexp2 :f32 f) (fsub :f32 :rne x f) (fexp2 :f32 x) (fconst :f32 1.0)))))
(defnvp ilu ilog 6 "(exponent, mantissa in [1, 2), log2 |x|, 1) of |C.x|; of 0 (-inf, 1, -inf, 1), of inf (inf, 1, inf, 1)"
  (let ((x (logand (vec4-ref (nvp-src c) 0) #x7FFFFFFF)))
    (nvp-ilu (cond ((= x 0) (vec4-bits #xFF800000 (fconst :f32 1.0) #xFF800000 (fconst :f32 1.0)))
                   ((= x #x7F800000) (vec4-bits #x7F800000 (fconst :f32 1.0) #x7F800000 (fconst :f32 1.0)))
                   (t (vec4-bits (int-to-f :f32 :rne (- (ldb (byte 8 23) x) 127))
                                 (logior (ldb (byte 23 0) x) #x3F800000) (flog2 :f32 x) (fconst :f32 1.0)))))))
(defnvp ilu ilit 7 "(1, x > 0 ? x : 0, x > 0 and y > 0 ? y^w : 0, 1), w clamped to +-127.9961"
  (let* ((s (nvp-src c)) (x (vec4-ref s 0)) (y (vec4-ref s 1))
         (w (fclamp (vec4-ref s 3) (fconst :f32 -127.9961) (fconst :f32 127.9961))))
    (nvp-ilu (vec4-bits (fconst :f32 1.0) (if (= (flt :f32 0 x) 1) x 0)
                        (if (and (= (flt :f32 0 x) 1) (= (flt :f32 0 y) 1)) (fpow :f32 y w) 0)
                        (fconst :f32 1.0)))))

(define-decoder nvp-decode-mac nv2a-vpm)
(define-decoder nvp-decode-ilu nv2a-vpi)
(define-executor nvp-execute-mac nv2a-vpm)
(define-executor nvp-execute-ilu nv2a-vpi)

;;; ---- the interpreter -----------------------------------------------------------------------------

(defun nvp-write-temp (sh r v mask)
  "temporary R (12: the position output) := V in MASK's components (core's mask)"
  (declare (type shade sh) (type (unsigned-byte 4) r mask) (type vec4 v))
  (cond ((< r 12) (shade-set-temp sh r (vec4-merge (shade-temp sh r) v mask)))
        ((= r 12) (shade-set-out sh 0 (vec4-merge (shade-out sh 0) v mask))))
  nil)

(defun nvp-step (sh insn)
  "one slot: the MAC and the ILU operations read, then their results are written"
  (declare (type shade sh) (type (unsigned-byte 128) insn))
  (let* ((mac (ldb (byte 4 85) insn)) (ilu (ldb (byte 3 89) insn))
         (outr (ldb (byte 4 20) insn)) (macm (nvp-mask (ldb (byte 4 24) insn)))
         (ilum (nvp-mask (ldb (byte 4 16) insn))) (outm (nvp-mask (ldb (byte 4 12) insn)))
         (outa (ldb (byte 8 3) insn)) (orb (ldb (byte 1 11) insn)) (omux (ldb (byte 1 2) insn)))
    (nvp-execute-mac sh insn)
    (nvp-execute-ilu sh insn)
    (let ((mv (shade-cc sh 0)) (iv (shade-cc sh 1)))
      (when (/= mac 0)
        (if (= mac 13)
            (shade-set-addr sh 0 mv)
            (unless (and (/= ilu 0) (= outr 1))
              (nvp-write-temp sh outr mv macm))))
      (when (/= ilu 0)
        (nvp-write-temp sh (if (/= mac 0) 1 outr) iv ilum))
      (when (and (/= outm 0) (/= (if (= omux 1) ilu mac) 0))
        (let ((v (if (= omux 1) iv mv)))
          (cond ((= orb 0) (when (< outa 192) (shade-set-const sh outa (vec4-merge (shade-const sh outa) v outm))))
                ((< outa 13) (shade-set-out sh outa (vec4-merge (shade-out sh outa) v outm))))))))
  nil)

(defun nvp-word (program slot)
  "the 128-bit instruction in SLOT of PROGRAM (136 x 4 words, W0 first)"
  (declare (type (simple-array (unsigned-byte 32) (544)) program) (type u32 slot))
  (let ((b (* 4 (min slot 135))))
    (logior (ash (aref program b) 96) (ash (aref program (+ b 1)) 64)
            (ash (aref program (+ b 2)) 32) (aref program (+ b 3)))))

(defun nvp-run (sh program start)
  "run the program of PROGRAM from slot START on SH (inputs and constants set, SHADE-RESET first) until a
   FINAL bit or the last slot -> the slots run"
  (declare (type shade sh) (type (simple-array (unsigned-byte 32) (544)) program) (type u32 start))
  (setf (sh-ip sh) start)
  (loop
    (when (or (= (sh-done sh) 1) (>= (sh-ip sh) 136))
      (return))
    (let ((insn (nvp-word program (sh-ip sh))))
      (nvp-step sh insn)
      (setf (sh-steps sh) (+ (sh-steps sh) 1) (sh-ip sh) (+ (sh-ip sh) 1))
      (when (= (ldb (byte 1 0) insn) 1)
        (setf (sh-done sh) 1))))
  (sh-steps sh))

;;; ---- assembling (compile time: tests, harnesses) ---------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun nvp-mask-bits (s)
    "\"xyzw\" letters -> a write mask field (x bit 3)"
    (let ((m 0)) (loop for c across s do (setq m (logior m (ash 1 (- 3 (position c "xyzw")))))) m))

  (defun nvp-swz-bits (s)
    "\"xyzw\" (or one letter, repeated) -> an 8-bit swizzle field (x the highest two bits)"
    (let ((s (if (= (length s) 1) (make-string 4 :initial-element (char s 0)) s)))
      (loop with v = 0 for c across s do (setq v (logior (ash v 2) (position c "xyzw"))) finally (return v))))

  (defun nvp-operand (spec)
    "(mux reg swz neg) of a source SPEC: (:r n [swz] [:neg]) (:v [swz] [:neg]) (:c [swz] [:neg]) or nil"
    (if (null spec)
        (list 1 0 #x1B 0)
        (let ((swz (or (find-if #'stringp spec) "xyzw")) (neg (if (member :neg spec) 1 0)))
          (ecase (first spec)
            (:r (list 1 (second spec) (nvp-swz-bits swz) neg))
            (:v (list 2 0 (nvp-swz-bits swz) neg))
            (:c (list 3 0 (nvp-swz-bits swz) neg))))))

  (defun nvp-assemble (&key (mac 'mnop) (ilu 'inop) a b c (vin 0) (const 0) a0x (outr 0) (macm "") (ilum "")
                         (outm "") (orb 1) (outa 0) (omux :mac) final)
    "one slot as four words (W0 first) from named parts"
    (destructuring-bind (am ar asw an) (nvp-operand a)
      (destructuring-bind (bm br bsw bn) (nvp-operand b)
        (destructuring-bind (cm cr csw cn) (nvp-operand c)
          (let* ((fields (list :const const :vin vin :aneg an :aswz asw :ar ar :amux am :bneg bn :bswz bsw :br br
                               :bmux bm :cneg cn :cswz csw :crh (ldb (byte 2 2) cr) :crl (ldb (byte 2 0) cr) :cmux cm
                               :macm (nvp-mask-bits macm) :outr outr :ilum (nvp-mask-bits ilum)
                               :outm (nvp-mask-bits outm) :orb orb :outa outa :omux (if (eq omux :ilu) 1 0)
                               :a0x (if a0x 1 0) :final (if final 1 0)))
                 (w (logior (apply #'isa-encode 'nv2a-vpm mac fields) (apply #'isa-encode 'nv2a-vpi ilu fields))))
            (list (ldb (byte 32 96) w) (ldb (byte 32 64) w) (ldb (byte 32 32) w) (ldb (byte 32 0) w))))))))
