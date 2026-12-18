;; The PS4's GPU running compute programs (src/isel/pm4vkwg.lisp, amdspvt.lisp's compute stage):
;;   1. DISPATCH_DIRECT of 2 x 2 workgroups of 8 x 8 invocations: each stores the texel (x, y) of a
;;      16 x 16 RGBA16F linear image (image_store, its T# in s[0:7]) = (x / 16, y / 16, (gx + 2 gy) / 4,
;;      1), x = v0 + 8 gx, y = v1 + 8 gy (v_sad_u32 with 0: the workgroup ids in s8, s9 shifted)
;;   2. that image sampled full-screen by a draw (image_sample, as tex.lisp): pixels printed
;;   3. DISPATCH_INDIRECT (SET_BASE's address + offset: 1 x 1 x 1) of 64 invocations: each writes 3 v0
;;      to LDS dword v0 (ds_write_b32), s_barrier, reads dword 63 - v0 (ds_read_b32) and stores it to
;;      buffer dword v0 (buffer_store_dword, the V# in s[0:3]); the lanes v0 < 32 (v_cmp_gt_u32,
;;      s_and_saveexec_b64, s_cbranch_execz) also load the red of texel (v0 & 15, v0 >> 4) of the
;;      image (image_load, its T# in s[4:11]) and store it to dword 64 + v0. The buffer is read back
;;      from guest memory: the stores are copied there after the dispatch.
;; Registers: COMPUTE_PGM_RSRC2 and the others as [AMDCI] and shadPS4's regs_shader.h ComputeProgram;
;; encodings asm.lisp and [AMDCI] 13 (DS, MUBUF, MIMG). Frame: cs.ppm.

(in-package :sys.ps4)

(defconstant +rt+ #x10000000)
(defconstant +img+ #x10400000)          ; 16 x 16 RGBA16F, linear
(defconstant +buf+ #x10500000)          ; 128 dwords
(defconstant +args+ #x10500400)         ; DISPATCH_INDIRECT's x y z
(defconstant +cs1+ #x10300000)
(defconstant +cs2+ #x10301000)
(defconstant +vs+ #x10302000)
(defconstant +ps+ #x10303000)
(defconstant +cb+ #x10200000)

(defun ds (op vdst addr d0 off)
  "ds_* OP: VDST, ADDR, DATA0, a 16-bit OFFSET"
  (declare (type u32 op vdst addr d0 off))
  (put (logior (ash 54 26) (ash op 18) off))
  (put (logior addr (ash d0 8) (ash vdst 24))))
(defun store-dword (vdata vindex srsrc offset)
  "buffer_store_dword VDATA, VINDEX (idxen), s[SRSRC..], OFFSET (soffset 0)"
  (declare (type u32 vdata vindex srsrc offset))
  (put (logior (ash 56 26) (ash 28 18) (ash 1 13) offset))
  (put (logior vindex (ash vdata 8) (ash (floor srsrc 4) 16) (ash 128 24))))

(defun cs-store ()
  (setq *at* +cs1+)
  (sop2 30 10 8 131) (sop2 30 11 9 131)                 ; s10 = gx << 3, s11 = gy << 3
  (vop3 349 2 256 +zero+ 10)                            ; v_sad_u32 v2, v0, 0, s10: x
  (vop3 349 3 257 +zero+ 11)                            ; y
  (vop1 6 4 258) (vop2 8 4 +lit+ 4) (put #x3D800000)    ; v4 = x * 0.0625
  (vop1 6 5 259) (vop2 8 5 +lit+ 5) (put #x3D800000)    ; v5 = y * 0.0625
  (sop2 30 12 9 129) (sop2 0 12 12 8)                   ; s12 = 2 gy + gx
  (vop1 6 6 12) (vop2 8 6 +lit+ 6) (put #x3E800000)     ; v6 = s12 * 0.25
  (vop1 1 7 +one+)
  (mimg 8 #xF 4 2 0 0)                                  ; image_store v[4:7], v[2:3], s[0:7]
  (endpgm))

(defun cs-lds ()
  (setq *at* +cs2+)
  (vop2 26 1 130 0)                                     ; v1 = v0 << 2
  (vop2 11 2 131 0)                                     ; v2 = 3 v0
  (ds 13 0 1 2 0)                                       ; ds_write_b32 v1, v2
  (sopp 12 0) (sopp 10 0)                               ; s_waitcnt, s_barrier
  (vop2 38 3 191 0)                                     ; v3 = 63 - v0
  (vop2 26 3 130 3)
  (ds 54 5 3 0 0)                                       ; ds_read_b32 v5, v3
  (sopp 12 0)
  (store-dword 5 0 0 0)
  (vopc 196 160 0)                                      ; v_cmp_gt_u32 vcc, 32, v0
  (sop1 36 12 +vcc+)                                    ; s_and_saveexec_b64 s[12:13], vcc
  (let ((skip (label)))
    (gcn-branch-to 8 0)                                     ; s_cbranch_execz (fixed below)
    (vop2 27 6 143 0)                                   ; v6 = v0 & 15
    (vop2 22 7 132 0)                                   ; v7 = v0 >> 4
    (mimg 0 1 8 6 4 0)                                  ; image_load v8, v[6:7], s[4:11] dmask r
    (sopp 12 0)
    (store-dword 8 0 0 256)
    (branch-fix skip (label)))
  (endpgm))

(defun vs-triangle-uv ()
  (setq *at* +vs+)
  (vop1 1 2 +lit+) (put #x40400000)
  (vopc #xC2 129 0) (vop2 0 1 +mone+ 2)
  (vopc #xC2 130 0) (vop2 0 3 +mone+ 2)
  (vop1 1 4 +zero+) (vop1 1 5 +one+)
  (vop2 3 7 +one+ 1) (vop2 8 7 +half+ 7)
  (vop2 3 8 +one+ 3) (vop2 8 8 +half+ 8)
  (exp4 12 1 3 4 5 1) (exp4 32 7 8 4 5 0)
  (endpgm))

(defun ps-texture ()
  (setq *at* +ps+)
  (interp 0 2 0 0 0) (interp 1 2 0 0 1) (interp 0 3 0 1 0) (interp 1 3 0 1 1)
  (mimg 32 #xF 4 2 0 8) (put #xBF8C0F70)
  (exp4 0 4 5 6 7 1)
  (endpgm))

(defun image-tsharp (reg)
  "the image's T# into 8 SH registers from REG"
  (declare (type u32 reg))
  (sh reg (ash +img+ -8)) (sh (+ reg 1) (logior (ash 12 20) (ash 7 26)))
  (sh (+ reg 2) (logior 15 (ash 15 14)))
  (sh (+ reg 3) (logior 4 (ash 5 3) (ash 6 6) (ash 7 9) (ash 8 20) (ash 9 28)))
  (sh (+ reg 4) (ash 15 13)) (sh (+ reg 5) 0) (sh (+ reg 6) 0) (sh (+ reg 7) 0))

(defun dispatch-store-packets ()
  (setq *at* +cb+)
  (sh #x2E0C (ash +cs1+ -8)) (sh #x2E0D 0)
  (sh #x2E07 8) (sh #x2E08 8) (sh #x2E09 1)
  (sh #x2E13 (logior (ash 8 1) (ash 1 7) (ash 1 8) (ash 1 11)))     ; 8 user SGPRs, TGID_X/Y, TIDIG 1
  (image-tsharp #x2E40)
  (put (pm4-header #x15 4)) (put 2) (put 2) (put 1) (put 1)
  (floor (- *at* +cb+) 4))

(defun draw-packets ()
  (setq *at* +cb+)
  (sh #x2C48 (ash +vs+ -8)) (sh #x2C49 0)
  (sh #x2C08 (ash +ps+ -8)) (sh #x2C09 0)
  (image-tsharp #x2C0C)
  (sh #x2C14 (logior 2 (ash 2 3) (ash 2 6))) (sh #x2C15 0) (sh #x2C16 0) (sh #x2C17 0)
  (ctx #xA318 (ash +rt+ -8)) (ctx #xA319 31) (ctx #xA31A (- (floor (* 256 128) 64) 1))
  (ctx #xA31C (ash #xA 2)) (ctx #xA08E #xF)
  (ctx #xA10F (f32-bits 128.0)) (ctx #xA110 (f32-bits 128.0))
  (ctx #xA206 #x43F)                                    ; PA_CL_VTE_CNTL: viewport scales, offsets on
  (ctx #xA111 (f32-bits 64.0)) (ctx #xA112 (f32-bits 64.0))
  (ctx #xA113 (f32-bits 1.0)) (ctx #xA114 0)
  (ctx #xA00C 0) (ctx #xA00D (logior 256 (ash 128 16)))
  (ctx #xA1B3 2)
  (ucfg #xC242 4)
  (put (pm4-header #x2D 2)) (put 3) (put 2)
  (floor (- *at* +cb+) 4))

(defun dispatch-lds-packets ()
  (setq *at* +cb+)
  (sh #x2E0C (ash +cs2+ -8)) (sh #x2E0D 0)
  (sh #x2E07 64) (sh #x2E08 1) (sh #x2E09 1)
  (sh #x2E13 (logior (ash 12 1) (ash 1 15)))                        ; 12 user SGPRs, LDS 128 dwords
  (sh #x2E40 +buf+) (sh #x2E41 (ash 4 16)) (sh #x2E42 128) (sh #x2E43 (logior (ash 4 15) (ash 4 12)))
  (image-tsharp #x2E44)
  (put (pm4-header #x11 3)) (put 1) (put (- +args+ 8)) (put 0)     ; SET_BASE 1
  (put (pm4-header #x16 2)) (put 8) (put 1)                        ; DISPATCH_INDIRECT at base + 8
  (floor (- *at* +cb+) 4))

(defun show-buf (i)
  (declare (type u32 i))
  (host-write-string "buf ") (host-write-udec i) (host-write-string " ")
  (host-write-hex (mem-read 32 (+ +buf+ (* 4 i)) :le) 8) (host-newline))

(defun report ()
  (count-line "dispatches" (present:vgx-dispatches present:*vkgfx*))
  (count-line "dispatch skips" (present:vgx-dispatch-skips present:*vkgfx*))
  (count-line "why" (present:vgx-dispatch-why present:*vkgfx*))
  (count-line "failed op" (present:vgx-failed-op present:*vkgfx*))
  (count-line "draws" (present:vgx-draws present:*vkgfx*))
  (count-line "skips" (present:vgx-skips present:*vkgfx*)))

(define-entry main "main" ()
  (cs-store) (cs-lds) (vs-triangle-uv) (ps-texture)
  (dotimes (i 128) (mem-write 32 (+ +buf+ (* 4 i)) (logior #xDEAD0000 i) :le))
  (mem-write 32 +args+ 1 :le) (mem-write 32 (+ +args+ 4) 1 :le) (mem-write 32 (+ +args+ 8) 1 :le)
  (if (/= (present:present-open 256 128 2) 0)
      (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
      (progn
        (display-register 0 +rt+ #x80002200 1 256 128 256)
        (count-line "submit" (gpu-submit +cb+ (dispatch-store-packets)))
        (count-line "submit" (gpu-submit +cb+ (draw-packets)))
        (count-line "submit" (gpu-submit +cb+ (dispatch-lds-packets)))
        (report)
        (display-flip 0 1)
        (count-line "shown" *dsp-shown*)
        ;; pixel (px, py) samples texel (px / 16, py / 8)
        (show "texel (0,0) at (4,2)" (present:host-vkp-pixel 4 2))
        (show "texel (5,3) at (84,26)" (present:host-vkp-pixel 84 26))
        (show "texel (12,2) at (196,20)" (present:host-vkp-pixel 196 20))
        (show "texel (3,12) at (52,100)" (present:host-vkp-pixel 52 100))
        (show "texel (15,15) at (250,126)" (present:host-vkp-pixel 250 126))
        (show-buf 0) (show-buf 1) (show-buf 31) (show-buf 62) (show-buf 63)
        (show-buf 64) (show-buf 69) (show-buf 95) (show-buf 96) (show-buf 127)
        (present:host-vkp-dump "cs.ppm")
        (present:present-close))))
