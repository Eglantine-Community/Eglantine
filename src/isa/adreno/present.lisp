;;;; present.lisp - the raw present writer: a linear frame copied into a scanout buffer by the GPU's 2D engine.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The stream is the one Mesa's turnip sends for vkCmdCopyBufferToImage (its 2D engine's copy, r2d), read from
;;;; turnip's own captures on the phones (FD_RD_DUMP, decoded by Mesa's cffdump; src/isa/adreno/README.md, "The raw
;;;; present"): the a830 on the POCO F8 Pro, the a610 on the Poco M3. First the context's state a 2D copy reads (the
;;;; caches' and the CCU's invalidates, SP_UPDATE_CNTL, the CCU's sysmem layout), then the copy with the caches
;;;; cleaned and invalidated around it. Every register by its name in the database (gen/regs.lisp), every value by
;;;; its field; what differs between the chips is the build's chip's alone (APR-CHIP-CASE: the other chip's
;;;; registers are not in its database).
;;;;
;;;;   (adreno-present-init k scratch)  the context's state into the command buffer (bo 0): the dwords written
;;;;   (adreno-present-copy k at scratch src src-pitch w h dst dst-pitch layout flag-pitch flag-size)
;;;;                                    a W x H RGBA8 copy from SRC (linear, SRC-PITCH bytes a row) to DST, laid
;;;;                                    out LAYOUT (+apr-linear+ or +apr-ubwc+: then DST is the buffer's start, the
;;;;                                    flag plane, and its colour plane at DST + FLAG-SIZE, ubwc.lisp's), the
;;;;                                    command buffer's dwords from AT: the dwords after it
;;;; SCRATCH is a dword of GPU memory the a6xx's timestamped cache events write into (the a8xx's write nothing).
;;;;
;;;; A chip whose model gives no CCU layout is refused, said. Proven on both phones by their own Vulkan reading the
;;;; AHB back (tests/isa/adreno/presentrun.lisp and ahbcheck.c), linear and UBWC.

(in-package :isa.adreno)

(defconstant +apr-linear+ 1)
(defconstant +apr-ubwc+ 2)

;; the build's chip, and the CCU/VPC GMEM layout in sysmem mode, derived from the model's :gmem-size and :num-ccu
;; (Mesa's fd6_calc_gmem_cache_offsets, src/freedreno/common/fd6_gmem_cache.h) on a8xx, or the model's explicit
;; offsets on a6xx (0: none known): turnip's config_sysmem
(defconstant +apr-chip+ (adreno-chip))
(defconstant +apr-num-ccu+ (getf (find-model (adreno-model)) :num-ccu 1))
(defconstant +apr-vpc-bv-pos-size+ (getf (find-model (adreno-model)) :sysmem-vpc-bv-pos-buf-size 0))
(defconstant +apr-vpc-attr-size+ (getf (find-model (adreno-model)) :sysmem-vpc-attr-buf-size 0))
(defconstant +apr-vpc-pos-size+ (getf (find-model (adreno-model)) :sysmem-vpc-pos-buf-size 0))
(defconstant +apr-ccu-color-per-ccu+ (getf (find-model (adreno-model)) :sysmem-ccu-color-per-ccu 0))
(defconstant +apr-ccu-depth-per-ccu+ (getf (find-model (adreno-model)) :sysmem-ccu-depth-per-ccu 0))
(defconstant +apr-vpc-bv-pos-base+
  (if (and (= +apr-chip+ 8) (> +adreno-gmem-size+ 0) (> +apr-vpc-bv-pos-size+ 0))
      (- +adreno-gmem-size+ (* +apr-num-ccu+ +apr-vpc-bv-pos-size+))
      0))
(defconstant +apr-vpc-attr-base+
  (if (> +apr-vpc-bv-pos-base+ 0) (- +apr-vpc-bv-pos-base+ (* +apr-num-ccu+ +apr-vpc-attr-size+)) 0))
(defconstant +apr-vpc-pos-base+
  (if (> +apr-vpc-attr-base+ 0) (- +apr-vpc-attr-base+ (* +apr-num-ccu+ +apr-vpc-pos-size+)) 0))
(defconstant +apr-ccu-color+
  (if (and (> +apr-vpc-pos-base+ 0) (> +apr-ccu-color-per-ccu+ 0))
      (- +apr-vpc-pos-base+ (* +apr-num-ccu+ +apr-ccu-color-per-ccu+))
      (getf (find-model (adreno-model)) :ccu-sysmem-color-offset 0)))
(defconstant +apr-ccu-depth+
  (if (and (> +apr-ccu-color+ 0) (> +apr-ccu-depth-per-ccu+ 0))
      (- +apr-ccu-color+ (* +apr-num-ccu+ +apr-ccu-depth-per-ccu+))
      (getf (find-model (adreno-model)) :ccu-sysmem-depth-offset 0)))
;; the layout the build's GPU asks of the window's scanout buffers: UBWC where the model says its gralloc gives it
(defconstant +apr-scanout-ubwc+ (if (getf (find-model (adreno-model)) :scanout-ubwc) 1 0))
(defconstant +apr-ccu-fast-clear-off+ (if (getf (find-model (adreno-model)) :ccu-gmem-fast-clear-disable) 1 0))

(defmacro apr-chip-case (&rest clauses)
  "the body of the clause (CHIP . BODY) of the build's chip, alone: another chip's registers are no names here"
  (let ((c (assoc (adreno-chip) clauses)))
    `(progn ,@(cdr c))))

(defmacro apr-shr (reg field)
  "the shift by which FIELD of REG takes its value on the build's chip (the database's :shr, 0 for none)"
  (getf (nthcdr 4 (adreno-field-spec (adreno-reg-spec reg) field)) :shr 0))

(declaim (type (unsigned-byte 32) *apr-at*))
(defparameter *apr-at* 0 "the next dword of the command buffer")

(defun apr-put (m v)
  "dword V at the command buffer's next dword (map M)"
  (declare (type (unsigned-byte 32) m v))
  (host-adreno-map-write32 m (* 4 *apr-at*) v)
  (setq *apr-at* (+ *apr-at* 1)))

(defun apr-reg (m reg v)
  "one register REG written with V"
  (declare (type (unsigned-byte 32) m reg v))
  (apr-put m (adreno-pkt4 reg 1))
  (apr-put m v))

(defmacro apr-event (m name)
  "the chip's event write of event NAME, nothing written back"
  (if (= (adreno-chip) 6)
      `(progn (apr-put ,m (adreno-pkt7 (adreno-op "CP_EVENT_WRITE") 1))
              (apr-put ,m (adreno-reg-value (:packet "CP_EVENT_WRITE" "0") :event ,name)))
      `(progn (apr-put ,m (adreno-pkt7 (adreno-op "CP_EVENT_WRITE7") 1))
              (apr-put ,m (adreno-reg-value (:packet "CP_EVENT_WRITE7" "0") :event ,name)))))

(defmacro apr-event-ts (m name scratch)
  "an a6xx's timestamped event NAME: its value (0) written to SCRATCH once it is done"
  `(progn (apr-put ,m (adreno-pkt7 (adreno-op "CP_EVENT_WRITE") 4))
          (apr-put ,m (adreno-reg-value (:packet "CP_EVENT_WRITE" "0") :event ,name))
          (apr-put ,m (ldb (byte 32 0) ,scratch))
          (apr-put ,m (ldb (byte 32 32) ,scratch))
          (apr-put ,m 0)))

(defun apr-caches (m scratch)
  "the colour and depth CCU cleaned and invalidated, the caches cleaned and invalidated, the bindless state
   invalidated: what turnip puts around each 2D copy"
  (declare (type (unsigned-byte 32) m) (type (unsigned-byte 64) scratch) (ignorable scratch))
  (apr-chip-case
   (6 (apr-event-ts m "PC_CCU_FLUSH_COLOR_TS" scratch)
      (apr-event-ts m "PC_CCU_FLUSH_DEPTH_TS" scratch)
      (apr-event m "PC_CCU_INVALIDATE_COLOR")
      (apr-event m "PC_CCU_INVALIDATE_DEPTH")
      (apr-event-ts m "CACHE_FLUSH_TS" scratch)
      (apr-event m "CACHE_INVALIDATE")
      (apr-reg m (adreno-reg "SP_UPDATE_CNTL") (adreno-reg-value "SP_UPDATE_CNTL" :cs_bindless 31 :gfx_bindless 31)))
   (8 (apr-event m "CCU_CLEAN_COLOR")
      (apr-event m "CCU_CLEAN_DEPTH")
      (apr-event m "CCU_INVALIDATE_COLOR")
      (apr-event m "CCU_INVALIDATE_DEPTH")
      (apr-event m "CACHE_CLEAN")
      (apr-event m "CACHE_INVALIDATE7")))
  (apr-reg m (adreno-reg "SP_CS_BINDLESS_INVALIDATE") 1)
  (apr-reg m (adreno-reg "SP_GFX_BINDLESS_INVALIDATE") 1)
  (apr-put m (adreno-pkt7 (adreno-op "CP_WAIT_MEM_WRITES") 0))
  (apr-put m (adreno-pkt7 (adreno-op "CP_WAIT_FOR_IDLE") 0))
  (apr-chip-case (8 (apr-put m (adreno-pkt7 (adreno-op "CP_WAIT_FOR_ME") 0)))))

(defun apr-wait-idle (m)
  "execution-only dependency (:wait): wait for in-flight GPU work without flushing/invalidating CCU or UCHE"
  (declare (type (unsigned-byte 32) m))
  (apr-put m (adreno-pkt7 (adreno-op "CP_WAIT_FOR_IDLE") 0)))

(defun apr-barrier (m scratch kind)
  "emit hazard-driven barrier for KIND: 0 :none, 1 :wait (WFI only), 2 :visible / 3 :host (full CCU+UCHE flush/inv)"
  (declare (type (unsigned-byte 32) m kind) (type (unsigned-byte 64) scratch))
  (cond ((= kind 1) (apr-wait-idle m))
        ((>= kind 2) (apr-caches m scratch)))
  nil)

(defun adreno-present-init-at (k at scratch)
  "the context's state a 2D copy or 3D draw reads, from the command buffer's dword AT -> the dword after it, or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 32) at) (type (unsigned-byte 64) scratch) (ignorable scratch))
  (if (= +apr-ccu-color+ 0)
      (progn (host-write-string "adreno: the raw present has no CCU layout for this build's model (chip A")
             (host-write-udec +apr-chip+) (host-write-string "XX): its :ccu-sysmem-color-offset is missing")
             (host-newline) 0)
      (let ((m (aref (kmd-map k) 0)))
        (declare (type (unsigned-byte 32) m))
        (setq *apr-at* at)
        (apr-chip-case
         (6 (apr-event m "CACHE_INVALIDATE")
            (apr-reg m (adreno-reg "SP_UPDATE_CNTL")
                     (adreno-reg-value "SP_UPDATE_CNTL" :vs_state 1 :hs_state 1 :ds_state 1 :gs_state 1 :fs_state 1
                                       :cs_state 1 :cs_uav 1 :gfx_uav 1 :cs_shared_const 1 :gfx_shared_const 1
                                       :cs_bindless 31 :gfx_bindless 31))
            (apr-put m (adreno-pkt7 (adreno-op "CP_WAIT_FOR_IDLE") 0))
            ;; the CCU in sysmem mode, colour and depth each its whole size (the offsets in 4 KiB)
            (apr-reg m (adreno-reg "RB_CCU_CNTL")
                     (adreno-reg-value "RB_CCU_CNTL" :gmem_fast_clear_disable +apr-ccu-fast-clear-off+
                                       :color_offset (ash +apr-ccu-color+ -12) :color_cache_size "CCU_CACHE_SIZE_FULL"
                                       :depth_offset (ash +apr-ccu-depth+ -12) :depth_cache_size "CCU_CACHE_SIZE_FULL")))
         (8 (apr-put m (adreno-pkt7 (adreno-op "CP_THREAD_CONTROL") 1))
            (apr-put m (adreno-reg-value (:packet "CP_THREAD_CONTROL" "0") :thread "CP_SET_THREAD_BOTH"))
            (apr-event m "CCU_INVALIDATE_COLOR")
            (apr-event m "CCU_INVALIDATE_DEPTH")
            (apr-event m "LRZ_CACHE_INVALIDATE")
            (apr-event m "CACHE_INVALIDATE7")
            (apr-put m (adreno-pkt7 (adreno-op "CP_WAIT_FOR_IDLE") 0))
            (apr-reg m (adreno-reg "SP_UPDATE_CNTL")
                     (adreno-reg-value "SP_UPDATE_CNTL" :vs_state 1 :hs_state 1 :ds_state 1 :gs_state 1 :fs_state 1
                                       :cs_state 1))
            (apr-put m (adreno-pkt7 (adreno-op "CP_WAIT_FOR_IDLE") 0))
            ;; the CCU in sysmem mode, colour and depth each its whole size (the offsets in 4 KiB)
            (apr-reg m (adreno-reg "RB_CCU_CACHE_CNTL")
                     (adreno-reg-value "RB_CCU_CACHE_CNTL" :color_offset (ash +apr-ccu-color+ -12)
                                       :color_cache_size "CCU_CACHE_SIZE_FULL" :depth_offset (ash +apr-ccu-depth+ -12)
                                       :depth_cache_size "CCU_CACHE_SIZE_FULL"))))
        *apr-at*)))

(defun adreno-present-init (k scratch)
  "the context's state a 2D copy reads, from the command buffer's dword 0 -> the dwords written, or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 64) scratch))
  (adreno-present-init-at k 0 scratch))

(defun apr-copy-impl (k at scratch src src-pitch w h dst dst-pitch layout flag-pitch flag-size src-argb)
  "a W x H RGBA8 copy from SRC (linear, SRC-PITCH bytes a row; SRC-ARGB 0 RGBA/WZYX, 1 ARGB/ZYXW) into DST laid out
   LAYOUT, the commands from the command buffer's dword AT -> the dword after them, or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 32) at src-pitch w h dst-pitch layout flag-pitch flag-size src-argb)
           (type (unsigned-byte 64) scratch src dst))
  (unless (= (logand src-pitch (- (ash 1 (apr-shr "TPL1_A2D_SRC_TEXTURE_PITCH" "PITCH")) 1)) 0)
    (host-write-string "adreno: the frame's pitch ")
    (host-write-udec src-pitch)
    (host-write-string " bytes is no multiple of ")
    (host-write-udec (ash 1 (apr-shr "TPL1_A2D_SRC_TEXTURE_PITCH" "PITCH")))
    (host-write-string ", the source pitch this chip takes: no copy")
    (host-newline)
    (return-from apr-copy-impl 0))
  (let ((m (aref (kmd-map k) 0)) (ubwc (if (= layout +apr-ubwc+) 1 0)))
    (declare (type (unsigned-byte 32) m ubwc))
    (setq *apr-at* at)
    (apr-caches m scratch)
    (apr-reg m (adreno-reg "RB_A2D_PIXEL_CNTL") 0)
    (apr-reg m (adreno-reg "RB_A2D_BLT_CNTL")
             (adreno-reg-value "RB_A2D_BLT_CNTL" :color_format "FMT6_8_8_8_8_UNORM" :mask 15 :ifmt "R2D_UNORM8"))
    (apr-reg m (adreno-reg "GRAS_A2D_BLT_CNTL")
             (adreno-reg-value "GRAS_A2D_BLT_CNTL" :color_format "FMT6_8_8_8_8_UNORM" :mask 15 :ifmt "R2D_UNORM8"))
    (apr-chip-case
     (8 (apr-reg m (adreno-reg "TPL1_A2D_BLT_CNTL") (adreno-reg-value "TPL1_A2D_BLT_CNTL" :type "A6XX_TEX_2D"))))
    (apr-reg m (adreno-reg "SP_A2D_OUTPUT_INFO")
             (adreno-reg-value "SP_A2D_OUTPUT_INFO" :ifmt_type "OUTPUT_IFMT_2D_FLOAT"
                               :color_format "FMT6_8_8_8_8_UNORM" :mask 15))
    ;; the destination: its colour plane (after the flag plane when UBWC), its pitch in 64 bytes
    (apr-put m (adreno-pkt4 (adreno-reg "RB_A2D_DEST_BUFFER_INFO") 4))
    (apr-put m (logior (adreno-reg-value "RB_A2D_DEST_BUFFER_INFO" :color_format "FMT6_8_8_8_8_UNORM"
                                         :color_swap "WZYX")
                       (if (= ubwc 1) (adreno-reg-value "RB_A2D_DEST_BUFFER_INFO" :tile_mode "TILE6_3" :flags 1) 0)))
    (let ((colour (+ dst (if (= ubwc 1) flag-size 0))))
      (declare (type (unsigned-byte 64) colour))
      (apr-put m (ldb (byte 32 0) colour))
      (apr-put m (ldb (byte 32 32) colour)))
    (apr-put m (ash dst-pitch -6))
    (when (= ubwc 1)
      ;; the flag plane: its pitch, and its array pitch the plane's size in dwords (turnip's ubwc_layer_size >> 2),
      ;; each by its field's shift
      (apr-put m (adreno-pkt4 (adreno-reg "RB_A2D_DEST_FLAG_BUFFER_BASE") 3))
      (apr-put m (ldb (byte 32 0) dst))
      (apr-put m (ldb (byte 32 32) dst))
      (apr-put m (adreno-reg-value "RB_A2D_DEST_FLAG_BUFFER_PITCH"
                                   :pitch (ash flag-pitch (- (apr-shr "RB_A2D_DEST_FLAG_BUFFER_PITCH" "PITCH")))
                                   :array_pitch (ash (ash flag-size -2)
                                                     (- (apr-shr "RB_A2D_DEST_FLAG_BUFFER_PITCH" "ARRAY_PITCH"))))))
    ;; the source: a linear buffer (WZYX for RGBA8/XB24, ZYXW for guest A8R8G8B8 bytes A R G B)
    (apr-chip-case
     (8 (apr-reg m (adreno-reg "TPL1_A2D_BLT_CNTL")
                 (adreno-reg-value "TPL1_A2D_BLT_CNTL" :type "A6XX_TEX_IMG_BUFFER"))))
    (apr-put m (adreno-pkt4 (adreno-reg "TPL1_A2D_SRC_TEXTURE_INFO") 5))
    (apr-put m (if (= src-argb 1)
                   (adreno-reg-value "TPL1_A2D_SRC_TEXTURE_INFO" :color_format "FMT6_8_8_8_8_UNORM"
                                     :color_swap "ZYXW" :unk20 1 :unk22 1)
                   (adreno-reg-value "TPL1_A2D_SRC_TEXTURE_INFO" :color_format "FMT6_8_8_8_8_UNORM"
                                     :unk20 1 :unk22 1)))
    (apr-put m (adreno-reg-value "TPL1_A2D_SRC_TEXTURE_SIZE" :width w :height h))
    (apr-put m (ldb (byte 32 0) src))
    (apr-put m (ldb (byte 32 32) src))
    (apr-put m (adreno-reg-value "TPL1_A2D_SRC_TEXTURE_PITCH"
                                 :pitch (ash src-pitch (- (apr-shr "TPL1_A2D_SRC_TEXTURE_PITCH" "PITCH")))))
    (apr-put m (adreno-pkt4 (adreno-reg "GRAS_A2D_DEST_TL") 2))
    (apr-put m 0)
    (apr-put m (adreno-reg-value "GRAS_A2D_DEST_BR" :x (- w 1) :y (- h 1)))
    ;; the source rectangle, in 1/256 pixels
    (apr-put m (adreno-pkt4 (adreno-reg "GRAS_A2D_SRC_XMIN") 4))
    (apr-put m 0)
    (apr-put m (ash (- w 1) 8))
    (apr-put m 0)
    (apr-put m (ash (- h 1) 8))
    (apr-put m (adreno-pkt7 (adreno-op "CP_BLIT") 1))
    (apr-put m (adreno-reg-value (:packet "CP_BLIT" "0") :op "BLIT_OP_SCALE"))
    ;; the copy's writes out of the CCU before the display reads them
    (apr-caches m scratch)
    *apr-at*))

(defun adreno-present-copy (k at scratch src src-pitch w h dst dst-pitch layout flag-pitch flag-size)
  "a W x H RGBA8 copy from SRC (linear, SRC-PITCH bytes a row) into DST laid out LAYOUT, the commands from the
   command buffer's dword AT -> the dword after them, or 0 and why (a SRC-PITCH the chip's source pitch cannot
   hold: an a6xx's counts 64 bytes)"
  (declare (type kmd k) (type (unsigned-byte 32) at src-pitch w h dst-pitch layout flag-pitch flag-size)
           (type (unsigned-byte 64) scratch src dst))
  (apr-copy-impl k at scratch src src-pitch w h dst dst-pitch layout flag-pitch flag-size 0))

(defun adreno-present-copy-argb (k at scratch src src-pitch w h dst dst-pitch layout flag-pitch flag-size)
  "a W x H copy from SRC (linear guest A8R8G8B8, bytes A R G B, swap ZYXW) into DST (RGBA8/XB24, swap WZYX),
   laid out LAYOUT -> the dword after the commands, or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 32) at src-pitch w h dst-pitch layout flag-pitch flag-size)
           (type (unsigned-byte 64) scratch src dst))
  (apr-copy-impl k at scratch src src-pitch w h dst dst-pitch layout flag-pitch flag-size 1))
