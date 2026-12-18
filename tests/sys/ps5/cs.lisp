;;;; cs.lisp - the PS5's GPU running compute programs in submission order (src/isel/rdnavk.lisp's dispatches).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One command buffer, run by the PS5's command processor (src/sys/ps5/gpu.lisp):
;;;;   1. DISPATCH_DIRECT of 2 workgroups of 64 invocations in wave32 (the initiator's CS_W32_EN [15]): each
;;;;      stores 3 i + 7 to buffer A's dword i (buffer_store_dword, idxen, the V# in s[0:3]), i = v0 + 64 gx
;;;;      (the workgroup id x in s4, after the 4 user SGPRs: TGID_X_EN)
;;;;   2. DISPATCH_DIRECT of the same 2 x 64 in wave64: each loads A's dword i (buffer_load_dword, its V# in
;;;;      s[0:3]) and stores it + 1 to buffer B's dword i (the V# in s[4:7]): it sees what the first stored,
;;;;      so it runs after it, the first's stores in guest memory before it
;;;;   3. DISPATCH_DIRECT of 1 workgroup of 64 in wave32: v_cmpx_gt_u32 (48 > v0), then v_cmpx_lt_u32 (16 < v0)
;;;;      write EXEC alone ([RDNA1ISA] 6.2.2), the second where the first left the lane on: lanes 17..47
;;;;      store v0 + 64 to buffer C's dword v0, the others leave it
;;;;   4. DISPATCH_DIRECT of 1 workgroup of 64: buffer_store_format_xy of (v0, v0 + 64) to buffer D, its V#
;;;;      8_8 UINT (FORMAT 18, [MESARSRC]'s GFX10_FORMAT) of stride 2: two lanes' halves in each dword
;;;;   5. DISPATCH_DIRECT of 1 workgroup of 64: buffer_load_format_xy of D as the same 8_8 UINT, the two
;;;;      components stored to buffer E's dwords v0 and 64 + v0: a byte of another lane's dword each
;;;;   6. DISPATCH_DIRECT of 2 x 2 workgroups of 8 x 8: image_store to a 16 x 16 RGBA16F linear storage
;;;;      image (T# in s[0:7]) with (x / 16, y / 16, (gx + 2 gy) / 4, 1)
;;;;   7. DISPATCH_DIRECT of 1 workgroup of 64: image_load from that image using RDNA NSA (non-sequential
;;;;      coordinates [v2, v5]) and buffer_store_dword of R, G and B into buffer F
;;;;   8. DISPATCH_DIRECT of 1 workgroup of 16: image_store to a 16 x 1 1D RGBA8_UNORM linear storage
;;;;      image (T# in s[0:7]), then a second dispatch reading it back via image_load into buffer G
;;;;   9. WRITE_DATA of a label (#x600DF00D) to memory: the CPU sees it with B, C, D, E, F and G written
;;;; The programs are RDNA's encodings (src/isa/rdna/encode.lisp, from the opcode tables); the registers
;;;; COMPUTE_* by Mesa's gfx103.json [MESAREGS]; the V#'s words by gfx10-rsrc.json [MESARSRC] (BASE_ADDRESS
;;;; word 0, STRIDE word 1 [29:16], NUM_RECORDS word 2, DST_SEL word 3). Each buffer starts #xDEAD0000 + i.

(in-package :sys.ps5)

(defconstant +a+ #x10500000)            ; 128 dwords
(defconstant +b+ #x10500400)            ; 128 dwords
(defconstant +label+ #x10500800)
(defconstant +c+ #x10500C00)            ; 64 dwords
(defconstant +cs3+ #x10302000)
(defconstant +d+ #x10500D00)            ; 32 dwords
(defconstant +cs4+ #x10303000)
(defconstant +e+ #x10501000)            ; 128 dwords
(defconstant +f+ #x10502000)            ; 192 dwords (64 x R, G, B from RGBA16F storage image)
(defconstant +g+ #x10503000)            ; 64 dwords (16 x R, G, B, A from RGBA8_UNORM 1D storage image)
(defconstant +img1+ #x10600000)         ; 16 x 16 RGBA16F linear
(defconstant +img2+ #x10604000)         ; 16 x 1 RGBA8_UNORM linear (1D)
(defconstant +cs5+ #x10304000)
(defconstant +cs6+ #x10305000)
(defconstant +cs7+ #x10306000)
(defconstant +cs8+ #x10307000)
(defconstant +cs9+ #x10308000)
(defconstant +cs1+ #x10300000)
(defconstant +cs2+ #x10301000)
(defconstant +cb+ #x10200000)

(declaim (type u32 *at*))
(defparameter *at* 0)
(defun put (w) (declare (type u32 w)) (mem-write 32 *at* w :le) (setq *at* (+ *at* 4)) nil)

(defmacro rd (name &rest fields)
  "the RDNA instruction NAME with FIELDS (numbers, or constants of ISA.RDNA) at *AT*"
  (multiple-value-bind (w n)
      (apply #'isa.rdna::rdna-encode name
             (mapcar (lambda (f) (if (and (symbolp f) (not (keywordp f))) (symbol-value f) f)) fields))
    `(progn ,@(loop for i below n collect `(put ,(ldb (byte 32 (* 32 i)) w))))))

(defun sh (r v)
  "SET_SH_REG of one register R (its dword index, from #x2C00)"
  (declare (type u32 r v))
  (put (pm4-header #x76 2)) (put (- r #x2C00)) (put v))

(defun vsharp (reg base &optional (records 128))
  "the V# of RECORDS dwords at BASE (stride 4) into the 4 registers from REG"
  (declare (type u32 reg base records))
  (sh reg base) (sh (+ reg 1) (ash 4 16)) (sh (+ reg 2) records)
  (sh (+ reg 3) (logior 4 (ash 5 3) (ash 6 6) (ash 7 9))))

(defun tsharp (reg base fmt width height ty)
  "the gfx10 linear T# at BASE of GFX10_FORMAT FMT, WIDTH x HEIGHT, TYPE TY (8 1D, 9 2D) into 8 registers from REG"
  (declare (type u32 reg base fmt width height ty))
  (let ((w1 (- width 1)) (h1 (- height 1)))
    (declare (type u32 w1 h1))
    (sh reg (ash base -8))
    (sh (+ reg 1) (logior (ash fmt 20) (ash (logand w1 3) 30)))
    (sh (+ reg 2) (logior (ash w1 -2) (ash h1 14)))
    (sh (+ reg 3) (logior 4 (ash 5 3) (ash 6 6) (ash 7 9) (ash ty 28)))
    (sh (+ reg 4) 0) (sh (+ reg 5) 0) (sh (+ reg 6) 0) (sh (+ reg 7) 0)))

(defun cs-store ()
  (setq *at* +cs1+)
  (rd s_lshl_b32 :sdst 5 :ssrc0 4 :ssrc1 134)                 ; s5 = gx << 6
  (rd v_add_nc_u32 :vdst 1 :src0 5 :vsrc1 0)                  ; v1 = i
  (rd v_mul_u32_u24 :vdst 2 :src0 131 :vsrc1 1)               ; v2 = 3 i
  (rd v_add_nc_u32 :vdst 2 :src0 135 :vsrc1 2)                ; v2 = 3 i + 7
  (rd buffer_store_dword :vdata 2 :vaddr 1 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd s_endpgm))

(defun cs-copy ()
  (setq *at* +cs2+)
  (rd s_lshl_b32 :sdst 9 :ssrc0 8 :ssrc1 134)                 ; s9 = gx << 6 (8 user SGPRs)
  (rd v_add_nc_u32 :vdst 1 :src0 9 :vsrc1 0)
  (rd buffer_load_dword :vdata 2 :vaddr 1 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd s_waitcnt :simm16 0)
  (rd v_add_nc_u32 :vdst 2 :src0 129 :vsrc1 2)                ; + 1
  (rd buffer_store_dword :vdata 2 :vaddr 1 :srsrc 1 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd s_endpgm))

(defun cs-cmpx ()
  (setq *at* +cs3+)
  (rd v_cmpx_gt_u32 :src0 176 :vsrc1 0)                       ; EXEC = 48 > v0
  (rd v_cmpx_lt_u32 :src0 144 :vsrc1 0)                       ; EXEC = 16 < v0, where it was on
  (rd v_add_nc_u32 :vdst 2 :src0 192 :vsrc1 0)                ; v2 = v0 + 64
  (rd buffer_store_dword :vdata 2 :vaddr 0 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd s_endpgm))

(defun cs-format ()
  (setq *at* +cs4+)
  (rd v_add_nc_u32 :vdst 2 :src0 128 :vsrc1 0)                ; v2 = v0
  (rd v_add_nc_u32 :vdst 3 :src0 192 :vsrc1 0)                ; v3 = v0 + 64
  (rd buffer_store_format_xy :vdata 2 :vaddr 0 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd s_endpgm))

(defun cs-format-load ()
  (setq *at* +cs5+)
  (rd buffer_load_format_xy :vdata 2 :vaddr 0 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd v_add_nc_u32 :vdst 1 :src0 192 :vsrc1 0)                ; v1 = v0 + 64
  (rd buffer_store_dword :vdata 2 :vaddr 0 :srsrc 1 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd buffer_store_dword :vdata 3 :vaddr 1 :srsrc 1 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd s_endpgm))

(defun cs-img-store ()
  (setq *at* +cs6+)
  (rd s_lshl_b32 :sdst 10 :ssrc0 8 :ssrc1 131)                ; s10 = gx << 3
  (rd s_lshl_b32 :sdst 11 :ssrc0 9 :ssrc1 131)                ; s11 = gy << 3
  (rd v_add_nc_u32 :vdst 2 :src0 10 :vsrc1 0)                 ; v2 = x = v0 + 8 gx
  (rd v_add_nc_u32 :vdst 3 :src0 11 :vsrc1 1)                 ; v3 = y = v1 + 8 gy
  (rd v_cvt_f32_u32 :vdst 4 :src0 258)                        ; v4 = float(x)
  (rd v_mul_f32 :vdst 4 :src0 255 :vsrc1 4) (put #x3D800000)  ; v4 = x * 0.0625
  (rd v_cvt_f32_u32 :vdst 5 :src0 259)                        ; v5 = float(y)
  (rd v_mul_f32 :vdst 5 :src0 255 :vsrc1 5) (put #x3D800000)  ; v5 = y * 0.0625
  (rd s_lshl_b32 :sdst 12 :ssrc0 9 :ssrc1 129)                ; s12 = 2 gy
  (rd s_add_u32 :sdst 12 :ssrc0 12 :ssrc1 8)                  ; s12 = gx + 2 gy
  (rd v_cvt_f32_u32 :vdst 6 :src0 12)                         ; v6 = float(gx + 2 gy)
  (rd v_mul_f32 :vdst 6 :src0 255 :vsrc1 6) (put #x3E800000)  ; v6 = (gx + 2 gy) * 0.25
  (rd v_mov_b32 :vdst 7 :src0 242)                            ; v7 = 1.0
  (rd image_store :dmask #xF :dim 1 :nsa 0 :vaddr 2 :vdata 4 :srsrc 0)
  (rd s_endpgm))

(defun cs-img-load-nsa ()
  (setq *at* +cs7+)
  (rd v_and_b32 :vdst 2 :src0 143 :vsrc1 0)                   ; v2 = v0 & 15 (x)
  (rd v_lshrrev_b32 :vdst 5 :src0 132 :vsrc1 0)               ; v5 = v0 >> 4 (y, non-sequential for NSA)
  (rd image_load :dmask #xF :dim 1 :nsa 1 :vaddr 2 :vdata 8 :srsrc 1) (put 5)
  (rd s_waitcnt :simm16 0)
  (rd buffer_store_dword :vdata 8 :vaddr 0 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd v_add_nc_u32 :vdst 1 :src0 192 :vsrc1 0)                ; v1 = v0 + 64
  (rd buffer_store_dword :vdata 9 :vaddr 1 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd v_add_nc_u32 :vdst 1 :src0 192 :vsrc1 1)                ; v1 = v0 + 128
  (rd buffer_store_dword :vdata 10 :vaddr 1 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd s_endpgm))

(defun cs-img-rgba8-store ()
  (setq *at* +cs8+)
  (rd v_mov_b32 :vdst 4 :src0 242)                            ; v4 = 1.0
  (rd v_mov_b32 :vdst 5 :src0 128)                            ; v5 = 0.0
  (rd v_mov_b32 :vdst 6 :src0 242)                            ; v6 = 1.0
  (rd v_mov_b32 :vdst 7 :src0 242)                            ; v7 = 1.0
  (rd image_store :dmask #xF :dim 0 :nsa 0 :vaddr 0 :vdata 4 :srsrc 0)
  (rd s_endpgm))

(defun cs-img-rgba8-load ()
  (setq *at* +cs9+)
  (rd image_load :dmask #xF :dim 0 :nsa 0 :vaddr 0 :vdata 8 :srsrc 1)
  (rd s_waitcnt :simm16 0)
  (rd buffer_store_dword :vdata 8 :vaddr 0 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd v_add_nc_u32 :vdst 1 :src0 144 :vsrc1 0)                ; v1 = v0 + 16
  (rd buffer_store_dword :vdata 9 :vaddr 1 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd v_add_nc_u32 :vdst 1 :src0 144 :vsrc1 1)                ; v1 = v0 + 32
  (rd buffer_store_dword :vdata 10 :vaddr 1 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd v_add_nc_u32 :vdst 1 :src0 144 :vsrc1 1)                ; v1 = v0 + 48
  (rd buffer_store_dword :vdata 11 :vaddr 1 :srsrc 0 :idxen 1 :soffset isa.rdna::+src-null+)
  (rd s_endpgm))

(defun packets ()
  (setq *at* +cb+)
  ;; 1: wave32, 4 user SGPRs, TGID_X_EN
  (sh #x2E0C (ash +cs1+ -8)) (sh #x2E0D 0)
  (sh #x2E07 64) (sh #x2E08 1) (sh #x2E09 1)
  (sh #x2E13 (logior (ash 4 1) (ash 1 7)))
  (vsharp #x2E40 +a+)
  (put (pm4-header #x15 4)) (put 2) (put 1) (put 1) (put (logior #x8000 #x41))
  ;; 2: wave64, 8 user SGPRs, TGID_X_EN
  (sh #x2E0C (ash +cs2+ -8))
  (sh #x2E13 (logior (ash 8 1) (ash 1 7)))
  (vsharp #x2E40 +a+) (vsharp #x2E44 +b+)
  (put (pm4-header #x15 4)) (put 2) (put 1) (put 1) (put #x41)
  ;; 3: wave32, 4 user SGPRs, one workgroup
  (sh #x2E0C (ash +cs3+ -8))
  (sh #x2E13 (ash 4 1))
  (vsharp #x2E40 +c+)
  (put (pm4-header #x15 4)) (put 1) (put 1) (put 1) (put (logior #x8000 #x41))
  ;; 4: 8_8 UINT, stride 2, 64 records
  (sh #x2E0C (ash +cs4+ -8))
  (sh #x2E40 +d+) (sh #x2E41 (ash 2 16)) (sh #x2E42 64)
  (sh #x2E43 (logior 4 (ash 5 3) (ash 6 6) (ash 7 9) (ash 18 12)))
  (put (pm4-header #x15 4)) (put 1) (put 1) (put 1) (put #x41)
  ;; 5: D's V# as 4's, E's after it
  (sh #x2E0C (ash +cs5+ -8))
  (sh #x2E13 (ash 8 1))
  (vsharp #x2E44 +e+)
  (put (pm4-header #x15 4)) (put 1) (put 1) (put 1) (put #x41)
  ;; 6: 2 x 2 workgroups of 8 x 8, image_store to 16 x 16 RGBA16F (GFX10_FORMAT 71) linear
  (sh #x2E0C (ash +cs6+ -8))
  (sh #x2E07 8) (sh #x2E08 8) (sh #x2E09 1)
  (sh #x2E13 (logior (ash 8 1) (ash 1 7) (ash 1 8) (ash 1 11)))
  (tsharp #x2E40 +img1+ 71 16 16 9)
  (put (pm4-header #x15 4)) (put 2) (put 2) (put 1) (put #x41)
  ;; 7: 1 workgroup of 64, NSA image_load of +img1+ into +f+
  (sh #x2E0C (ash +cs7+ -8))
  (sh #x2E07 64) (sh #x2E08 1) (sh #x2E09 1)
  (sh #x2E13 (ash 12 1))
  (vsharp #x2E40 +f+ 192)
  (tsharp #x2E44 +img1+ 71 16 16 9)
  (put (pm4-header #x15 4)) (put 1) (put 1) (put 1) (put #x41)
  ;; 8: 1 workgroup of 16, 1D RGBA8_UNORM (GFX10_FORMAT 56, type 8) image_store + image_load into +g+
  (sh #x2E0C (ash +cs8+ -8))
  (sh #x2E07 16) (sh #x2E08 1) (sh #x2E09 1)
  (sh #x2E13 (ash 8 1))
  (tsharp #x2E40 +img2+ 56 16 1 8)
  (put (pm4-header #x15 4)) (put 1) (put 1) (put 1) (put #x41)
  (sh #x2E0C (ash +cs9+ -8))
  (sh #x2E13 (ash 12 1))
  (vsharp #x2E40 +g+ 64)
  (tsharp #x2E44 +img2+ 56 16 1 8)
  (put (pm4-header #x15 4)) (put 1) (put 1) (put 1) (put #x41)
  ;; 9: the label, WRITE_DATA to memory (DST_SEL 5)
  (put (pm4-header #x37 4)) (put (ash 5 8)) (put +label+) (put 0) (put #x600DF00D)
  (floor (- *at* +cb+) 4))

(defun count-line (label x)
  (declare (type u64 x))
  (host-write-string label) (host-write-string " ") (host-write-udec x) (host-newline))

(defun show-dword (what base i)
  (declare (type u32 base i))
  (host-write-string what) (host-write-string " ") (host-write-udec i) (host-write-string " ")
  (host-write-hex (mem-read 32 (+ base (* 4 i)) :le) 8) (host-newline))

(define-entry main "main" ()
  (cs-store) (cs-copy) (cs-cmpx) (cs-format) (cs-format-load)
  (cs-img-store) (cs-img-load-nsa) (cs-img-rgba8-store) (cs-img-rgba8-load)
  (dotimes (i 128)
    (mem-write 32 (+ +a+ (* 4 i)) (logior #xDEAD0000 i) :le)
    (mem-write 32 (+ +b+ (* 4 i)) (logior #xDEAD0000 i) :le))
  (dotimes (i 64) (mem-write 32 (+ +c+ (* 4 i)) (logior #xDEAD0000 i) :le))
  (dotimes (i 32) (mem-write 32 (+ +d+ (* 4 i)) #xDEADDEAD :le))
  (dotimes (i 128) (mem-write 32 (+ +e+ (* 4 i)) (logior #xDEAD0000 i) :le))
  (dotimes (i 192) (mem-write 32 (+ +f+ (* 4 i)) (logior #xDEAD0000 i) :le))
  (dotimes (i 64) (mem-write 32 (+ +g+ (* 4 i)) (logior #xDEAD0000 i) :le))
  (mem-write 32 +label+ 0 :le)
  (if (/= (present:present-open 64 64 2) 0)
      (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
      (progn
        (count-line "submit" (gpu-submit +cb+ (packets)))
        (count-line "dispatches" (present:vgx-dispatches present:*vkgfx*))
        (count-line "wave32" (present:vgx-dispatch-aux present:*vkgfx*))
        (count-line "dispatch skips" (present:vgx-dispatch-skips present:*vkgfx*))
        (count-line "why" (present:vgx-dispatch-why present:*vkgfx*))
        (count-line "failed op" (present:vgx-failed-op present:*vkgfx*))
        (show-dword "a" +a+ 0) (show-dword "a" +a+ 1) (show-dword "a" +a+ 63) (show-dword "a" +a+ 64)
        (show-dword "a" +a+ 127)
        (show-dword "b" +b+ 0) (show-dword "b" +b+ 1) (show-dword "b" +b+ 63) (show-dword "b" +b+ 64)
        (show-dword "b" +b+ 127)
        (show-dword "c" +c+ 0) (show-dword "c" +c+ 16) (show-dword "c" +c+ 17) (show-dword "c" +c+ 47)
        (show-dword "c" +c+ 48) (show-dword "c" +c+ 63)
        (show-dword "d" +d+ 0) (show-dword "d" +d+ 1) (show-dword "d" +d+ 31)
        (show-dword "e" +e+ 0) (show-dword "e" +e+ 1) (show-dword "e" +e+ 63) (show-dword "e" +e+ 64)
        (show-dword "e" +e+ 127)
        ;; f: RGBA16F 2D storage image read back via NSA (R: 0..63, G: 64..127, B: 128..191)
        (show-dword "f" +f+ 0) (show-dword "f" +f+ 5) (show-dword "f" +f+ 28) (show-dword "f" +f+ 63)
        (show-dword "f" +f+ 64) (show-dword "f" +f+ 92) (show-dword "f" +f+ 127)
        (show-dword "f" +f+ 128) (show-dword "f" +f+ 156) (show-dword "f" +f+ 191)
        ;; g: RGBA8_UNORM 1D storage image read back (R: 0..15, G: 16..31, B: 32..47, A: 48..63)
        (show-dword "g" +g+ 0) (show-dword "g" +g+ 16) (show-dword "g" +g+ 32) (show-dword "g" +g+ 63)
        (show-dword "label" +label+ 0)
        (present:present-close))))
