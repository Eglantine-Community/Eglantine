;; The PS4's GPU state beyond the programs (src/isa/pm4/derive.lisp, src/isel/pm4vk*.lisp), drawn on the
;; device in four parts, each flipped, its pixels printed (state.out) and its frame written (state-N.ppm):
;;   1. VOP3's output modifier (OMOD x2, x4, /2) and clamp: a pixel shader's colour from v_mul_f32 and
;;      v_add_f32 of inline constants.
;;   2. A 64 x 64 BC1 texture in tile mode 13 (Thin1DThin: 8 x 8 micro tiles of 4 x 4 blocks, the thin
;;      order of the 64 blocks in a micro tile), its blocks placed by addrlib's formula written out here
;;      (not isa.pm4:tile-offset), every block one colour, sampled full-screen.
;;   3. The window offset (PA_SC_WINDOW_OFFSET) moving the window and generic scissors, and the viewport's
;;      enables (PA_CL_VTE_CNTL).
;;   4. A Z_32_FLOAT depth buffer with a STENCIL_8 buffer: a stencil clear (DB_RENDER_CONTROL), stencil
;;      writes (REPLACE_TEST) on the left half (black over black), a red draw where stencil EQUAL 1; then the
;;      HTILE fast clear: a green draw at z 0.25, a blue one at z 0.5 with LESS on the right half (fails),
;;      the HTILE filled by DMA_DATA, the blue one again on the bottom half (passes: the depth was cleared
;;      to DB_DEPTH_CLEAR 1.0).
;;   5. The depth buffer sampled as a 32_FLOAT texture (its Z surface's address in the T#: the depth
;;      image's depth aspect) on the left half; image_get_resinfo of a 64 x 32 T# with levels 0..3 at
;;      level 1 on the right half (32 16 1 4, scaled by 1/64 into the colour).
;; Encodings asm.lisp ([AMDCI] chapter 13); registers as Mesa's sid.h and shadPS4's regs*.h name them.

(in-package :sys.ps4)

(defconstant +rt+ #x10000000)           ; colour target 0: 256 x 128 8_8_8_8
(defconstant +vs+ #x10300000)
(defconstant +ps-omod+ #x10301000)
(defconstant +ps-tex+ #x10302000)
(defconstant +ps-col+ #x10303000)
(defconstant +cb+ #x10200000)
(defconstant +bc1+ #x10400000)
(defconstant +zbuf+ #x10500000)
(defconstant +sbuf+ #x10600000)
(defconstant +htile+ #x10700000)
(defconstant +ps-res+ #x10304000)

(defun vs-triangle-uvz ()
  "the full-screen triangle at depth s0 (VS user data 0); param 0 = ((x + 1) / 2, (y + 1) / 2)"
  (setq *at* +vs+)
  (vop1 1 2 +lit+) (put #x40400000)                     ; v_mov_b32 v2, 3.0
  (vopc #xC2 129 0)                                     ; v_cmp_eq_u32 vcc, 1, v0
  (vop2 0 1 +mone+ 2)                                   ; v_cndmask_b32 v1, -1.0, v2
  (vopc #xC2 130 0)
  (vop2 0 3 +mone+ 2)                                   ; v3 = y
  (vop1 1 4 0) (vop1 1 5 +one+)                         ; v_mov_b32 v4, s0; v5 = 1.0
  (vop2 3 7 +one+ 1) (vop2 8 7 +half+ 7)                ; v7 = (x + 1) * 0.5
  (vop2 3 8 +one+ 3) (vop2 8 8 +half+ 8)                ; v8 = (y + 1) * 0.5
  (exp4 12 1 3 4 5 1)
  (exp4 32 7 8 4 5 0)
  (endpgm))

(defun vop3m (op vdst src0 src1 clamp omod)
  "VOP3a OP with CLAMP and OMOD (1 x2, 2 x4, 3 /2)"
  (declare (type u32 op vdst src0 src1 clamp omod))
  (put (logior (ash #x34 26) (ash op 17) (ash clamp 11) vdst))
  (put (logior src0 (ash src1 9) (ash omod 27))))

(defun ps-omod ()
  (setq *at* +ps-omod+)
  (vop3m 264 2 +half+ +half+ 0 3)                       ; v_mul_f32 v2, 0.5, 0.5 div:2  -> 0.125
  (vop3m 264 3 +half+ +half+ 0 2)                       ; v_mul_f32 v3, 0.5, 0.5 mul:4  -> 1.0
  (vop3m 259 4 +half+ 128 1 1)                          ; v_add_f32 v4, 0.5, 0 clamp mul:2 -> 1.0
  (vop3m 264 5 +mone+ +half+ 1 1)                       ; v_mul_f32 v5, -1.0, 0.5 clamp mul:2 -> 0
  (exp4 0 2 3 4 5 1)
  (endpgm))

(defun ps-texture ()
  (setq *at* +ps-tex+)
  (interp 0 2 0 0 0) (interp 1 2 0 0 1)
  (interp 0 3 0 1 0) (interp 1 3 0 1 1)
  (mimg 32 #xF 4 2 0 8)                                 ; image_sample v[4:7], v[2:3], s[0:7], s[8:11]
  (put #xBF8C0F70)
  (vop1 1 7 +one+)                                      ; alpha 1
  (exp4 0 4 5 6 7 1)
  (endpgm))

(defun ps-colour ()
  "the colour of PS user data s0..s3 (floats)"
  (setq *at* +ps-col+)
  (vop1 1 2 0) (vop1 1 3 1) (vop1 1 4 2) (vop1 1 5 3)
  (exp4 0 2 3 4 5 1)
  (endpgm))

(defun ps-resinfo ()
  "image_get_resinfo v[2:5], level 1, of the T# in s[0:7]; each as a float / 64"
  (setq *at* +ps-res+)
  (vop1 1 6 129)                                        ; v_mov_b32 v6, 1
  (mimg 14 #xF 2 6 0 0)                                 ; image_get_resinfo v[2:5], v6, s[0:7] dmask xyzw
  (put #xBF8C0F70)
  (dotimes (i 4)
    (vop1 6 (+ 2 i) (+ +v+ 2 i))                        ; v_cvt_f32_u32
    (vop2 8 (+ 2 i) +lit+ (+ 2 i)) (put (f32-bits 0.015625)))   ; v_mul_f32 by 1/64
  (exp4 0 2 3 4 5 1)
  (endpgm))

(defun tsharp-2d (address dfmt nfmt w h pitch levels)
  "a 2D T# (linear, levels 0..LEVELS-1) into PS user data s0..s7; a point-sampling S# into s8..s11"
  (declare (type u32 address dfmt nfmt w h pitch levels))
  (sh #x2C0C (ash address -8)) (sh #x2C0D (logior (ash dfmt 20) (ash nfmt 26)))
  (sh #x2C0E (logior (- w 1) (ash (- h 1) 14)))
  (sh #x2C0F (logior 4 (ash 5 3) (ash 6 6) (ash 7 9) (ash (- levels 1) 16) (ash 8 20) (ash 9 28)))
  (sh #x2C10 (ash (- pitch 1) 13)) (sh #x2C11 0) (sh #x2C12 0) (sh #x2C13 0)
  (sh #x2C14 (logior 2 (ash 2 3) (ash 2 6))) (sh #x2C15 0) (sh #x2C16 0) (sh #x2C17 0))

(defun sample-packets ()
  (begin)
  (common +ps-tex+ 0.0)
  (tsharp-2d +zbuf+ 4 7 256 128 256 1)                  ; the depth buffer as 32_FLOAT
  (scissor 0 0 128 128) (draw3)
  (common +ps-res+ 0.0)
  (tsharp-2d +bc1+ 10 0 64 32 64 4)
  (scissor 128 0 256 128) (draw3)
  (finish))

(defun begin () (setq *at* +cb+))
(defun finish () (floor (- *at* +cb+) 4))

(defun common (ps z)
  "programs, target, viewport, full screen scissor; the VS's depth Z"
  (declare (type u32 ps) (type single-float z))
  (sh #x2C48 (ash +vs+ -8)) (sh #x2C49 0)
  (sh #x2C08 (ash ps -8)) (sh #x2C09 0)
  (sh #x2C4C (f32-bits z))
  (ctx #xA318 (ash +rt+ -8)) (ctx #xA319 31) (ctx #xA31A (- (floor (* 256 128) 64) 1))
  (ctx #xA31C (ash #xA 2)) (ctx #xA08E #xF)
  (ctx #xA10F (f32-bits 128.0)) (ctx #xA110 (f32-bits 128.0))
  (ctx #xA111 (f32-bits 64.0)) (ctx #xA112 (f32-bits 64.0))
  (ctx #xA113 (f32-bits 1.0)) (ctx #xA114 0)
  (ctx #xA206 #x43F)                                    ; PA_CL_VTE_CNTL: scales and offsets on
  (ctx #xA00C 0) (ctx #xA00D (logior 256 (ash 128 16)))
  (ctx #xA1B3 2)
  (ucfg #xC242 4))

(defun draw3 () (put (pm4-header #x2D 2)) (put 3) (put 2))

(defun colour (r g b a)
  (declare (type single-float r g b a))
  (sh #x2C0C (f32-bits r)) (sh #x2C0D (f32-bits g)) (sh #x2C0E (f32-bits b)) (sh #x2C0F (f32-bits a)))

(defun scissor (x0 y0 x1 y1)
  (declare (type u32 x0 y0 x1 y1))
  (ctx #xA00C (logior x0 (ash y0 16))) (ctx #xA00D (logior x1 (ash y1 16))))

;;; ---- 2: the tiled BC1 texture -------------------------------------------------------------------------

(defun bc1-offset (bx by pitch)
  "block (BX, BY) of a Thin1DThin 64-bit-element surface PITCH blocks wide (addrlib's
   ComputeSurfaceAddrFromCoordMicroTiled: micro tiles of 8 x 8 elements in rows, 512 bytes each; in
   one, ComputePixelIndexWithinMicroTile's thin order x0 y0 x1 y1 x2 y2)"
  (declare (type u32 bx by pitch))
  (let ((x (logand bx 7)) (y (logand by 7)))
    (+ (* 512 (+ (* (floor by 8) (floor pitch 8)) (floor bx 8)))
       (* 8 (logior (ldb (byte 1 0) x) (ash (ldb (byte 1 0) y) 1) (ash (ldb (byte 1 1) x) 2)
                    (ash (ldb (byte 1 1) y) 3) (ash (ldb (byte 1 2) x) 4) (ash (ldb (byte 1 2) y) 5))))))

(defun bc1-colour (bx by)
  "block (BX, BY)'s colour 0 (5_6_5: R = 2 BX, G = 4 BY, B = 31 on odd checks)"
  (declare (type u32 bx by))
  (logior (ash (* 2 bx) 11) (ash (* 4 by) 5) (if (logbitp 0 (+ bx by)) 31 0)))

(defun bc1-texture ()
  (dotimes (by 16)
    (dotimes (bx 16)
      (let ((at (+ +bc1+ (bc1-offset bx by 16))))
        (mem-write 32 at (bc1-colour bx by) :le)        ; colour 0, colour 1 = 0 (c0 > c1: 4 colours)
        (mem-write 32 (+ at 4) 0 :le)))))                ; every index 0

(defun texture-packets ()
  (begin)
  (common +ps-tex+ 0.0)
  (sh #x2C0C (ash +bc1+ -8)) (sh #x2C0D (ash 35 20))                 ; T#: BC1
  (sh #x2C0E (logior 63 (ash 63 14)))
  (sh #x2C0F (logior 4 (ash 5 3) (ash 6 6) (ash 7 9) (ash 13 20) (ash 9 28)))
  (sh #x2C10 (ash 63 13)) (sh #x2C11 0) (sh #x2C12 0) (sh #x2C13 0)
  (sh #x2C14 (logior 2 (ash 2 3) (ash 2 6))) (sh #x2C15 0) (sh #x2C16 0) (sh #x2C17 0)
  (draw3)
  (finish))

;;; ---- 3: window offset ----------------------------------------------------------------------------------

(defun window-packets ()
  (begin)
  (common +ps-col+ 0.0)
  (colour 0.0 0.0 0.0 1.0) (draw3)                      ; black
  ;; the window scissor (0,0)-(64,32) moved by the window offset (32,16): (32,16)-(96,48)
  (ctx #xA080 (logior 32 (ash 16 16)))
  (ctx #xA081 0) (ctx #xA082 (logior 64 (ash 32 16)))
  (colour 1.0 1.0 1.0 1.0) (draw3)                      ; white
  ;; offset disabled (WINDOW_OFFSET_DISABLE): the generic scissor (160,64)-(192,96) as it is
  (ctx #xA081 #x80000000) (ctx #xA082 #x40004000)
  (ctx #xA090 (logior #x80000000 160 (ash 64 16))) (ctx #xA091 (logior 192 (ash 96 16)))
  (colour 1.0 1.0 0.0 1.0) (draw3)                      ; yellow
  (ctx #xA080 0) (ctx #xA090 #x80000000) (ctx #xA091 #x40004000)
  (finish))

;;; ---- 4: stencil, HTILE --------------------------------------------------------------------------------

(defun depth-buffer (htile)
  (declare (type u32 htile))
  (ctx #xA010 (logior 3 (ash htile 29)))               ; DB_Z_INFO: Z_32_FLOAT, TILE_SURFACE_ENABLE
  (ctx #xA011 1)                                        ; DB_STENCIL_INFO: STENCIL_8
  (ctx #xA012 (ash +zbuf+ -8)) (ctx #xA013 (ash +sbuf+ -8))
  (ctx #xA014 (ash +zbuf+ -8)) (ctx #xA015 (ash +sbuf+ -8))
  (ctx #xA016 (logior 31 (ash 15 11)))                  ; DB_DEPTH_SIZE: 256 x 128
  (ctx #xA005 (ash +htile+ -8))                         ; DB_HTILE_DATA_BASE
  (ctx #xA00B (f32-bits 1.0)) (ctx #xA00A 0))           ; DB_DEPTH_CLEAR, DB_STENCIL_CLEAR

(defun stencil-packets ()
  (begin)
  (common +ps-col+ 0.5)
  (colour 0.0 0.0 0.0 1.0)
  (depth-buffer 0)
  ;; the clear: depth and stencil clear enables, Z and stencil ALWAYS
  (ctx #xA000 3) (ctx #xA200 #x777) (draw3)
  (ctx #xA000 0)
  ;; stencil := 1 on the left half (black again)
  (ctx #xA200 (logior 1 (ash 7 8)))                     ; STENCIL_ENABLE, STENCILFUNC ALWAYS, no Z
  (ctx #xA10B (ash 3 4))                                ; STENCILZPASS REPLACE_TEST
  (ctx #xA10C (logior 1 (ash #xFF 8) (ash #xFF 16)))    ; test value 1, masks
  (scissor 0 0 128 128) (draw3)
  ;; red where stencil = 1
  (scissor 0 0 256 128)
  (ctx #xA200 (logior 1 (ash 2 8))) (ctx #xA10B 0)      ; STENCILFUNC EQUAL, KEEP
  (colour 1.0 0.0 0.0 1.0) (draw3)
  (ctx #xA200 0)
  (finish))

(defun htile-packets-1 ()
  (begin)
  (common +ps-col+ 0.25)
  (depth-buffer 1)
  (ctx #xA200 (logior 2 4 (ash 7 4)))                   ; Z_ENABLE, Z_WRITE, ZFUNC ALWAYS
  (colour 0.0 1.0 0.0 1.0) (draw3)                      ; green at 0.25
  (sh #x2C4C (f32-bits 0.5))
  (ctx #xA200 (logior 2 4 (ash 1 4)))                   ; ZFUNC LESS
  (scissor 128 0 256 128)
  (colour 0.0 0.0 1.0 1.0) (draw3)                      ; blue at 0.5 on the right: fails
  ;; the HTILE cleared: DMA_DATA, the data dword (SRC_SEL 2) to memory (DST_SEL 0), 64 bytes
  (put (pm4-header #x50 6)) (put (ash 2 29)) (put 0) (put 0) (put +htile+) (put 0) (put 64)
  (scissor 0 64 256 128)
  (draw3)                                               ; blue at 0.5 on the bottom: passes
  (ctx #xA200 0) (ctx #xA010 0) (ctx #xA011 0) (ctx #xA014 0) (ctx #xA015 0) (ctx #xA005 0)
  (scissor 0 0 256 128)
  (finish))

(defun report ()
  (count-line "draws" (present:vgx-draws present:*vkgfx*))
  (count-line "skips" (present:vgx-skips present:*vkgfx*))
  (count-line "why" (present:vgx-why present:*vkgfx*))
  (count-line "failed op" (present:vgx-failed-op present:*vkgfx*)))

(defun flip-shot (name)
  (display-flip 0 1)
  (count-line "shown" *dsp-shown*)
  (present:host-vkp-dump name))

(define-entry main "main" ()
  (vs-triangle-uvz) (ps-omod) (ps-texture) (ps-colour) (ps-resinfo) (bc1-texture)
  (if (/= (present:present-open 256 128 2) 0)
      (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
      (progn
        (display-register 0 +rt+ #x80002200 1 256 128 256)
        ;; 1
        (count-line "submit" (gpu-submit +cb+ (progn (begin) (common +ps-omod+ 0.0) (draw3) (finish))))
        (report)
        (flip-shot "state-1.ppm")
        (show "omod (0.125 1 1 0) (100,50)" (present:host-vkp-pixel 100 50))
        ;; 2: pixel (px, py) samples texel (px / 4, py / 2): block (px / 16, py / 8)
        (count-line "submit" (gpu-submit +cb+ (texture-packets)))
        (report)
        (flip-shot "state-2.ppm")
        (show "block (0,0) at (8,4)" (present:host-vkp-pixel 8 4))
        (show "block (1,7) at (24,60)" (present:host-vkp-pixel 24 60))
        (show "block (7,0) at (120,4)" (present:host-vkp-pixel 120 4))
        (show "block (8,8) at (136,68)" (present:host-vkp-pixel 136 68))
        (show "block (12,13) at (200,108)" (present:host-vkp-pixel 200 108))
        (show "block (15,15) at (250,126)" (present:host-vkp-pixel 250 126))
        ;; 3
        (count-line "submit" (gpu-submit +cb+ (window-packets)))
        (report)
        (flip-shot "state-3.ppm")
        (show "white (40,20)" (present:host-vkp-pixel 40 20))
        (show "white (94,46)" (present:host-vkp-pixel 94 46))
        (show "black (20,20)" (present:host-vkp-pixel 20 20))
        (show "black (100,40)" (present:host-vkp-pixel 100 40))
        (show "black (40,50)" (present:host-vkp-pixel 40 50))
        (show "yellow (170,80)" (present:host-vkp-pixel 170 80))
        (show "black (150,80)" (present:host-vkp-pixel 150 80))
        ;; 4
        (count-line "submit" (gpu-submit +cb+ (stencil-packets)))
        (report)
        (flip-shot "state-4.ppm")
        (show "red, stencil 1 (60,60)" (present:host-vkp-pixel 60 60))
        (show "black, stencil 0 (200,60)" (present:host-vkp-pixel 200 60))
        (count-line "submit" (gpu-submit +cb+ (htile-packets-1)))
        (report)
        (flip-shot "state-5.ppm")
        (show "green, z failed (200,30)" (present:host-vkp-pixel 200 30))
        (show "green (60,30)" (present:host-vkp-pixel 60 30))
        (show "blue, fast cleared (60,100)" (present:host-vkp-pixel 60 100))
        (show "blue, fast cleared (200,100)" (present:host-vkp-pixel 200 100))
        ;; 5
        (count-line "submit" (gpu-submit +cb+ (sample-packets)))
        (report)
        (flip-shot "state-6.ppm")
        (show "depth 1 (60,30)" (present:host-vkp-pixel 60 30))
        (show "depth 0.5 (60,100)" (present:host-vkp-pixel 60 100))
        (show "resinfo (0.5 0.25 1/64 1/16) (200,60)" (present:host-vkp-pixel 200 60))
        (present:present-close))))
