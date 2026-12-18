;; The PS4's GPU drawing through the presenter (src/isel/pm4vk.lisp, amdspvt.lisp): a hand-assembled
;; vertex shader makes a full-screen triangle from the vertex index (no vertex data) with a colour
;; per vertex (param 0), a hand-assembled pixel shader interpolates it (v_interp_p1/p2) and exports it
;; to colour target 0 (exp mrt0); a PM4 command buffer sets the registers and draws 3 vertices; the
;; target is flipped and shown offscreen on the real device. Then a second draw whose vertex shader
;; fetches its positions with buffer_load_format_xyzw (a V# in its user SGPRs, the fetch shader's
;; load) draws a small green quad (a triangle strip) over it. Pixels printed (draw.out), the frame
;; written to draw.ppm. Encodings: AMD's Sea Islands guide [AMDCI] chapter 13; PM4 as src/isa/pm4.
;; After stub.lisp, display.lisp, gpu.lisp and asm.lisp (tests/sys/ps4/tests.cmake).

(in-package :sys.ps4)

(defconstant +rt+ #x10000000)           ; colour target 0: 256 x 128 A8B8G8R8
(defconstant +vs+ #x10300000)
(defconstant +ps+ #x10301000)
(defconstant +vs2+ #x10302000)
(defconstant +ps2+ #x10303000)
(defconstant +vb+ #x10304000)           ; vertex positions (x y z w floats)
(defconstant +vsharp+ #x10305000)
(defconstant +cb+ #x10200000)

(defun vs-triangle ()
  "v1, v3: x, y of vertex v0 (0: (-1,-1), 1: (3,-1), 2: (-1,3)); colour (v0 = 0, 1, 2) red, green, blue"
  (setq *at* +vs+)
  (vop1 1 2 +lit+) (put #x40400000)                     ; v_mov_b32 v2, 3.0
  (vop1 1 6 +one+)                                      ; v_mov_b32 v6, 1.0
  (vopc #xC2 129 0)                                     ; v_cmp_eq_u32 vcc, 1, v0
  (vop2 0 1 +mone+ 2)                                   ; v_cndmask_b32 v1, -1.0, v2
  (vop2 0 8 +zero+ 6)                                   ; v_cndmask_b32 v8, 0, v6   (green)
  (vopc #xC2 130 0)                                     ; v_cmp_eq_u32 vcc, 2, v0
  (vop2 0 3 +mone+ 2)                                   ; v_cndmask_b32 v3, -1.0, v2
  (vop2 0 9 +zero+ 6)                                   ; v_cndmask_b32 v9, 0, v6   (blue)
  (vopc #xC2 +zero+ 0)                                  ; v_cmp_eq_u32 vcc, 0, v0
  (vop2 0 7 +zero+ 6)                                   ; v_cndmask_b32 v7, 0, v6   (red)
  (vop1 1 4 +zero+)                                     ; v_mov_b32 v4, 0
  (vop1 1 5 +one+)                                      ; v_mov_b32 v5, 1.0
  (exp4 12 1 3 4 5 1)                                   ; exp pos0 v1 v3 v4 v5 done
  (exp4 32 7 8 9 5 0)                                   ; exp param0 v7 v8 v9 v5
  (endpgm))

(defun ps-colour (at)
  "the interpolated param 0 to mrt0 (alpha 1)"
  (declare (type u32 at))
  (setq *at* at)
  (dotimes (c 3)
    (interp 0 (+ 2 c) 0 c 0)                            ; v_interp_p1_f32 v(2+c), v0, attr0.c
    (interp 1 (+ 2 c) 0 c 1))                           ; v_interp_p2_f32 v(2+c), v1, attr0.c
  (vop1 1 5 +one+)
  (exp4 0 2 3 4 5 1)                                    ; exp mrt0 v2 v3 v4 v5 done vm
  (endpgm))

(defun vs-fetch ()
  "positions from the buffer of the V# in s[0:3] at index v0 (buffer_load_format_xyzw v[1:4], idxen);
   colour green"
  (setq *at* +vs2+)
  ;; MUBUF: op 3 (buffer_load_format_xyzw), idxen, vaddr v0, vdata v1, srsrc s[0:3], soffset 0 (128)
  (put (logior (ash #x38 26) (ash 3 18) (ash 1 13)))
  (put (logior 0 (ash 1 8) (ash 0 16) (ash 128 24)))
  (put #xBF8C0F70)                                      ; s_waitcnt vmcnt(0)
  (vop1 1 6 +one+) (vop1 1 7 +zero+)
  (exp4 12 1 2 3 4 1)                                   ; exp pos0 v1 v2 v3 v4 done
  (exp4 32 7 6 7 6 0)                                   ; exp param0 (0, 1, 0, 1)
  (endpgm))

(defun draw-packets (vs ps n prim)
  "the registers of a draw of N vertices with programs VS and PS -> the command buffer's dwords"
  (declare (type u32 vs ps n prim))
  (setq *at* +cb+)
  (sh #x2C48 (ash vs -8)) (sh #x2C49 0)                 ; SPI_SHADER_PGM_LO/HI_VS
  (sh #x2C08 (ash ps -8)) (sh #x2C09 0)                 ; SPI_SHADER_PGM_LO/HI_PS
  (sh #x2C4C (logand +vb+ #xFFFFFFFF))                  ; SPI_SHADER_USER_DATA_VS_0..3: a V#
  (sh #x2C4D (ash 16 16))                               ;   stride 16
  (sh #x2C4E 4)                                         ;   4 records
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
  (ucfg #xC242 prim)                                    ; VGT_PRIMITIVE_TYPE
  (put (pm4-header #x2D 2)) (put n) (put 2)             ; DRAW_INDEX_AUTO
  (floor (- *at* +cb+) 4))

(define-entry main "main" ()
  (vs-triangle) (ps-colour +ps+) (vs-fetch)
  ;; the quad: x in [0, 0.5], y in [-0.5, 0] as a strip
  (setq *at* +vb+)
  (vtx 0.0 -0.5) (vtx 0.5 -0.5) (vtx 0.0 0.0) (vtx 0.5 0.0)
  (if (/= (present:present-open 256 128 2) 0)
      (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
      (progn
        (display-register 0 +rt+ #x80002200 1 256 128 256)
        (count-line "submit" (gpu-submit +cb+ (draw-packets +vs+ +ps+ 3 4)))
        (count-line "draws" (present:vgx-draws present:*vkgfx*))
        (count-line "skips" (present:vgx-skips present:*vkgfx*))
        (count-line "why" (present:vgx-why present:*vkgfx*))
        (count-line "targets" (present:pr-target-count present:*present*))
        (count-line "pass w" (gfx-ref (lvp-gfx *lvp*) pass width))
        (count-line "pass h" (gfx-ref (lvp-gfx *lvp*) pass height))
        (count-line "fmt" (gfx-ref (lvp-gfx *lvp*) color-target 0 format))
        (count-line "n" (gfx-ref (lvp-gfx *lvp*) color-target count))
        (count-line "vs walk" (isel:gw-why sys.ps4::*vs-walk*))
        (count-line "ps walk" (isel:gw-why sys.ps4::*ps-walk*))
        (count-line "failed op" (present:vgx-failed-op present:*vkgfx*))
        (count-line "submit" (gpu-submit +cb+ (draw-packets +vs2+ +ps+ 4 6)))
        (count-line "draws" (present:vgx-draws present:*vkgfx*))
        (count-line "skips" (present:vgx-skips present:*vkgfx*))
        (count-line "failed op" (present:vgx-failed-op present:*vkgfx*))
        (display-flip 0 1)
        (count-line "shown" *dsp-shown*)
        (show "top left (2,2)" (present:host-vkp-pixel 2 2))
        (show "bottom left (2,125)" (present:host-vkp-pixel 2 125))
        (show "top right (253,2)" (present:host-vkp-pixel 253 2))
        (show "middle (128,64)" (present:host-vkp-pixel 128 64))
        (show "quad (150,50)" (present:host-vkp-pixel 150 50))
        (present:host-vkp-dump "draw.ppm")
        (present:present-close))))
