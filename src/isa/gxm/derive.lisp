;;;; derive.lisp - the PS Vita GPU's state as the abstract graphics state, at each draw.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; GXM-DERIVE makes the parts of the abstract state (src/core/gfx.lisp,
;;;; docs/gfx.md) a draw needs from the GPU's state (state.lisp), as the
;;;; PS4's derive.lisp does from Liverpool's registers:
;;;;
;;;;   targets    colour target 0 (the colour surface: its format, address, row
;;;;              pitch in bytes, layout: linear, tile32 or morton-yx) and the depth
;;;;              target; the pass is the colour surface's size (the render
;;;;              target's without one)
;;;;   programs   the vertex and fragment GXPs' addresses (program, the vertex and fragment stages)
;;;;   geometry   the topology (SceGxmPrimitiveType: triangles, lines, points, a
;;;;              strip, a fan; triangle edges as triangles), the polygon modes, cull
;;;;   viewport   x = xoffset - xscale, width = 2 xscale (y alike, a negative height
;;;;              flips); depth [0, 1]: the translated vertex program applies the
;;;;              viewport's z itself (src/isel/ussegrv.lisp, UG-POSITION). A
;;;;              disabled viewport takes positions as pixels: the viewport (0, 0,
;;;;              the pass's width and height), the program makes them clip
;;;;              coordinates over the pass
;;;;   scissor    the region clip: OUTSIDE draws inside the rectangle (its bounds
;;;;              inclusive), ALL draws nothing (an empty scissor), NONE and INSIDE
;;;;              the whole target (INSIDE as Vita3K draws it: whole)
;;;;   depth      test with a depth surface, the front's function, writes (mode 0)
;;;;   stencil    with a stencil surface: each face's function, operations, masks
;;;;              and reference (the back's own when two-sided, else the front's)
;;;;   blend      the fragment program's SceGxmBlendInfo on attachment 0 (no
;;;;              blending, all channels written, without one); a disabled fragment
;;;;              program writes no colour
;;;;   samples    the render target's multisample mode
;;;;
;;;; Cull: SCE_GXM_CULL_CW culls the triangles that are clockwise on the screen:
;;;; Vulkan's back faces with counter-clockwise front faces; CCW the opposite
;;;; [SCARLETNX src/vita/gpu/render.c, pipeline_for].

(in-package :isa.gxm)

(defun gxm-compare (f)
  "SceGxmDepthFunc's or SceGxmStencilFunc's function index (never less equal lequal greater notequal
   gequal always) as the canonical compare-op"
  (declare (type u32 f))
  (case f
    (0 (gfx-code compare-op never)) (1 (gfx-code compare-op less)) (2 (gfx-code compare-op equal))
    (3 (gfx-code compare-op less-or-equal)) (4 (gfx-code compare-op greater)) (5 (gfx-code compare-op not-equal))
    (6 (gfx-code compare-op greater-or-equal)) (otherwise (gfx-code compare-op always))))

(defun gxm-stencil-op (o)
  "SceGxmStencilOp as the canonical stencil-op"
  (declare (type u32 o))
  (case o
    (1 (gfx-code stencil-op zero)) (2 (gfx-code stencil-op replace)) (3 (gfx-code stencil-op increment-and-clamp))
    (4 (gfx-code stencil-op decrement-and-clamp)) (5 (gfx-code stencil-op invert))
    (6 (gfx-code stencil-op increment-and-wrap)) (7 (gfx-code stencil-op decrement-and-wrap))
    (otherwise (gfx-code stencil-op keep))))

(defun gxm-blend-factor (f)
  "SceGxmBlendFactor as the canonical blend-factor; DST_ALPHA_SATURATE has none: destination alpha
   (unverified, as ScarletNX draws it)"
  (declare (type u32 f))
  (case f
    (0 (gfx-code blend-factor zero)) (2 (gfx-code blend-factor src-color))
    (3 (gfx-code blend-factor one-minus-src-color)) (4 (gfx-code blend-factor src-alpha))
    (5 (gfx-code blend-factor one-minus-src-alpha)) (6 (gfx-code blend-factor dst-color))
    (7 (gfx-code blend-factor one-minus-dst-color)) ((8 11) (gfx-code blend-factor dst-alpha))
    (9 (gfx-code blend-factor one-minus-dst-alpha)) (10 (gfx-code blend-factor src-alpha-saturate))
    (otherwise (gfx-code blend-factor one))))

(defun gxm-blend-op (f)
  "SceGxmBlendFunc (none add subtract reverse-subtract min max) as the canonical blend-op"
  (declare (type u32 f))
  (case f
    (2 (gfx-code blend-op subtract)) (3 (gfx-code blend-op reverse-subtract)) (4 (gfx-code blend-op min))
    (5 (gfx-code blend-op max)) (otherwise (gfx-code blend-op add))))

(defun gxm-polygon-mode (m)
  "SceGxmPolygonMode as the canonical polygon-mode"
  (declare (type u32 m))
  (case m
    ((#x8000 #x28000) (gfx-code polygon-mode line))
    ((#x10000 #x18000 #x20000 #x30000) (gfx-code polygon-mode point))
    (otherwise (gfx-code polygon-mode fill))))

(defun gxm-surface-layout (type)
  "a SceGxmColorSurfaceType (or the depth surface's tiled flag, 1) as the canonical texture-layout"
  (declare (type u32 type))
  (case type
    ((#x04000000 1) (gfx-code texture-layout tile32))
    (#x08000000 (gfx-code texture-layout morton-yx))
    (otherwise (gfx-code texture-layout linear))))

(defun gxm-address-mode (m)
  "SceGxmTextureAddrMode as the canonical address-mode (the border modes' borders are black)"
  (declare (type u32 m))
  (case m
    ((0 4) (gfx-code address-mode repeat)) (1 (gfx-code address-mode mirrored-repeat))
    (3 (gfx-code address-mode mirror-clamp-to-edge)) ((5 7) (gfx-code address-mode clamp-to-border))
    (otherwise (gfx-code address-mode clamp-to-edge))))

(defun gxm-derive-texture (g gfx u)
  "texture unit U and sampler U of GFX from the GPU's unit U (0..15 fragment, 16..19 vertex) -> 1, or
   0 when it holds no texture this describes (its format refused)"
  (declare (type sgx g) (type gfx gfx) (type u8 u))
  (let* ((t0 (aref (sgx-tex g) (* 4 u))) (t1 (aref (sgx-tex g) (+ (* 4 u) 1)))
         (t2 (aref (sgx-tex g) (+ (* 4 u) 2))) (t3 (aref (sgx-tex g) (+ (* 4 u) 3)))
         (fmt (gxm-tex-format t0 t1 t3)) (code (gxm-texture-format fmt)) (type (gxm-tex-type t1))
         (w (gxm-tex-width t1)) (h (gxm-tex-height t1)) (strided (= type +tex-linear-strided+))
         (levels (gxm-texture-levels type w h (gxm-tex-levels t0 t1)))
         (bytes (gxm-format-bytes code)) (block (gxm-format-block-side code)))
    (declare (type u32 t0 t1 t2 t3 fmt code type w h levels bytes block))
    (setf (gs texture u enable) 0)
    (when (or (= code 0) (= (gxm-tex-data t2) 0))
      (return-from gxm-derive-texture 0))
    (setf (gs texture u enable) 1
          (gs texture u kind) (if (or (= type +tex-cube+) (= type +tex-cube-arbitrary+))
                                  (gfx-code texture-kind cube) (gfx-code texture-kind d2))
          (gs texture u format) code
          (gs texture u address) (gxm-tex-data t2)
          (gs texture u layout) (case type
                                  ((3 6) (gfx-code texture-layout linear))
                                  (4 (gfx-code texture-layout tile32))
                                  (otherwise (gfx-code texture-layout morton-yx)))
          (gs texture u pitch) (gxm-level-stride type (gxm-tex-stride t0) w bytes block 0)
          (gs texture u width) w (gs texture u height) h (gs texture u depth) 1
          (gs texture u levels) levels
          (gs texture u swizzle-r) (gxm-texture-swizzle fmt 0) (gs texture u swizzle-g) (gxm-texture-swizzle fmt 1)
          (gs texture u swizzle-b) (gxm-texture-swizzle fmt 2) (gs texture u swizzle-a) (gxm-texture-swizzle fmt 3)
          ;; SceGxmTextureGammaMode: R (1), GR (3): those channels are sRGB
          (gs texture u srgb) (case (gxm-tex-gamma t0) (1 7) (3 3) (otherwise 0))
          (gs texture u unnormalized) (if (logbitp 31 t3) 0 1)
          (gs texture u clut-address) (gxm-tex-palette t3)
          (gs texture u clut-format) (if (= (gxm-texture-class fmt) +gxm-class-plain+) 0 #x1500C)
          ;; how the GPU reads it: plain, a palette, YUV (format.lisp)
          (gs texture u tile-mode) (gxm-texture-class fmt)
          (gs sampler u address-u) (gxm-address-mode (gxm-tex-uaddr t0))
          (gs sampler u address-v) (gxm-address-mode (gxm-tex-vaddr t0))
          (gs sampler u address-w) (gfx-code address-mode clamp-to-edge)
          (gs sampler u mag-filter) (if (= (gxm-tex-mag-filter t0) 0) (gfx-code filter nearest) (gfx-code filter linear))
          ;; a strided texture keeps its stride where the min filter would be: its min filter is its mag filter
          (gs sampler u min-filter) (if (or (and strided (= (gxm-tex-mag-filter t0) 0))
                                            (and (not strided) (= (gxm-tex-min-filter t0) 0)))
                                        (gfx-code filter nearest) (gfx-code filter linear))
          (gs sampler u mipmap-mode) (cond ((or strided (= levels 1)) (gfx-code mipmap-mode none))
                                           ((= (gxm-tex-mip-filter t0) 1) (gfx-code mipmap-mode linear))
                                           (t (gfx-code mipmap-mode nearest)))
          ;; the LOD bias: 31 is none, a step an eighth of a level (unverified)
          (gs sampler u lod-bias) (if strided 0.0 (/ (float (- (gxm-tex-lod-bias t0) 31) 1.0) 8.0))
          (gs sampler u min-lod) 0.0
          (gs sampler u max-lod) (float (- levels 1) 1.0)
          (gs sampler u anisotropy) 1.0
          (gs sampler u compare-enable) 0
          (gs sampler u border-r) 0.0 (gs sampler u border-g) 0.0 (gs sampler u border-b) 0.0
          (gs sampler u border-a) 0.0)
    1))

(defun gxm-derive (g)
  "the abstract state of G's draw"
  (declare (type sgx g))
  (let* ((gfx (sgx-gfx g)) (cf (gxm-color-format (sgx-color-format g)))
         (color (if (and (/= (sgx-color-data g) 0) (/= cf 0)) 1 0))
         (zf (gxm-depth-format (sgx-depth-format g)))
         (has-stencil (if (and (/= zf 0) (or (= zf #x15201) (= zf #x15203))) 1 0))
         (w (if (= color 1) (sgx-color-width g) (sgx-target-width g)))
         (h (if (= color 1) (sgx-color-height g) (sgx-target-height g)))
         (bi (sgx-blend-info g)) (frag (if (= (aref (sgx-fragment-enable g) 0) 0) 1 0)))
    (declare (type u32 cf color zf has-stencil w h bi frag))
    ;; targets
    (setf (gs color-target count) color (gs blend count) 1
          (gs color-target 0 format) (if (= color 1) cf 0)
          (gs attachment 0 address) (if (= color 1) (sgx-color-data g) 0)
          (gs attachment 0 pitch) (* (sgx-color-stride g) (gxm-color-bytes (sgx-color-format g)))
          (gs attachment 0 layout) (gxm-surface-layout (sgx-color-type g))
          (gs pass width) w (gs pass height) h
          (gs depth-target format) zf (gs depth-target stencil-format) (if (= has-stencil 1) zf 0)
          (gs depth-attachment address) (if (= zf 0) 0 (if (/= (sgx-depth-data g) 0) (sgx-depth-data g) (sgx-stencil-data g)))
          (gs depth-attachment pitch) (* (sgx-depth-stride g) (if (= zf #x15200) 2 4))
          (gs depth-attachment layout) (gxm-surface-layout (sgx-depth-tiled g))
          (gs multisample samples) (case (sgx-target-msaa g) (1 2) (2 4) (otherwise 1)))
    ;; programs and geometry
    (setf (gs program (gfx-code shade-stage vertex) identity) (sgx-vertex-gxp g) (gs program (gfx-code shade-stage fragment) identity) (sgx-fragment-gxp g)
          (gs primitive topology) (case (ldb (byte 3 26) (sgx-primitive g))
                                    (1 (gfx-code topology line-list)) (2 (gfx-code topology point-list))
                                    (3 (gfx-code topology triangle-strip)) (4 (gfx-code topology triangle-fan))
                                    (otherwise (gfx-code topology triangle-list)))
          (gs primitive restart) 0
          (gs index type) (if (= (sgx-index-format g) 0) (gfx-code index-type uint16) (gfx-code index-type uint32))
          (gs index address) (sgx-indices g)
          (gs raster polygon-mode-front) (gxm-polygon-mode (aref (sgx-polygon-mode g) 0))
          (gs raster polygon-mode-back) (gxm-polygon-mode (aref (sgx-polygon-mode g) (if (= (sgx-two-sided g) 0) 0 1)))
          (gs raster cull-mode) (if (= (sgx-cull g) 0) (gfx-code cull-mode none) (gfx-code cull-mode back))
          (gs raster front-face) (if (= (sgx-cull g) 2) (gfx-code front-face clockwise)
                                     (gfx-code front-face counter-clockwise))
          (gs raster depth-clamp) 1)
    ;; the vertex input: attribute i (location i) from its stream, its SceGxmAttributeFormat and component
    ;; count as a core format (format.lisp); a stream's stride and address
    (setf (gs vertex-binding count) (sgx-stream-count g))
    (dotimes (i 16)
      (setf (gs vertex-attribute i enable) (if (< i (sgx-attr-count g)) 1 0)
            (gs vertex-attribute i binding) (aref (sgx-attr-stream g) i)
            (gs vertex-attribute i format) (gxm-attribute-format (aref (sgx-attr-format g) i)
                                                                 (aref (sgx-attr-components g) i))
            (gs vertex-attribute i offset) (aref (sgx-attr-offset g) i)
            (gs vertex-binding i stride) (aref (sgx-stream-stride g) i)
            (gs vertex-buffer i address) (aref (sgx-stream-address g) i)))
    ;; viewport and scissor
    (let ((v (sgx-viewport g)))
      (setf (gs viewport count) 1)
      (if (= (sgx-viewport-on g) 1)
          (setf (gs viewport 0 x) (- (aref v 0) (aref v 1)) (gs viewport 0 width) (* 2.0 (aref v 1))
                (gs viewport 0 y) (- (aref v 2) (aref v 3)) (gs viewport 0 height) (* 2.0 (aref v 3)))
          (setf (gs viewport 0 x) 0.0 (gs viewport 0 width) (float w 1.0) (gs viewport 0 y) 0.0
                (gs viewport 0 height) (float h 1.0)))
      (setf (gs viewport 0 min-depth) 0.0 (gs viewport 0 max-depth) 1.0))
    (setf (gs scissor count) 1)
    (case (sgx-region-mode g)
      (#x80000000
       (let ((x0 (min (sgx-clip-x0 g) w)) (y0 (min (sgx-clip-y0 g) h))
             (x1 (min (+ (sgx-clip-x1 g) 1) w)) (y1 (min (+ (sgx-clip-y1 g) 1) h)))
         (declare (type u32 x0 y0 x1 y1))
         (setf (gs scissor 0 x) x0 (gs scissor 0 y) y0
               (gs scissor 0 width) (if (> x1 x0) (- x1 x0) 0) (gs scissor 0 height) (if (> y1 y0) (- y1 y0) 0))))
      (#x40000000 (setf (gs scissor 0 x) 0 (gs scissor 0 y) 0 (gs scissor 0 width) 0 (gs scissor 0 height) 0))
      (otherwise (setf (gs scissor 0 x) 0 (gs scissor 0 y) 0 (gs scissor 0 width) w (gs scissor 0 height) h)))
    ;; depth and stencil
    (setf (gs depth test) (if (= zf 0) 0 1)
          (gs depth write) (if (and (/= zf 0) (= (aref (sgx-depth-write g) 0) 0)) 1 0)
          (gs depth compare) (gxm-compare (ldb (byte 3 22) (aref (sgx-depth-func g) 0)))
          (gs stencil test) has-stencil)
    (dotimes (face 2)
      (let ((s (if (and (= face 1) (/= (sgx-two-sided g) 0)) 1 0)))
        (declare (type u32 s))
        (setf (gs stencil-face face fail-op) (gxm-stencil-op (aref (sgx-stencil-fail g) s))
              (gs stencil-face face depth-fail-op) (gxm-stencil-op (aref (sgx-stencil-zfail g) s))
              (gs stencil-face face pass-op) (gxm-stencil-op (aref (sgx-stencil-pass g) s))
              (gs stencil-face face compare) (gxm-compare (ldb (byte 3 25) (aref (sgx-stencil-func g) s)))
              (gs stencil-face face compare-mask) (logand (aref (sgx-stencil-cmask g) s) #xFF)
              (gs stencil-face face write-mask) (logand (aref (sgx-stencil-wmask g) s) #xFF)
              (gs stencil-face face reference) (logand (aref (sgx-stencil-ref g) s) #xFF))))
    ;; blending: SceGxmColorMask A R G B in bits 0..3 -> R G B A
    (let ((cfn (ldb (byte 4 8) bi)) (afn (ldb (byte 4 12) bi)) (m (ldb (byte 4 0) bi)))
      (declare (type u32 cfn afn m))
      (setf (gs blend 0 enable) (if (and (= (sgx-blend-on g) 1) (or (/= cfn 0) (/= afn 0))) 1 0)
            (gs blend 0 src-color) (if (= cfn 0) (gfx-code blend-factor one) (gxm-blend-factor (ldb (byte 4 16) bi)))
            (gs blend 0 dst-color) (if (= cfn 0) (gfx-code blend-factor zero) (gxm-blend-factor (ldb (byte 4 20) bi)))
            (gs blend 0 color-op) (gxm-blend-op cfn)
            (gs blend 0 src-alpha) (if (= afn 0) (gfx-code blend-factor one) (gxm-blend-factor (ldb (byte 4 24) bi)))
            (gs blend 0 dst-alpha) (if (= afn 0) (gfx-code blend-factor zero) (gxm-blend-factor (ldb (byte 4 28) bi)))
            (gs blend 0 alpha-op) (gxm-blend-op afn)
            (gs blend 0 write-mask) (if (= frag 0)
                                        0
                                        (logior (ldb (byte 1 1) m) (ash (ldb (byte 1 2) m) 1) (ash (ldb (byte 1 3) m) 2)
                                                (ash (ldb (byte 1 0) m) 3))))))
  nil)

(defun gxm-trace-draw (g)
  "at --log 2: one line per draw"
  (declare (type sgx g))
  (when (>= *fmt-verbose* 2)
    (let ((gfx (sgx-gfx g)))
      (say 2 "gxm: draw " (udec (sgx-draws g)) " prim " (hex (sgx-primitive g) 8) " n " (udec (sgx-count g))
           " vp " (hex (sgx-vertex-gxp g) 8) " fp " (hex (sgx-fragment-gxp g) 8)
           " rt " (hex (sgx-color-data g) 8) " " (udec (gs pass width)) "x" (udec (gs pass height))
           " fmt " (hex (sgx-color-format g) 8) " z " (hex (sgx-depth-format g) 8)
           " cull " (udec (sgx-cull g)) " blend " (udec (sgx-blend-on g)) " " (hex (sgx-blend-info g) 8))))
  nil)

(defun gxm-index (g k)
  "index K of G's draw (16 or 32-bit)"
  (declare (type sgx g) (type u32 k))
  (if (= (sgx-index-format g) 0)
      (mem-read 16 (wrap 32 (+ (sgx-indices g) (* 2 k))) :le)
      (mem-read 32 (wrap 32 (+ (sgx-indices g) (* 4 k))) :le)))

(defun gxm-max-index (g)
  "the largest index G's draw reads"
  (declare (type sgx g))
  (let ((m 0))
    (declare (type u32 m))
    (dotimes (k (sgx-count g) m) (setq m (max m (gxm-index g k))))))
