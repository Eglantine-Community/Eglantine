;;;; gnm.lisp - libSceGnmDriver's HLE: submissions, flips, the helpers that write PM4 packets, GPU events.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Submissions run on the machine's GPU at once (src/sys/ps4/gpu.lisp,
;;;; the command processor src/isa/pm4); the end-of-pipe interrupts they
;;;; raised become the Gnm event #x40 (filter GraphicsCore) of the event
;;;; queues that added it (sceGnmAddEqEvent). A submission with a flip
;;;; runs its buffers, then flips (VideoOut, videoout.lisp), then does what
;;;; the "prepare flip" NOP the game left in the last buffer's last 64
;;;; dwords asks: write a label, raise the end-of-pipe interrupt.
;;;;
;;;; The helpers write into the game's command buffer exactly the packets
;;;; their size says (a size the caller computed for the real driver): the
;;;; registers they set, then a NOP filling the rest. The default
;;;; hardware state is CLEAR_STATE and filler: the console's register
;;;; sequences belong to its firmware and are not reproduced
;;;; (docs/design.md, "Game content"); what the command processor needs
;;;; of the defaults it has itself (TODO: the context registers whose
;;;; reset value is not 0, as the derivation of the graphics state needs
;;;; them).
;;;;
;;;; Sizes, registers, return values and NOP payloads as shadPS4's
;;;; src/core/libraries/gnmdriver/gnmdriver.cpp has them [SHADPS4].

(in-package :sys.ps4)

(defconstant +gnm-filter+ #xFFF2)          ; -14
(defconstant +gnm-eop-event+ #x40)
(defconstant +gnm-error-submit+ #x80D11000)

;;; ---- writing packets ------------------------------------------------------------------------

(declaim (type u64 *gw*))
(defparameter *gw* 0)

(defun gw (v)
  (declare (type u64 v))
  (mem-write 32 *gw* (wrap 32 v) :le)
  (setq *gw* (+ *gw* 4))
  nil)

(defun gw-nop-to (end)
  "fill from the cursor to END with one NOP"
  (declare (type u64 end))
  (let ((r (floor (- end *gw*) 4)))
    (cond ((= r 1) (gw #xFFFF1000))                     ; the one-dword NOP (count #x3FFF)
          ((> r 1) (gw (pm4-header #x10 (- r 1))) (dotimes (i (- r 1)) (gw 0)))))
  (setq *gw* end)
  nil)

(defun gw-reg (op offset n v0 v1 v2)
  "SET_*_REG (OP) of N values at OFFSET"
  (declare (type u64 op offset n v0 v1 v2))
  (gw (pm4-header op (+ n 1))) (gw offset) (gw v0)
  (when (> n 1) (gw v1))
  (when (> n 2) (gw v2))
  nil)
(defmacro gw-sh (offset n &optional (v0 0) (v1 0) (v2 0)) `(gw-reg #x76 ,offset ,n ,v0 ,v1 ,v2))
(defmacro gw-ctx (offset n &optional (v0 0) (v1 0) (v2 0)) `(gw-reg #x69 ,offset ,n ,v0 ,v1 ,v2))

(defmacro reg-word (regs i) `(mem-read 32 (+ ,regs ,(* 4 i)) :le))

;;; ---- the default state ----------------------------------------------------------------------

(defun gnm-init-state (cmdbuf size total)
  "CLEAR_STATE, then filler to TOTAL dwords -> TOTAL, or 0 when SIZE is smaller"
  (declare (type u64 cmdbuf size total))
  (if (< size total)
      0
      (progn (setq *gw* cmdbuf)
             (gw (pm4-header #x12 1)) (gw 0)
             (gw-nop-to (+ cmdbuf (* 4 total)))
             total)))

(defhle "libSceGnmDriver" "sceGnmDrawInitDefaultHardwareState" (cmdbuf size) (gnm-init-state cmdbuf size #x100))
(defhle "libSceGnmDriver" "sceGnmDrawInitDefaultHardwareState175" (cmdbuf size) (gnm-init-state cmdbuf size #x100))
(defhle "libSceGnmDriver" "sceGnmDrawInitDefaultHardwareState200" (cmdbuf size) (gnm-init-state cmdbuf size #x100))
(defhle "libSceGnmDriver" "sceGnmDrawInitDefaultHardwareState350" (cmdbuf size) (gnm-init-state cmdbuf size #x100))
(defhle "libSceGnmDriver" "sceGnmDrawInitToDefaultContextState" (cmdbuf size)
  (if (= size #x20) (gnm-init-state cmdbuf size #x20) 0))
(defhle "libSceGnmDriver" "sceGnmDrawInitToDefaultContextState400" (cmdbuf size)
  (if (= size #x100) (gnm-init-state cmdbuf size #x100) 0))
(defhle "libSceGnmDriver" "sceGnmDispatchInitDefaultHardwareState" (cmdbuf size)
  (if (< size #x100) 0 (progn (setq *gw* cmdbuf) (gw-nop-to (+ cmdbuf #x400)) #x100)))

;;; ---- shaders --------------------------------------------------------------------------------

;; vs_regs: pgm lo, hi, rsrc1, rsrc2, SPI_VS_OUT_CONFIG, SPI_SHADER_POS_FORMAT, PA_CL_VS_OUT_CNTL
(defun gnm-vs (cmdbuf size regs modifier)
  (declare (type u64 cmdbuf size regs modifier))
  (if (or (= cmdbuf 0) (<= size #x1C) (= regs 0) (/= (reg-word regs 1) 0) (logtest modifier #xFCFFFC3F))
      #xFFFFFFFF
      (let ((rsrc1 (if (= modifier 0) (reg-word regs 2) (logior (logand (reg-word regs 2) #xFCFFFC3F) modifier))))
        (setq *gw* cmdbuf)
        (gw-sh #x48 2 (reg-word regs 0) 0)                 ; SPI_SHADER_PGM_LO_VS, HI
        (gw-sh #x4A 2 rsrc1 (reg-word regs 3))             ; SPI_SHADER_PGM_RSRC1_VS, RSRC2
        (gw-ctx #x207 1 (reg-word regs 6))                 ; PA_CL_VS_OUT_CNTL
        (gw-ctx #x1B1 1 (reg-word regs 4))                 ; SPI_VS_OUT_CONFIG
        (gw-ctx #x1C3 1 (reg-word regs 5))                 ; SPI_SHADER_POS_FORMAT
        (gw-nop-to (+ cmdbuf (* 4 29)))
        0)))
(defhle "libSceGnmDriver" "sceGnmSetVsShader" (cmdbuf size regs modifier) (gnm-vs cmdbuf size regs modifier))
(defhle "libSceGnmDriver" "sceGnmUpdateVsShader" (cmdbuf size regs modifier) (gnm-vs cmdbuf size regs modifier))

;; ps_regs: pgm lo, hi, rsrc1, rsrc2, SPI_SHADER_Z_FORMAT, SPI_SHADER_COL_FORMAT, SPI_PS_INPUT_ENA,
;; SPI_PS_INPUT_ADDR, SPI_PS_IN_CONTROL, SPI_BARYC_CNTL, DB_SHADER_CONTROL, CB_SHADER_MASK (350)
(defun gnm-ps (cmdbuf size regs mask)
  (declare (type u64 cmdbuf size regs mask))
  (if (or (= cmdbuf 0) (<= size #x27) (and (/= regs 0) (/= (reg-word regs 1) 0)))
      #xFFFFFFFF
      (progn
        (setq *gw* cmdbuf)
        (if (= regs 0)
            (progn (gw-sh 8 2 0 0) (gw-ctx #x203 1 0)
                   (when (= mask 1) (gw-ctx #x8F 1 #xF)))
            (progn
              (gw-sh 8 2 (reg-word regs 0) 0)                ; SPI_SHADER_PGM_LO_PS, HI
              (gw-sh 10 2 (reg-word regs 2) (reg-word regs 3))   ; RSRC1_PS, RSRC2_PS
              (gw-ctx #x1C4 2 (reg-word regs 4) (reg-word regs 5))   ; SPI_SHADER_Z_FORMAT, COL_FORMAT
              (gw-ctx #x1B3 2 (reg-word regs 6) (reg-word regs 7))   ; SPI_PS_INPUT_ENA, ADDR
              (gw-ctx #x1B6 1 (reg-word regs 8))             ; SPI_PS_IN_CONTROL
              (gw-ctx #x1B8 1 (reg-word regs 9))             ; SPI_BARYC_CNTL
              (gw-ctx #x203 1 (reg-word regs 10))            ; DB_SHADER_CONTROL
              (when (= mask 1) (gw-ctx #x8F 1 (reg-word regs 11)))))   ; CB_SHADER_MASK
        (gw-nop-to (+ cmdbuf (* 4 #x28)))
        0)))
(defhle "libSceGnmDriver" "sceGnmSetPsShader" (cmdbuf size regs) (gnm-ps cmdbuf size regs 0))
(defhle "libSceGnmDriver" "sceGnmSetPsShader350" (cmdbuf size regs) (gnm-ps cmdbuf size regs 1))
(defhle "libSceGnmDriver" "sceGnmUpdatePsShader" (cmdbuf size regs) (gnm-ps cmdbuf size regs 0))
(defhle "libSceGnmDriver" "sceGnmUpdatePsShader350" (cmdbuf size regs) (gnm-ps cmdbuf size regs 1))

;; cs_regs: pgm lo, hi, rsrc1, rsrc2, COMPUTE_NUM_THREAD_X, Y, Z
(defun gnm-cs (cmdbuf size regs modifier)
  (declare (type u64 cmdbuf size regs modifier))
  (if (or (= cmdbuf 0) (<= size #x18) (= regs 0) (/= (reg-word regs 1) 0) (logtest modifier #xFFFFFC3F))
      #xFFFFFFFF
      (let ((rsrc1 (if (= modifier 0) (reg-word regs 2) (logior (logand (reg-word regs 2) #xFFFFFC3F) modifier))))
        (setq *gw* cmdbuf)
        (gw-sh #x20C 2 (reg-word regs 0) 0)                ; COMPUTE_PGM_LO, HI
        (gw-sh #x212 2 rsrc1 (reg-word regs 3))            ; COMPUTE_PGM_RSRC1, RSRC2
        (gw-sh #x207 3 (reg-word regs 4) (reg-word regs 5) (reg-word regs 6))   ; COMPUTE_NUM_THREAD_X..Z
        (gw-nop-to (+ cmdbuf (* 4 #x19)))
        0)))
(defhle "libSceGnmDriver" "sceGnmSetCsShader" (cmdbuf size regs) (gnm-cs cmdbuf size regs 0))
(defhle "libSceGnmDriver" "sceGnmSetCsShaderWithModifier" (cmdbuf size regs modifier) (gnm-cs cmdbuf size regs modifier))

;;; ---- draws and dispatches -------------------------------------------------------------------

;; (cmdbuf size count index-address flags type): DRAW_INDEX_2, filler; 10 dwords
(defhle "libSceGnmDriver" "sceGnmDrawIndex" (cmdbuf size count index flags type)
  (if (or (= cmdbuf 0) (/= size 10) (= index 0) (logtest index 1) (logtest flags #x1FFFFFFE))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (pm4-header #x27 5)) (gw count) (gw index) (gw (ash index -32)) (gw count) (gw 0)
             (gw-nop-to (+ cmdbuf 40))
             0)))
;; (cmdbuf size count flags): DRAW_INDEX_AUTO, filler; 7 dwords
(defhle "libSceGnmDriver" "sceGnmDrawIndexAuto" (cmdbuf size count flags)
  (if (or (= cmdbuf 0) (/= size 7) (logtest flags #x1FFFFFFE))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (pm4-header #x2D 2)) (gw count) (gw 2)
             (gw-nop-to (+ cmdbuf 28))
             0)))
;; (cmdbuf size offset count flags): DRAW_INDEX_OFFSET_2, filler; 9 dwords
(defhle "libSceGnmDriver" "sceGnmDrawIndexOffset" (cmdbuf size offset count flags)
  (if (or (= cmdbuf 0) (/= size 9) (logtest flags #x1FFFFFFE))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (pm4-header #x35 4)) (gw count) (gw offset) (gw count) (gw 0)
             (gw-nop-to (+ cmdbuf 36))
             0)))
;; (cmdbuf size x y z flags): DISPATCH_DIRECT, filler; 9 dwords
(defhle "libSceGnmDriver" "sceGnmDispatchDirect" (cmdbuf size x y z flags)
  (if (or (= cmdbuf 0) (/= size 9))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (pm4-header #x15 4 1)) (gw x) (gw y) (gw z) (gw 1)
             (gw-nop-to (+ cmdbuf 36))
             0)))

;; (cmdbuf size prim-group-size-1 partial-vs-wave wd-switch-on-eop): IA_MULTI_VGT_PARAM; 3 dwords
(defhle "libSceGnmDriver" "sceGnmSetVgtControl" (cmdbuf size group partial wd)
  (if (or (= cmdbuf 0) (/= size 3) (>= group #x100))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf) (gw-ctx #x2AA 1 (logior (ash (logand partial 1) 16) group)) 0)))
(defhle "libSceGnmDriver" "sceGnmResetVgtControl" (cmdbuf size)
  (if (or (= cmdbuf 0) (/= size 3))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf) (gw-ctx #x2AA 1 #xFF) 0)))

;; (cmdbuf size handle index): WAIT_REG_MEM until the buffer's label is 0; 7 dwords
(defhle "libSceGnmDriver" "sceGnmInsertWaitFlipDone" (cmdbuf size handle index)
  (if (/= size 7)
      #xFFFFFFFF
      (let ((label (+ +display-labels+ (* 8 index))))
        (setq *gw* cmdbuf)
        (gw (pm4-header #x3C 6)) (gw #x13) (gw (logand label #xFFFFFFFC)) (gw (ash label -32))
        (gw 0) (gw #xFFFFFFFF) (gw 10)
        0)))

;; markers: NOPs carrying a payload (a name, a colour); the processor skips them
(defun gnm-marker (cmdbuf size payload)
  (declare (type u64 cmdbuf size payload))
  (if (or (= cmdbuf 0) (< size 2))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf) (gw (pm4-header #x10 (- size 1))) (gw payload)
             (gw-nop-to (+ cmdbuf (* 4 size)))
             (setq *gw* (+ cmdbuf (* 4 size)))
             0)))
(defhle "libSceGnmDriver" "sceGnmInsertPushMarker" (cmdbuf size marker) (gnm-marker cmdbuf size #x68750001))
(defhle "libSceGnmDriver" "sceGnmInsertPopMarker" (cmdbuf size) (gnm-marker cmdbuf size #x68750002))
(defhle "libSceGnmDriver" "sceGnmInsertSetMarker" (cmdbuf size marker) (gnm-marker cmdbuf size #x68750003))
(defhle "libSceGnmDriver" "sceGnmInsertPushColorMarker" (cmdbuf size marker color) (gnm-marker cmdbuf size #x6875000E))

;;; ---- submissions ----------------------------------------------------------------------------

(defun gnm-take-irqs ()
  "the GPU's interrupts as Gnm events"
  (when (logtest (gpu-take-irq) +irq-eop+)
    (os.orbis::equeue-trigger +gnm-eop-event+ +gnm-filter+ +gnm-eop-event+))
  nil)

(defun gnm-submit (count dcbs sizes)
  "run COUNT draw command buffers (addresses at DCBS, byte sizes at SIZES) -> 0 or the driver's error"
  (declare (type u64 count dcbs sizes))
  (when (and (> count 0) (or (= dcbs 0) (= sizes 0)))
    (return-from gnm-submit +gnm-error-submit+))
  (dotimes (i count)
    (let ((n (mem-read 32 (+ sizes (* 4 i)) :le)))
      (when (or (= n 0) (> n #x3FFFFC)) (return-from gnm-submit +gnm-error-submit+))))
  (dotimes (i count)
    (gpu-submit (mem-read 64 (+ dcbs (* 8 i)) :le) (floor (mem-read 32 (+ sizes (* 4 i)) :le) 4)))
  (gnm-take-irqs)
  0)

(defun gnm-prepared-flip (count dcbs sizes)
  "after the flip: what the prepare-flip NOP at the end of the last buffer asks (a label, an interrupt)"
  (declare (type u64 count dcbs sizes))
  (when (> count 0)
    (let* ((n (floor (mem-read 32 (+ sizes (* 4 (- count 1))) :le) 4))
           (at (+ (mem-read 64 (+ dcbs (* 8 (- count 1))) :le) (* 4 (- n 64))))
           (kind (mem-read 32 (+ at 4) :le)))
      (when (>= n 64)
        (when (or (= kind #x68750778) (= kind #x68750781))          ; PrepareFlipLabel, InterruptLabel
          (mem-write 32 (logand (mem-read 32 (+ at 8) :le) #xFFFFFFFC) (mem-read 32 (+ at 16) :le) :le))
        (when (or (= kind #x68750780) (= kind #x68750781))          ; PrepareFlipInterrupt(Label)
          (os.orbis::equeue-trigger +gnm-eop-event+ +gnm-filter+ +gnm-eop-event+)))))
  nil)

(defun gnm-submit-flip (count dcbs sizes handle index mode arg)
  (declare (type u64 count dcbs sizes handle index mode arg) (ignorable mode))
  (let ((r (gnm-submit count dcbs sizes)))
    (if (/= r 0)
        r
        (progn (os.orbis::vo-flip index arg) (gnm-prepared-flip count dcbs sizes) 0))))

;; (count *dcb *dcb-sizes *ccb *ccb-sizes)
(defhle "libSceGnmDriver" "sceGnmSubmitCommandBuffers" (count dcbs sizes ccbs csizes)
  (gnm-submit count dcbs sizes))
(defhle "libSceGnmDriver" "sceGnmSubmitCommandBuffersForWorkload" (workload count dcbs sizes ccbs csizes)
  (gnm-submit count dcbs sizes))
;; (count *dcb *dcb-sizes *ccb *ccb-sizes handle [stack] index mode arg)
(defhle "libSceGnmDriver" "sceGnmSubmitAndFlipCommandBuffers" (count dcbs sizes ccbs csizes handle)
  (gnm-submit-flip count dcbs sizes handle (stack-arg 0) (stack-arg 1) (stack-arg 2)))
;; (workload count *dcb *dcb-sizes *ccb *ccb-sizes [stack] handle index mode arg)
(defhle "libSceGnmDriver" "sceGnmSubmitAndFlipCommandBuffersForWorkload" (workload count dcbs sizes ccbs csizes)
  (gnm-submit-flip count dcbs sizes (stack-arg 0) (stack-arg 1) (stack-arg 2) (stack-arg 3)))
(defhle "libSceGnmDriver" "sceGnmSubmitDone" () 0)
(defhle "libSceGnmDriver" "sceGnmAreSubmitsAllowed" () 1)
(defhle "libSceGnmDriver" "sceGnmFlushGarlic" () 0)

;;; ---- events and the rest --------------------------------------------------------------------

(defhle "libSceGnmDriver" "sceGnmAddEqEvent" (eq id udata)
  (os.orbis::equeue-add eq id +gnm-filter+ #x21 udata))
(defhle "libSceGnmDriver" "sceGnmDeleteEqEvent" (eq id)
  (os.orbis::equeue-delete eq id +gnm-filter+))
(defhle "libSceGnmDriver" "sceGnmGetEqEventType" (ev) (mem-read 64 (+ ev 16) :le))
(defhle "libSceGnmDriver" "sceGnmIsUserPaEnabled" () 0)
(defhle "libSceGnmDriver" "sceGnmGetGpuCoreClockFrequency" () 800000000)
(defhle "libSceGnmDriver" "sceGnmSetGsRingSizes" (esgs gsvs) 0)
(defhle "libSceGnmDriver" "sceGnmGetTheTessellationFactorRingBufferBaseAddress" () 0)
(defhle "libSceGnmDriver" "sceGnmRegisterOwner" (out name) (unless (= out 0) (mem-write 32 out 1 :le)) 0)
(defhle "libSceGnmDriver" "sceGnmRegisterResource" (out owner addr size name type)
  (unless (= out 0) (mem-write 32 out 1 :le))
  0)
(defhle "libSceGnmDriver" "sceGnmUnregisterResource" (handle) 0)
(defhle "libSceGnmDriver" "sceGnmUnregisterOwnerAndResources" (owner) 0)
(defhle "libSceGnmDriver" "sceGnmUnregisterAllResourcesForOwner" (owner) 0)
;;; ---- the driver's embedded shaders --------------------------------------------------------------
;;;
;;; sceGnmSetEmbeddedVsShader(cmdbuf, size, 0, modifier) sets a vertex shader that covers the screen
;;; from the vertex index with parameter 0 = (1, 1, 1, 1); sceGnmSetEmbeddedPsShader(cmdbuf, size, id,
;;; ...) a pixel shader that writes 0 to colour target 0 (id 0: four channels, id 1: two). What they do
;;; is as shadPS4's gnmdriver.cpp describes it [SHADPS4]; the programs here are our own, hand-assembled
;;; from AMD's Sea Islands guide [AMDCI] chapter 13 (the console's are firmware, never copied). Ours
;;; makes the triangle (-1,-1) (3,-1) (-1,3) for vertices 0..2: as a triangle or as the rectangle list
;;; the driver draws it with, it covers the screen. They live in kernel data at +GNM-EMBEDDED+ (each
;;; program 256-byte aligned, its register block after it), written at the first use.

(defconstant +gnm-embedded+ (+ +kdata-base+ #xD0000))

(declaim (type u32 *gnm-embedded-made*))
(defparameter *gnm-embedded-made* 0)

(defun gnm-embedded-write ()
  "the embedded programs and their register blocks: VS at +0, PS 0 at +#x100, PS 1 at +#x200; each
   block at its program + #x80"
  (when (= *gnm-embedded-made* 0)
    (setq *gnm-embedded-made* 1)
    (let ((vs +gnm-embedded+) (ps0 (+ +gnm-embedded+ #x100)) (ps1 (+ +gnm-embedded+ #x200)))
      (setq *gw* vs)
      ;; v_and_b32 v4, 1, v0; v_cmp_eq_u32 vcc, 1, v4; v_mov_b32 v5, 3.0; v_cndmask_b32 v1, -1.0, v5
      (gw (logior (ash 27 25) (ash 4 17) (ash 0 9) 129))
      (gw (logior (ash #x3E 25) (ash #xC2 17) (ash 4 9) 129))
      (gw (logior (ash #x3F 25) (ash 5 17) (ash 1 9) 255)) (gw #x40400000)
      (gw (logior (ash 0 25) (ash 1 17) (ash 5 9) 243))
      ;; v_and_b32 v4, 2, v0; v_cmp_eq_u32 vcc, 2, v4; v_cndmask_b32 v2, -1.0, v5
      (gw (logior (ash 27 25) (ash 4 17) (ash 0 9) 130))
      (gw (logior (ash #x3E 25) (ash #xC2 17) (ash 4 9) 130))
      (gw (logior (ash 0 25) (ash 2 17) (ash 5 9) 243))
      ;; v_mov_b32 v3, 0; v_mov_b32 v6, 1.0; exp pos0 v1 v2 v3 v6 done; exp param0 v6 v6 v6 v6; s_endpgm
      (gw (logior (ash #x3F 25) (ash 3 17) (ash 1 9) 128))
      (gw (logior (ash #x3F 25) (ash 6 17) (ash 1 9) 242))
      (gw (logior (ash #x3E 26) (ash 1 11) (ash 12 4) #xF)) (gw (logior 1 (ash 2 8) (ash 3 16) (ash 6 24)))
      (gw (logior (ash #x3E 26) (ash 32 4) #xF)) (gw #x06060606)
      (gw #xBF810000)
      ;; vs_regs: lo, hi, RSRC1 (VGPRS 2: 12 registers, SGPRS 0), RSRC2 0, SPI_VS_OUT_CONFIG 0 (one
      ;; parameter), SPI_SHADER_POS_FORMAT 4 (POS0 4 components), PA_CL_VS_OUT_CNTL 0
      (setq *gw* (+ vs #x80))
      (gw (ash vs -8)) (gw 0) (gw 2) (gw 0) (gw 0) (gw 4) (gw 0)
      ;; PS 0 and 1: v_mov_b32 v0, 0; exp mrt0 v0.. (EN #xF, or #x3) done vm; s_endpgm
      (dotimes (k 2)
        (let ((at (if (= k 0) ps0 ps1)))
          (setq *gw* at)
          (gw (logior (ash #x3F 25) (ash 0 17) (ash 1 9) 128))
          (gw (logior (ash #x3E 26) (ash 1 12) (ash 1 11) (if (= k 0) #xF 3))) (gw 0)
          (gw #xBF810000)
          ;; ps_regs: lo, hi, RSRC1, RSRC2, Z_FORMAT 0, COL_FORMAT (9 32_ABGR, 3 32_GR), INPUT_ENA and
          ;; ADDR (PERSP_CENTER), IN_CONTROL 0, BARYC_CNTL 0, DB_SHADER_CONTROL #x10, CB_SHADER_MASK
          (setq *gw* (+ at #x80))
          (gw (ash at -8)) (gw 0) (gw 0) (gw 0) (gw 0) (gw (if (= k 0) 9 3)) (gw 2) (gw 2) (gw 0) (gw 0)
          (gw #x10) (gw (if (= k 0) #xF 3))))))
  nil)

;; (cmdbuf size id modifier)
(defhle "libSceGnmDriver" "sceGnmSetEmbeddedVsShader" (cmdbuf size id modifier)
  (if (/= id 0)
      #xFFFFFFFF
      (progn (gnm-embedded-write) (gnm-vs cmdbuf size (+ +gnm-embedded+ #x80) modifier))))
(defhle "libSceGnmDriver" "sceGnmSetEmbeddedPsShader" (cmdbuf size id modifier)
  (if (> id 1)
      #xFFFFFFFF
      (progn (gnm-embedded-write) (gnm-ps cmdbuf size (+ +gnm-embedded+ #x180 (* id #x100)) 1))))

;;; ---- the other shader stages, indirect draws and dispatches, a compute queue's priority ------------
;;; As [ANYPS5] core/libs/prx/libSceGnmDriver/Export.cpp has them (sceGnmSetEsShader, SetGsShader,
;;; SetHsShader, SetLsShader: the registers, then a NOP to the packet's size; -1 for a short buffer, no
;;; registers, regs[1] not 0 or a modifier of other bits) and libSceGnmDriverForNeoMode/Export.cpp
;;; (the indirect draws and dispatch, MapComputeQueueWithPriority: one NID in both libraries).

;; es_regs: pgm lo, hi, rsrc1, rsrc2; 20 dwords
(defhle "libSceGnmDriver" "sceGnmSetEsShader" :ret :i32 :args ((cmdbuf :addr) (size :u32) (regs :addr) (modifier :u32))
  (if (or (= cmdbuf 0) (< size #x14) (= regs 0) (logtest modifier #xFCFFFC3F) (/= (reg-word regs 1) 0))
      #xFFFFFFFF
      (let ((rsrc1 (if (= modifier 0) (reg-word regs 2) (logior (logand (reg-word regs 2) #xFCFFFC3F) modifier))))
        (setq *gw* cmdbuf)
        (gw-sh #xC8 2 (reg-word regs 0) 0)                 ; SPI_SHADER_PGM_LO_ES, HI
        (gw-sh #xCA 2 rsrc1 (reg-word regs 3))             ; SPI_SHADER_PGM_RSRC1_ES, RSRC2
        (gw-nop-to (+ cmdbuf (* 4 #x14)))
        0)))
;; gs_regs: pgm lo, hi, rsrc1, rsrc2, VGT_GS_OUT_PRIM_TYPE, VGT_GS_INSTANCE_CNT, VGT_GS_PER_VS
;; (#x2E5, #x29B, #x2E4 as AnyPS5 sets them); 29 dwords
(defhle "libSceGnmDriver" "sceGnmSetGsShader" :ret :i32 :args ((cmdbuf :addr) (size :u32) (regs :addr))
  (if (or (= cmdbuf 0) (< size #x1D) (= regs 0) (/= (reg-word regs 1) 0))
      #xFFFFFFFF
      (progn
        (setq *gw* cmdbuf)
        (gw-sh #x88 2 (reg-word regs 0) 0)                 ; SPI_SHADER_PGM_LO_GS, HI
        (gw-sh #x8A 2 (reg-word regs 2) (reg-word regs 3)) ; RSRC1_GS, RSRC2_GS
        (gw-ctx #x2E5 1 (reg-word regs 4))
        (gw-ctx #x29B 1 (reg-word regs 5))
        (gw-ctx #x2E4 1 (reg-word regs 6))
        (gw-nop-to (+ cmdbuf (* 4 #x1D)))
        0)))
;; (cmdbuf size regs ls-hs-config) hs_regs: pgm lo, hi, rsrc1, rsrc2, VGT_TF_PARAM, VGT_HOS_MAX_TESS_LEVEL,
;; VGT_HOS_MIN_TESS_LEVEL; VGT_LS_HS_CONFIG from the argument; 30 dwords
(defhle "libSceGnmDriver" "sceGnmSetHsShader" :ret :i32 :args ((cmdbuf :addr) (size :u32) (regs :addr) (config :u32))
  (if (or (= cmdbuf 0) (< size #x1E) (= regs 0) (/= (reg-word regs 1) 0))
      #xFFFFFFFF
      (progn
        (setq *gw* cmdbuf)
        (gw-sh #x108 2 (reg-word regs 0) 0)                ; SPI_SHADER_PGM_LO_HS, HI
        (gw-sh #x10A 2 (reg-word regs 2) (reg-word regs 3)) ; RSRC1_HS, RSRC2_HS
        (gw-ctx #x286 2 (reg-word regs 5) (reg-word regs 6)) ; VGT_HOS_MAX_TESS_LEVEL, MIN
        (gw-ctx #x2DB 1 (reg-word regs 4))                 ; VGT_TF_PARAM
        (gw-ctx #x2D6 1 config)                            ; VGT_LS_HS_CONFIG
        (gw-nop-to (+ cmdbuf (* 4 #x1E)))
        0)))
;; ls_regs: pgm lo, hi, rsrc1, rsrc2; the modifier's bits: those of #x3C0, or with #x3000000 too;
;; 23 dwords (RSRC2_LS set once alone, then with RSRC1, as AnyPS5 writes it)
(defhle "libSceGnmDriver" "sceGnmSetLsShader" :ret :i32 :args ((cmdbuf :addr) (size :u32) (regs :addr) (modifier :u32))
  (let ((mask (if (logtest modifier #xFFFFFC3F) #xFCFFFC3F #xFFFFFC3F)))
    (if (or (= cmdbuf 0) (< size #x17) (= regs 0) (logtest modifier mask) (/= (reg-word regs 1) 0))
        #xFFFFFFFF
        (let ((rsrc1 (if (= modifier 0) (reg-word regs 2) (logior (logand (reg-word regs 2) mask) modifier))))
          (setq *gw* cmdbuf)
          (gw-sh #x148 2 (reg-word regs 0) 0)              ; SPI_SHADER_PGM_LO_LS, HI
          (gw-sh #x14B 1 (reg-word regs 3))                ; RSRC2_LS
          (gw-sh #x14A 2 rsrc1 (reg-word regs 3))          ; RSRC1_LS, RSRC2_LS
          (gw-nop-to (+ cmdbuf (* 4 #x17)))
          0))))

;; the user SGPR an indirect draw writes its base vertex or instance to: 0 for none, else the offset
;; past the stage's first user SGPR (VS #x4C, ES #xCC, LS #x14C; the others 0)
(defun gnm-indirect-sgpr (stage sgpr)
  (declare (type u64 stage sgpr))
  (if (= sgpr 0)
      0
      (+ (logand sgpr #xFFFF) (case stage (2 #x4C) (4 #xCC) (6 #x14C) (otherwise 0)))))

(defun gnm-draw-indirect (cmdbuf size offset stage vsgpr isgpr flags op auto)
  "DRAW_INDIRECT (#x24) or DRAW_INDEX_INDIRECT (#x25), predicated by flags bit 0, then filler; 9 dwords"
  (declare (type u64 cmdbuf size offset stage vsgpr isgpr flags op auto))
  (if (or (= cmdbuf 0) (/= size 9) (>= stage 7) (>= vsgpr 16) (>= isgpr 16))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (logior (pm4-header op 4) (logand flags 1))) (gw offset)
             (gw (gnm-indirect-sgpr stage vsgpr)) (gw (gnm-indirect-sgpr stage isgpr))
             (gw (logior (logand flags #xE0000000) auto))
             (gw-nop-to (+ cmdbuf 36))
             0)))
;; (cmdbuf size data-offset stage vertex-sgpr instance-sgpr flags)
(defhle "libSceGnmDriver" "sceGnmDrawIndirect" :ret :i32 :args ((cmdbuf :addr) (size :u32) (offset :u32) (stage :u32) (vsgpr :u32) (isgpr :u32) (flags :u32))
  (gnm-draw-indirect cmdbuf size offset stage vsgpr isgpr flags #x24 2))
(defhle "libSceGnmDriver" "sceGnmDrawIndexIndirect" :ret :i32 :args ((cmdbuf :addr) (size :u32) (offset :u32) (stage :u32) (vsgpr :u32) (isgpr :u32) (flags :u32))
  (gnm-draw-indirect cmdbuf size offset stage vsgpr isgpr flags #x25 0))
;; (cmdbuf size data-offset flags): DISPATCH_INDIRECT, predicated by flags bit 0, its initiator
;; COMPUTE_SHADER_EN and flags' bits 3..4; filler; 7 dwords
(defhle "libSceGnmDriver" "sceGnmDispatchIndirect" :ret :i32 :args ((cmdbuf :addr) (size :u32) (offset :u32) (flags :u32))
  (if (or (= cmdbuf 0) (/= size 7))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (logior (pm4-header #x16 2 1) (logand flags 1))) (gw offset) (gw (+ (logand flags #x18) 1))
             (gw-nop-to (+ cmdbuf 28))
             0)))

;; (pipe queue ring ring-dwords read-pointer priority): the arguments checked in this order (#x80D17000
;; + 0..4); no compute queue is given (#x80D170FF), as the NeoMode library answers
(defhle "libSceGnmDriver" "sceGnmMapComputeQueueWithPriority" :ret :i32 :args ((pipe :u32) (queue :u32) (ring :u64) (dwords :u32) (rptr :u64) (priority :u32))
  (let ((n (logand dwords #xFFFFFFFF)))
    (cond ((> (logand pipe #xFFFFFFFF) 6) #x80D17000)
          ((> (logand queue #xFFFFFFFF) 7) #x80D17001)
          ((/= (logand n (wrap 32 (- n 1))) 0) #x80D17002)
          ((/= (logand ring #xFF) 0) #x80D17003)
          ((or (/= (logand rptr 3) 0) (> (logand priority #xFFFFFFFF) 1)) #x80D17004)
          (t (say 1 "gnm: no compute queue is mapped (sceGnmMapComputeQueueWithPriority)") #x80D170FF))))

(defhle-todo "libSceGnmDriver" "sceGnmMapComputeQueue" "sceGnmDingDong")

;;; ---- the rest AnyPS5 answers ------------------------------------------------------------------------
;;; [ANYPS5] core/libs/prx/libSceGnmDriverForNeoMode/Export.cpp (and libSceGnmDriver/Export.cpp for the
;;; Razor captures and the CU masks): a retail console with no debugger, no Razor, no validation, no
;;; resource registry, no SDMA engine for the game. #x8EEE00FF is AnyPS5's own failure code
;;; (*unverified* on a console).

(defconstant +gnm-failure+ #x8EEE00FF)
(defconstant +gnm-no-interface+ #x80000000)
(defconstant +gnm-validation-not-enabled+ #x80D13FFF)
(defconstant +gnm-razor-not-loaded+ #x80D15001)
(defconstant +gnm-capture-failed+ #x80D1500F)

(defhle "libSceGnmDriver" "sceGnmIsDebugResetAvailable" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmDriverTraceInProgress" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmDriverCaptureInProgress" :ret :bool :args () 0)
(defhle "libSceGnmDriver" "sceRazorIsLoaded" :ret :bool :args () 0)
(defhle "libSceGnmDriver" "sceGnmGetCoredumpAddress" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmGetCoredumpProtectionFaultTimestamp" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmIsCoredumpValid" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmGetGpuBlockStatus" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmGetGpuInfoStatus" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmGetLastWaitedAddress" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmGetProtectionFaultTimeStamp" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmGetShaderProgramBaseAddress" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmGetShaderStatus" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmValidateGetVersion" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmValidateOnSubmitEnabled" :ret :i32 :args () 0)
(defhle "libSceGnmDriver" "sceGnmDebugModuleReset" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmDebugReset" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmFindResources" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmFindResourcesPublic" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmGetOwnerName" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmGetPhysicalCounterFromVirtualized" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmGetResourceBaseAddressAndSizeInBytes" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmGetResourceName" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmGetResourceRegistrationBuffers" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmGetResourceShaderGuid" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmGetResourceType" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmGetResourceUserData" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSetResourceUserData" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmQueryResourceRegistrationUserMemoryRequirements" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSetResourceRegistrationUserMemory" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmRegisterGdsResource" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmRegisterOwnerForSystem" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSetSpiEnableSqCounters" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSetSpiEnableSqCountersForUnitInstance" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSdmaOpen" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSdmaClose" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSdmaConstFill" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSdmaCopyLinear" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSdmaCopyTiled" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSdmaCopyWindow" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSdmaFlush" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmSdmaGetMinCmdSize" :ret :i32 :args () +gnm-failure+)
(defhle "libSceGnmDriver" "sceGnmDriverInternalRetrieveGnmInterface" :ret :i32 :args () +gnm-no-interface+)
(defhle "libSceGnmDriver" "sceGnmDriverInternalRetrieveGnmInterfaceForGpuDebugger" :ret :i32 :args () +gnm-no-interface+)
(defhle "libSceGnmDriver" "sceGnmDriverInternalRetrieveGnmInterfaceForReplay" :ret :i32 :args () +gnm-no-interface+)
(defhle "libSceGnmDriver" "sceGnmDriverInternalRetrieveGnmInterfaceForResourceRegistration" :ret :i32 :args () +gnm-no-interface+)
(defhle "libSceGnmDriver" "sceGnmDriverInternalRetrieveGnmInterfaceForValidation" :ret :i32 :args () +gnm-no-interface+)
(defhle "libSceGnmDriver" "sceGnmValidateDisableDiagnostics" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmValidateDisableDiagnostics2" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmValidateDispatchCommandBuffers" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmValidateDrawCommandBuffers" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmValidateGetDiagnosticInfo" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmValidateGetDiagnostics" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmValidateResetState" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmValidationRegisterMemoryCheckCallback" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmValidateCommandBuffers" :ret :i32 :args () +gnm-validation-not-enabled+)
(defhle "libSceGnmDriver" "sceGnmDriverTriggerCapture" :ret :i32 :args () +gnm-razor-not-loaded+)
(defhle "libSceGnmDriver" "sceRazorCaptureImmediate" :ret :i32 :args () +gnm-capture-failed+)
(defhle "libSceGnmDriver" "sceRazorCaptureSinceLastFlip" :ret :i32 :args () +gnm-capture-failed+)
(defhle "libSceGnmDriver" "sceRazorCaptureCommandBuffersOnlyImmediate" :ret :i32 :args () +gnm-capture-failed+)
(defhle "libSceGnmDriver" "sceRazorCaptureCommandBuffersOnlySinceLastFlip" :ret :i32 :args () +gnm-capture-failed+)
(defhle "libSceGnmDriver" "sceGnmGetDbgGcHandle" :ret :i32 :args () #xFFFFFFFF)
(defhle "libSceGnmDriver" "sceGnmGetNumTcaUnits" :ret :i32 :args () 2)
(defhle "libSceGnmDriver" "sceGnmGetOffChipTessellationBufferSize" :ret :i32 :args () #x800000)
;; the wave limits are not changed: 1
(defhle "libSceGnmDriver" "sceGnmSetWaveLimitMultiplier" :ret :i32 :args ((a :u32) (b :u32)) 1)
(defhle "libSceGnmDriver" "sceGnmSetWaveLimitMultipliers" :ret :i32 :args ((a :u32) (b :addr)) 1)

;; TCA unit U is nibble U of #x10
(defhle "libSceGnmDriver" "sceGnmLogicalTcaUnitToPhysical" :ret :i32 :args ((unit :u32)) (logand (ash #x10 (- (logand (* 4 unit) 31))) #xF))
;; (engine, CU index): -1 for engines 0 and 1 below index 9, else 0
(defhle "libSceGnmDriver" "sceGnmLogicalCuIndexToPhysicalCuIndex" :ret :i32 :args ((engine :u32) (cu :u32))
  (if (and (<= (logand engine #xFFFFFFFF) 1) (< (logand cu #xFFFFFFFF) 9)) #xFFFFFFFF 0))
(defhle "libSceGnmDriver" "sceGnmLogicalCuMaskToPhysicalCuMask" :ret :u32 :args ((engine :u32) (mask :u32)) (progn engine (logand mask #xFFFFFFFF)))

;; (u32 *mode) -> 0: no core dumps (0); no MODE 1
(defhle "libSceGnmDriver" "sceGnmGetCoredumpMode" :ret :i32 :args ((out :addr))
  (if (= out 0) 1 (progn (mem-write 32 out 0 :le) 0)))

;; workloads: streams 1 .. 15, a workload's stream in its top byte
(defhle "libSceGnmDriver" "sceGnmCreateWorkloadStream" :ret :i32 :args ((name :u64) (out :addr))
  (if (or (= name 0) (= out 0)) 3 (progn (mem-write 32 out 1 :le) 0)))
(defhle "libSceGnmDriver" "sceGnmDestroyWorkloadStream" :ret :i32 :args ((stream :u32))
  (if (>= (wrap 32 (- (logand stream #xFFFFFFFF) 1)) #xF) 1 0))
(defhle "libSceGnmDriver" "sceGnmBeginWorkload" :ret :i32 :args ((stream :u32) (out :addr))
  (let ((ok (if (< (logand stream #xFFFFFFFF) #x10) 1 0)))
    (if (= out 0) 3 (progn (mem-write 64 out ok :le) (if (= ok 1) 0 1)))))
(defhle "libSceGnmDriver" "sceGnmEndWorkload" :ret :i32 :args ((workload :u64))
  (if (or (= workload 0) (> (ldb (byte 8 56) workload) #xF)) 2 0))

;; (workload, cmdbuf, size, ...): a flip command needs #x100 dwords (#x80D11001); with them, no GPU for
;; this call (#x80D110FF)
(defhle "libSceGnmDriver" "sceGnmRequestFlipAndSubmitDoneForWorkload" :ret :i32 :args ((workload :u64) (cmdbuf :addr) (size :u32) (handle :u32) (index :u32) (mode :u32) (arg :i64))
  (progn workload cmdbuf (if (< (logand size #xFFFFFFFF) #x100) #x80D11001 #x80D110FF)))

;; the context state's packet by the application's SDK: before 4.00 #x20 dwords, else #x100
(defhle "libSceGnmDriver" "sceGnmDrawInitToDefaultContextStateInternalSize" :ret :i32 :args ()
  (if (< (os.orbis::procparam-sdk) #x04000000) #x20 #x100))
(defhle "libSceGnmDriver" "sceGnmDrawInitToDefaultContextStateInternalCommand" :ret :i32 :args ((cmdbuf :addr) (size :u32))
  (if (< (os.orbis::procparam-sdk) #x04000000)
      (if (= size #x20) (gnm-init-state cmdbuf size #x20) 0)
      (if (= size #x100) (gnm-init-state cmdbuf size #x100) 0)))

;; (cmdbuf size): a NOP of 4 dwords
(defhle "libSceGnmDriver" "sceGnmInsertDingDongMarker" :ret :i32 :args ((cmdbuf :addr) (size :u32))
  (if (or (= cmdbuf 0) (/= size 4)) #xFFFFFFFF (progn (setq *gw* cmdbuf) (gw-nop-to (+ cmdbuf 16)) 0)))

;; (cmdbuf size flags): DRAW_INDEX_AUTO of the opaque draw (USE_OPAQUE, a count of #x10); 7 dwords
(defhle "libSceGnmDriver" "sceGnmDrawOpaqueAuto" :ret :i32 :args ((cmdbuf :addr) (size :u32) (flags :u32))
  (if (or (= cmdbuf 0) (/= size 7) (logtest flags #x1FFFFFFE))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (logior (pm4-header #x2D 2) (logand flags 1))) (gw #x10) (gw (logior (logand flags #xE0000000) #x42))
             (gw-nop-to (+ cmdbuf 28))
             0)))

;; (cmdbuf size index-count instance-count index-address object-id-address flags): DRAW_INDEX_MULTI_INST,
;; the index by DMA; 13 dwords
(defhle "libSceGnmDriver" "sceGnmDrawIndexMultiInstanced" :ret :i32 :args ((cmdbuf :addr) (size :u32) (count :u32) (instances :u32) (index :u64) (objects :u64) (flags :u32))
  (progn
    (if (or (= cmdbuf 0) (/= size 13) (= index 0) (logtest index 1) (= objects 0) (logtest objects #xFF))
        #xFFFFFFFF
        (progn (setq *gw* cmdbuf)
               (gw (logior (pm4-header #x3A 8) (logand flags 1))) (gw instances) (gw objects) (gw (ash objects -32))
               (gw count) (gw index) (gw (ash index -32)) (gw count) (gw (logior (logand flags #xE0000000) #x80))
               (gw-nop-to (+ cmdbuf 52))
               0))))

(defun gnm-draw-multi (cmdbuf size offset max stage vsgpr isgpr flags op stride auto)
  "DRAW_INDIRECT_MULTI (#x2C) or DRAW_INDEX_INDIRECT_MULTI (#x38): MAX draws of STRIDE bytes; 11 dwords"
  (declare (type u64 cmdbuf size offset max stage vsgpr isgpr flags op stride auto))
  (if (or (= cmdbuf 0) (/= size 11) (>= stage 7) (>= vsgpr 16) (>= isgpr 16)
          (and (= op #x38) (/= stage 2) (/= stage 4) (/= stage 6)))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (logior (pm4-header op 6) (logand flags 1))) (gw offset)
             (gw (gnm-indirect-sgpr stage vsgpr)) (gw (gnm-indirect-sgpr stage isgpr)) (gw max) (gw stride)
             (gw (logior (logand flags #xE0000000) auto))
             (gw-nop-to (+ cmdbuf 44))
             0)))
;; (cmdbuf size data-offset max-count stage vertex-sgpr instance-sgpr flags)
(defhle "libSceGnmDriver" "sceGnmDrawIndirectMulti" :ret :i32 :args ((cmdbuf :addr) (size :u32) (offset :u32) (max :u32) (stage :u32) (vsgpr :u32) (isgpr :u32) (flags :u32))
  (gnm-draw-multi cmdbuf size offset max stage vsgpr isgpr flags
                  #x2C 16 2))
;; the same for indexed draws, of the VS, ES or LS stage only
(defhle "libSceGnmDriver" "sceGnmDrawIndexIndirectMulti" :ret :i32 :args ((cmdbuf :addr) (size :u32) (offset :u32) (max :u32) (stage :u32) (vsgpr :u32) (isgpr :u32) (flags :u32))
  (gnm-draw-multi cmdbuf size offset max stage vsgpr isgpr flags
                  #x38 20 0))

(defun gnm-draw-count-multi (cmdbuf size offset max count stage vsgpr isgpr flags op stride auto)
  "a NOP of 3 dwords, DRAW_INDIRECT_COUNT_MULTI (#x9C) or DRAW_INDEX_INDIRECT_COUNT_MULTI (#x9D): MAX
draws at most, their count read at COUNT when it is not 0; a NOP to 16 dwords"
  (declare (type u64 cmdbuf size offset max count stage vsgpr isgpr flags op stride auto))
  (if (or (= cmdbuf 0) (/= size 16) (>= stage 7) (>= vsgpr 16) (>= isgpr 16)
          (and (= op #x9D) (/= stage 2) (/= stage 4) (/= stage 6)))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw-nop-to (+ cmdbuf 12))
             (gw (logior (pm4-header op 9) (logand flags 1))) (gw offset)
             (gw (gnm-indirect-sgpr stage vsgpr)) (gw (gnm-indirect-sgpr stage isgpr))
             (gw (if (= count 0) 0 #x40000000)) (gw max) (gw count) (gw (ash count -32)) (gw stride)
             (gw (logior (logand flags #xE0000000) auto))
             (gw-nop-to (+ cmdbuf 64))
             0)))
;; (cmdbuf size data-offset max-count count-address stage vertex-sgpr instance-sgpr flags)
(defhle "libSceGnmDriver" "sceGnmDrawIndirectCountMulti" :ret :i32 :args ((cmdbuf :addr) (size :u32) (offset :u32) (max :u32) (count :u64) (stage :u32) (vsgpr :u32) (isgpr :u32) (flags :u32))
  (gnm-draw-count-multi cmdbuf size offset max count stage vsgpr
                        isgpr flags #x9C 16 2))
(defhle "libSceGnmDriver" "sceGnmDrawIndexIndirectCountMulti" :ret :i32 :args ((cmdbuf :addr) (size :u32) (offset :u32) (max :u32) (count :u64) (stage :u32) (vsgpr :u32) (isgpr :u32) (flags :u32))
  (gnm-draw-count-multi cmdbuf size offset max count stage vsgpr
                        isgpr flags #x9D 20 0))

;; (cmdbuf size args-address modifier): DISPATCH_INDIRECT of the compute queue (the arguments' address in
;; the packet), then a NOP; 8 dwords
(defhle "libSceGnmDriver" "sceGnmDispatchIndirectOnMec" :ret :i32 :args ((cmdbuf :addr) (size :u32) (args :u64) (modifier :u32))
  (if (or (= cmdbuf 0) (/= size 8) (= args 0) (logtest args 3))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw (logior (pm4-header #x16 3 1) (logand modifier 1))) (gw args) (gw (ash args -32))
             (gw (logior (logand modifier #x18) 1))
             (gw-nop-to (+ cmdbuf 32))
             0)))

;; (cmdbuf size address mask compare reference): a NOP of 4 dwords, WAIT_REG_MEM on memory (an address
;; above #xFFFF) or a register, a poll interval of 10, a NOP; 14 dwords
(defhle "libSceGnmDriver" "sceGnmComputeWaitOnAddress" :ret :i32 :args ((cmdbuf :addr) (size :u32) (addr :u64) (mask :u32) (compare :u32) (ref :u32))
  (if (or (= cmdbuf 0) (/= size 14))
      #xFFFFFFFF
      (let ((mem (if (> addr #xFFFF) 1 0)))
        (setq *gw* cmdbuf)
        (gw-nop-to (+ cmdbuf 16))
        (gw (pm4-header #x3C 6)) (gw (logior (ash mem 4) (logand compare 7)))
        (gw (logand addr (if (= mem 1) #xFFFFFFFC #xFFFF))) (gw (logand (ash addr -32) #xFFFF))
        (gw ref) (gw mask) (gw 10)
        (gw-nop-to (+ cmdbuf 56))
        0)))
;; (cmdbuf size semaphore-address flags): a NOP of 4 dwords, MEM_SEMAPHORE (wait; flags bit 0 its bit 20),
;; a NOP; 10 dwords
(defhle "libSceGnmDriver" "sceGnmComputeWaitSemaphore" :ret :i32 :args ((cmdbuf :addr) (size :u32) (sem :u64) (flags :u32))
  (if (or (= cmdbuf 0) (/= size 10))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw-nop-to (+ cmdbuf 16))
             (gw (pm4-header #x39 2)) (gw sem)
             (gw (wrap 32 (+ (if (logtest flags 1) #x100000 0) (- #x20000000) (logand (ash sem -32) #xFFFF))))
             (gw-nop-to (+ cmdbuf 40))
             0)))

;; the Update forms of the GS and HS shaders: the program registers, then each context register in a NOP
;; whose payload is its SET_CONTEXT_REG header (#xC01E0000 + offset) and value, as AnyPS5 writes them
(defun gnm-nop-reg (offset n v0 v1)
  (declare (type u64 offset n v0 v1))
  (gw (pm4-header #x10 (+ n 1))) (gw (+ #xC01E0000 offset)) (gw v0)
  (when (> n 1) (gw v1))
  nil)
(defhle "libSceGnmDriver" "sceGnmUpdateGsShader" :ret :i32 :args ((cmdbuf :addr) (size :u32) (regs :addr))
  (if (or (= cmdbuf 0) (< size #x1D) (= regs 0) (/= (reg-word regs 1) 0))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw-sh #x88 2 (reg-word regs 0) 0)
             (gw-sh #x8A 2 (reg-word regs 2) (reg-word regs 3))
             (gnm-nop-reg #x2E5 1 (reg-word regs 4) 0)
             (gnm-nop-reg #x29B 1 (reg-word regs 5) 0)
             (gnm-nop-reg #x2E4 1 (reg-word regs 6) 0)
             (gw-nop-to (+ cmdbuf (* 4 #x1D)))
             0)))
;; 29 dwords: AnyPS5's packet is 30 (its NOP of 12 after 18) in a copy of 29; the NOP here ends at 29
(defhle "libSceGnmDriver" "sceGnmUpdateHsShader" :ret :i32 :args ((cmdbuf :addr) (size :u32) (regs :addr) (config :u32))
  (if (or (= cmdbuf 0) (<= size #x1C) (= regs 0) (/= (reg-word regs 1) 0))
      #xFFFFFFFF
      (progn (setq *gw* cmdbuf)
             (gw-sh #x108 2 (reg-word regs 0) 0)
             (gw-sh #x10A 2 (reg-word regs 2) (reg-word regs 3))
             (gnm-nop-reg #x286 2 (reg-word regs 5) (reg-word regs 6))
             (gnm-nop-reg #x2DB 1 (reg-word regs 4) 0)
             (gnm-nop-reg #x2D6 1 config 0)
             (gw-nop-to (+ cmdbuf (* 4 #x1D)))
             0)))

;; These have no known behaviour (AnyPS5's bodies only return 0 or nothing)
(defhle-todo "libSceGnmDriver"
  "sceGnmDingDongForWorkload" "sceGnmDriverInternalVirtualQuery" "sceGnmGpuPaDebugEnter" "sceGnmGpuPaDebugLeave"
  "sceGnmInsertThreadTraceMarker" "sceGnmPaDisableFlipCallbacks" "sceGnmPaEnableFlipCallbacks" "sceGnmPaHeartbeat"
  "sceGnmRaiseUserExceptionEvent" "sceGnmRegisterGnmLiveCallbackConfig")
