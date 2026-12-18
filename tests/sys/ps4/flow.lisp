;; The PS4's GPU: structured control flow in GCN programs (src/isel/amdspvt.lisp, "structured control
;; flow"). Hand-assembled pixel shaders on a 256 x 128 target, shown offscreen on the real device:
;;   1. if/else on a uniform VCC (a user SGPR against 0.5: s_cbranch_vccz over the then, s_branch over
;;      the else): drawn full-screen with s0 = 0 (red), then over the top-right quarter with s0 = 1
;;      (green), one module for both (the table holds s0)
;;   2. over the bottom half, three loops: a per-lane loop (s_cbranch_execnz back, EXEC narrowed by
;;      a compare) of floor(x / 32) + 1 iterations adding 1/8 to red; a uniform loop on SCC (three
;;      times 1/4 to green: unrolled by the walk); a loop left by a per-lane break (s_cbranch_vccnz
;;      out, s_branch back: 1/4 to blue until it is 1/2)
;; Pixels printed (flow.out), the frame in flow.ppm. Encodings: asm.lisp.

(in-package :sys.ps4)

(defconstant +rt+ #x10000000)
(defconstant +vs+ #x10300000)           ; full-screen triangle
(defconstant +vsq+ #x10301000)          ; positions fetched
(defconstant +psa+ #x10302000)
(defconstant +psb+ #x10303000)
(defconstant +vbq+ #x10304000)          ; top-right quarter
(defconstant +vbh+ #x10304100)          ; bottom half
(defconstant +cb+ #x10200000)

(defun vs-triangle ()
  "a full-screen triangle from the vertex index (positions only)"
  (setq *at* +vs+)
  (vop1 1 2 +lit+) (put #x40400000)                     ; v_mov_b32 v2, 3.0
  (vopc #xC2 129 0)                                     ; v_cmp_eq_u32 vcc, 1, v0
  (vop2 0 1 +mone+ 2)                                   ; v_cndmask_b32 v1, -1.0, v2
  (vopc #xC2 130 0)                                     ; v_cmp_eq_u32 vcc, 2, v0
  (vop2 0 3 +mone+ 2)                                   ; v_cndmask_b32 v3, -1.0, v2
  (vop1 1 4 +zero+) (vop1 1 5 +one+)
  (exp4 12 1 3 4 5 1)                                   ; exp pos0
  (exp4 32 4 4 4 5 0)                                   ; exp param0
  (endpgm))

(defun vs-fetch ()
  "positions from the V# in s[0:3] at index v0"
  (setq *at* +vsq+)
  (put (logior (ash #x38 26) (ash 3 18) (ash 1 13)))    ; buffer_load_format_xyzw v[1:4], v0, s[0:3] idxen
  (put (logior 0 (ash 1 8) (ash 0 16) (ash 128 24)))
  (put #xBF8C0F70)                                      ; s_waitcnt vmcnt(0)
  (exp4 12 1 2 3 4 1)
  (exp4 32 1 2 3 4 0)
  (endpgm))

(defun ps-if-else ()
  "red when s0 < 0.5 else green: s_cbranch_vccz ELSE; then; s_branch END; ELSE: else; END:"
  (setq *at* +psa+)
  (vop1 1 5 0)                                          ; v_mov_b32 v5, s0
  (vopc 4 +half+ 5)                                     ; v_cmp_gt_f32 vcc, 0.5, v5
  (let ((to-else (label)))
    (sopp 6 0)                                          ; s_cbranch_vccz ELSE
    (vop1 1 6 +one+) (vop1 1 7 +zero+)                  ; then: red
    (let ((to-end (label)))
      (sopp 2 0)                                        ; s_branch END
      (branch-fix to-else (label))
      (vop1 1 6 +zero+) (vop1 1 7 +one+)                ; else: green
      (branch-fix to-end (label))))
  (vop1 1 8 +zero+) (vop1 1 9 +one+)
  (exp4 0 6 7 8 9 1)
  (endpgm))

(defun ps-loops ()
  "SPI_PS_INPUT_ENA PERSP_CENTER, POS_X_FLOAT: v2 = x"
  (setq *at* +psb+)
  ;; red: per lane, do { r += 1/8; i += 1 } while (i < x / 32)
  (vop2 8 7 +lit+ (- (+ +v+ 2) 256)) (put #x3D000000)  ; v_mul_f32 v7, 1/32, v2
  (vop1 1 5 +zero+) (vop1 1 6 +zero+)
  (sop1 4 10 +exec+)                                    ; s_mov_b64 s[10:11], exec
  (let ((loop1 (label)))
    (vop2 3 5 +lit+ 5) (put #x3E000000)                 ; v_add_f32 v5, 0.125, v5
    (vop2 3 6 +one+ 6)                                  ; v_add_f32 v6, 1.0, v6
    (vopc 1 (+ +v+ 6) 7)                                ; v_cmp_lt_f32 vcc, v6, v7
    (sop2 15 +exec+ +exec+ +vcc+)                       ; s_and_b64 exec, exec, vcc
    (gcn-branch-to 9 loop1))                                ; s_cbranch_execnz LOOP1
  (sop1 4 +exec+ 10)                                    ; s_mov_b64 exec, s[10:11]
  ;; green: s12 = 0; do { g += 1/4; s12 += 1 } while (s12 < 3)
  (vop1 1 8 +zero+)
  (sop1 3 12 +zero+)                                    ; s_mov_b32 s12, 0
  (let ((loop2 (label)))
    (vop2 3 8 +lit+ 8) (put #x3E800000)                 ; v_add_f32 v8, 0.25, v8
    (sop2 0 12 12 129)                                  ; s_add_u32 s12, s12, 1
    (sopc 10 12 131)                                    ; s_cmp_lt_u32 s12, 3
    (gcn-branch-to 5 loop2))                                ; s_cbranch_scc1 LOOP2
  ;; blue: loop { b += 1/4; if (0.5 <= b) break; }
  (vop1 1 9 +zero+)
  (let ((loop3 (label)) (to-exit 0))
    (declare (type u32 to-exit))
    (vop2 3 9 +lit+ 9) (put #x3E800000)                 ; v_add_f32 v9, 0.25, v9
    (vopc 3 +half+ 9)                                   ; v_cmp_le_f32 vcc, 0.5, v9
    (setq to-exit (label))
    (sopp 7 0)                                          ; s_cbranch_vccnz EXIT
    (gcn-branch-to 2 loop3)                                 ; s_branch LOOP3
    (branch-fix to-exit (label)))
  (vop1 1 10 +one+)
  (exp4 0 5 8 9 10 1)
  (endpgm))

(defun draw-packets (vs ps n prim vb s0 ena)
  "a draw of N vertices with programs VS (its V# at VB) and PS (its s0 S0) -> the command buffer's dwords"
  (declare (type u32 vs ps n prim vb s0 ena))
  (setq *at* +cb+)
  (sh #x2C48 (ash vs -8)) (sh #x2C49 0)                 ; SPI_SHADER_PGM_LO/HI_VS
  (sh #x2C08 (ash ps -8)) (sh #x2C09 0)                 ; SPI_SHADER_PGM_LO/HI_PS
  (sh #x2C4C vb) (sh #x2C4D (ash 16 16)) (sh #x2C4E 4)  ; SPI_SHADER_USER_DATA_VS_0..3: a V#
  (sh #x2C4F (logior (ash 14 15) (ash 7 12)))
  (sh #x2C0C s0)                                        ; SPI_SHADER_USER_DATA_PS_0
  (ctx #xA318 (ash +rt+ -8)) (ctx #xA319 31) (ctx #xA31A (- (floor (* 256 128) 64) 1))
  (ctx #xA31C (ash #xA 2)) (ctx #xA08E #xF)
  (ctx #xA10F (f32-bits 128.0)) (ctx #xA110 (f32-bits 128.0))
  (ctx #xA206 #x43F)                                    ; PA_CL_VTE_CNTL: viewport scales, offsets on
  (ctx #xA111 (f32-bits 64.0)) (ctx #xA112 (f32-bits 64.0))
  (ctx #xA113 (f32-bits 1.0)) (ctx #xA114 0)
  (ctx #xA00C 0) (ctx #xA00D (logior 256 (ash 128 16)))
  (ctx #xA1B3 ena)                                      ; SPI_PS_INPUT_ENA
  (ucfg #xC242 prim)
  (put (pm4-header #x2D 2)) (put n) (put 2)             ; DRAW_INDEX_AUTO
  (floor (- *at* +cb+) 4))

(defun report ()
  (count-line "draws" (present:vgx-draws present:*vkgfx*))
  (count-line "skips" (present:vgx-skips present:*vkgfx*))
  (count-line "why" (present:vgx-why present:*vkgfx*))
  (count-line "vs walk" (isel:gw-why sys.ps4::*vs-walk*))
  (count-line "ps walk" (isel:gw-why sys.ps4::*ps-walk*))
  (count-line "failed op" (present:vgx-failed-op present:*vkgfx*)))

(define-entry main "main" ()
  (vs-triangle) (vs-fetch) (ps-if-else) (ps-loops)
  (setq *at* +vbq+)
  (vtx 0.0 -1.0) (vtx 1.0 -1.0) (vtx 0.0 0.0) (vtx 1.0 0.0)
  (setq *at* +vbh+)
  (vtx -1.0 0.0) (vtx 1.0 0.0) (vtx -1.0 1.0) (vtx 1.0 1.0)
  (if (/= (present:present-open 256 128 2) 0)
      (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
      (progn
        (display-register 0 +rt+ #x80002200 1 256 128 256)
        (count-line "submit" (gpu-submit +cb+ (draw-packets +vs+ +psa+ 3 4 +vbq+ 0 2)))
        (report)
        (count-line "submit" (gpu-submit +cb+ (draw-packets +vsq+ +psa+ 4 6 +vbq+ (f32-bits 1.0) 2)))
        (report)
        (count-line "modules" (present:vgx-made present:*vkgfx*))
        (count-line "submit" (gpu-submit +cb+ (draw-packets +vsq+ +psb+ 4 6 +vbh+ 0 (logior 2 256))))
        (report)
        (display-flip 0 1)
        (count-line "shown" *dsp-shown*)
        (show "if (64,32)" (present:host-vkp-pixel 64 32))
        (show "else (192,32)" (present:host-vkp-pixel 192 32))
        (show "loops x=16 (16,96)" (present:host-vkp-pixel 16 96))
        (show "loops x=80 (80,96)" (present:host-vkp-pixel 80 96))
        (show "loops x=240 (240,96)" (present:host-vkp-pixel 240 96))
        (present:host-vkp-dump "flow.ppm")
        (present:present-close))))
