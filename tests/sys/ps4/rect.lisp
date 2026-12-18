;; The PS4's GPU: rectangle lists (VGT_PRIMITIVE_TYPE DI_PT_RECTLIST, #x11; src/isel/amdspvt.lisp
;; "rectangles"). A hand-assembled vertex shader fetches positions (buffer_load_format_xyzw, a V# in
;; s[0:3]) and exports them with a colour made from them (red = (x + 1) / 2, green = (y + 1) / 2):
;;   1. DRAW_INDEX_AUTO of 3 vertices: one rectangle, its right angle at the first corner (top left)
;;   2. DRAW_INDEX_2 of 3 16-bit indices: one rectangle whose right angle is the third corner given
;;      (bottom right), the fourth (top left) implied
;;   3. DRAW_INDEX_AUTO of 3 vertices drawn as Unity's clear: a pixel shader of one colour read from a
;;      constant buffer, s_buffer_load_dwordx4 through the V# in SPI_SHADER_USER_DATA_PS_0..3 (one
;;      SET_SH_REG of 4 dwords), the buffer embedded in the command buffer as a NOP's body (as Gnm's
;;      command-buffer allocations are), packed to half floats (v_cvt_pkrtz_f16_f32) and exported
;;      compressed (exp mrt0 compr; SPI_SHADER_COL_FORMAT FP16_ABGR)
;; on a 256 x 128 cleared-by-a-triangle (black) target, shown offscreen on the real device. The fourth
;; corner of each is inside the rectangle's colour ramp: pixels near it printed (rect.out), the frame in
;; rect.ppm. Then the target is written back to guest memory re-tiled as a Display2DThin buffer
;; (display-write-back) and pixels read through that layout. Encodings: asm.lisp; the clear's after the PS4 SDK's clear shader as Rain World's command
;; buffers bind it (registers and V# fields: AMD's Sea Islands guide [AMDCI] 8.1.5 "Buffer Resource",
;; shadPS4 src/video_core/amdgpu/resource.h).

(in-package :sys.ps4)

(defconstant +rt+ #x10000000)
(defconstant +vs+ #x10300000)           ; full-screen triangle (black)
(defconstant +vsr+ #x10301000)          ; positions fetched, colour from them
(defconstant +ps+ #x10302000)
(defconstant +psc+ #x10303000)          ; the clear's: one colour from a constant buffer
(defconstant +vb+ #x10304000)
(defconstant +ib+ #x10304800)
(defconstant +cb+ #x10200000)

(defun vs-triangle ()
  "a full-screen triangle from the vertex index, param0 black"
  (setq *at* +vs+)
  (vop1 1 2 +lit+) (put #x40400000)                     ; v_mov_b32 v2, 3.0
  (vopc #xC2 129 0)                                     ; v_cmp_eq_u32 vcc, 1, v0
  (vop2 0 1 +mone+ 2)                                   ; v_cndmask_b32 v1, -1.0, v2
  (vopc #xC2 130 0)                                     ; v_cmp_eq_u32 vcc, 2, v0
  (vop2 0 3 +mone+ 2)                                   ; v_cndmask_b32 v3, -1.0, v2
  (vop1 1 4 +zero+) (vop1 1 5 +one+)
  (exp4 12 1 3 4 5 1)                                   ; exp pos0
  (exp4 32 4 4 4 5 0)                                   ; exp param0 (0, 0, 0, 1)
  (endpgm))

(defun vs-rect ()
  "positions from the V# in s[0:3] at index v0; param0 ((x + 1) / 2, (y + 1) / 2, 0, 1)"
  (setq *at* +vsr+)
  (put (logior (ash #x38 26) (ash 3 18) (ash 1 13)))    ; buffer_load_format_xyzw v[1:4], v0, s[0:3] idxen
  (put (logior 0 (ash 1 8) (ash 0 16) (ash 128 24)))
  (put #xBF8C0F70)                                      ; s_waitcnt vmcnt(0)
  (vop2 3 5 +one+ 1)                                    ; v_add_f32 v5, 1.0, v1
  (vop2 8 5 +half+ 5)                                   ; v_mul_f32 v5, 0.5, v5
  (vop2 3 6 +one+ 2)                                    ; v_add_f32 v6, 1.0, v2
  (vop2 8 6 +half+ 6)                                   ; v_mul_f32 v6, 0.5, v6
  (vop1 1 7 +zero+) (vop1 1 8 +one+)
  (exp4 12 1 2 3 4 1)                                   ; exp pos0 v1 v2 v3 v4 done
  (exp4 32 5 6 7 8 0)                                   ; exp param0 v5 v6 v7 v8
  (endpgm))

(defun ps-colour ()
  "the interpolated param 0 to mrt0 (alpha 1)"
  (setq *at* +ps+)
  (dotimes (c 3)
    (interp 0 (+ 2 c) 0 c 0)
    (interp 1 (+ 2 c) 0 c 1))
  (vop1 1 5 +one+)
  (exp4 0 2 3 4 5 1)
  (endpgm))

(defun ps-cbuf ()
  "the colour of the constant buffer whose V# is s[0:3], packed and exported compressed"
  (setq *at* +psc+)
  (smrd 10 0 0 0)                                       ; s_buffer_load_dwordx4 s[0:3], s[0:3], 0
  (put #xBF8C007F)                                      ; s_waitcnt lgkmcnt(0)
  (vop1 1 1 1)                                          ; v_mov_b32 v1, s1
  (vop1 1 0 3)                                          ; v_mov_b32 v0, s3
  (vop2 #x2F 1 0 1)                                     ; v_cvt_pkrtz_f16_f32 v1, s0, v1
  (vop2 #x2F 0 2 0)                                     ; v_cvt_pkrtz_f16_f32 v0, s2, v0
  (put #xF8001C0F) (put 1)                              ; exp mrt0 v1, v1, v0, v0 done compr vm
  (endpgm))

(defun rect-packets (vs prim &optional (ps +ps+) (vb +vb+))
  "the registers of a draw with programs VS, PS, primitive PRIM and vertices at VB (the draw packet follows)"
  (declare (type u32 vs prim ps vb))
  (setq *at* +cb+)
  (sh #x2C48 (ash vs -8)) (sh #x2C49 0)                 ; SPI_SHADER_PGM_LO/HI_VS
  (sh #x2C08 (ash ps -8)) (sh #x2C09 0)                 ; SPI_SHADER_PGM_LO/HI_PS
  (sh #x2C4C (logand vb #xFFFFFFFF))                    ; SPI_SHADER_USER_DATA_VS_0..3: a V#
  (sh #x2C4D (ash 16 16))                               ;   stride 16
  (sh #x2C4E 6)                                         ;   6 records
  (sh #x2C4F (logior (ash 14 15) (ash 7 12)))           ;   DATA_FORMAT 32_32_32_32, NUM_FORMAT float
  (ctx #xA318 (ash +rt+ -8))                            ; CB_COLOR0_BASE
  (ctx #xA319 31)                                       ; CB_COLOR0_PITCH: 256 / 8 - 1
  (ctx #xA31A (- (floor (* 256 128) 64) 1))             ; CB_COLOR0_SLICE
  (ctx #xA31C (ash #xA 2))                              ; CB_COLOR0_INFO: FORMAT 8_8_8_8
  (ctx #xA08E #xF)                                      ; CB_TARGET_MASK
  (ctx #xA10F (f32-bits 128.0)) (ctx #xA110 (f32-bits 128.0))   ; PA_CL_VPORT_XSCALE, XOFFSET
  (ctx #xA206 #x43F)                                            ; PA_CL_VTE_CNTL: scales and offsets on
  (ctx #xA111 (f32-bits 64.0)) (ctx #xA112 (f32-bits 64.0))     ; YSCALE, YOFFSET
  (ctx #xA113 (f32-bits 1.0)) (ctx #xA114 0)                    ; ZSCALE, ZOFFSET
  (ctx #xA00C 0) (ctx #xA00D (logior 256 (ash 128 16))) ; PA_SC_SCREEN_SCISSOR_TL, BR
  (ctx #xA1B3 2)                                        ; SPI_PS_INPUT_ENA: PERSP_CENTER
  (ctx #xA205 (if (= prim #x11) 3 0))                   ; PA_SU_SC_MODE_CNTL: CULL_FRONT, CULL_BACK (rectangles ignore it)
  (ucfg #xC242 prim)                                    ; VGT_PRIMITIVE_TYPE
  nil)

(defun guest-pixel (x y)
  "display buffer 1's pixel (X, Y) as guest memory holds it"
  (declare (type u32 x y))
  (host-write-string "guest (") (host-write-udec x) (host-write-string ",") (host-write-udec y)
  (show ")" (mem-read 32 (display-pixel-at 1 x y (display-pitch 1) (display-rows 1) (display-bits 1)) :le)))

(defun cb-dwords () (floor (- *at* +cb+) 4))

(define-entry main "main" ()
  (vs-triangle) (vs-rect) (ps-colour) (ps-cbuf)
  ;; rectangle 1: x [-0.75, 0], y [-0.75, 0]; corners top left (the right angle), top right, bottom left
  ;; rectangle 2: x [0.25, 0.75], y [0.25, 0.75]; corners given top right, bottom left, bottom right (the
  ;; right angle) by indices 5, 4, 3
  (setq *at* +vb+)
  (vtx -0.75 -0.75) (vtx 0.0 -0.75) (vtx -0.75 0.0)
  (vtx 0.75 0.75) (vtx 0.25 0.75) (vtx 0.75 0.25)
  ;; rectangle 3 (the clear): x [0.25, 0.75], y [-0.75, -0.25]
  (vtx 0.25 -0.75) (vtx 0.75 -0.75) (vtx 0.25 -0.25)
  (setq *at* +ib+)
  (put (logior 5 (ash 4 16))) (put 3)
  (if (/= (present:present-open 256 128 2) 0)
      (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
      (progn
        (display-register 0 +rt+ #x80002200 1 256 128 256)
        (rect-packets +vs+ 4)
        (put (pm4-header #x2D 2)) (put 3) (put 2)       ; DRAW_INDEX_AUTO 3
        (count-line "submit" (gpu-submit +cb+ (cb-dwords)))
        (rect-packets +vsr+ #x11)
        (put (pm4-header #x2D 2)) (put 3) (put 2)       ; DRAW_INDEX_AUTO 3: rectangle 1
        (put (pm4-header #x2A 1)) (put 0)               ; INDEX_TYPE 16-bit
        (put (pm4-header #x27 5)) (put 3) (put +ib+) (put 0) (put 3) (put 0)    ; DRAW_INDEX_2: rectangle 2
        (count-line "submit" (gpu-submit +cb+ (cb-dwords)))
        (rect-packets +vsr+ #x11 +psc+ (+ +vb+ 96))
        (ctx #xA1C5 4)                                  ; SPI_SHADER_COL_FORMAT: mrt0 FP16_ABGR
        (put (pm4-nop-header 5)) (put 0)                ; NOP: its body a pad dword, then the constant buffer
        (let ((buf *at*))
          (put (f32-bits 0.25)) (put (f32-bits 0.5)) (put (f32-bits 1.0)) (put (f32-bits 1.0))
          (put (pm4-header #x76 5)) (put #x0C)          ; SET_SH_REG SPI_SHADER_USER_DATA_PS_0..3: its V#
          (put buf) (put (ash 16 16)) (put 1)           ;   base, stride 16, 1 record
          (put #x20077FAC))                             ;   DST_SEL xyzw, 32_32_32_32 float
        (put (pm4-header #x2D 2)) (put 3) (put 2)       ; DRAW_INDEX_AUTO 3: rectangle 3
        (count-line "submit" (gpu-submit +cb+ (cb-dwords)))
        (count-line "draws" (present:vgx-draws present:*vkgfx*))
        (count-line "skips" (present:vgx-skips present:*vkgfx*))
        (count-line "failed op" (present:vgx-failed-op present:*vkgfx*))
        (display-flip 0 1)
        (count-line "shown" *dsp-shown*)
        (show "outside (2,2)" (present:host-vkp-pixel 2 2))
        (show "r1 top left (33,17)" (present:host-vkp-pixel 33 17))
        (show "r1 bottom right, implied (126,62)" (present:host-vkp-pixel 126 62))
        (show "r1 middle (72,40)" (present:host-vkp-pixel 72 40))
        (show "r1 right of it (130,40)" (present:host-vkp-pixel 130 40))
        (show "r2 top left, implied (162,82)" (present:host-vkp-pixel 162 82))
        (show "r2 bottom right (221,109)" (present:host-vkp-pixel 221 109))
        (show "r2 middle (192,96)" (present:host-vkp-pixel 192 96))
        (show "r2 left of it (156,96)" (present:host-vkp-pixel 156 96))
        (show "r3 the clear (192,32)" (present:host-vkp-pixel 192 32))
        (show "r3 implied corner (222,46)" (present:host-vkp-pixel 222 46))
        (show "r3 below it (192,52)" (present:host-vkp-pixel 192 52))
        (present:host-vkp-dump "rect.ppm")
        ;; write-back: the target's image into guest memory as buffer 1 (the same address, tiled
        ;; Display2DThin) lays it out; pixels read back through that layout
        (display-register 1 +rt+ #x80002200 0 256 128 256)
        (count-line "written back" (display-write-back 1))
        (guest-pixel 2 2) (guest-pixel 192 32) (guest-pixel 72 40) (guest-pixel 221 109)
        (present:present-close))))
