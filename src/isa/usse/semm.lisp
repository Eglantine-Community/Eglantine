;;;; semm.lisp - the USSE's loads and stores, texture reads, KILL, DEPTHF and the branches.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's usse_mem.sail (Vita3K's data.cpp, texture.cpp,
;;;; special.cpp) and its back end usse_mem_spirv.h, the stores and texture
;;;; queries from Vita3K's vldst and smp [SCARLETNX] [VITA3K].
;;;;
;;;; VLDST reads guest memory as the console does: the address is src0 +
;;;; src1 + src2 (+ 4 without moe_expand), src1 from a register biased by
;;;; 2^16 (Vita3K's REG_INDEX_BASE), an immediate src1 in units of the data
;;;; size. ScarletNX's translator instead keeps a storage buffer and the
;;;; literal buffer apart (src/isel/ussegrv.lisp does the same); here they
;;;; are guest memory. A store (op 2, Vita3K "STR") writes src2's words from
;;;; that address, one a repeat *(unverified: Vita3K stores only with memory
;;;; mapping)*.
;;;;
;;;; SMP reads the texture of the dependent sampler src1 names (an SA
;;;; register that the GXP's dependent-sampler table fills, gxp.lisp):
;;;;   dim (+1)    1D, 2D or a cube (3: three coordinates, Vita3K's dim == 3)
;;;;   lod_mode    0 implicit, 1 a bias (implicit in a vertex program: level 0),
;;;;               2 the level, 3 the gradients
;;;;   sb_mode     0 a read, 1 a gather of the four texels, 3 the gather and its
;;;;               bilinear weights (F16), 2 a query: Vita3K's ".info", (u, v,
;;;;               the trilinear fraction, the level) into four U8 components;
;;;;               here u, v the bilinear weights' fractions and the fraction
;;;;               as unsigned normalised bytes, the level as an integer
;;;;               *(unverified: Vita3K's layout, not checked on hardware)*
;;;;   fconv       2 the result as F16, 3 as F32, else the texture format's type
;;;; The texture is the harness's (USSE-SAMPLE, USSE-GATHER, USSE-TEX-FORMAT,
;;;; USSE-QUERY: hooks).
;;;;
;;;; BR: a branch by offset from itself (signed where br_type is set: ScarletNX
;;;; usse.c branch()). With save_link it is a call: the link register takes
;;;; the next instruction *(unverified: no source gives the call's semantics;
;;;; Vita3K and ScarletNX refuse it)*. No return is described: the USSE's
;;;; return (LAPC in the SGX documentation's naming) has no pattern in Vita3K.

(in-package :isa.usse)

;;; ---- the texture formats' share (Vita3K get_texture_component_type, get_texture_component_count) -----

(defun usse-tex-component-type (format)
  "a texture format's component type for a read whose type the program leaves to it (by SceGxmTextureBaseFormat)"
  (declare (type (unsigned-byte 32) format))
  (case (logand format #x9F000000)
    ((#x01000000 #x08000000 #x0D000000 #x14000000 #x99000000) +t-i8+)
    ((#x09000000 #x0E000000 #x0F000000 #x1C000000) +t-u16+)
    ((#x0A000000 #x10000000 #x1D000000) +t-i16+)
    ((#x0B000000 #x11000000 #x19000000 #x1A000000 #x1B000000 #x9A000000) +t-f16+)
    ((#x12000000 #x13000000 #x15000000 #x17000000 #x18000000 #x1E000000 #x1F000000) +t-f32+)
    (otherwise +t-u8+)))

(defun usse-tex-components (format)
  "the components a read of a texture format gives"
  (declare (type (unsigned-byte 32) format))
  (let ((sw (logand format #x7000)))
    (case (logand format #x9F000000)
      ((#x00000000 #x01000000 #x09000000 #x0A000000 #x0B000000 #x12000000 #x13000000 #x17000000 #x18000000)
       (if (/= sw 0) 4 1))
      ((#x07000000 #x08000000 #x0F000000 #x10000000 #x11000000 #x1E000000 #x1F000000) (if (/= sw 0) 4 2))
      (#x15000000 1)
      (otherwise 4))))

(declaim (notinline usse-gather usse-tex-format usse-query))

(defun usse-gather (cpu unit coords comp)
  "component COMP of the four texels a bilinear read of texture UNIT at COORDS takes (Vulkan's gather order)
   -> a vec4 of floats. Here 0"
  (declare (type usse cpu) (type (unsigned-byte 8) unit comp) (type (unsigned-byte 128) coords) (ignorable cpu unit coords comp))
  0)

(defun usse-tex-format (cpu unit)
  "texture UNIT's SceGxmTextureFormat. Here U8U8U8U8 (ABGR)"
  (declare (type usse cpu) (type (unsigned-byte 8) unit) (ignorable cpu unit))
  #x0C000000)

(defun usse-query (cpu unit coords)
  "texture UNIT's (u v fraction level) at COORDS, floats: the bilinear fractions, the trilinear fraction, the
   level. Here 0"
  (declare (type usse cpu) (type (unsigned-byte 8) unit) (type (unsigned-byte 128) coords) (ignorable cpu unit coords))
  0)

;;; ---- VLDST ----------------------------------------------------------------------------------------

(defun usse-ld-bank (o primattr)
  "VLDST's and SMP's destination bank: SA in the secondary program, PA with primattr, else the temporaries"
  (declare (type usse-ops o) (type (unsigned-byte 1) primattr))
  (cond ((= (uo-secondary o) 1) +b-sa+) ((= primattr 1) +b-pa+) (t +b-temp+)))

(defusse vldst "111 op:2 pred:3 skipinv:1 nosched:1 moe-expand:1 syncstart:1 cache-ext:1 src0-ext:1 src1-ext:1 src2-ext:1 mask-count:4 addr-mode:2 mode:2 primattr:1 range-enable:1 data-type:2 inc-or-dec:1 src0-bank:1 cache-bypass:1 drc-sel:1 src1-bank:2 src2-bank:2 dest-n:7 src0-n:7 src1-n:7 src2-n:7"
  (:doc "op 1: words from guest memory at src0 + src1 + src2 into registers from dest-n; op 2: src2's words to it")
  (let* ((o (usse-ops cpu)) (size (case data-type (0 4) (1 2) (otherwise 1))))
    (usse-src0 o 1 src0-n src0-bank src0-ext 0 7)
    (usse-src12 o 2 src1-n src1-bank src1-ext 0 7)
    (usse-src12 o 3 src2-n src2-bank src2-ext 0 7)
    (usse-ops-begin o 1)
    (dotimes (k 3) (set-type o (+ k 1) +t-i32+))
    (when (= (aref (uo-bank o) 2) +b-imm+) (setf (aref (uo-num o) 2) (* (aref (uo-num o) 2) size)))
    (if (or (= op 0) (= op 3) (= data-type 3))
        (usse-unsupported cpu +why-encoding+)
        (let* ((a (lane 32 (usse-load cpu 1 1 0) 0))
               (b (lane 32 (usse-load cpu 2 1 0) 0))
               (b (if (/= (aref (uo-bank o) 2) +b-imm+) (wrap 32 (- b #x10000)) b)))
          (if (= op 1)
              (let ((addr (wrap 32 (+ a b (if (= moe-expand 0) 4 0) (lane 32 (usse-load cpu 3 1 0) 0))))
                    (bank (usse-ld-bank o primattr)))
                (dotimes (i (floor (* size (+ mask-count 1)) 4))
                  (when (= (usse-exc cpu) 0)
                    (usse-set-word cpu bank (+ dest-n i) (mem 32 (wrap 32 (+ addr (* 4 i))))))))
              ;; a store: src2's words, a word a repeat
              (let ((addr (wrap 32 (+ a b (if (= moe-expand 0) 4 0)))))
                (setf (aref (uo-type o) 3) +t-u32+)
                (dotimes (i (+ mask-count 1))
                  (when (= (usse-exc cpu) 0)
                    (set-mem 32 (wrap 32 (+ addr (* 4 i))) (lane 32 (usse-load cpu 3 1 i) 0))))))))))

;;; ---- SMP --------------------------------------------------------------------------------------------

(defun usse-store-input (cpu bank dest type v n)
  "the first N components of the vec4 of floats V into registers from DEST of BANK, as TYPE (store_input)"
  (declare (type usse cpu) (type (unsigned-byte 8) bank type n) (type (unsigned-byte 32) dest) (type (unsigned-byte 128) v))
  (let ((o (usse-ops cpu)))
    (usse-slot o 0 dest bank)
    (set-type o 0 type)
    (usse-store cpu 0 (usse-convert v +t-f32+ type 1) (ldb (byte 4 0) (- (ash 1 n) 1)) 0
                (if (usse-float-type-p type) 1 0)))
  nil)

(defusse smp "11100 pred:3 skipinv:1 nosched:1 . syncstart:1 minpack:1 src0-ext:1 src1-ext:1 src2-ext:1 fconv:2 mask-count:2 dim:2 lod-mode:2 use-pa:1 sb-mode:2 src0-type:2 src0-bank:1 dest-bank:2 src1-bank:2 src2-bank:2 dest-n:7 src0-n:7 src1-n:7 src2-n:7"
  (:doc "a read of the texture of the dependent sampler src1 names, at src0, into registers from dest-n")
  (let* ((o (usse-ops cpu)) (d (+ dim 1)) (ctype (case src0-type (0 +t-f32+) (1 +t-f16+) (otherwise +t-c10+))))
    (usse-src0 o 1 src0-n src0-bank src0-ext 1 8)
    (usse-src12 o 2 src1-n src1-bank src1-ext 1 8)
    (usse-src12 o 3 src2-n src2-bank src2-ext 1 8)
    (set-type o 1 ctype)
    (set-type o 3 ctype)
    (let* ((dep (if (= (aref (uo-bank o) 2) +b-sa+) (aref (usse-dependent cpu) (logand (aref (uo-num o) 2) 255)) 0))
           (unit (if (= dep 0) 0 (- dep 1)))
           (format (usse-tex-format cpu unit))
           (type (case fconv (2 +t-f16+) (3 +t-f32+) (otherwise (usse-tex-component-type format))))
           (bank (usse-ld-bank o use-pa))
           (sdim (if (= d 3) (gfx-code shade-dim dim-cube) (gfx-code shade-dim dim-2d)))
           (c (usse-load cpu 1 (case d (1 1) (2 3) (otherwise 7)) 0))
           (coords (if (= d 1) (vec4-bits (lane 32 c 0) 0 0 0) c)))
      (cond ((or (= dep 0) (> d 3) (>= unit 16)) (usse-unsupported cpu +why-encoding+))
            ((= sb-mode 2)
             (let ((q (usse-query cpu unit coords)))
               (usse-store-input cpu bank dest-n +t-u8+
                                 (vec4-bits (lane 32 q 0) (lane 32 q 1) (lane 32 q 2) 0) 3)
               (usse-slot o 0 dest-n bank)
               (set-type o 0 +t-u8+)
               (usse-store cpu 0 (vec4-splat (wrap 32 (fcvt-to-int :f32 :rdn (lane 32 q 3) 0 255))) 8 0 0)))
            ((/= sb-mode 0)
             (if (and (= sb-mode 3) (= d 3))
                 (usse-unsupported cpu +why-encoding+)
                 ;; the four texels' components, four a register group (type-size registers apart)
                 (let ((n (usse-tex-components format)))
                   (dotimes (comp n)
                     (usse-store-input cpu bank (+ dest-n (* comp (usse-type-size type))) type
                                       (usse-gather cpu unit coords comp) 4))
                   (when (= sb-mode 3)
                     (let* ((q (usse-query cpu unit coords)) (u (lane 32 q 0)) (w (lane 32 q 1))
                            (nu (fsub :f32 :rne (one) u)) (nw (fsub :f32 :rne (one) w)))
                       (usse-store-input cpu bank (+ dest-n (* n (usse-type-size type))) +t-f16+
                                         (vec4-bits (fmul :f32 :rne nu nw) (fmul :f32 :rne u nw) (fmul :f32 :rne u w)
                                                    (fmul :f32 :rne nu w))
                                         4))))))
            (t
             (let* ((implicit (and (= (usse-fragment cpu) 1) (<= lod-mode 1)))
                    (v (case lod-mode
                         (3 (let ((gx (if (= d 3) (usse-load cpu 3 7 0) (usse-load cpu 3 3 0)))
                                  (gy (if (= d 3) (usse-load cpu 3 7 1)
                                          (let ((g (usse-load cpu 3 12 0))) (vec4-bits (lane 32 g 2) (lane 32 g 3) 0 0)))))
                              (usse-sample cpu unit sdim coords (gfx-code shade-lod gradient) 0 gx gy)))
                         ((1 2) (let ((lod (lane 32 (usse-load cpu 3 1 0) 0)))
                                  (if implicit
                                      (usse-sample cpu unit sdim coords (gfx-code shade-lod bias) lod 0 0)
                                      (usse-sample cpu unit sdim coords (gfx-code shade-lod explicit)
                                                   (if (= lod-mode 1) 0 lod) 0 0))))
                         (otherwise (if implicit
                                        (usse-sample cpu unit sdim coords (gfx-code shade-lod implicit) 0 0 0)
                                        (usse-sample cpu unit sdim coords (gfx-code shade-lod explicit) 0 0 0))))))
               (usse-store-input cpu bank dest-n type v (usse-tex-components format))))))))

;;; ---- KILL, DEPTHF ---------------------------------------------------------------------------------

(defusse kill "11111001..11000000000 pred:2 0000001101111............................"
  (:doc "the fragment discarded (its guard the step's)")
  (if (= (usse-fragment cpu) 1) (setf (usse-killed cpu) 1) (usse-unsupported cpu +why-encoding+)))

(defusse depthf "11111011 skipinv:1 .11 src0-ext:1 end:1 src1-ext:1 src2-ext:1 .... nosched:1 pred:2 ... two-sided:1 feedback:2 src0-bank:1 .. src1-bank:2 src2-bank:2 dest-n:7 src0-n:7 src1-n:7 src2-n:7"
  (:doc "src0 is the fragment's depth")
  (let ((o (usse-ops cpu)))
    (usse-src0 o 1 src0-n src0-bank (bit1 51) 1 7)
    (set-type o 1 +t-f32+)
    (setf (usse-depth cpu) (lane 32 (usse-load cpu 1 1 0) 0) (usse-depth-written cpu) 1)))

;;; ---- BR -------------------------------------------------------------------------------------------

(defun usse-branch-offset (insn)
  "a BR's offset from itself (ScarletNX branch())"
  (declare (type (unsigned-byte 64) insn))
  (let ((off (ldb (byte 20 0) insn)))
    (if (and (logbitp 38 insn) (logbitp 19 off)) (- off (ash 1 20)) off)))

(defun usse-branch-p (insn)
  "INSN is a BR"
  (declare (type (unsigned-byte 64) insn))
  (and (= (ldb (byte 5 59) insn) #x1F) (= (ldb (byte 3 52) insn) 0) (= (ldb (byte 2 39) insn) 0)))

(defusse br "11111 pred:3 syncend:1 000 exception:1 ..... pwait:1 sync-ext:1 nosched:1 br-monitor:1 save-link:1 00 br-type:1 ................ any-inst:1 all-inst:1 offset:20"
  (:doc "a branch by offset from itself; with save-link a call (the link register the next instruction, unverified)")
  (when (= save-link 1) (set-reg link (wrap 32 (+ (usse-pc cpu) 1))))
  (branch-to (pc-rel (usse-branch-offset insn))))
