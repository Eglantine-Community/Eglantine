;;;; pm4.lisp - GFX10/GFX12 (RDNA 2 / RDNA 4) compute PM4 packet builder for direct amdgpu DRM submissions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Builds little-endian PM4 Type-3 command streams into a mapped amdgpu BO
;;;; (kmd.lisp) to dispatch xspe-assembled RDNA wave32 compute kernels
;;;; directly on the compute ring (AMDGPU_HW_IP_COMPUTE), matching the
;;;; ABI of src/isel/rdnaxl.lisp and src/isel/grvrdna.lisp (s[0:1] = kernarg
;;;; ptr, s2 = workgroup_id_x, s3 = workgroup_id_y, v0 = thread_id_x, wave32).
;;;;
;;;; Register offsets (SH register base 0x2C00 in dwords, byte 0x00B000) and
;;;; GFX10/GFX12 packet fields from Mesa's src/amd/common/sid.h,
;;;; src/amd/common/ac_barrier.c, src/amd/registers/{gfx103,gfx12,pkt3}.json
;;;; [MESADEV] (MIT), and LLVM's AMDGPU User Guide [LLVMAMDGPU]:
;;;;   COMPUTE_START_X..Z        dword 0x2E04..06  (SH offset 0x204)
;;;;   COMPUTE_NUM_THREAD_X..Z   dword 0x2E07..09  (SH offset 0x207)
;;;;   COMPUTE_PGM_LO/HI         dword 0x2E0C..0D  (SH offset 0x20C)
;;;;   COMPUTE_PGM_RSRC1/2       dword 0x2E12..13  (SH offset 0x212)
;;;;   COMPUTE_RESOURCE_LIMITS   dword 0x2E15      (SH offset 0x215)
;;;;   COMPUTE_TMPRING_SIZE      dword 0x2E18      (SH offset 0x218)
;;;;   COMPUTE_PGM_RSRC3         dword 0x2E28      (SH offset 0x228)
;;;;   COMPUTE_USER_DATA_0..15   dword 0x2E40..4F  (SH offset 0x240)
;;;;   COMPUTE_DISPATCH_INITIATOR:
;;;;     bit 0  COMPUTE_SHADER_EN
;;;;     bit 2  FORCE_START_AT_000
;;;;     bit 15 CS_W32_EN (wave32 on GFX10+)
;;;;   GFX12 differences (gated on (RDNA-GFX) >= 12):
;;;;     COMPUTE_PGM_RSRC1: bit 21 is WG_RR_EN (not DX10_CLAMP) and bit 23 is
;;;;       DISABLE_PERF (not IEEE_MODE); both stay 0 (verified against Mesa
;;;;       gfx12.json and llvm-mc -mcpu=gfx1201).
;;;;     GCR_CNTL: GFX12 has no GL1 cache, so GL1_INV (bit 9) is cleared
;;;;       (Mesa src/amd/common/ac_barrier.c).

(in-package :isa.rdna)

;; PM4 Type-3 opcodes (compute ring: bit 1 of header = shader_type = 1)
(defconstant +pm4-nop+ #x10)
(defconstant +pm4-dispatch-direct+ #x15)
(defconstant +pm4-write-data+ #x37)
(defconstant +pm4-event-write+ #x46)
(defconstant +pm4-release-mem+ #x49)
(defconstant +pm4-acquire-mem+ #x58)
(defconstant +pm4-set-sh-reg+ #x76)

;; GCR_CNTL cache coherency bits (Mesa src/amd/registers/pkt3.json GCR_CNTL, ac_barrier.c):
;;   GLI_INV [1:0]=1 (I$), GLK_INV [7] (sL0 K$), GLV_INV [8] (vL0 V$), GL1_INV [9] (GL1$, GFX10/11 only),
;;   GL2_INV [14] (L2 inv), GL2_WB [15] (L2 writeback).
;; COMPUTE_PGM_RSRC1 fixed bits:
;;   GFX10/11: FWD_PROGRESS [31] | MEM_ORDERED [30] | WGP_MODE [29] | IEEE_MODE [23] | DX10_CLAMP [21]
;;   GFX12:    FWD_PROGRESS [31] | MEM_ORDERED [30] | WGP_MODE [29] (bits 21/23 are WG_RR_EN/DISABLE_PERF = 0)
(defconstant +gfx10-rsrc1-base+ #xE0A00000)
(defconstant +gfx12-rsrc1-base+ #xE0000000)

(defmacro rdna-def-pm4-gen-consts ()
  (if (>= (rdna-gfx) 12)
      `(progn
         (defconstant +rdna-rsrc1-base+ +gfx12-rsrc1-base+)
         (defconstant +gcr-gl0-gl1-inv+ #x00000180)
         (defconstant +gcr-icache-inv+  #x00000181)
         (defconstant +gcr-gl2-wb-inv+  #x0000C180)
         (defconstant +gcr-all-inv+     #x0000C181))
      `(progn
         (defconstant +rdna-rsrc1-base+ +gfx10-rsrc1-base+)
         (defconstant +gcr-gl0-gl1-inv+ #x00000380)
         (defconstant +gcr-icache-inv+  #x00000381)
         (defconstant +gcr-gl2-wb-inv+  #x0000C380)
         (defconstant +gcr-all-inv+     #x0000C381))))
(rdna-def-pm4-gen-consts)

;; GFX10 SH register offsets (relative to SH_REG_BASE = 0x2C00 dwords)
(defconstant +sh-compute-start-x+ #x204)
(defconstant +sh-compute-num-thread-x+ #x207)
(defconstant +sh-compute-pgm-lo+ #x20C)
(defconstant +sh-compute-pgm-rsrc1+ #x212)
(defconstant +sh-compute-resource-limits+ #x215)
(defconstant +sh-compute-tmpring-size+ #x218)
(defconstant +sh-compute-pgm-rsrc3+ #x228)
(defconstant +sh-compute-user-data-0+ #x240)

;; COMPUTE_DISPATCH_INITIATOR: COMPUTE_SHADER_EN (0) | FORCE_START_AT_000 (2) | CS_W32_EN (15)
(defconstant +gfx10-dispatch-w32+ #x00008005)
;; V_028A90_CS_PARTIAL_FLUSH (7) | EVENT_INDEX(4) << 8
(defconstant +gfx10-event-cs-partial-flush+ #x00000407)
;; PKT3_NOP one-dword filler (count = 0x3FFF)
(defconstant +pm4-nop-1dw+ #xFFFF1000)

(defstruct (rdna-ib (:conc-name rdna-ib-))
  (map 0 :type u32)
  (base 0 :type u32)
  (pos 0 :type u32))

(defun rdna-ib-reset (ib map)
  (declare (type rdna-ib ib) (type u32 map))
  (setf (rdna-ib-map ib) map (rdna-ib-base ib) 0 (rdna-ib-pos ib) 0)
  nil)

(defun rdna-ib-reset-at (ib map base-bytes)
  "reset IB to write into MAP starting at byte offset BASE-BYTES (256-byte aligned for IB byte rings)"
  (declare (type rdna-ib ib) (type u32 map base-bytes))
  (setf (rdna-ib-map ib) map (rdna-ib-base ib) base-bytes (rdna-ib-pos ib) 0)
  nil)

(defun rdna-ib-emit (ib word)
  (declare (type rdna-ib ib) (type u32 word))
  (let ((p (rdna-ib-pos ib)))
    (declare (type u32 p))
    (host-amdgpu-map-write32 (rdna-ib-map ib) (+ (rdna-ib-base ib) (* p 4)) word)
    (setf (rdna-ib-pos ib) (+ p 1)))
  nil)

(defun rdna-pm4-hdr (opcode body-dwords)
  "Type-3 compute PM4 header (bit 1 = compute shader_type)"
  (declare (type u32 opcode body-dwords))
  (logior #xC0000002 (ash (- body-dwords 1) 16) (ash opcode 8)))

(defun rdna-ib-set-sh1 (ib reg v0)
  (declare (type rdna-ib ib) (type u32 reg v0))
  (rdna-ib-emit ib (rdna-pm4-hdr +pm4-set-sh-reg+ 2))
  (rdna-ib-emit ib reg)
  (rdna-ib-emit ib v0)
  nil)

(defun rdna-ib-set-sh2 (ib reg v0 v1)
  (declare (type rdna-ib ib) (type u32 reg v0 v1))
  (rdna-ib-emit ib (rdna-pm4-hdr +pm4-set-sh-reg+ 3))
  (rdna-ib-emit ib reg)
  (rdna-ib-emit ib v0)
  (rdna-ib-emit ib v1)
  nil)

(defun rdna-ib-set-sh3 (ib reg v0 v1 v2)
  (declare (type rdna-ib ib) (type u32 reg v0 v1 v2))
  (rdna-ib-emit ib (rdna-pm4-hdr +pm4-set-sh-reg+ 4))
  (rdna-ib-emit ib reg)
  (rdna-ib-emit ib v0)
  (rdna-ib-emit ib v1)
  (rdna-ib-emit ib v2)
  nil)

(defun rdna-ib-write-data32 (ib dst-va v)
  "PKT3_WRITE_DATA (DST_SEL=5 memory, WR_CONFIRM=1) of one 32-bit word V to DST-VA"
  (declare (type rdna-ib ib) (type u64 dst-va) (type u32 v))
  (rdna-ib-emit ib (rdna-pm4-hdr +pm4-write-data+ 4))
  (rdna-ib-emit ib #x00100500)
  (rdna-ib-emit ib (ldb (byte 32 0) dst-va))
  (rdna-ib-emit ib (ldb (byte 32 32) dst-va))
  (rdna-ib-emit ib v)
  nil)

(defun rdna-ib-cs-flush (ib)
  "PKT3_EVENT_WRITE CS_PARTIAL_FLUSH: wait for in-flight compute waves to finish"
  (declare (type rdna-ib ib))
  (rdna-ib-emit ib (rdna-pm4-hdr +pm4-event-write+ 1))
  (rdna-ib-emit ib +gfx10-event-cs-partial-flush+)
  nil)

(defun rdna-ib-acquire-mem (ib gcr-cntl)
  "GFX10 compute-ring PKT3_ACQUIRE_MEM (7 body dwords): flush/invalidate caches per GCR-CNTL
   (Mesa src/amd/common/ac_cmdbuf_cp.c ac_emit_cp_acquire_mem)"
  (declare (type rdna-ib ib) (type u32 gcr-cntl))
  (rdna-ib-emit ib (rdna-pm4-hdr +pm4-acquire-mem+ 7))
  (rdna-ib-emit ib 0)            ; engine_flag = 0 on compute ring
  (rdna-ib-emit ib #xFFFFFFFF)   ; CP_COHER_SIZE
  (rdna-ib-emit ib #x000000FF)   ; CP_COHER_SIZE_HI
  (rdna-ib-emit ib 0)            ; CP_COHER_BASE
  (rdna-ib-emit ib 0)            ; CP_COHER_BASE_HI
  (rdna-ib-emit ib #x0000000A)   ; POLL_INTERVAL
  (rdna-ib-emit ib gcr-cntl)     ; GCR_CNTL
  nil)

(defun rdna-ib-release-ts (ib dst-va)
  "PKT3_RELEASE_MEM on GFX10: EOP timestamp (64-bit GPU clock counter) written to DST-VA.
   EVENT_TYPE = BOTTOM_OF_PIPE_TS (40), EVENT_INDEX = 5 (EOP), DATA_SEL = 3 (GPU clock)."
  (declare (type rdna-ib ib) (type u64 dst-va))
  (rdna-ib-emit ib (rdna-pm4-hdr +pm4-release-mem+ 7))
  ;; dword 1: event_type [5:0]=40 (0x28), event_index [11:8]=5 -> 0x528
  (rdna-ib-emit ib #x00000528)
  ;; dword 2: data_sel [31:29]=3 (GPU clock counter), int_sel [25:24]=0, dst_sel [17:16]=0 (mem)
  (rdna-ib-emit ib #x60000000)
  (rdna-ib-emit ib (ldb (byte 32 0) dst-va))
  (rdna-ib-emit ib (ldb (byte 32 32) dst-va))
  (rdna-ib-emit ib 0)
  (rdna-ib-emit ib 0)
  (rdna-ib-emit ib 0)
  nil)

(defun rdna-ib-pad (ib align-bytes)
  "pad IB with single-dword PKT3_NOPs to ALIGN-BYTES (minimum 4 bytes)"
  (declare (type rdna-ib ib) (type u32 align-bytes))
  (let ((align-dw (if (>= align-bytes 4) (floor align-bytes 4) 1)))
    (declare (type u32 align-dw))
    (loop while (/= (mod (rdna-ib-pos ib) align-dw) 0)
          do (rdna-ib-emit ib +pm4-nop-1dw+)))
  nil)

(defun rdna-ib-dispatch-w32 (ib shader-va kernarg-va vgprs workgroups local-x)
  "emit GFX10 wave32 compute shader state + PKT3_DISPATCH_DIRECT matching rdnaxl.lisp's ABI
   (s[0:1] = KERNARG-VA, s2 = workgroup_id_x, v0 = thread_id_x, LOCAL-X threads per workgroup), FLOAT_MODE
   C0h (f32 denormals flushed: elf.lisp's)"
  (declare (type rdna-ib ib) (type u64 shader-va kernarg-va) (type u32 vgprs workgroups local-x))
  (rdna-ib-dispatch-w32-mode ib shader-va kernarg-va vgprs workgroups local-x #xC0))

(defun rdna-ib-dispatch-w32-mode (ib shader-va kernarg-va vgprs workgroups local-x float-mode)
  "RDNA-IB-DISPATCH-W32 with the kernel's FLOAT_MODE (COMPUTE_PGM_RSRC1 [19:12]: the round modes [3:0], the
   denormal modes [7:4], f32's [5:4] [LLVMAMDGPU]): the mode its code was proved under"
  (declare (type rdna-ib ib) (type u64 shader-va kernarg-va) (type u32 vgprs workgroups local-x float-mode))
  (let* ((gran (if (> vgprs 0) (floor (- vgprs 1) 8) 0))
         ;; COMPUTE_PGM_RSRC1: +RDNA-RSRC1-BASE+ (GFX10 vs GFX12), FLOAT_MODE [19:12], VGPRS [5:0] (wave32 granule 8)
         (rsrc1 (logior +rdna-rsrc1-base+ (ash (ldb (byte 8 0) float-mode) 12) (ldb (byte 6 0) gran)))
         ;; COMPUTE_PGM_RSRC2: USER_SGPR_COUNT=2 (bits 5:1), ENABLE_SGPR_WORKGROUP_ID_X (bit 7)
         (rsrc2 #x00000084))
    (declare (type u32 gran rsrc1 rsrc2))
    (rdna-ib-set-sh2 ib +sh-compute-pgm-lo+ (ldb (byte 32 8) shader-va) (ldb (byte 24 40) shader-va))
    (rdna-ib-set-sh2 ib +sh-compute-pgm-rsrc1+ rsrc1 rsrc2)
    (rdna-ib-set-sh1 ib +sh-compute-pgm-rsrc3+ 0)
    (rdna-ib-set-sh1 ib +sh-compute-resource-limits+ 0)
    (rdna-ib-set-sh1 ib +sh-compute-tmpring-size+ 0)
    (rdna-ib-set-sh3 ib +sh-compute-start-x+ 0 0 0)
    (rdna-ib-set-sh3 ib +sh-compute-num-thread-x+ local-x 1 1)
    (rdna-ib-set-sh2 ib +sh-compute-user-data-0+ (ldb (byte 32 0) kernarg-va) (ldb (byte 32 32) kernarg-va))
    (rdna-ib-emit ib (rdna-pm4-hdr +pm4-dispatch-direct+ 4))
    (rdna-ib-emit ib workgroups)
    (rdna-ib-emit ib 1)
    (rdna-ib-emit ib 1)
    (rdna-ib-emit ib +gfx10-dispatch-w32+)
    (rdna-ib-cs-flush ib))
  nil)

(defun rdna-ib-dispatch-w32-2d-nosync (ib shader-va kernarg-va vgprs gx gy local-x float-mode)
  "emit GFX10/GFX12 2D wave32 compute dispatch without trailing CS_PARTIAL_FLUSH or ACQUIRE_MEM
   (for DAG-independent disjoint tile dispatches proved hazard-free by core:passplan)"
  (declare (type rdna-ib ib) (type u64 shader-va kernarg-va) (type u32 vgprs gx gy local-x float-mode))
  (let* ((gran (if (> vgprs 0) (floor (- vgprs 1) 8) 0))
         (rsrc1 (logior +rdna-rsrc1-base+ (ash (ldb (byte 8 0) float-mode) 12) (ldb (byte 6 0) gran)))
         (rsrc2 #x00000184))
    (declare (type u32 gran rsrc1 rsrc2))
    (rdna-ib-set-sh2 ib +sh-compute-pgm-lo+ (ldb (byte 32 8) shader-va) (ldb (byte 24 40) shader-va))
    (rdna-ib-set-sh2 ib +sh-compute-pgm-rsrc1+ rsrc1 rsrc2)
    (rdna-ib-set-sh1 ib +sh-compute-pgm-rsrc3+ 0)
    (rdna-ib-set-sh1 ib +sh-compute-resource-limits+ 0)
    (rdna-ib-set-sh1 ib +sh-compute-tmpring-size+ 0)
    (rdna-ib-set-sh3 ib +sh-compute-start-x+ 0 0 0)
    (rdna-ib-set-sh3 ib +sh-compute-num-thread-x+ local-x 1 1)
    (rdna-ib-set-sh2 ib +sh-compute-user-data-0+ (ldb (byte 32 0) kernarg-va) (ldb (byte 32 32) kernarg-va))
    (rdna-ib-emit ib (rdna-pm4-hdr +pm4-dispatch-direct+ 4))
    (rdna-ib-emit ib gx)
    (rdna-ib-emit ib gy)
    (rdna-ib-emit ib 1)
    (rdna-ib-emit ib +gfx10-dispatch-w32+))
  nil)

(defun rdna-ib-dispatch-w32-2d (ib shader-va kernarg-va vgprs gx gy local-x float-mode gcr-cntl)
  "emit GFX10/GFX12 2D wave32 compute dispatch (grvrdna.lisp ABI: s[0:1] = KERNARG-VA, s2 = wg_x, s3 = wg_y,
   v0 = thread_id_x, LOCAL-X threads per workgroup, GX x GY x 1 groups), followed by CS_PARTIAL_FLUSH
   and PKT3_ACQUIRE_MEM when GCR-CNTL /= 0"
  (declare (type rdna-ib ib) (type u64 shader-va kernarg-va) (type u32 vgprs gx gy local-x float-mode gcr-cntl))
  (rdna-ib-dispatch-w32-2d-nosync ib shader-va kernarg-va vgprs gx gy local-x float-mode)
  (rdna-ib-cs-flush ib)
  (when (/= gcr-cntl 0)
    (rdna-ib-acquire-mem ib gcr-cntl))
  nil)
