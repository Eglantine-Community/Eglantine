;;;; raster.lisp - the reference Voodoo: triangles, fills and memory writes, from the equations.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A Voodoo that rasterizes into VD-FB, written from [SST1] (and [V2SPEC] for the Voodoo2's
;;;; bits); where the specification is terse, from [MAME]'s facts (refs.md), each marked.
;;;;
;;;; Coverage ([SST1] 5.3, 9): vertices in 12.4; a pixel is drawn when its centre (x + 1/2,
;;;; y + 1/2) is inside, a centre on a left or top edge inside, on a right or bottom one not.
;;;; Parameters ([SST1] 5.4 - 5.14): each pixel's value is start + dx * d/dx + dy * d/dy, dx and
;;;; dy counted from the pixel of vertex A ([MAME] voodoo_render.cpp: dx = x - (ax >> 4)), the
;;;; start values first moved to vertex A's pixel centre when fbzColorPath bit 26 asks ([SST1]
;;;; 5.16, 9.4). Per pixel, in [SST1] 3's order ([MAME]'s rasterizer agrees):
;;;;   clip, stipple, depth value (Z or W-float, bias), depth test, TMU1 then TMU0 (fetch,
;;;;   texture combine), chroma key, alpha mask, colour and alpha combine, alpha test, fog,
;;;;   alpha blend, dither, write (RGB mask, auxiliary mask).
;;;; Not modelled, counted by VD-REFUSE (state.lisp): the bilinear filter (sampled nearest),
;;;; mipmaps (the level is LODmin), the detail factor, palettes and YIQ (NCC) textures,
;;;; fbzColorPath's local override, alpha-blend dither subtraction, anti-aliasing, LFB writes
;;;; through the pixel pipeline.

(in-package :isa.voodoo)

;;; ---- small helpers -------------------------------------------------------------------------

(defmacro vd-clamp (v lo hi) `(min (max ,v ,lo) ,hi))
(defmacro vd-s64 (x) "X, known to fit, as an s64 (no 128-bit arithmetic)" `(sext 64 (ldb (byte 64 0) ,x)))

(defun vd-compare (func a b)
  "[SST1] 5.18, 5.19: the test FUNC of A against B (0 never ... 7 always, Vulkan's order)"
  (declare (type u8 func) (type s32 a b))
  (case func
    (0 nil) (1 (< a b)) (2 (= a b)) (3 (<= a b)) (4 (> a b)) (5 (/= a b)) (6 (>= a b)) (t t)))

(defmacro vd-argb (a r g b) `(logior (ash ,a 24) (ash ,r 16) (ash ,g 8) ,b))
(defmacro vd-ch (c i) `(ldb (byte 8 (* 8 ,i)) ,c))      ; channel i: 0 B, 1 G, 2 R, 3 A

(defun vd-expand565 (v)
  "a 565 word as #xFFRRGGBB, each channel's high bits repeated below ([SST1] 5.50, ARGB1555's row)"
  (declare (type u16 v))
  (let ((r (ldb (byte 5 11) v)) (g (ldb (byte 6 5) v)) (b (ldb (byte 5 0) v)))
    (vd-argb #xFF (logior (ash r 3) (ash r -2)) (logior (ash g 2) (ash g -4)) (logior (ash b 3) (ash b -2)))))

;;; ---- dither ([SST1] 5.19 bits 8, 11; the matrices and formulas: [MAME]) -------------------

;; the matrices, element x + 4y in bits 4i+3:4i: 0 8 2 10 / 12 4 14 6 / 3 11 1 9 / 15 7 13 5, and
;; the 2x2 one 8 10 / 11 9 repeated
(defconstant +vd-dither4+ #x5D7F91B36E4CA280)
(defconstant +vd-dither2+ #x9B9BA8A89B9BA8A8)

(defun vd-dither (vd x y argb)
  "ARGB as a 565 word, dithered as fbzMode says"
  (declare (type vd vd) (type s32 x y) (type u32 argb))
  (let ((fbz (vd-r vd "fbzMode")) (r (vd-ch argb 2)) (g (vd-ch argb 1)) (b (vd-ch argb 0)))
    (if (= (vd-field fbzMode dither fbz) 0)
        (logior (ash (ash r -3) 11) (ash (ash g -2) 5) (ash b -3))
        (let ((d (ldb (byte 4 (* 4 (+ (logand x 3) (* 4 (logand y 3)))))
                      (if (= (vd-field fbzMode dither-2x2 fbz) 1) +vd-dither2+ +vd-dither4+))))
          (macrolet ((rb (v) `(ash (+ (ash ,v 1) (- (ash ,v -4)) (ash ,v -7) d) -4))
                     (gg (v) `(ash (+ (ash ,v 2) (- (ash ,v -4)) (ash ,v -6) d) -4)))
            (logior (ash (rb r) 11) (ash (gg g) 5) (rb b)))))))

;;; ---- depth ([SST1] 5.19; the W-float as [MAME]'s compute_wfloat) ----------------------------

(defun vd-wfloat (w)
  "the 16-bit float of 1/w the W-buffer holds: W with 32 fraction bits. Its integer bits set: 0;
   bits 31:16 clear: #xFFFF; else 4 bits of leading zeros and the 12 bits after the leading
   one, inverted, plus 1"
  (declare (type s64 w))
  (cond ((/= (ash w -32) 0) 0)
        ((= (ldb (byte 16 16) w) 0) #xFFFF)
        (t (let ((e (- 16 (integer-length (ldb (byte 16 16) w)))))
             (+ (logior (ash e 12) (logxor (ldb (byte 13 0) (ash w (- e 19))) #x1FFF)) 1)))))

(defun vd-clamped-z (vd z)
  "the iterated Z (20.12) as 16 bits: clamped with the Voodoo2's clamp bit, else the
   specification's pseudo-clamp ([V2SPEC] 5.17)"
  (declare (type vd vd) (type s64 z))
  (if (and (with-model (voodoo) (feature-case (:clamp t) (t nil))) (= (vd-field fbzColorPath clamp (vd-r vd "fbzColorPath")) 1))
      (vd-clamp (ash z -12) 0 #xFFFF)
      (let ((v (ldb (byte 20 12) z)))
        (cond ((= v #xFFFFF) 0) ((= v #x10000) #xFFFF) (t (logand v #xFFFF))))))

(defun vd-clamped-c (vd c)
  "an iterated colour or alpha (12.12) as 8 bits, as VD-CLAMPED-Z"
  (declare (type vd vd) (type s64 c))
  (if (and (with-model (voodoo) (feature-case (:clamp t) (t nil))) (= (vd-field fbzColorPath clamp (vd-r vd "fbzColorPath")) 1))
      (vd-clamp (ash c -12) 0 255)
      (let ((v (ldb (byte 12 12) c)))
        (cond ((= v #xFFF) 0) ((= v #x100) #xFF) (t (logand v #xFF))))))

;;; ---- textures ([SST1] 5.50 - 5.53, 8) -----------------------------------------------------

(defun vd-tex-bpp (format)
  (declare (type u8 format))
  (if (< format 8) 1 2))

(defun vd-lod-offset (vd tmu lod)
  "the byte offset in TMU's memory of level LOD: texBaseAddr (8-byte units) plus the sizes of
   the levels before it, a level at least 4 texels from level 3 on ([SST1] 8's table; [MAME])"
  (declare (type vd vd) (type u8 tmu lod))
  (let* ((tl (vd-t vd tmu "tLOD")) (bpp (vd-tex-bpp (vd-field textureMode tformat (vd-t vd tmu "textureMode"))))
         (aspect (vd-field tLOD lod-aspect tl)) (wider (vd-field tLOD lod-s-is-wider tl))
         (wm (if (= wider 1) 255 (ash 255 (- aspect)))) (hm (if (= wider 1) (ash 255 (- aspect)) 255))
         (split (vd-field tLOD lod-tsplit tl)) (odd (vd-field tLOD lod-odd tl))
         (off 0))
    (let ((multi (= (vd-field tLOD tmultibaseaddr tl) 1)))
      (cond ((and multi (= lod 1)) (* 8 (ldb (byte 19 0) (vd-t vd tmu "texBaseAddr_1"))))
            ((and multi (= lod 2)) (* 8 (ldb (byte 19 0) (vd-t vd tmu "texBaseAddr_2"))))
            ((and multi (>= lod 3))
             (let ((off3 0))
               (loop for l from 3 below lod do
                 (when (or (= split 0) (= (logand l 1) odd))
                   (let ((size (* (+ (ash wm (- l)) 1) (+ (ash hm (- l)) 1))))
                     (when (< size 4) (setq size 4))
                     (incf off3 (* size bpp)))))
               (+ (* 8 (ldb (byte 19 0) (vd-t vd tmu "texBaseAddr_3_8"))) off3)))
            (t
             (dotimes (l lod)
               (when (or (= split 0) (= (logand l 1) odd))
                 (let ((size (* (+ (ash wm (- l)) 1) (+ (ash hm (- l)) 1))))
                   (when (and (>= l 3) (< size 4)) (setq size 4))
                   (incf off (* size bpp)))))
             (+ (* 8 (ldb (byte 19 0) (vd-t vd tmu "texBaseAddr"))) off))))))

(defun vd-texel-decode (vd format v)
  "texel V of FORMAT as #xAARRGGBB ([SST1] 5.50's table)"
  (declare (type vd vd) (type u8 format) (type u16 v))
  (macrolet ((x3 (c) `(let ((c ,c)) (logior (ash c 5) (ash c 2) (ash c -1))))
             (x4 (c) `(* ,c 17))
             (x5 (c) `(let ((c ,c)) (logior (ash c 3) (ash c -2)))))
    (case format
      ((0 8) (vd-argb (if (= format 8) (ldb (byte 8 8) v) #xFF)
                      (x3 (ldb (byte 3 5) v)) (x3 (ldb (byte 3 2) v)) (* 85 (ldb (byte 2 0) v))))
      (2 (let ((a (logand v 255))) (vd-argb a a a a)))
      (3 (let ((i (logand v 255))) (vd-argb #xFF i i i)))
      (4 (let ((i (x4 (ldb (byte 4 0) v)))) (vd-argb (x4 (ldb (byte 4 4) v)) i i i)))
      (10 (vd-expand565 v))
      (11 (vd-argb (if (logbitp 15 v) #xFF 0) (x5 (ldb (byte 5 10) v)) (x5 (ldb (byte 5 5) v)) (x5 (ldb (byte 5 0) v))))
      (12 (vd-argb (x4 (ldb (byte 4 12) v)) (x4 (ldb (byte 4 8) v)) (x4 (ldb (byte 4 4) v)) (x4 (ldb (byte 4 0) v))))
      (13 (let ((i (ldb (byte 8 0) v))) (vd-argb (ldb (byte 8 8) v) i i i)))
      (t (vd-refuse vd texture-format) 0))))

(declaim (type (simple-array u8 (7)) *vd-tex-formats*))
(defvar *vd-tex-formats*
  (make-array 7 :element-type '(unsigned-byte 8) :initial-contents '(2 3 4 10 11 13 12)))

(defun vd-texel-decode-error (vd format c)
  "Max channel decode error of Voodoo FORMAT for #xAABBGGRR texel C."
  (declare (type vd vd) (type u8 format) (type u32 c))
  (let ((d (vd-texel-decode vd format (vd-texel-encode format c))))
    (max (abs (- (vd-ch d 2) (ldb (byte 8 0) c)))
         (abs (- (vd-ch d 1) (ldb (byte 8 8) c)))
         (abs (- (vd-ch d 0) (ldb (byte 8 16) c)))
         (abs (- (vd-ch d 3) (ldb (byte 8 24) c))))))

(defmacro vd-choose-tex-format (vd buf n)
  "Choose the first Voodoo format in *VD-TEX-FORMATS* whose decode reproduces all N #xAABBGGRR
   texels in BUF; else the 16-bit format with least max error, with bit 8 (#x100) set."
  (let ((gv (gensym "VD")) (gb (gensym "BUF")) (gn (gensym "N"))
        (done (gensym "DONE")) (best (gensym "BEST")) (best-e (gensym "BEST-E"))
        (j (gensym "J")) (f (gensym "F")) (e (gensym "E")) (i (gensym "I")))
    `(let ((,gv ,vd) (,gb ,buf) (,gn ,n) (,best 0) (,best-e #xFFFFFFFF))
       (declare (type vd ,gv) (type u32 ,gn ,best ,best-e))
       (block ,done
         (dotimes (,j 7)
           (let ((,f (aref *vd-tex-formats* ,j)) (,e 0) (,i 0))
             (declare (type u32 ,e ,i))
             (loop while (and (< ,i ,gn) (< ,e ,best-e)) do
               (setq ,e (max ,e (vd-texel-decode-error ,gv ,f (aref ,gb ,i))) ,i (+ ,i 1)))
             (when (= ,e 0) (return-from ,done ,f))
             (when (and (>= ,f 10) (< ,e ,best-e)) (setq ,best ,f ,best-e ,e))))
         (logior ,best #x100)))))

(defun vd-texel (vd tmu s w)
  "TMU's texel for the iterated S and T (S's element 0 and 1, 32 fraction bits) and W, point
   sampled at level LODmin; wrapped or clamped as textureMode says ([SST1] 5.50, 5.51)"
  (declare (type vd vd) (type u8 tmu) (type s64 w) (type (simple-array (signed-byte 64) (2)) s))
  (let* ((tm (vd-t vd tmu "textureMode")) (tl (vd-t vd tmu "tLOD"))
         (format (vd-field textureMode tformat tm))
         (ss (aref s 0)) (tt (aref s 1))
         (lod (min 8 (ash (vd-field tLOD lodmin tl) -2)))
         (aspect (vd-field tLOD lod-aspect tl)) (wider (vd-field tLOD lod-s-is-wider tl))
         (smax (ash (if (= wider 1) 255 (ash 255 (- aspect))) (- lod)))
         (tmax (ash (if (= wider 1) (ash 255 (- aspect)) 255) (- lod))))
    (when (or (= (vd-field textureMode tminfilter tm) 1) (= (vd-field textureMode tmagfilter tm) 1))
      (vd-refuse vd bilinear))
    (when (/= (vd-field tLOD lodmin tl) (vd-field tLOD lodmax tl)) (vd-refuse vd mipmap))
    ;; S and T with 8 fraction bits at level 0: S/W when perspective ([MAME] fetch_texel)
    (let* ((s8 (if (= (vd-field textureMode tpersp-st tm) 1)
                   (if (= w 0) 0 (truncate (* ss 256) w))
                   (ash ss -24)))
           (t8 (if (= (vd-field textureMode tpersp-st tm) 1)
                   (if (= w 0) 0 (truncate (* tt 256) w))
                   (ash tt -24)))
           (si (ash s8 (- (+ 8 lod)))) (ti (ash t8 (- (+ 8 lod)))))
      (when (= (vd-field textureMode tclamps tm) 1) (setq si (vd-clamp si 0 smax)))
      (when (= (vd-field textureMode tclampt tm) 1) (setq ti (vd-clamp ti 0 tmax)))
      (let* ((bpp (vd-tex-bpp format))
             (addr (+ (vd-lod-offset vd tmu lod) (* bpp (+ (logand si smax) (* (logand ti tmax) (+ smax 1))))))
             (base (* tmu +vd-tex-bytes+))
             (a (logand addr (- +vd-tex-bytes+ 1)))
             (v (if (= bpp 1)
                    (aref (vd-tex vd) (+ base a))
                    (logior (aref (vd-tex vd) (+ base (logand a (- +vd-tex-bytes+ 2))))
                            (ash (aref (vd-tex vd) (+ base (logand (+ a 1) (- +vd-tex-bytes+ 1)))) 8)))))
        (vd-texel-decode vd format v)))))

(defun vd-tmu-combine (vd tmu texel other)
  "a TMU's texture combine: LOCAL its TEXEL, OTHER the next TMU's output ([SST1] 5.50)"
  (declare (type vd vd) (type u8 tmu) (type u32 texel other))
  (let* ((tm (vd-t vd tmu "textureMode")) (cc (vd-tc-color tm)) (ca (vd-tc-alpha tm))
         (ao (vd-ch other 3)) (al (vd-ch texel 3)))
    (when (or (= (ldb (byte 3 2) cc) 4) (= (ldb (byte 3 2) ca) 4) (= (ldb (byte 3 2) cc) 5) (= (ldb (byte 3 2) ca) 5))
      (vd-refuse vd detail-factor))
    (vd-argb (vd-combine-cc ao al ao al 0 0 ca)
             (vd-combine-cc (vd-ch other 2) (vd-ch texel 2) ao al 0 0 cc)
             (vd-combine-cc (vd-ch other 1) (vd-ch texel 1) ao al 0 0 cc)
             (vd-combine-cc (vd-ch other 0) (vd-ch texel 0) ao al 0 0 cc))))

;;; ---- the pixel pipeline ----------------------------------------------------------------------

(defun vd-fog (vd color wf iz ia)
  "fogMode's unit on COLOR: the factor from the table at WF (+ the bias), the iterated alpha IA
   or Z IZ; constant fog adds fogColor ([SST1] 5.17; the table's arithmetic [MAME] apply_fogging)"
  (declare (type vd vd) (type u32 color) (type s32 wf iz ia))
  (let* ((fm (vd-r vd "fogMode")) (fc (vd-r vd "fogColor")) (out 0))
    (dotimes (i 3)
      (let ((c (vd-ch color i)) (f (vd-ch fc i)))
        (setq out
              (logior out
                      (ash (if (= (vd-field fogMode fogconstant fm) 1)
                               (if (= (vd-field fogMode fogmult fm) 0) (min 255 (+ f c)) f)
                               (let* ((fd (if (= (vd-field fbzMode depth-bias (vd-r vd "fbzMode")) 1)
                                              (vd-clamp (+ wf (sext 16 (ldb (byte 16 0) (vd-r vd "zaColor")))) 0 #xFFFF)
                                              wf))
                                      (blend (cond ((= (vd-field fogMode fogz fm) 1) (ash iz -8))
                                                   ((= (vd-field fogMode fogalpha fm) 1) ia)
                                                   (t (let ((e (aref (vd-fogtab vd) (min 63 (ash fd -10)))))
                                                        (+ (ldb (byte 8 8) e)
                                                           (ash (ash (* (ldb (byte 8 0) e) (ldb (byte 8 2) fd)) -6) -4))))))
                                      (base (- (if (= (vd-field fogMode fogadd fm) 1) 0 f)
                                               (if (= (vd-field fogMode fogmult fm) 0) c 0)))
                                      ;; the difference is signed (9 bits, [SST1] 5.17's figure) and
                                      ;; the sum clamped once: Afog * Cfog + (1 - Afog) * Cin. [MAME]
                                      ;; clamps the product to 0..255 first (fog cannot darken there)
                                      (v (ash (* base (+ blend 1)) -8)))
                                 (vd-clamp (if (= (vd-field fogMode fogmult fm) 0) (+ v c) v) 0 255)))
                           (* 8 i))))))
    (logior out (logand color #xFF000000))))

(defun vd-blend-factor (k sa da src dst prefog i)
  "alphaMode's factor K for channel I ([SST1] 5.18), 0..256 ([MAME]: each + 1, AONE 256)"
  (declare (type u8 k i) (type s32 sa da) (type u32 src dst prefog))
  (case k
    (0 0) (1 (+ sa 1)) (2 (+ (vd-ch dst i) 1)) (3 (+ da 1)) (4 256) (5 (- 256 sa)) (6 (- 256 (vd-ch dst i)))
    (7 (- 256 da))
    (15 (+ (vd-ch prefog i) 1))             ; destination: A_COLORBEFOREFOG; source: see VD-BLEND
    (t 0)))

(defun vd-blend-1 (sf df alpha s dd)
  "one channel through alphaMode's blend: a source S of alpha ALPHA over a destination DD whose
   alpha is 255 (both 0..255), factors SF and DF, as VD-BLEND computes it (the matches of a
   guest's blend: src/present/vdraster.lisp)"
  (declare (type u8 sf df) (type s32 alpha s dd))
  (let ((src (wrap 32 (vd-argb alpha s s s))) (dst (wrap 32 (vd-argb 255 dd dd dd))))
    (declare (type u32 src dst))
    (vd-clamp (ash (+ (* s (if (= sf 15) (+ (min alpha 1) 1) (vd-blend-factor sf alpha 255 src dst src 0)))
                      (* dd (vd-blend-factor df alpha 255 src src src 0)))
                   -8)
              0 255)))

(defun vd-blend (vd color prefog dst da)
  "alphaMode's blend of COLOR with the pixel DST (ARGB, its alpha DA): S * a + D * b, clamped"
  (declare (type vd vd) (type u32 color prefog dst) (type s32 da))
  (let* ((am (vd-r vd "alphaMode")) (sa (vd-ch color 3)) (out 0)
         (srgb (vd-field alphaMode src-rgb am)) (drgb (vd-field alphaMode dst-rgb am)))
    (dotimes (i 3)
      ;; A_COLOR and AOM_COLOR are the other side's colour: the destination's for the source
      ;; factor, the source's for the destination factor; source 15 is ASATURATE
      (let ((sf (if (= srgb 15) (+ (min sa (- 256 da)) 1) (vd-blend-factor srgb sa da color dst prefog i)))
            (df (vd-blend-factor drgb sa da color color prefog i)))
        (setq out (logior out (ash (vd-clamp (ash (+ (* (vd-ch color i) sf) (* (vd-ch dst i) df)) -8) 0 255) (* 8 i))))))
    (let ((a (vd-clamp (ash (+ (* sa (if (= (vd-field alphaMode src-alpha am) 4) 256 0))
                               (* da (if (= (vd-field alphaMode dst-alpha am) 4) 256 0))) -8) 0 255)))
      (logior out (ash a 24)))))

(defun vd-shade (vd x y it s0 w0 s1 w1)
  "the pixel at (X, Y) (screen rows: Y after the origin) with iterated values IT (r g b z a w,
   s64), the TMUs' S/T S0 S1 and W W0 W1: through the pipeline into the draw buffer"
  (declare (type vd vd) (type s32 x y) (type (simple-array (signed-byte 64) (6)) it)
           (type (simple-array (signed-byte 64) (2)) s0 s1) (type s64 w0 w1))
  (let* ((fbz (vd-r vd "fbzMode")) (fcp (vd-r vd "fbzColorPath")) (am (vd-r vd "alphaMode"))
         (row (vd-row-pixels vd)) (buf (vd-draw-buffer vd)))
    (block pixel
      (setf (vd-pixels-in vd) (wrap 32 (+ (vd-pixels-in vd) 1)))
      (when (= (vd-field fbzMode clip fbz) 1)
        (let ((lr (vd-r vd "clipLeftRight")) (ly (vd-r vd "clipLowYHighY")))
          (unless (and (>= x (ldb (byte +vd-clip-bits+ 16) lr)) (< x (ldb (byte +vd-clip-bits+ 0) lr))
                       (>= y (ldb (byte +vd-clip-bits+ 16) ly)) (< y (ldb (byte +vd-clip-bits+ 0) ly)))
            (return-from pixel nil))))
      (when (or (< x 0) (< y 0) (>= x row)) (return-from pixel nil))
      (when (= (vd-field fbzMode stipple fbz) 1)
        (let ((st (vd-r vd "stipple")))
          (if (= (vd-field fbzMode stipple-pattern fbz) 1)
              (unless (logbitp (logior (ash (logand y 3) 3) (logand (lognot x) 7)) st) (return-from pixel nil))
              (progn (setf (vd-r vd "stipple") (logior (ash st -1) (ash (logand st 1) 31)))
                     (unless (logbitp 31 (vd-r vd "stipple")) (return-from pixel nil))))))
      (let* ((wf (vd-wfloat (aref it 5)))
             (depth0 (if (= (vd-field fbzMode wbuffer fbz) 1) wf (vd-clamped-z vd (aref it 3))))
             (depth (if (= (vd-field fbzMode depth-bias fbz) 1)
                        (vd-clamp (+ depth0 (sext 16 (ldb (byte 16 0) (vd-r vd "zaColor")))) 0 #xFFFF)
                        depth0))
             (dold (vd-pixel vd 2 x y)))
        (when (and (= (vd-field fbzMode depth fbz) 1)
                   (not (vd-compare (vd-field fbzMode depth-func fbz)
                                    (if (= (vd-field fbzMode depth-source fbz) 1) (ldb (byte 16 0) (vd-r vd "zaColor")) depth)
                                    dold)))
          (setf (vd-zfunc-fail vd) (wrap 32 (+ (vd-zfunc-fail vd) 1)))
          (return-from pixel nil))
        ;; the TMUs, the last first
        (let ((texel 0))
          (when (= (vd-field fbzColorPath texture-enable fcp) 1)
            (when (> +vd-tmus+ 1)
              (setq texel (vd-tmu-combine vd 1 (vd-texel vd 1 s1 w1) 0)))
            (setq texel (vd-tmu-combine vd 0 (vd-texel vd 0 s0 w0) texel)))
          (let* ((ir (vd-clamped-c vd (aref it 0))) (ig (vd-clamped-c vd (aref it 1)))
                 (ib (vd-clamped-c vd (aref it 2))) (ia (vd-clamped-c vd (aref it 4)))
                 (iterated (vd-argb ia ir ig ib))
                 (c0 (vd-r vd "color0")) (c1 (vd-r vd "color1"))
                 (rgbsel (vd-field fbzColorPath rgbselect fcp))
                 (orgb (logand (case rgbsel (0 iterated) (1 texel) (t c1)) #xFFFFFF))
                 (oa (case (vd-field fbzColorPath aselect fcp) (0 ia) (1 (vd-ch texel 3)) (2 (vd-ch c1 3)) (t 0)))
                 (other (logior orgb (ash oa 24))))
            (when (and (= (vd-field fbzMode chroma fbz) 1)
                       (let* ((ck (vd-r vd "chromaKey"))
                              (cr (with-model (voodoo) (feature-case (:setup (vd-r vd "chromaRange")) (t 0)))))
                         (if (logbitp 28 cr)
                             (let* ((r (ldb (byte 8 16) orgb)) (g (ldb (byte 8 8) orgb)) (b (ldb (byte 8 0) orgb))
                                    (mr (and (>= r (ldb (byte 8 16) ck)) (<= r (ldb (byte 8 16) cr))))
                                    (mg (and (>= g (ldb (byte 8 8) ck)) (<= g (ldb (byte 8 8) cr))))
                                    (mb (and (>= b (ldb (byte 8 0) ck)) (<= b (ldb (byte 8 0) cr))))
                                    (hr (if (logbitp 26 cr) (not mr) mr))
                                    (hg (if (logbitp 25 cr) (not mg) mg))
                                    (hb (if (logbitp 24 cr) (not mb) mb)))
                               (if (logbitp 27 cr) (or hr hg hb) (and hr hg hb)))
                             (= orgb (logand ck #xFFFFFF)))))
              (setf (vd-chroma-fail vd) (wrap 32 (+ (vd-chroma-fail vd) 1)))
              (return-from pixel nil))
            (when (and (= (vd-field fbzMode alpha-mask fbz) 1) (= (logand oa 1) 0))
              (return-from pixel nil))
            (when (= (vd-field fbzColorPath cc-localselect-override fcp) 1) (vd-refuse vd local-override))
            (let* ((lrgb (logand (if (= (vd-field fbzColorPath cc-localselect fcp) 0) iterated c0) #xFFFFFF))
                   (la (case (vd-field fbzColorPath cca-localselect fcp)
                         (0 ia) (1 (vd-ch c0 3)) (2 (ash (vd-clamped-z vd (aref it 3)) -8)) (t 0)))
                   (cc (vd-cc-color fcp)) (ca (vd-cc-alpha fcp))
                   (ta (vd-ch texel 3))
                   (color (vd-argb (vd-combine-cc oa la oa la ta ta ca)
                                   (vd-combine-cc (vd-ch other 2) (vd-ch lrgb 2) oa la ta (vd-ch texel 2) cc)
                                   (vd-combine-cc (vd-ch other 1) (vd-ch lrgb 1) oa la ta (vd-ch texel 1) cc)
                                   (vd-combine-cc (vd-ch other 0) (vd-ch lrgb 0) oa la ta (vd-ch texel 0) cc))))
              (when (and (= (vd-field alphaMode alpha-test am) 1)
                         (not (vd-compare (vd-field alphaMode alpha-func am) (vd-ch color 3) (vd-field alphaMode alpha-ref am))))
                (setf (vd-afunc-fail vd) (wrap 32 (+ (vd-afunc-fail vd) 1)))
                (return-from pixel nil))
              (let* ((prefog color)
                     (fogged (if (= (vd-field fogMode enable (vd-r vd "fogMode")) 1)
                                 (vd-fog vd color wf (vd-clamped-z vd (aref it 3)) ia)
                                 color))
                     (alpha-planes (= (vd-field fbzMode alpha-planes fbz) 1))
                     (final (if (= (vd-field alphaMode alpha-blend am) 1)
                                (progn
                                  (when (= (vd-field fbzMode dither-subtract fbz) 1) (vd-refuse vd dither-subtract))
                                  (vd-blend vd fogged prefog (vd-expand565 (vd-pixel vd buf x y))
                                            (if alpha-planes dold #xFF)))
                                fogged)))
                (when (= (vd-field fbzMode rgb-write fbz) 1)
                  (vd-pixel-set vd buf x y (vd-dither vd x y final)))
                (when (= (vd-field fbzMode aux-write fbz) 1)
                  (vd-pixel-set vd 2 x y (if alpha-planes (vd-ch final 3) depth)))
                (setf (vd-pixels-out vd) (wrap 32 (+ (vd-pixels-out vd) 1)))))))))))

;;; ---- triangles ([SST1] 5.15, 9) ------------------------------------------------------------

(defun vd-edge-x (ax ay bx by fy)
  "the first pixel whose centre is at or right of edge (AX, AY)-(BX, BY) on the row of centre FY
   (all 12.4): the smallest x with (16x + 8) >= the edge's x there"
  (declare (type s32 ax ay bx by fy))
  (let* ((dy (- by ay)) (num (+ (* ax dy) (* (- fy ay) (- bx ax)))))
    ;; edge x = num / dy (dy > 0); 16x + 8 >= num/dy  <=>  x >= (num - 8 dy) / (16 dy)
    (- (floor (- (* 8 dy) num) (* 16 dy)))))

(declaim (type (simple-array (signed-byte 64) (12)) *vd-start*)
         (type (simple-array (signed-byte 64) (6)) *vd-it*)
         (type (simple-array (signed-byte 64) (2)) *vd-s0* *vd-s1*))
(defvar *vd-start* (make-array 12 :element-type '(signed-byte 64) :initial-element 0))
(defvar *vd-it* (make-array 6 :element-type '(signed-byte 64) :initial-element 0))
(defvar *vd-s0* (make-array 2 :element-type '(signed-byte 64) :initial-element 0))
(defvar *vd-s1* (make-array 2 :element-type '(signed-byte 64) :initial-element 0))

(defun vd-triangle (vd)
  "triangleCMD: the triangle of vertices A, B, C with the parameters' starts and gradients"
  (declare (type vd vd))
  (setf (vd-triangles vd) (wrap 32 (+ (vd-triangles vd) 1)))
  (let* ((v (vd-vtx vd))
         (ax (aref v 0)) (ay (aref v 1)) (bx (aref v 2)) (by (aref v 3)) (cx (aref v 4)) (cy (aref v 5))
         (fcp (vd-r vd "fbzColorPath"))
         (start *vd-start*) (it *vd-it*) (s0 *vd-s0*) (s1 *vd-s1*)
         (fbz (vd-r vd "fbzMode"))
         (yorg (ldb (byte 10 22) (vd-r vd "fbiInit3"))))
    ;; the start values, moved to the centre of vertex A's pixel ([SST1] 9.4)
    (let ((dx (- 8 (logand ax 15))) (dy (- 8 (logand ay 15))))
      (dotimes (p +vd-params+)
        (setf (aref start p)
              (if (= (vd-field fbzColorPath param-adjust fcp) 1)
                  (+ (vd-p vd p 0) (ash (+ (* dy (vd-p vd p 2)) (* dx (vd-p vd p 1))) -4))
                  (vd-p vd p 0)))))
    (when (and (<= ay by) (<= by cy) (< ay cy))
      (let ((y0 (ash (+ ay 7) -4)) (y1 (ash (+ cy 7) -4)) (pxa (ash ax -4)) (pya (ash ay -4)))
        (loop for y from y0 below y1
              do (let* ((fy (+ (* 16 y) 8))
                        (xl (vd-edge-x ax ay cx cy fy))
                        (xs (if (< fy by) (vd-edge-x ax ay bx by fy) (vd-edge-x bx by cx cy fy)))
                        ;; which edge is left: the long edge's x against the short one's, exactly
                        (long-left (let* ((dl (- cy ay)) (nl (+ (* ax dl) (* (- fy ay) (- cx ax))))
                                          (sa (if (< fy by) ax bx)) (sb (if (< fy by) ay by))
                                          (sc (if (< fy by) bx cx)) (sd (if (< fy by) by cy))
                                          (ds (- sd sb)) (ns (+ (* sa ds) (* (- fy sb) (- sc sa)))))
                                     (if (= ds 0) (< (- bx ax) 0) (<= (* nl ds) (* ns dl)))))
                        (x0 (if long-left xl xs)) (x1 (if long-left xs xl))
                        (sy (if (= (vd-field fbzMode y-origin fbz) 1) (- yorg y) y))
                        (dy (- y pya)))
                   (loop for x from x0 below x1
                         do (let ((dx (- x pxa)))
                              (macrolet ((at (p) `(vd-s64 (+ (aref start ,p) (vd-s64 (* dy (vd-p vd ,p 2))) (vd-s64 (* dx (vd-p vd ,p 1)))))))
                                (setf (aref it 0) (at +vd-r+) (aref it 1) (at +vd-g+) (aref it 2) (at +vd-b+)
                                      (aref it 3) (at +vd-z+) (aref it 4) (at +vd-a+) (aref it 5) (at +vd-w+)
                                      (aref s0 0) (at +vd-s0+) (aref s0 1) (at +vd-t0+)
                                      (aref s1 0) (at +vd-s1+) (aref s1 1) (at +vd-t1+))
                                (vd-shade vd x sy it s0 (at +vd-w0+) s1 (at +vd-w1+)))))))))
    nil))

;;; ---- fastfill ([SST1] 5.23) -----------------------------------------------------------------

(defun vd-fastfill (vd)
  "the clip rectangle filled with color1 (dithered when fbzMode says) and zaColor's depth, as
   the RGB and auxiliary masks allow"
  (declare (type vd vd))
  (let* ((fbz (vd-r vd "fbzMode")) (lr (vd-r vd "clipLeftRight")) (ly (vd-r vd "clipLowYHighY"))
         (buf (vd-draw-buffer vd)) (c1 (vd-r vd "color1")) (z (ldb (byte 16 0) (vd-r vd "zaColor")))
         (yorg (ldb (byte 10 22) (vd-r vd "fbiInit3"))))
    (loop for y from (ldb (byte +vd-clip-bits+ 16) ly) below (ldb (byte +vd-clip-bits+ 0) ly)
          do (let ((sy (if (= (vd-field fbzMode y-origin fbz) 1) (- yorg y) y)))
               (loop for x from (ldb (byte +vd-clip-bits+ 16) lr) below (min (ldb (byte +vd-clip-bits+ 0) lr) (vd-row-pixels vd))
                     do (when (= (vd-field fbzMode rgb-write fbz) 1) (vd-pixel-set vd buf x sy (vd-dither vd x sy c1)))
                        (when (= (vd-field fbzMode aux-write fbz) 1) (vd-pixel-set vd 2 x sy z)))))
    nil))

;;; ---- the LFB and texture windows ([SST1] 4, 5.20, 8) ------------------------------------------

(defun vd-lfb-write16 (vd x y v)
  "a 16-bit LFB write of pixel (X, Y), lfbMode's format 0-2 or 15, the pipeline bypassed: the
   write buffer (or the auxiliary one, format 15) at row Y (flipped by lfbMode bit 13)"
  (declare (type vd vd) (type s32 x y) (type u16 v))
  (let* ((lm (vd-r vd "lfbMode")) (fmt (vd-field lfbMode write-format lm))
         (wb (vd-field lfbMode write-buffer lm))
         (buf (if (= wb 0) (vd-front vd) (logxor 1 (vd-front vd))))
         (sy (if (= (vd-field lfbMode y-origin lm) 1) (- (ldb (byte 10 22) (vd-r vd "fbiInit3")) y) y)))
    (when (= (vd-field lfbMode pipeline lm) 1) (vd-refuse vd lfb-pipeline))
    (case fmt
      (0 (vd-pixel-set vd buf x sy v))
      ;; lanes ([SST1] 5.20): 0 ARGB, 1 ABGR (red in the low bits), 2 RGBA, 3 BGRA
      ((1 2) (macrolet ((x5 (c) `(let ((c ,c)) (logior (ash c 3) (ash c -2)))))
               (let* ((lanes (vd-field lfbMode lanes lm)) (hi (x5 (ldb (byte 5 10) v))) (lo (x5 (ldb (byte 5 0) v))))
                 (vd-pixel-set vd buf x sy
                               (vd-dither vd x sy (vd-argb #xFF (if (= (logand lanes 1) 1) lo hi) (x5 (ldb (byte 5 5) v))
                                                           (if (= (logand lanes 1) 1) hi lo)))))))
      (15 (vd-pixel-set vd 2 x sy v))
      (t (vd-refuse vd lfb-format)))
    nil))

(defun vd-lfb-read16 (vd x y)
  "the 16-bit word of pixel (X, Y) of lfbMode's read buffer (0 front, 1 back, 2 auxiliary)"
  (declare (type vd vd) (type s32 x y))
  (let* ((lm (vd-r vd "lfbMode")) (rb (vd-field lfbMode read-buffer lm))
         (buf (case rb (0 (vd-front vd)) (1 (logxor 1 (vd-front vd))) (t 2)))
         (sy (if (= (vd-field lfbMode y-origin lm) 1) (- (ldb (byte 10 22) (vd-r vd "fbiInit3")) y) y)))
    (vd-pixel vd buf x sy)))

(defun vd-tex-write (vd offset data)
  "a 32-bit write at byte OFFSET of the texture window ([SST1] 8): bits 22:21 the TMU, 20:17
   the level, 16:9 T, 8:2 the word in the row; two 16-bit texels or four 8-bit ones ([MAME]
   internal_texture_w: S = the word * 2, * 4 with textureMode's seq_8_downld for 8-bit ones)"
  (declare (type vd vd) (type u32 offset data))
  (let* ((tmu (ldb (byte 2 21) offset)) (lod (ldb (byte 4 17) offset)) (tt (ldb (byte 8 9) offset))
         (w (ldb (byte 7 2) offset)))
    (when (and (< tmu +vd-tmus+) (<= lod 8))
      (let* ((tm (vd-t vd tmu "textureMode")) (tl (vd-t vd tmu "tLOD"))
             (bpp (vd-tex-bpp (vd-field textureMode tformat tm)))
             (ss (logand (if (and (= bpp 1) (= (vd-field textureMode seq-8-downld (vd-t vd 0 "textureMode")) 1))
                             (ash w 2) (ash w 1))
                         255))
             (aspect (vd-field tLOD lod-aspect tl)) (wider (vd-field tLOD lod-s-is-wider tl))
             (smax (ash (if (= wider 1) 255 (ash 255 (- aspect))) (- lod)))
             (addr (+ (vd-lod-offset vd tmu lod) (* bpp (+ ss (* tt (+ smax 1))))))
             (base (* tmu +vd-tex-bytes+)))
        (dotimes (i 4)
          (setf (aref (vd-tex vd) (+ base (logand (+ addr i) (- +vd-tex-bytes+ 1)))) (ldb (byte 8 (* 8 i)) data)))))
    nil))
