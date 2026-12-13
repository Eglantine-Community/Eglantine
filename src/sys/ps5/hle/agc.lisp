;;;; agc.lisp - libSceAgc, the PS5's graphics library: declared, not described.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; libSceAgc takes the place of the PS4's libSceGnmDriver: command
;;;; buffers in the gfx10 command processor's PM4 packets, shaders in the
;;;; RDNA ISA. What a game calls first is described, in the order it calls
;;;; it (below); the facts (structures, packets, results, error codes) are
;;;; KytyPS5's src/libs/agc.cpp, src/graphics/shader/shader.h and
;;;; src/graphics/guest_gpu/pm4.h and gpu_defs.h [KYTYPS5], facts only, and a
;;;; function known only by its NID is defined by it ("#23LRUSvYu1M", Kyty's
;;;; name beside it). sceAgcInit (NID kW3GLb7QfPg), the fused shaders and
;;;; the debugger's exception are AnyPS5's libSceAgc (DcbState/src/Init.cpp,
;;;; Command/src/RegisterDefaults.cpp, tests/Commands.cpp) [ANYPS5] and
;;;; KytyPS5's agc.cpp.

(in-package :sys.ps5)

;;; ---- the library's state ----------------------------------------------------------------------

;; AgcInit (state, version) -> 0; AgcGetIsTrinityMode (*result): not the PS5 Pro's mode (as
;; sceKernelIsTrinityMode); the suspend point: nothing to keep (the tessellation rings: agcdrv.lisp)
(defhle "libSceAgc" "#23LRUSvYu1M" :ret :i32 :args ((state :addr) (ver :u32)) 0)
(defhle "libSceAgc" "#BfBDZGbti7A" :ret :i32 :args ((result :addr))
  (unless (= result 0) (mem-write 8 result 0 :le))
  0)
(defhle "libSceAgc" "sceAgcSuspendPoint" :ret :i32 :args () 0)

;;; ---- register defaults -------------------------------------------------------------------------

;; sceAgcGetRegisterDefaults2 (version) and ...Internal (version) -> a struct RegisterDefaults: tables
;; 0..3 (pointer arrays: ShaderRegister** at 0, 8, #x10, #x18), their register counts (u32 at #x20 ..
;; #x2C), the types (u32* at #x30) and their count (u32 at #x38). A version past 13 is 13's. The
;; tables are agcregs.lisp's, written into guest memory on first use, once per table.
(declaim (type (simple-array u64 (28)) *agc-def-ea*))
(defparameter *agc-def-ea* (make-array 28 :element-type 'u64 :initial-element 0))

(defun agc-defaults (slot)
  "the guest's copy of *AGC-DEFS*'s table for SLOT (public version, or 14 + internal version) -> its
   struct's address, 0 when there is no memory"
  (declare (type u64 slot))
  (let ((at (aref *agc-def-at* slot)))
    ;; one copy per table: the versions that share one share it
    (dotimes (i 28)
      (when (and (= (aref *agc-def-ea* slot) 0) (= (aref *agc-def-at* i) at) (/= (aref *agc-def-ea* i) 0))
        (setf (aref *agc-def-ea* slot) (aref *agc-def-ea* i))))
    (when (= (aref *agc-def-ea* slot) 0)
      (let* ((nregs 0) (nptrs 0) (ntypes (aref *agc-defs* (+ at 8))))
        (dotimes (k 4)
          (setq nregs (+ nregs (aref *agc-defs* (+ at k))) nptrs (+ nptrs (aref *agc-defs* (+ at 4 k)))))
        (let ((p (os.orbis::heap-alloc (+ #x40 (* 8 nregs) (* 8 nptrs) (* 12 ntypes)) 16)))
          (unless (= p 0)
            (let ((regs (+ p #x40)) (ptrs (+ p #x40 (* 8 nregs))) (src (+ at 9)) (psrc (+ at 9 (* 2 nregs))))
              (dotimes (k 4)
                (let ((n (aref *agc-defs* (+ at k))) (np (aref *agc-defs* (+ at 4 k))))
                  (dotimes (i n)
                    (mem-write 32 (+ regs (* 8 i)) (aref *agc-defs* (+ src (* 2 i))) :le)
                    (mem-write 32 (+ regs (* 8 i) 4) (aref *agc-defs* (+ src (* 2 i) 1)) :le))
                  (dotimes (i np)
                    (mem-write 64 (+ ptrs (* 8 i)) (+ regs (* 8 (aref *agc-defs* (+ psrc i)))) :le))
                  (mem-write 64 (+ p (* 8 k)) (if (= np 0) 0 ptrs) :le)
                  (mem-write 32 (+ p #x20 (* 4 k)) n :le)
                  (setq regs (+ regs (* 8 n)) ptrs (+ ptrs (* 8 np)) src (+ src (* 2 n)) psrc (+ psrc np))))
              (let ((types (+ p #x40 (* 8 nregs) (* 8 nptrs))))
                (dotimes (i (* 3 ntypes))
                  (mem-write 32 (+ types (* 4 i)) (aref *agc-defs* (+ psrc i)) :le))
                (mem-write 64 (+ p #x30) types :le)
                (mem-write 32 (+ p #x38) ntypes :le)))
            (setf (aref *agc-def-ea* slot) p)))))
    (aref *agc-def-ea* slot)))

(defhle "libSceAgc" "sceAgcGetRegisterDefaults2" :ret :addr :args ((ver :u32)) (agc-defaults (min ver 13)))
(defhle "libSceAgc" "sceAgcGetRegisterDefaults2Internal" :ret :addr :args ((ver :u32)) (agc-defaults (+ 14 (min ver 13))))

;; sceAgcInit (version) -> 0: a version past 13 does nothing; else the version's register defaults (both
;; tables) are made, and its default context state takes one of two places, kept for the library's
;; context-state readers; a third version: #x8A6C0004 (AnyPS5's InitializeDefaultCxState)
(defconstant +agc-error-no-context-slot+ #x8A6C0004)
(declaim (type (simple-array u32 (2)) *agc-cx-version*))
(defparameter *agc-cx-version* (make-array 2 :element-type 'u32 :initial-element #xFFFFFFFF))

(defhle "libSceAgc" "sceAgcInit" :ret :i32 :args ((ver :u32))
  (let ((v (logand ver #xFFFFFFFF)))
    (if (>= v 14)
        0
        (progn
          (agc-defaults v) (agc-defaults (+ 14 v))
          (cond ((or (= (aref *agc-cx-version* 0) v) (= (aref *agc-cx-version* 1) v)) 0)
                ((= (aref *agc-cx-version* 0) #xFFFFFFFF) (setf (aref *agc-cx-version* 0) v) 0)
                ((= (aref *agc-cx-version* 1) #xFFFFFFFF) (setf (aref *agc-cx-version* 1) v) 0)
                (t +agc-error-no-context-slot+))))))

;; sceAgcDebugRaiseException (id): no debugger to raise it to: AGC_DRIVER_ERROR_FAILED (KytyPS5)
(defconstant +agc-driver-error-failed+ #x8A6D0003)
(defhle "libSceAgc" "sceAgcDebugRaiseException" :ret :i32 :args ((id :u32)) +agc-driver-error-failed+)

;;; ---- command buffers ---------------------------------------------------------------------------

;; struct CommandBuffer {bottom, top, cursor_up, cursor_down: u32*; callback, user_data; reserved_dw u32}:
;; a packet goes at cursor_up, which moves up by its dwords; with too little room between the cursors
;; (less the reserved dwords) the callback (buffer, dwords wanted + reserved, user_data) -> bool may
;; give more, or nothing is written
(defun agc-room (buf)
  (declare (type u64 buf))
  (let* ((up (mem-read 64 (+ buf #x10) :le)) (down (mem-read 64 (+ buf #x18) :le))
         (n (if (> up down) 0 (floor (- down up) 4))) (rsv (mem-read 32 (+ buf #x30) :le)))
    (if (<= n rsv) 0 (- n rsv))))

(defun agc-alloc (buf dw)
  "DW dwords of command buffer BUF -> their address, or 0"
  (declare (type u64 buf dw))
  (when (and (/= buf 0) (> dw (agc-room buf)))
    (let ((cb (mem-read 64 (+ buf #x20) :le)))
      (unless (= cb 0)
        (guest-call cb buf (+ dw (mem-read 32 (+ buf #x30) :le)) (mem-read 64 (+ buf #x28) :le) 0))))
  (if (or (= buf 0) (= dw 0) (> dw (agc-room buf)))
      (progn (say 1 "agc: command buffer " (hex buf 1) " has no room for " (udec dw) " dwords") 0)
      (let ((p (mem-read 64 (+ buf #x10) :le)))
        (mem-write 64 (+ buf #x10) (+ p (* 4 dw)) :le)
        p)))

;; a type-3 header of LEN dwords in all; R, the PS5's driver's field in bits 7:2 (KytyPS5's KYTY_PM4
;; macro, pm4.h: a marker's kind)
(defmacro agc-pm4 (len op &optional (r 0)) `(logior #xC0000000 (ash (- ,len 2) 16) (ash ,op 8) (ash (logand ,r #x3F) 2)))

;; dword I of the packet at P
(defmacro agc-w (p i v) `(mem-write 32 (+ ,p ,(* 4 i)) (wrap 32 ,v) :le))

;; RELEASE_MEM (#x49), 8 dwords: (buf action gcr_cntl dst cache_policy address | data_sel data gds_offset
;; gds_size interrupt interrupt_ctx_id) -> the packet. Event index 6 from action #x2F, else 5; a
;; gcr_cntl with [9:8] = 1 gets bit 9; interrupt 4 writes no address and no data; data_sel 5 the GDS
;; offset and size as the data
(defhle "libSceAgc" "sceAgcCbReleaseMem" :ret :addr :args ((buf :addr) (action :u8) (gcr :u16) (dst :u8) (policy :u8) (addr :addr) (data-select :u8) (data-arg :u64) (gds-offset :u16) (gds-size :u16) (interrupt :u8) (interrupt-context-id :u32))
  (let ((p (agc-alloc buf 8))
        (sel (logand (stack-arg 0) 7)) (data (stack-arg 1)) (gdso (logand (stack-arg 2) #xFFFF))
        (gdss (logand (stack-arg 3) #xFFFF)) (int (logand (stack-arg 4) 7)) (ctx (stack-arg 5)))
    (unless (= p 0)
      (let ((g (if (= (logand gcr #x300) #x100) (logior (logand gcr #xFFFF) #x200) (logand gcr #xFFFF)))
            (a (if (= int 4) 0 addr))
            (d (cond ((= int 4) 0) ((= sel 5) (logior gdso (ash gdss 16))) (t data))))
        (mem-write 32 p (agc-pm4 8 #x49) :le)
        (mem-write 32 (+ p 4) (logior (logand action #x3F) (ash (if (>= (logand action #xFF) #x2F) 6 5) 8)
                                      (ash (logand g #xFFF) 12) (ash (logand policy 3) 25)) :le)
        (mem-write 32 (+ p 8) (logior (ash (logand dst 3) 16) (ash int 24) (ash sel 29)) :le)
        (mem-write 32 (+ p 12) (logand a #xFFFFFFFC) :le)
        (mem-write 32 (+ p 16) (ldb (byte 32 32) a) :le)
        (mem-write 32 (+ p 20) (ldb (byte 32 0) d) :le)
        (mem-write 32 (+ p 24) (ldb (byte 32 32) d) :le)
        (mem-write 32 (+ p 28) (logand ctx #x07FFFFFF) :le)))
    p))

;;; ---- shaders -----------------------------------------------------------------------------------

;; struct Shader: file_header u32 (#x34333231), version u32 (#x18), user_data 8, code #x10, cx_registers
;; #x18, sh_registers #x20, specials #x28, input_semantics #x30, output_semantics #x38 (pointers stored
;; relative to their own field), ..., type u8 #x5A, num_cx_registers #x5B, num_sh_registers #x5C. Its
;; user data {direct_resource_offset, sharp_resource_offset[4]} the same. A register {offset, value}.
(defun agc-rel (ea)
  "the pointer at EA, stored relative to EA (0: none), made absolute"
  (declare (type u64 ea))
  (let ((v (mem-read 64 ea :le)))
    (unless (= v 0) (mem-write 64 ea (wrap 64 (+ v ea)) :le)))
  nil)

;; the program address's low register per shader type (Cs 0, Ps 1, Gs 2, Hs 3, GsBack 6, HsBack 7;
;; GsFront 4, HsFront 5 and Fs 8 have none): COMPUTE_PGM_LO, SPI_SHADER_PGM_LO_PS, _ES, _LS, _GS, _HS
(defun agc-pgm-lo (type)
  (declare (type u64 type))
  (case type (0 #x20C) (1 #x8) (2 #xC8) (3 #x148) (6 #x88) (7 #x108) (otherwise 0)))

(defun agc-patch-pgm (h base)
  "the shader's program address registers (lo, then hi at the next offset) moved by BASE -> 0, or
   #x8A6C0005 (no such pair)"
  (declare (type u64 h base))
  (let ((lo (agc-pgm-lo (mem-read 8 (+ h #x5A) :le))) (regs (mem-read 64 (+ h #x20) :le))
        (n (mem-read 8 (+ h #x5C) :le)) (r #x8A6C0005) (more 1))
    (if (= lo 0)
        0
        (progn
          (dotimes (i n)
            (when (and (= more 1) (= (mem-read 32 (+ regs (* 8 i)) :le) lo))
              (setq more 0)
              (when (and (< (+ i 1) n) (= (mem-read 32 (+ regs (* 8 (+ i 1))) :le) (+ lo 1)))
                (let* ((lv (+ regs (* 8 i) 4)) (hv (+ regs (* 8 (+ i 1)) 4)) (hw (mem-read 32 hv :le))
                       (a (wrap 64 (+ base (logior (ash (mem-read 32 lv :le) 8) (ash (logand hw #xFF) 40))))))
                  (mem-write 32 lv (ldb (byte 32 8) a) :le)
                  (mem-write 32 hv (logior (logand hw #xFFFFFF00) (ldb (byte 8 40) a)) :le)
                  (setq r 0)))))
          (when (= regs 0) (setq r #x8A6C0005))
          r))))

;; (Shader **dst, header, code) -> 0: the header's pointers made absolute, its code CODE, its program
;; address registers moved to CODE, *dst the header. A header not #x34333231 version #x18:
;; #x8A6C0035 (the driver's invalid argument, *unverified* as this function's)
(defhle "libSceAgc" "sceAgcCreateShader" :ret :i32 :args ((dst :addr) (h :addr) (code :addr))
  (if (or (= dst 0) (= h 0) (= code 0) (/= (mem-read 32 h :le) #x34333231) (/= (mem-read 32 (+ h 4) :le) #x18))
      (progn (say 1 "agc: shader " (hex h 1) " not one this knows") #x8A6C0035)
      (progn
        (agc-rel (+ h #x18)) (agc-rel (+ h #x20)) (agc-rel (+ h #x08)) (agc-rel (+ h #x28))
        (agc-rel (+ h #x30)) (agc-rel (+ h #x38))
        (let ((ud (mem-read 64 (+ h 8) :le)))
          (unless (= ud 0)
            (dotimes (i 5) (agc-rel (+ ud (* 8 i))))))
        (mem-write 64 (+ h #x10) code :le)
        (let ((r (agc-patch-pgm h code)))
          (when (= r 0) (mem-write 64 dst h :le))
          ;; --log 2: a compute shader's SH registers (what its dispatch's COMPUTE_* take)
          (when (and (>= *fmt-verbose* 2) (= (mem-read 8 (+ h #x5A) :le) 0))
            (let ((regs (mem-read 64 (+ h #x20) :le)))
              (say-on 2 "agc: compute shader at " (hex code 1) " registers")
              (dotimes (i (mem-read 8 (+ h #x5C) :le))
                (say-on 2 " " (hex (mem-read 32 (+ regs (* 8 i)) :le) 1) "=" (hex (mem-read 32 (+ regs (* 8 i) 4) :le) 1)))
              (say 2 "")))
          r))))

;;; ---- fused shaders -----------------------------------------------------------------------------

;; A geometry or hull shader comes in two halves, a front (type 4 GsFront, 5 HsFront) and a back (6
;; GsBack, 7 HsBack), fused into one (2 Gs, 3 Hs) whose program is the front's code followed by the
;; back's (KytyPS5's agc.cpp, AgcGetFusedShaderSize and fuse_shader_halves). Not such a pair:
;; AGC_ERROR_INVALID_SHADER_HALVES. The SH registers by offset: SPI_SHADER_PGM_CHKSUM_GS #x80 (_HS
;; #x100), SPI_SHADER_PGM_RSRC1_GS #x8A and RSRC2_GS #x8B (_HS #x10A, #x10B), SPI_SHADER_PGM_LO_ES #xC8
;; (_LS #x148) (KytyPS5's src/graphics/guest_gpu/pm4.h).
(defconstant +agc-error-invalid-shader-halves+ #x8A6C0008)
(defconstant +agc-shader-bytes+ #x60)              ; struct Shader (agc.lisp, above): up to #x5C, aligned 8

(defun agc-halves-type (front back)
  "the fused type of FRONT and BACK (2 a geometry shader, 3 a hull shader), or 0: not two halves"
  (declare (type u64 front back))
  (let ((f (mem-read 8 (+ front #x5A) :le)) (b (mem-read 8 (+ back #x5A) :le)))
    (cond ((and (= f 4) (= b 6)) 2) ((and (= f 5) (= b 7)) 3) (t 0))))

;; (SizeAlign *dst {u64 size, u64 alignment}, front, back) -> 0: the back's SH registers' bytes, aligned 4
(defun agc-fused-size (dst front back)
  (declare (type u64 dst front back))
  (if (= (agc-halves-type front back) 0)
      +agc-error-invalid-shader-halves+
      (progn (mem-write 64 dst (* 8 (mem-read 8 (+ back #x5C) :le)) :le) (mem-write 64 (+ dst 8) 4 :le) 0)))
(defhle "libSceAgc" "sceAgcGetFusedShaderSize_0080" :ret :i32 :args ((dst :addr) (front :addr) (back :addr)) (agc-fused-size dst front back))
(defhle "libSceAgc" "sceAgcGetFusedShaderSize" :ret :i32 :args ((dst :addr) (front :addr) (back :addr)) (agc-fused-size dst front back))

(defun agc-find-reg (regs n off occurrence)
  "the address of the OCCURRENCE'th (from 0) register OFF in the N registers at REGS, or 0"
  (declare (type u64 regs n off occurrence))
  (let ((seen 0) (at 0))
    (unless (= regs 0)
      (dotimes (i n)
        (when (and (= at 0) (= (mem-read 32 (+ regs (* 8 i)) :le) off))
          (if (= seen occurrence) (setq at (+ regs (* 8 i))) (setq seen (+ seen 1))))))
    at))

(defun agc-max-field (dst src pos mask)
  "the register at DST's field (MASK at POS) the greater of its own and SRC's"
  (declare (type u64 dst src pos mask))
  (let ((d (mem-read 32 (+ dst 4) :le)) (s (mem-read 32 (+ src 4) :le)))
    (mem-write 32 (+ dst 4) (logior (logand d (lognot (ash mask pos)) #xFFFFFFFF)
                                    (ash (max (logand (ash d (- pos)) mask) (logand (ash s (- pos)) mask)) pos))
               :le))
  nil)

;; (Shader *fused, front, back, scratch) -> 0. The fused header is the back's, of the fused type, its
;; user data none; its SH registers the back's (copied to SCRATCH when given, else the back's own,
;; changed). The halves' VGT_SHADER_STAGES_EN (specials + #xC) must agree on bit 22 (GS) or 21 (HS).
;; From the front: the two checksum registers; RSRC1's VGPRs (5:0) and, for a GS, 30:29 (else 29:28)
;; the greater; RSRC2's 17:16 the greater, bit 18 and bits 27, 5:1 the front's; RSRC2's shared VGPRs
;; (31:28) counted again: none when one half's VGPRs ((RSRC1 5:0 + 1) * 4) are its whole, else (the
;; greater total - the lesser + 7) / 64, a total its VGPRs + its shared VGPRs * 8. The program address
;; (PGM_LO_ES or _LS and the next) the front's code. A half without one of these registers:
;; AGC_ERROR_INVALID_SHADER_HALVES (*unverified*: KytyPS5 does not check). The older entry (RECOMPUTE
;; 0: AgcFuseShaderHalves, NID nApJjpKNBl4 [KYTYPS5]) takes the greater of the halves' shared VGPRs
;; instead and keeps the front's user data
(defun agc-fuse (fused front back scratch recompute)
  (declare (type u64 fused front back scratch recompute))
  (let ((ty (agc-halves-type front back)))
    (if (= ty 0)
        +agc-error-invalid-shader-halves+
        (let ((gs (= ty 2)) (fs (mem-read 64 (+ front #x28) :le)) (bs (mem-read 64 (+ back #x28) :le)))
          (dotimes (i (floor +agc-shader-bytes+ 8)) (mem-write 64 (+ fused (* 8 i)) (mem-read 64 (+ back (* 8 i)) :le) :le))
          (mem-write 8 (+ fused #x5A) ty :le)
          (if (or (= fs 0) (= bs 0)
                  (logtest (logxor (mem-read 32 (+ fs #xC) :le) (mem-read 32 (+ bs #xC) :le)) (if gs #x400000 #x200000)))
              +agc-error-invalid-shader-halves+
              (let ((nb (mem-read 8 (+ back #x5C) :le)))
                (unless (= scratch 0)
                  (dotimes (i nb)
                    (mem-write 64 (+ scratch (* 8 i)) (mem-read 64 (+ (mem-read 64 (+ back #x20) :le) (* 8 i)) :le) :le))
                  (mem-write 64 (+ fused #x20) scratch :le))
                (let* ((regs (mem-read 64 (+ fused #x20) :le)) (fr (mem-read 64 (+ front #x20) :le))
                       (fn (mem-read 8 (+ front #x5C) :le))
                       (chk (if gs #x80 #x100)) (r1 (if gs #x8A #x10A))
                       (f1 (agc-find-reg fr fn r1 0)) (f2 (agc-find-reg fr fn (+ r1 1) 0))
                       (u1 (agc-find-reg regs nb r1 0)) (u2 (agc-find-reg regs nb (+ r1 1) 0)))
                  (if (or (= f1 0) (= f2 0) (= u1 0) (= u2 0))
                      +agc-error-invalid-shader-halves+
                      (progn
                        (dotimes (k 2)
                          (let ((s (agc-find-reg fr fn chk k)) (d (agc-find-reg regs nb chk k)))
                            (unless (or (= s 0) (= d 0)) (mem-write 32 (+ d 4) (mem-read 32 (+ s 4) :le) :le))))
                        (let* ((fv1 (mem-read 32 (+ f1 4) :le)) (fv2 (mem-read 32 (+ f2 4) :le))
                               (uv1 (mem-read 32 (+ u1 4) :le)) (uv2 (mem-read 32 (+ u2 4) :le))
                               (fvg (* 4 (+ (logand fv1 #x3F) 1))) (bvg (* 4 (+ (logand uv1 #x3F) 1)))
                               (ft (+ fvg (* 8 (ash fv2 -28)))) (bt (+ bvg (* 8 (ash uv2 -28))))
                               (top (max ft bt))
                               (shared (if (>= (max fvg bvg) top) 0 (floor (+ (- top (min ft bt)) 7) 64))))
                          (if (= recompute 1)
                              (mem-write 32 (+ u2 4) (logior (logand uv2 #x0FFFFFFF) (ash (logand shared #xF) 28)) :le)
                              (agc-max-field u2 f2 28 #xF)))
                        (agc-max-field u1 f1 0 #x3F)
                        (if gs
                            (progn
                              (agc-max-field u1 f1 29 3) (agc-max-field u2 f2 16 3)
                              (mem-write 32 (+ u2 4) (logior (logand (mem-read 32 (+ u2 4) :le) #xFFFBFFFF)
                                                             (logand (mem-read 32 (+ f2 4) :le) #x40000)) :le))
                            (agc-max-field u1 f1 28 3))
                        (mem-write 32 (+ u2 4) (logior (logand (mem-read 32 (+ u2 4) :le) #xF7FFFFC1)
                                                       (logand (mem-read 32 (+ f2 4) :le) #x0800003E)) :le)
                        (let ((lo (agc-find-reg regs nb (if gs #xC8 #x148) 0)) (code (mem-read 64 (+ front #x10) :le)))
                          (when (and (/= lo 0) (< (+ lo 8) (+ regs (* 8 nb)))
                                     (= (mem-read 32 (+ lo 8) :le) (+ (mem-read 32 lo :le) 1)))
                            (mem-write 32 (+ lo 4) (ldb (byte 32 8) code) :le)
                            (mem-write 32 (+ lo 12) (logior (logand (mem-read 32 (+ lo 12) :le) #xFFFFFF00)
                                                            (ldb (byte 8 40) code)) :le)))
                        (mem-write 64 (+ fused 8) (if (= recompute 1) 0 (mem-read 64 (+ front 8) :le)) :le)
                        0)))))))))
(defhle "libSceAgc" "sceAgcFuseShaderHalves_0200" :ret :i32 :args ((fused :addr) (front :addr) (back :addr) (scratch :addr)) (agc-fuse fused front back scratch 1))
;; AnyPS5's sceAgcFuseShaderHalves_nid_postfix (its name for this NID) fuses as the _0200 entry does
;; [ANYPS5]; KytyPS5 binds the NID to its AgcFuseShaderHalves, the older form: KytyPS5's is kept
(defhle "libSceAgc" "#nApJjpKNBl4" :ret :i32 :args ((fused :addr) (front :addr) (back :addr) (scratch :addr)) (agc-fuse fused front back scratch 0))
