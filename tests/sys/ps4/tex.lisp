;; The PS4's GPU sampling textures (src/isel/pm4vktx.lisp, amdspvt.lisp's image_sample): a 64 x 64
;; 8_8_8_8 texture laid out in tile mode 14 (2D thin: isa.pm4:tile-offset), its texel (x, y) =
;; (4x, 4y, 255 on odd 8 x 8 checks, 255), drawn full-screen on a 256 x 128 target through a
;; hand-assembled vertex shader (the triangle's UV as param 0) and pixel shader (v_interp of the UV,
;; image_sample with the T# in s[0:7] and the S# in s[8:11], point sampling, clamped); then a linear
;; 8 x 8 BC1 texture (blue blocks) over the top-right quarter. Pixels printed (tex.out), the frame
;; in tex.ppm. T#/S# as [AMDCI] 8.2.5; encodings asm.lisp.

(in-package :sys.ps4)

(defconstant +rt+ #x10000000)
(defconstant +tex+ #x10400000)          ; the tiled texture
(defconstant +bc1+ #x10500000)          ; the BC1 texture
(defconstant +vs+ #x10300000)
(defconstant +vsq+ #x10301000)
(defconstant +ps+ #x10302000)
(defconstant +vbq+ #x10304000)
(defconstant +cb+ #x10200000)
(defconstant +mode+ 14)

(defun vs-triangle-uv ()
  "the full-screen triangle; param 0 = ((x + 1) / 2, (y + 1) / 2)"
  (setq *at* +vs+)
  (vop1 1 2 +lit+) (put #x40400000)                     ; v_mov_b32 v2, 3.0
  (vopc #xC2 129 0)                                     ; v_cmp_eq_u32 vcc, 1, v0
  (vop2 0 1 +mone+ 2)                                   ; v_cndmask_b32 v1, -1.0, v2
  (vopc #xC2 130 0)
  (vop2 0 3 +mone+ 2)                                   ; v3 = y
  (vop1 1 4 +zero+) (vop1 1 5 +one+)
  (vop2 3 7 +one+ 1) (vop2 8 7 +half+ 7)                ; v7 = (x + 1) * 0.5
  (vop2 3 8 +one+ 3) (vop2 8 8 +half+ 8)                ; v8 = (y + 1) * 0.5
  (exp4 12 1 3 4 5 1)
  (exp4 32 7 8 4 5 0)
  (endpgm))

(defun vs-fetch-uv ()
  "positions from the V# in s[0:3]; param 0 = ((x + 1) / 2, (y + 1) / 2) as well"
  (setq *at* +vsq+)
  (put (logior (ash #x38 26) (ash 3 18) (ash 1 13)))    ; buffer_load_format_xyzw v[1:4], v0, s[0:3] idxen
  (put (logior 0 (ash 1 8) (ash 0 16) (ash 128 24)))
  (put #xBF8C0F70)
  (vop2 3 7 +one+ 1) (vop2 8 7 +half+ 7)
  (vop2 3 8 +one+ 2) (vop2 8 8 +half+ 8)
  (exp4 12 1 2 3 4 1)
  (exp4 32 7 8 3 4 0)
  (endpgm))

(defun ps-texture ()
  (setq *at* +ps+)
  (interp 0 2 0 0 0) (interp 1 2 0 0 1)                 ; v2 = u
  (interp 0 3 0 1 0) (interp 1 3 0 1 1)                 ; v3 = v
  (mimg 32 #xF 4 2 0 8)                                 ; image_sample v[4:7], v[2:3], s[0:7], s[8:11] dmask xyzw
  (put #xBF8C0F70)                                      ; s_waitcnt vmcnt(0)
  (exp4 0 4 5 6 7 1)
  (endpgm))

(defun texel (x y)
  (declare (type u32 x y))
  (logior (* 4 x) (ash (* 4 y) 8) (ash (if (logbitp 0 (+ (floor x 8) (floor y 8))) 255 0) 16) (ash 255 24)))

(defun aligned (n a) (declare (type u32 n a)) (* a (floor (+ n a -1) a)))

(defun tsharp (address dfmt w h pitch mode)
  "the T# of a 2D texture into s0..s7 of the pixel shader's user data"
  (declare (type u32 address dfmt w h pitch mode))
  (sh #x2C0C (ash address -8)) (sh #x2C0D (ash dfmt 20))
  (sh #x2C0E (logior (- w 1) (ash (- h 1) 14)))
  (sh #x2C0F (logior 4 (ash 5 3) (ash 6 6) (ash 7 9) (ash mode 20) (ash 9 28)))
  (sh #x2C10 (ash (- pitch 1) 13)) (sh #x2C11 0) (sh #x2C12 0) (sh #x2C13 0)
  ;; the S#: clamp to the last texel, point filters, no mips
  (sh #x2C14 (logior 2 (ash 2 3) (ash 2 6))) (sh #x2C15 0) (sh #x2C16 0) (sh #x2C17 0))

(defun draw-packets (vs n prim tex dfmt w h pitch mode)
  (declare (type u32 vs n prim tex dfmt w h pitch mode))
  (setq *at* +cb+)
  (sh #x2C48 (ash vs -8)) (sh #x2C49 0)
  (sh #x2C08 (ash +ps+ -8)) (sh #x2C09 0)
  (sh #x2C4C +vbq+) (sh #x2C4D (ash 16 16)) (sh #x2C4E 4) (sh #x2C4F (logior (ash 14 15) (ash 7 12)))
  (tsharp tex dfmt w h pitch mode)
  (ctx #xA318 (ash +rt+ -8)) (ctx #xA319 31) (ctx #xA31A (- (floor (* 256 128) 64) 1))
  (ctx #xA31C (ash #xA 2)) (ctx #xA08E #xF)
  (ctx #xA10F (f32-bits 128.0)) (ctx #xA110 (f32-bits 128.0))
  (ctx #xA206 #x43F)                                    ; PA_CL_VTE_CNTL: viewport scales, offsets on
  (ctx #xA111 (f32-bits 64.0)) (ctx #xA112 (f32-bits 64.0))
  (ctx #xA113 (f32-bits 1.0)) (ctx #xA114 0)
  (ctx #xA00C 0) (ctx #xA00D (logior 256 (ash 128 16)))
  (ctx #xA1B3 2)
  (ucfg #xC242 prim)
  (put (pm4-header #x2D 2)) (put n) (put 2)
  (floor (- *at* +cb+) 4))

(defun report ()
  (count-line "draws" (present:vgx-draws present:*vkgfx*))
  (count-line "skips" (present:vgx-skips present:*vkgfx*))
  (count-line "why" (present:vgx-why present:*vkgfx*))
  (count-line "ps walk" (isel:gw-why sys.ps4::*ps-walk*))
  (count-line "images" (isel:gw-nimg sys.ps4::*ps-walk*))
  (count-line "failed op" (present:vgx-failed-op present:*vkgfx*))
  (count-line "uploads" (present:pc-tex-uploads (present:vgx-pc present:*vkgfx*)))
  (count-line "units failed" (present:pc-tex-failed (present:vgx-pc present:*vkgfx*))))

(define-entry main "main" ()
  (vs-triangle-uv) (vs-fetch-uv) (ps-texture)
  (setq *at* +vbq+)
  (vtx 0.0 -1.0) (vtx 1.0 -1.0) (vtx 0.0 0.0) (vtx 1.0 0.0)
  (let ((pitch (aligned 64 (tile-pitch-align +mode+ 32))) (rows (aligned 64 (tile-height-align +mode+ 32))))
    (declare (type u32 pitch rows))
    (count-line "pitch" pitch)
    (count-line "rows" rows)
    (dotimes (y 64)
      (dotimes (x 64)
        (mem-write 32 (+ +tex+ (tile-offset +mode+ 32 x y pitch rows)) (texel x y) :le)))
    ;; BC1: four blocks of colour 0 = blue (5_6_5 #x001F), every index 0
    (dotimes (b 4)
      (mem-write 32 (+ +bc1+ (* 8 b)) #x001F :le) (mem-write 32 (+ +bc1+ (* 8 b) 4) 0 :le))
    (if (/= (present:present-open 256 128 2) 0)
        (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
        (progn
          (display-register 0 +rt+ #x80002200 1 256 128 256)
          (count-line "submit" (gpu-submit +cb+ (draw-packets +vs+ 3 4 +tex+ 10 64 64 pitch +mode+)))
          (report)
          (count-line "submit" (gpu-submit +cb+ (draw-packets +vsq+ 4 6 +bc1+ 35 8 8 8 8)))
          (report)
          (display-flip 0 1)
          (count-line "shown" *dsp-shown*)
          ;; pixel (px, py) samples texel (px / 4, py / 2)
          (show "texel (1,1) at (6,3)" (present:host-vkp-pixel 6 3))
          (show "texel (10,2) at (42,5)" (present:host-vkp-pixel 42 5))
          (show "texel (20,40) at (82,81)" (present:host-vkp-pixel 82 81))
          (show "texel (63,63) at (254,127)" (present:host-vkp-pixel 254 127))
          (show "bc1 (200,30)" (present:host-vkp-pixel 200 30))
          (present:host-vkp-dump "tex.ppm")
          (present:present-close)))))
