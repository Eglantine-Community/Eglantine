;;;; agcmisc.lisp - libSceAgc's shader helpers, register defaults, semaphore memory and static buffers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from AnyPS5's core/libs/prx/libSceAgc (Shader/src, Misc/src, Command/src/RegisterDefaults.cpp)
;;;; [ANYPS5] and KytyPS5's src/libs/agc.cpp [KYTYPS5] where it has the function. Struct Shader as
;;;; agc.lisp lays it out: output semantics at #x38, input semantics at #x30, context registers at #x18,
;;;; specials at #x28, the input count (u32) at #x50, the output count (u16) at #x56, the type (u8) at
;;;; #x5A, the context register count (u8) at #x5B. A ShaderSemantic is one u32: semantic 7:0, hardware
;;;; mapping 15:8, size 19:16, f16 21:20, flat 22, linear 23, custom 24, ..., default value 29:28, its
;;;; high half's 31:30. Where AnyPS5 raises a guest exception (a null pointer, a count past its
;;;; table) these answer SCE_KERNEL_ERROR_EINVAL and write nothing (*approximate*: no exception).

(in-package :sys.ps5)

(defconstant +agc-einval+ #x80020016)
(defconstant +spi-ps-input-cntl-0+ #x191)

;;; ---- interpolants ----------------------------------------------------------------------------------

;; SPI_PS_INPUT_CNTL_i's value for the pixel shader's input word PSW and the output word GSW of the same
;; semantic in the geometry shader (HAS 0: none). An f16 input (21:20 /= 0): bits 25:24 the f16 halves,
;; 19 and 20 the halves to interpolate, 5 the default; else 5 set for a custom input or none matched.
;; Matched: the parameter (the output's mapping, 4:0) and flat shading (10: flat or custom); unmatched:
;; both 0; the default value (9:8) the input's 29:28
(defun agc-apply-default (v psw)
  (declare (type u64 v psw))
  (logior (logand v #xFFFFFCFF) (ash (ldb (byte 2 28) psw) 8)))
(defun agc-apply-default-hi (v psw)
  (declare (type u64 v psw))
  (logior (logand v #xFF9FFFFF) (ash (ldb (byte 2 30) psw) 21)))
(defun agc-interp-value (psw gsw has)
  (declare (type u64 psw gsw has))
  (let ((v (if (/= (logand psw #x00300000) 0)
               (let ((x (logand (ash psw 4) #x03000000)))
                 (if (= has 0)
                     (setq x (logior x #x00180020))
                     (let ((common (logand psw gsw)))
                       (setq x (logand x #xFFF7FFDF))
                       (setq x (logior x (logand (ash common -15) #x20)))
                       (setq x (logxor x #x00080020))
                       (setq x (logand x #xFFEFFFFF))
                       (setq x (logior x (logand (ash (logand (lognot common) #xFFFFFFFF) -1) #x00100000)))))
                 (agc-apply-default-hi x psw))
               (if (or (/= (logand psw #x01000000) 0) (= has 0)) #x20 0))))
    (if (= has 0)
        (agc-apply-default (logand v #xFFFFFBE0) psw)
        (agc-apply-default (logior (logand v #xFFFFFBE0) (ldb (byte 5 8) gsw)
                                   (if (/= (logand psw #x01400000) 0) #x400 0))
                           psw))))
;; the 1.00 split form: an input of the high f16 half only (21:20 = 2) its own value: halves 25:24, bit
;; 19, 5 unless both halves are f16-high, the high default (22:21), the default (9:8) the input's
;; 31:30, matched: the parameter and flat (10) for a flat or custom input
(defun agc-interp-value-split (psw gsw has)
  (declare (type u64 psw gsw has))
  (if (/= (ldb (byte 2 20) psw) 2)
      (agc-interp-value psw gsw has)
      (let ((v (logior (logand (ash psw 4) #x03000000) #x00080000)))
        (when (or (= has 0) (= (logand psw gsw #x00200000) 0)) (setq v (logior v #x20)))
        (setq v (logior (agc-apply-default-hi v psw) (ash (ldb (byte 2 30) psw) 8)))
        (if (= has 0)
            v
            (logior v (ldb (byte 5 8) gsw) (if (/= (logand psw #x01400000) 0) #x400 0))))))
;; the flat-default form: a flat input that is not f16 (22:20 = 4) also bit 5
(defun agc-interp-value-flat (psw gsw has)
  (declare (type u64 psw gsw has))
  (let ((v (agc-interp-value psw gsw has)))
    (if (= (logand psw #x00700000) #x00400000) (logior v #x20) v)))

(defun agc-out-semantic (gs sem)
  "the address of GS's output semantic word for semantic SEM, or 0"
  (declare (type u64 gs sem))
  (let ((at 0) (outs (if (= gs 0) 0 (mem-read 64 (+ gs #x38) :le))))
    (unless (= outs 0)
      (dotimes (i (mem-read 16 (+ gs #x56) :le))
        (when (and (= at 0) (= (mem-read 8 (+ outs (* 4 i)) :le) sem)) (setq at (+ outs (* 4 i))))))
    at))

(defun agc-set-interp (regs i v)
  (declare (type u64 regs i v))
  (mem-write 32 (+ regs (* 8 i)) (+ +spi-ps-input-cntl-0+ i) :le)
  (mem-write 32 (+ regs (* 8 i) 4) v :le)
  nil)

;; (ShaderRegister regs[], gs, ps) by the value form KIND (0 the plain one, 1 split f16, 2 flat
;; default): one register for each of the pixel shader's inputs; FILL: the rest up to 32 read
;; parameter i (and no pixel shader: all 32). Without FILL a pixel shader is needed. Refused: no regs,
;; more than 32 inputs, inputs without their array, a geometry shader missing for them
(defun agc-interp-mapping (regs gs ps kind fill)
  (declare (type u64 regs gs ps kind fill))
  (let ((n (if (= ps 0) 0 (mem-read 32 (+ ps #x50) :le))) (ins (if (= ps 0) 0 (mem-read 64 (+ ps #x30) :le))))
    (cond ((or (= regs 0) (and (= ps 0) (= fill 0)) (> n 32)
               (and (/= n 0) (or (= ins 0) (= gs 0)
                                 (and (/= (mem-read 16 (+ gs #x56) :le) 0) (= (mem-read 64 (+ gs #x38) :le) 0)))))
           +agc-einval+)
          (t
           (dotimes (i n)
             (let* ((psw (mem-read 32 (+ ins (* 4 i)) :le)) (g (agc-out-semantic gs (logand psw #xFF)))
                    (gsw (if (= g 0) 0 (mem-read 32 g :le))) (has (if (= g 0) 0 1)))
               (agc-set-interp regs i (case kind
                                        (1 (agc-interp-value-split psw gsw has))
                                        (2 (agc-interp-value-flat psw gsw has))
                                        (t (agc-interp-value psw gsw has))))))
           (when (= fill 1) (loop for i from n below 32 do (agc-set-interp regs i i)))
           0))))
(defhle "libSceAgc" "sceAgcCreateInterpolantMapping_0100" :ret :i32 :args ((regs :addr) (gs :addr) (ps :addr)) (agc-interp-mapping regs gs ps 0 1))
;; AnyPS5 writes these two as NAME_nid_postfix: the export is NAME, its NID NAME's (tools/isagen/onidgen.lisp)
(defhle "libSceAgc" "sceAgcCreateInterpolantMapping" :ret :i32 :args ((regs :addr) (gs :addr) (ps :addr)) (agc-interp-mapping regs gs ps 2 1))
(defhle "libSceAgc" "sceAgcUpdateInterpolantMapping_10000" :ret :i32 :args ((regs :addr) (gs :addr) (ps :addr)) (agc-interp-mapping regs gs ps 1 0))
(defhle "libSceAgc" "sceAgcUpdateInterpolantMapping" :ret :i32 :args ((regs :addr) (gs :addr) (ps :addr)) (agc-interp-mapping regs gs ps 2 0))
;; the 1.00 update: the plain form over the inputs alone, none when there are no inputs
(defhle "libSceAgc" "sceAgcUpdateInterpolantMapping_0100" :ret :i32 :args ((regs :addr) (vs :addr) (ps :addr))
  (if (and (/= ps 0) (= (mem-read 32 (+ ps #x50) :le) 0) (/= regs 0))
      0
      (agc-interp-mapping regs vs ps 0 0)))

;;; ---- primitive state -------------------------------------------------------------------------------

;; (ShaderRegister cx[2], uc[3], primitive type) -> 0: without the GS or HS stage (cx[0]'s bits 5 and 2)
;; cx[1]'s output type (2:0) that of the primitive type (agcdcb.lisp's table); uc[2]'s 4:0 the type
(defhle "libSceAgc" "sceAgcUpdatePrimState" :ret :i32 :args ((cx :addr) (uc :addr) (prim :u32))
  (let ((ty (logand prim #xFFFFFFFF)))
    (when (and (/= cx 0) (= (logand (mem-read 32 (+ cx 4) :le) #x24) 0))
      (mem-write 32 (+ cx 12) (logior (logand (mem-read 32 (+ cx 12) :le) #xFFFFFFF8)
                                      (case ty (1 0) ((2 3 10 11 18) 1) (7 3) (17 4) (otherwise 2)))
                 :le))
    (unless (= uc 0)
      (mem-write 32 (+ uc 20) (logior (logand (mem-read 32 (+ uc 20) :le) #xFFFFFFE0) ty) :le))
    0))

;; (u32 *payload, gs) -> 0: 8 bytes when one of the shader's context registers is SPI_SHADER_IDX_FORMAT
;; (#x1C2) with the 2-component export format (3:0 = 2), else 0
(defhle "libSceAgc" "sceAgcGetGsPrimPayload" :ret :i32 :args ((out :addr) (gs :addr))
  (if (or (= out 0) (= gs 0))
      +agc-einval+
      (let ((bytes 0) (regs (mem-read 64 (+ gs #x18) :le)))
        (dotimes (i (if (= regs 0) 0 (mem-read 8 (+ gs #x5B) :le)))
          (when (and (= bytes 0) (= (mem-read 32 (+ regs (* 8 i)) :le) #x1C2)
                     (= (logand (mem-read 32 (+ regs (* 8 i) 4) :le) #xF) 2))
            (setq bytes 8)))
        (mem-write 32 out bytes :le)
        0)))

;; (ShaderRegister regs[2], gs, budget, float factor) -> 0: GE_PC_ALLOC (#x260) and
;; SPI_SHADER_PGM_RSRC4_GS (#x81), 0 for a budget of 0, full (#x7FF, #x7F0000) for #xFFFFFFFF. Else from
;; the GS's occupancy at the base (1024 vertices, 128 exports) and the expanded (2048, 382) capacities:
;; the target base minimum + factor * headroom (one rounding, truncated; outside 0 .. 2^32 refused); above the base minimum, below the base
;; exports a PC allocation of 2v - 1 (v the target's share of the vertex range in 1/1024, 1..1024) and
;; full late alloc, else full PC and a late alloc of the target's share of the export range in 1/127
;; (22:16). The occupancy: waves (the greater of the subgroup's work and the output dwords, halved for
;; wave64, at least 1) times the vertex and export limits per output dword, from VGT_GS_ONCHIP_CNTL
;; (#x291), GE_NGG_SUBGRP_CNTL (#x2D3), SPI_VS_OUT_CONFIG (#x1B1), PA_CL_VS_OUT_CNTL (#x207) and
;; GE_MAX_OUTPUT_PER_SUBGROUP (#x1FF). A register missing: refused
(defun agc-cx-reg (gs off)
  "the value of GS's context register OFF, or #x100000000"
  (declare (type u64 gs off))
  (let ((v #x100000000) (regs (mem-read 64 (+ gs #x18) :le)))
    (dotimes (i (if (= regs 0) 0 (mem-read 8 (+ gs #x5B) :le)))
      (when (and (= v #x100000000) (= (mem-read 32 (+ regs (* 8 i)) :le) off))
        (setq v (mem-read 32 (+ regs (* 8 i) 4) :le))))
    v))
(defun agc-gs-occupancy (gs vcap ecap)
  "(vertex limit << 32) | export limit, or #xFFFFFFFFFFFFFFFF when a register is missing"
  (declare (type u64 gs vcap ecap))
  (let ((onchip (agc-cx-reg gs #x291)) (sub (agc-cx-reg gs #x2D3)) (vs-out (agc-cx-reg gs #x1B1))
        (cl-out (agc-cx-reg gs #x207)) (max-out (agc-cx-reg gs #x1FF)))
    (if (or (> onchip #xFFFFFFFF) (> sub #xFFFFFFFF) (> vs-out #xFFFFFFFF) (> cl-out #xFFFFFFFF) (> max-out #xFFFFFFFF)
            (= (ash (+ (logand max-out #x3FF) 31) -5) 0))
        #xFFFFFFFFFFFFFFFF
        (let* ((words (ash (+ (logand max-out #x3FF) 31) -5))
               (work (ash (+ (* (ldb (byte 11 11) onchip) (logand sub #x1FF)) 31) -5))
               (w0 (max work words))
               (waves (max 1 (if (logbitp 22 (mem-read 32 (+ (mem-read 64 (+ gs #x28) :le) #xC) :le)) w0 (ash w0 -1))))
               (exports (+ 1 (ldb (byte 1 21) cl-out) (ldb (byte 1 22) cl-out) (ldb (byte 1 23) cl-out)))
               (elimit (* 4 (floor ecap exports)))
               (vlimit (if (logbitp 7 vs-out) 2048 (floor vcap (+ (ldb (byte 4 2) vs-out) 1)))))
          (logior (ash (* waves (floor vlimit words)) 32) (* waves (floor elimit words)))))))
(sys.orbis::defhle-fp "libSceAgc" "sceAgcGetGsOversubscription" :int ((regs :int) (gs :int) (budget :int) (factor :f32))
  (let ((b (logand budget #xFFFFFFFF)) (pc 0) (late 0) (r 0))
    (cond ((= regs 0) (setq r +agc-einval+))
          ((= b 0))
          ((= b #xFFFFFFFF) (setq pc #x7FF late #x7F0000))
          ((or (= gs 0) (= (mem-read 64 (+ gs #x28) :le) 0)) (setq r +agc-einval+))
          (t
           (let ((base (agc-gs-occupancy gs 1024 128)) (ex (agc-gs-occupancy gs 2048 382)))
             (if (or (= base #xFFFFFFFFFFFFFFFF) (= ex #xFFFFFFFFFFFFFFFF))
                 (setq r +agc-einval+)
                 (let* ((bv (ash base -32)) (be (logand base #xFFFFFFFF)) (ev (ash ex -32)) (ee (logand ex #xFFFFFFFF))
                        (bmin (min bv be))
                        (shift (if (logbitp 22 (mem-read 32 (+ (mem-read 64 (+ gs #x28) :le) #xC) :le)) 5 6))
                        (elim (min ev ee (ash b (- shift)) 1024))
                        (head (if (> elim bmin) (- elim bmin) 0))
                        (f (ffma :f32 :rne factor (int-to-f :f32 :rne (wrap 32 head)) (int-to-f :f32 :rne (wrap 32 bmin))))
                        (bad (or (fnan-p :f32 f) (= (flt :f32 f 0) 1) (= (fle :f32 #x4F800000 f) 1)))
                        (target (if bad 0 (fcvt-to-int :f32 :rtz f 0 #xFFFFFFFF))))
                   (when bad (setq r +agc-einval+))
                   (when (and (not bad) (> target bmin))
                     (if (< target be)
                         (let ((v (max 1 (min 1024 (floor (ash (wrap 32 (- target bv)) 10) (max (wrap 32 (- ev bv)) 1))))))
                           (setq pc (logand (- (* 2 v) 1) #x7FF) late #x7F0000))
                         (setq pc #x7FF late (ash (min 127 (floor (* (wrap 32 (- target be)) 127) (max (wrap 32 (- ee be)) 1))) 16)))))))))
    (when (= r 0)
      (mem-write 32 regs #x260 :le) (mem-write 32 (+ regs 4) pc :le)
      (mem-write 32 (+ regs 8) #x81 :le) (mem-write 32 (+ regs 12) late :le))
    r))

;; (ShaderRegister context[34], primitive[3], reserved, vertex (a GS), pixel shader or none, primitive
;; type) -> 0: the primitive state (agcdcb.lisp's sceAgcCreatePrimState: context[0..1], primitive[0..2])
;; and the interpolants (the flat-default form, filled to 32) in context[2..33]. A reserved pointer, a
;; vertex shader not of type 2, a pixel shader not of type 1 or of more than 32 inputs, or semantics
;; counted without their array: GRAPHICS5_ERROR_INVALID_SHADER_PROGRAM (#x8A6C0005)
(defconstant +agc-error-invalid-shader-program+ #x8A6C0005)
(defhle "libSceAgc" "sceAgcLinkShaders" :ret :i32 :args ((cx :addr) (prim :addr) (reserved :addr) (vs :addr) (ps :addr) (ptype :u32))
  (if (or (/= reserved 0) (= cx 0) (= prim 0) (= vs 0) (/= (mem-read 8 (+ vs #x5A) :le) 2)
          (and (/= (mem-read 16 (+ vs #x56) :le) 0) (= (mem-read 64 (+ vs #x38) :le) 0))
          (and (/= ps 0) (or (/= (mem-read 8 (+ ps #x5A) :le) 1) (> (mem-read 32 (+ ps #x50) :le) 32)
                             (and (/= (mem-read 32 (+ ps #x50) :le) 0) (= (mem-read 64 (+ ps #x30) :le) 0)))))
      +agc-error-invalid-shader-program+
      (progn
        (agc-prim-state cx prim 0 vs ptype)
        (agc-interp-mapping (+ cx 16) vs ps 2 1)
        0)))

;;; ---- register defaults -----------------------------------------------------------------------------

;; sceAgcGetRegisterDefaults (): version 13's public table with its types as {u32 key, u32 bank index}
;; pairs (the third word of each type dropped, the index's 9:0) [ANYPS5]; made once
(declaim (type u64 *agc-def-pairs*))
(defparameter *agc-def-pairs* 0)
(defhle "libSceAgc" "sceAgcGetRegisterDefaults" :ret :addr :args ()
  (when (= *agc-def-pairs* 0)
    (let ((d (agc-defaults 13)))
      (unless (= d 0)
        (let* ((n (mem-read 32 (+ d #x38) :le)) (types (mem-read 64 (+ d #x30) :le))
               (p (sys.orbis::heap-alloc (+ #x40 (* 8 n)) 16)))
          (unless (= p 0)
            (dotimes (i 8) (mem-write 64 (+ p (* 8 i)) (mem-read 64 (+ d (* 8 i)) :le) :le))
            (dotimes (i n)
              (mem-write 32 (+ p #x40 (* 8 i)) (mem-read 32 (+ types (* 12 i)) :le) :le)
              (mem-write 32 (+ p #x44 (* 8 i)) (logand (mem-read 32 (+ types (* 12 i) 4) :le) #x3FF) :le))
            (mem-write 64 (+ p #x30) (if (= n 0) 0 (+ p #x40)) :le)
            (setq *agc-def-pairs* p))))))
  *agc-def-pairs*)
;; sceAgcGetRegisterDefaultsInternal (): version 0's internal table
(defhle "libSceAgc" "sceAgcGetRegisterDefaultsInternal" :ret :addr :args () (agc-defaults 14))

;; the default context state of a version sceAgcInit took (agc.lisp's *AGC-CX-VERSION*): the context
;; bank (0) of its public then its internal table, the internal's value winning
(defun agc-cx-default (slot off)
  "the value of context register OFF in bank 0 of *AGC-DEFS*'s table SLOT, or #x100000000"
  (declare (type u64 slot off))
  (let* ((at (aref *agc-def-at* slot)) (v #x100000000))
    (dotimes (i (aref *agc-defs* at))
      (when (= (aref *agc-defs* (+ at 9 (* 2 i))) off) (setq v (aref *agc-defs* (+ at 10 (* 2 i))))))
    v))
(defun agc-cx-max (slot)
  "the greatest context register offset (below 1024) in bank 0 of table SLOT, or -1 as #xFFFFFFFF"
  (declare (type u64 slot))
  (let ((at (aref *agc-def-at* slot)) (m #xFFFFFFFF))
    (dotimes (i (aref *agc-defs* at))
      (let ((o (aref *agc-defs* (+ at 9 (* 2 i)))))
        (when (and (< o 1024) (or (= m #xFFFFFFFF) (> o m))) (setq m o))))
    m))

;; (u32 *out, first, last, instance) -> 0: registers FIRST up to LAST of that state, 0 for one it does
;; not hold, stopping after the first offset past its last register; nothing when first >= last or the
;; place holds none; no OUT: #x80890001; an instance past 1: SCE_KERNEL_ERROR_EINVAL
(defhle "libSceAgc" "sceAgcGetDefaultCxStateFlat" :ret :i32 :args ((out :addr) (first :u32) (last :u32) (instance :u32))
  (let ((f (logand first #xFFFFFFFF)) (l (logand last #xFFFFFFFF)) (inst (logand instance #xFFFFFFFF)))
    (cond ((>= f l) 0)
          ((> inst 1) +agc-einval+)
          ((= (aref *agc-cx-version* inst) #xFFFFFFFF) 0)
          (t
           (let* ((v (aref *agc-cx-version* inst)) (m1 (agc-cx-max v)) (m2 (agc-cx-max (+ 14 v)))
                  (m (cond ((= m1 #xFFFFFFFF) m2) ((= m2 #xFFFFFFFF) m1) (t (max m1 m2)))))
             (cond ((= m #xFFFFFFFF) 0)
                   ((= out 0) #x80890001)
                   (t
                    (let ((o f) (p out))
                      (loop while (< o l) do
                        (let* ((a (agc-cx-default (+ 14 v) o)) (b (if (> a #xFFFFFFFF) (agc-cx-default v o) a)))
                          (mem-write 32 p (if (> b #xFFFFFFFF) 0 b) :le)
                          (setq o (if (> o m) l (+ o 1)) p (+ p 4))))
                      0))))))))

;;; ---- semaphore memory ------------------------------------------------------------------------------

;; (memory, bytes) -> 0: the memory (zeroed) whose 32-byte labels sceAgcGetSemaphoreLabel hands out;
;; registered once (#x8A6C0048 after); the size and address 16K-aligned (#x8A6C0002); the limited
;; entry at most 1 GiB (#x8A6C000B). A size of 0 registers nothing
(defconstant +agc-error-invalid-alignment+ #x8A6C0002)
(defconstant +agc-error-out-of-range+ #x8A6C000B)
(defconstant +agc-error-semaphore-registered+ #x8A6C0048)
(defconstant +agc-error-semaphore-unregistered+ #x8A6C0049)
(declaim (type u64 *agc-sem-mem*))
(defparameter *agc-sem-mem* 0)
(declaim (type u64 *agc-sem-bytes*))
(defparameter *agc-sem-bytes* 0)
(defun agc-set-semaphore-memory (mem size limited)
  (declare (type u64 mem size limited))
  (cond ((/= *agc-sem-bytes* 0) +agc-error-semaphore-registered+)
        ((/= (logand size #x3FFF) 0) +agc-error-invalid-alignment+)
        ((and (= limited 1) (> size #x40000000)) +agc-error-out-of-range+)
        ((/= (logand mem #x3FFF) 0) +agc-error-invalid-alignment+)
        ((and (/= size 0) (= mem 0)) +agc-einval+)
        (t (dotimes (i (ash size -3)) (mem-write 64 (+ mem (* 8 i)) 0 :le))
           (setq *agc-sem-mem* mem *agc-sem-bytes* size)
           0)))
(defhle "libSceAgc" "sceAgcSetSemaphoreMemory" :ret :i32 :args ((mem :addr) (size :u64)) (agc-set-semaphore-memory mem size 1))
(defhle "libSceAgc" "sceAgcSetAmmSemaphoreMemory" :ret :i32 :args ((mem :addr) (size :u64)) (agc-set-semaphore-memory mem size 0))
;; (index, void **label) -> 0: the INDEXth 32-byte label; none registered #x8A6C0049, past them #x8A6C000B
(defhle "libSceAgc" "sceAgcGetSemaphoreLabel" :ret :i32 :args ((index :u32) (out :addr))
  (let ((i (logand index #xFFFFFFFF)))
    (cond ((= *agc-sem-bytes* 0) +agc-error-semaphore-unregistered+)
          ((>= i (floor *agc-sem-bytes* 32)) +agc-error-out-of-range+)
          ((= out 0) +agc-einval+)
          (t (mem-write 64 out (+ *agc-sem-mem* (* 32 i)) :le) 0))))

;;; ---- static buffers --------------------------------------------------------------------------------

;; the driver's 96-byte static table: six 16-byte buffers, the same bytes from offset 16 as ten qwords.
;; Past them: #x8A6C000B (GRAPHICS5_ERROR_INVALID_STATIC_BUFFER)
(declaim (type (simple-array u64 (12)) *agc-static*))
(defparameter *agc-static* (make-array 12 :element-type 'u64 :initial-element 0))
(defhle "libSceAgc" "sceAgcSetStaticBuffer" :ret :i32 :args ((index :u32) (buf :addr))
  (let ((i (logand index #xFFFFFFFF)))
    (if (or (>= i 6) (= buf 0))
        +agc-error-out-of-range+
        (progn (setf (aref *agc-static* (* 2 i)) (mem-read 64 buf :le) (aref *agc-static* (+ 1 (* 2 i))) (mem-read 64 (+ buf 8) :le))
               0))))
(defhle "libSceAgc" "sceAgcGetStaticBuffer" :ret :i32 :args ((index :u32) (buf :addr))
  (let ((i (logand index #xFFFFFFFF)))
    (if (or (>= i 6) (= buf 0))
        +agc-error-out-of-range+
        (progn (mem-write 64 buf (aref *agc-static* (* 2 i)) :le) (mem-write 64 (+ buf 8) (aref *agc-static* (+ 1 (* 2 i))) :le)
               0))))
(defhle "libSceAgc" "sceAgcSetStaticQword" :ret :i32 :args ((index :u32) (v :u64))
  (let ((i (logand index #xFFFFFFFF)))
    (if (>= i 10) +agc-error-out-of-range+ (progn (setf (aref *agc-static* (+ 2 i)) v) 0))))
(defhle "libSceAgc" "sceAgcGetStaticQword" :ret :i32 :args ((index :u32) (out :addr))
  (let ((i (logand index #xFFFFFFFF)))
    (if (or (>= i 10) (= out 0)) +agc-error-out-of-range+ (progn (mem-write 64 out (aref *agc-static* (+ 2 i)) :le) 0))))

;;; ---- debugging and submission --------------------------------------------------------------------

;; the shader instrumentation flags: kept and read back; nothing instruments shaders here
(declaim (type u32 *agc-instrumentation*))
(defparameter *agc-instrumentation* 0)
(defhle "libSceAgc" "sceAgcSetShaderInstrumentation" :ret :i32 :args ((flags :u32)) (progn (setq *agc-instrumentation* (logand flags #xFFFFFFFF)) 0))
(defhle "libSceAgc" "sceAgcGetShaderInstrumentation" :ret :u32 :args () *agc-instrumentation*)
;; (mode) -> 0: submissions run at once whatever the mode (AnyPS5 has only mode 0)
(defhle "libSceAgc" "sceAgcSetSubmitMode" :ret :i32 :args ((mode :u32)) (progn mode 0))

;;; ---- workloads -------------------------------------------------------------------------------------

;; The workload streams libSceAgcDriver's sceAgcDriverRegisterWorkloadStream registered (ids 1 to 31,
;; bit i for stream i). Their packets [ANYPS5] are NOPs carrying the change, which the command
;; processor passes over (KytyPS5 writes the same sizes as tags and an ATOMIC_MEM on a slot of its
;; own): active, 18 dwords (stream, the workloads' 64-bit mask); complete, 12 (stream, workload, the
;; mask without it); inactive, 9 (stream). A stream not registered, a workload past 63, a workload
;; named twice, no list or more than 63: none (0)
(declaim (type u32 *agc-workload-streams*))
(defparameter *agc-workload-streams* 0)
;; sceAgcDriverRegisterWorkloadStream (id, stream) -> 0: an id outside 1..31 or taken #x8A6C0033, no
;; stream #x8A6C0035
(defconstant +agc-error-workload-stream-id+ #x8A6C0033)
(defconstant +agc-error-workload-stream-null+ #x8A6C0035)
(defhle "libSceAgcDriver" "sceAgcDriverRegisterWorkloadStream" :ret :i32 :args ((id :u32) (stream :addr))
  (let ((i (logand id #xFFFFFFFF)))
    (cond ((or (< i 1) (> i 31) (logbitp i *agc-workload-streams*)) +agc-error-workload-stream-id+)
          ((= stream 0) +agc-error-workload-stream-null+)
          (t (setq *agc-workload-streams* (logior *agc-workload-streams* (ash 1 i))) 0))))
(defun agc-stream-p (stream)
  (declare (type u64 stream))
  (and (>= stream 1) (<= stream 31) (logbitp stream *agc-workload-streams*)))
(defun agc-workload-nop (buf dw)
  (declare (type u64 buf dw))
  (let ((p (agc-alloc buf dw)))
    (unless (= p 0)
      (dotimes (i dw) (mem-write 32 (+ p (* 4 i)) 0 :le))
      (agc-w p 0 (agc-pm4 dw #x10)))
    p))
(defun agc-workloads-active (buf stream ids n)
  (declare (type u64 buf stream ids n))
  (if (or (= ids 0) (= n 0) (> n 63) (not (agc-stream-p stream)))
      0
      (let ((mask 0) (ok 1))
        (dotimes (i n)
          (let ((id (mem-read 32 (+ ids (* 4 i)) :le)))
            (if (or (> id 63) (logbitp id mask)) (setq ok 0) (setq mask (logior mask (ash 1 id))))))
        (if (= ok 0)
            0
            (let ((p (agc-workload-nop buf 18)))
              (unless (= p 0) (agc-w p 1 stream) (agc-w p 2 mask) (agc-w p 3 (ash mask -32)))
              p)))))
(defun agc-workload-complete (buf stream id)
  (declare (type u64 buf stream id))
  (if (or (> id 63) (not (agc-stream-p stream)))
      0
      (let ((p (agc-workload-nop buf 12)) (mask (logand (lognot (ash 1 id)) #xFFFFFFFFFFFFFFFF)))
        (unless (= p 0) (agc-w p 1 stream) (agc-w p 2 id) (agc-w p 3 mask) (agc-w p 4 (ash mask -32)))
        p)))
(defun agc-workload-inactive (buf stream)
  (declare (type u64 buf stream))
  (if (not (agc-stream-p stream))
      0
      (let ((p (agc-workload-nop buf 9)))
        (unless (= p 0) (agc-w p 1 stream))
        p)))
(defhle "libSceAgc" "sceAgcDcbSetWorkloadsActive" :ret :addr :args ((buf :addr) (stream :u32) (ids :addr) (n :u32))
  (agc-workloads-active buf (logand stream #xFFFFFFFF) ids (logand n #xFFFFFFFF)))
(defhle "libSceAgc" "sceAgcAcbSetWorkloadsActive" :ret :addr :args ((buf :addr) (stream :u32) (ids :addr) (n :u32))
  (agc-workloads-active buf (logand stream #xFFFFFFFF) ids (logand n #xFFFFFFFF)))
(defhle "libSceAgc" "sceAgcDcbSetWorkloadComplete" :ret :addr :args ((buf :addr) (stream :u32) (id :u32))
  (agc-workload-complete buf (logand stream #xFFFFFFFF) (logand id #xFFFFFFFF)))
(defhle "libSceAgc" "sceAgcAcbSetWorkloadComplete" :ret :addr :args ((buf :addr) (stream :u32) (id :u32))
  (agc-workload-complete buf (logand stream #xFFFFFFFF) (logand id #xFFFFFFFF)))
(defhle "libSceAgc" "sceAgcDcbSetWorkloadStreamInactive" :ret :addr :args ((buf :addr) (stream :u32)) (agc-workload-inactive buf (logand stream #xFFFFFFFF)))
(defhle "libSceAgc" "sceAgcAcbSetWorkloadStreamInactive" :ret :addr :args ((buf :addr) (stream :u32)) (agc-workload-inactive buf (logand stream #xFFFFFFFF)))
