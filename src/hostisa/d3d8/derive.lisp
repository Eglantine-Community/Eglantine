;;;; derive.lisp - a Direct3D 8 device's state as the abstract graphics state, at each draw.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; D3D8-DERIVE gives the parts of the abstract state (src/core/gfx.lisp, docs/gfx.md) a draw needs from the
;;;; device's state (state.lisp), as src/isa/gxm/derive.lisp does from SceGxm's. The values are [MINGW-D3D8]
;;;; d3d8types.h's; the meanings [D3D8-SDK]'s, those the device was asked about measured on the D600
;;;; (tests/hostisa/d3d8clip.c, 2026-12-14):
;;;;
;;;;   target     colour target 0: the render target's format (format.lisp's code), address, pitch, linear;
;;;;              the pass its size. No depth surface is described: depth is off
;;;;   vertices   the FVF's elements from stream 0, in its order: XYZRHW (attribute 0, four floats: a position
;;;;              in pixels, the fixed function's), DIFFUSE (attribute 1, a D3DCOLOR), TEX1 (attribute 2, two
;;;;              floats). The vertex program's identity is #x1D800000 + the FVF: the fixed function of it
;;;;   viewport   with XYZRHW the positions are pixels already: the viewport is the pass. The device's viewport
;;;;              clips them (measured: a quad over a 64 x 64 target, the viewport (16, 16, 32, 32), wrote the
;;;;              1024 pixels inside it and none out): the scissor is the viewport's rectangle
;;;;   raster     a pixel is drawn when its centre, at integer coordinates, is covered (measured: corners at
;;;;              (7.5, 7.5) and (23.5, 23.5) wrote rows and columns 8 to 23); cull: D3DCULL_CW culls the
;;;;              triangles clockwise on the screen, D3DCULL_CCW the counter-clockwise ones; D3DSHADE_FLAT the
;;;;              first vertex's colour
;;;;   blend      D3DRS_ALPHABLENDENABLE, SRCBLEND, DESTBLEND, BLENDOP on attachment 0, the same factors for
;;;;              alpha; COLORWRITEENABLE's bits R G B A are the write mask's
;;;;   alpha test D3DRS_ALPHATESTENABLE, ALPHAFUNC (D3DCMP), ALPHAREF / 255
;;;;   stages     the texture stages up to the first whose COLOROP is DISABLE, as texture-environment stages:
;;;;              SELECTARG1 and 2 replace, MODULATE (2X, 4X: the scale), ADD, ADDSIGNED (2X), SUBTRACT, the
;;;;              BLEND...ALPHA ops interpolate by that alpha, DOTPRODUCT3, MULTIPLYADD (ARG0 + ARG1 ARG2),
;;;;              LERP (ARG0 ARG1 + (1 - ARG0) ARG2); an argument's DIFFUSE is the shade, CURRENT the stage
;;;;              before (the shade at stage 0), TEXTURE the stage's texture, TFACTOR the constant
;;;;              (D3DRS_TEXTUREFACTOR); COMPLEMENT and ALPHAREPLICATE the operand. Stage s samples texture s;
;;;;              the texture's fields are its SetTexture's, enabled when a stage up to the first DISABLE has one
;;;;              The ops not described (ADDSMOOTH, the PM ops, PREMODULATE, the MODULATE...ADD ops,
;;;;              BUMPENVMAP) are not in the calls' domains: no plan makes them

(in-package :hostisa.d3d8)

(defun d3d8-compare (f)
  "D3DCMPFUNC (never less equal lessequal greater notequal greaterequal always: 1..8) as the canonical compare-op"
  (declare (type u32 f))
  (case f
    (1 (gfx-code compare-op never)) (2 (gfx-code compare-op less)) (3 (gfx-code compare-op equal))
    (4 (gfx-code compare-op less-or-equal)) (5 (gfx-code compare-op greater)) (6 (gfx-code compare-op not-equal))
    (7 (gfx-code compare-op greater-or-equal)) (otherwise (gfx-code compare-op always))))

(defun d3d8-blend-factor (f)
  "D3DBLEND (1..11) as the canonical blend-factor"
  (declare (type u32 f))
  (case f
    (1 (gfx-code blend-factor zero)) (3 (gfx-code blend-factor src-color))
    (4 (gfx-code blend-factor one-minus-src-color)) (5 (gfx-code blend-factor src-alpha))
    (6 (gfx-code blend-factor one-minus-src-alpha)) (7 (gfx-code blend-factor dst-alpha))
    (8 (gfx-code blend-factor one-minus-dst-alpha)) (9 (gfx-code blend-factor dst-color))
    (10 (gfx-code blend-factor one-minus-dst-color)) (11 (gfx-code blend-factor src-alpha-saturate))
    (otherwise (gfx-code blend-factor one))))

(defun d3d8-blend-op (o)
  "D3DBLENDOP (add subtract revsubtract min max: 1..5) as the canonical blend-op"
  (declare (type u32 o))
  (case o
    (2 (gfx-code blend-op subtract)) (3 (gfx-code blend-op reverse-subtract)) (4 (gfx-code blend-op min))
    (5 (gfx-code blend-op max)) (otherwise (gfx-code blend-op add))))

(defun d3d8-arg-source (arg stage)
  "a D3DTA argument's source at STAGE as the canonical env-source"
  (declare (type u32 arg stage))
  (case (logand arg 15)
    (0 (gfx-code env-source shade))
    (1 (if (= stage 0) (gfx-code env-source shade) (gfx-code env-source previous)))
    (2 (case stage
         (0 (gfx-code env-source texture0)) (1 (gfx-code env-source texture1)) (2 (gfx-code env-source texture2))
         (otherwise (gfx-code env-source texture3))))
    (3 (gfx-code env-source constant))
    (otherwise (gfx-code env-source zero))))

(defun d3d8-arg-operand (arg alpha)
  "a D3DTA argument's modifiers as the canonical env-operand: ALPHAREPLICATE (#x20), or an alpha argument
   (ALPHA 1), reads the alpha; COMPLEMENT (#x10) its one minus"
  (declare (type u32 arg alpha))
  (let ((c (logbitp 4 arg)))
    (if (or (= alpha 1) (logbitp 5 arg))
        (if c (gfx-code env-operand one-minus-alpha) (gfx-code env-operand alpha))
        (if c (gfx-code env-operand one-minus-color) (gfx-code env-operand color)))))

(defun d3d8-op (op)
  "D3DTEXTUREOP as the canonical env-op"
  (declare (type u32 op))
  (case op
    ((2 3) (gfx-code env-op replace)) ((4 5 6) (gfx-code env-op modulate)) (7 (gfx-code env-op add))
    ((8 9) (gfx-code env-op add-signed)) (10 (gfx-code env-op subtract))
    ((12 13 14 16 26) (gfx-code env-op interpolate)) (24 (gfx-code env-op dot3-rgba))
    (25 (gfx-code env-op multiply-add)) (otherwise (gfx-code env-op replace))))

(defun d3d8-op-scale (op)
  "the scale of D3DTEXTUREOP OP: the 2X and 4X ops'"
  (declare (type u32 op))
  (case op ((5 9) 2) (6 4) (otherwise 1)))

(defun d3d8-blend-c (op)
  "the D3DTA argument a BLEND...ALPHA op interpolates by (its alpha), else #xFF"
  (declare (type u32 op))
  (case op (12 0) (13 2) (14 3) (16 1) (otherwise #xFF)))

(defmacro d3d8-derive-operands (g s alpha op-acc a0 a1 a2 src0 src1 src2 opd0 opd1 opd2)
  "the env stage S's colour (ALPHA 0) or alpha (1) sources and operands from OP-ACC and arguments A0 A1 A2: the
   op's arguments in env's order A B C"
  `(let* ((op (aref (,op-acc ,g) ,s)) (bc (d3d8-blend-c op))
          (x (if (= op 3) (aref (,a2 ,g) ,s) (aref (,a1 ,g) ,s)))
          (y (aref (,a2 ,g) ,s))
          (z (cond ((/= bc #xFF) (logior bc #x20)) ((= op 25) (aref (,a0 ,g) ,s)) ((= op 26) (aref (,a0 ,g) ,s))
                   (t 0))))
     (declare (type u32 op bc x y z))
     (setf (gs env-stage ,s ,src0) (d3d8-arg-source x ,s) (gs env-stage ,s ,opd0) (d3d8-arg-operand x ,alpha)
           (gs env-stage ,s ,src1) (d3d8-arg-source y ,s) (gs env-stage ,s ,opd1) (d3d8-arg-operand y ,alpha)
           (gs env-stage ,s ,src2) (d3d8-arg-source z ,s)
           (gs env-stage ,s ,opd2) (d3d8-arg-operand z (if (/= bc #xFF) 1 ,alpha)))))

(defun d3d8-derive-stages (g gfx)
  "the texture stages as env stages; the textures and samplers of the stages that read them"
  (declare (type d8 g) (type gfx gfx))
  (let ((n 0) (tf (d8-tfactor g)))
    (declare (type u32 n tf))
    (loop while (and (< n 4) (/= (aref (d8-color-op g) n) 1)) do (setq n (+ n 1)))
    (setf (gs env-stage count) n
          (gs env-buffer color) 0)
    (dotimes (s n)
      ;; LERP's and MULTIPLYADD's ARG0 is env's C: A B C are ARG1 ARG2 ARG0
      (d3d8-derive-operands g s 0 d8-color-op d8-color-arg0 d8-color-arg1 d8-color-arg2
                            color-source0 color-source1 color-source2 color-operand0 color-operand1 color-operand2)
      (d3d8-derive-operands g s 1 d8-alpha-op d8-alpha-arg0 d8-alpha-arg1 d8-alpha-arg2
                            alpha-source0 alpha-source1 alpha-source2 alpha-operand0 alpha-operand1 alpha-operand2)
      (setf (gs env-stage s color-op) (d3d8-op (aref (d8-color-op g) s))
            (gs env-stage s alpha-op) (d3d8-op (aref (d8-alpha-op g) s))
            (gs env-stage s color-scale) (d3d8-op-scale (aref (d8-color-op g) s))
            (gs env-stage s alpha-scale) (d3d8-op-scale (aref (d8-alpha-op g) s))
            ;; D3DCOLOR #xAARRGGBB as the stage's #xAABBGGRR
            (gs env-stage s constant) (logior (logand tf #xFF00FF00) (ash (logand tf #xFF) 16)
                                              (logand (ash tf -16) #xFF))
            (gs env-stage s buffer-color) 0 (gs env-stage s buffer-alpha) 0))
    (dotimes (u 4)
      (let ((a (aref (d8-tex-address g) u)))
        (declare (type u32 a))
        ;; the texture's fields always; ENABLE: a stage reads it
        (setf (gs texture u enable) (if (and (< u n) (/= a 0)) 1 0))
        (progn
          (setf (gs texture u kind) (gfx-code texture-kind d2)
                (gs texture u format) (d3d8-format-code (aref (d8-tex-format g) u))
                (gs texture u address) a (gs texture u layout) (gfx-code texture-layout linear)
                (gs texture u pitch) (aref (d8-tex-pitch g) u)
                (gs texture u width) (aref (d8-tex-width g) u) (gs texture u height) (aref (d8-tex-height g) u)
                (gs texture u depth) 1 (gs texture u levels) 1
                (gs sampler u mag-filter) (if (= (aref (d8-mag-filter g) u) 2) (gfx-code filter linear) (gfx-code filter nearest))
                (gs sampler u min-filter) (if (= (aref (d8-min-filter g) u) 2) (gfx-code filter linear) (gfx-code filter nearest))
                (gs sampler u mipmap-mode) (gfx-code mipmap-mode none)
                (gs sampler u address-u) (case (aref (d8-address-u g) u)
                                           (2 (gfx-code address-mode mirrored-repeat)) (3 (gfx-code address-mode clamp-to-edge))
                                           (4 (gfx-code address-mode clamp-to-border)) (otherwise (gfx-code address-mode repeat)))
                (gs sampler u address-v) (case (aref (d8-address-v g) u)
                                           (2 (gfx-code address-mode mirrored-repeat)) (3 (gfx-code address-mode clamp-to-edge))
                                           (4 (gfx-code address-mode clamp-to-border)) (otherwise (gfx-code address-mode repeat))))))))
  nil)

(defun d3d8-derive (g)
  "the abstract state of G's draw"
  (declare (type d8 g))
  (let* ((gfx (d8-gfx g)) (color (if (/= (d8-rt-address g) 0) 1 0))
         (w (d8-rt-width g)) (h (d8-rt-height g)) (fvf (d8-fvf g))
         (x0 (min (d8-vp-x g) w)) (y0 (min (d8-vp-y g) h))
         (x1 (min (+ (d8-vp-x g) (d8-vp-width g)) w)) (y1 (min (+ (d8-vp-y g) (d8-vp-height g)) h))
         (diffuse (if (logbitp 6 fvf) 1 0)) (tex (ldb (byte 4 8) fvf)))
    (declare (type u32 color w h fvf x0 y0 x1 y1 diffuse tex))
    ;; the target
    (setf (gs color-target count) color (gs blend count) 1
          (gs color-target 0 format) (if (= color 1) (d3d8-format-code (d8-rt-format g)) 0)
          (gs attachment 0 address) (d8-rt-address g) (gs attachment 0 pitch) (d8-rt-pitch g)
          (gs attachment 0 layout) (gfx-code texture-layout linear)
          (gs pass width) w (gs pass height) h
          (gs depth-target format) 0 (gs depth-target stencil-format) 0 (gs depth test) 0 (gs depth write) 0
          (gs stencil test) 0 (gs multisample samples) 1)
    ;; the vertices: the fixed function of the FVF, from stream 0
    (setf (gs program (gfx-code shade-stage vertex) identity) (+ #x1D800000 fvf)
          (gs program (gfx-code shade-stage fragment) identity) 0
          (gs vertex-binding count) 1
          (gs vertex-binding 0 stride) (d8-stream-stride g)
          (gs vertex-buffer 0 address) (d8-stream-address g)
          (gs vertex-attribute 0 enable) (if (logbitp 2 fvf) 1 0) (gs vertex-attribute 0 binding) 0
          (gs vertex-attribute 0 format) #x1D100 (gs vertex-attribute 0 offset) 0
          (gs vertex-attribute 1 enable) diffuse (gs vertex-attribute 1 binding) 0
          (gs vertex-attribute 1 format) #x1D101 (gs vertex-attribute 1 offset) 16
          (gs vertex-attribute 2 enable) (if (> tex 0) 1 0) (gs vertex-attribute 2 binding) 0
          (gs vertex-attribute 2 format) #x1D102 (gs vertex-attribute 2 offset) (+ 16 (* 4 diffuse)))
    ;; the primitive
    (setf (gs primitive topology) (case (d8-primitive g)
                                    (1 (gfx-code topology point-list)) (2 (gfx-code topology line-list))
                                    (3 (gfx-code topology line-strip)) (5 (gfx-code topology triangle-strip))
                                    (6 (gfx-code topology triangle-fan)) (otherwise (gfx-code topology triangle-list)))
          (gs primitive restart) 0
          (gs raster cull-mode) (if (= (d8-cull g) 1) (gfx-code cull-mode none) (gfx-code cull-mode back))
          (gs raster front-face) (if (= (d8-cull g) 2) (gfx-code front-face counter-clockwise)
                                     (gfx-code front-face clockwise))
          (gs raster polygon-mode-front) (gfx-code polygon-mode fill)
          (gs raster polygon-mode-back) (gfx-code polygon-mode fill)
          (gs raster shade-model) (if (= (d8-shade g) 1) (gfx-code shade-model flat) (gfx-code shade-model smooth))
          (gs raster provoking-vertex) (gfx-code provoking-vertex first-vertex)
          (gs raster rules) (gfx-code raster-rules vulkan))
    ;; the viewport is the pass (the positions are pixels); the scissor the device's viewport
    (setf (gs viewport count) 1
          (gs viewport 0 x) 0.0 (gs viewport 0 y) 0.0 (gs viewport 0 width) (float w 1.0)
          (gs viewport 0 height) (float h 1.0)
          (gs viewport 0 min-depth) (d8-vp-min-z g) (gs viewport 0 max-depth) (d8-vp-max-z g)
          (gs scissor count) 1 (gs scissor 0 x) x0 (gs scissor 0 y) y0
          (gs scissor 0 width) (if (> x1 x0) (- x1 x0) 0) (gs scissor 0 height) (if (> y1 y0) (- y1 y0) 0))
    ;; blending and the alpha test
    (setf (gs blend 0 enable) (d8-blend-on g)
          (gs blend 0 src-color) (if (= (d8-blend-on g) 1) (d3d8-blend-factor (d8-src-blend g)) (gfx-code blend-factor one))
          (gs blend 0 dst-color) (if (= (d8-blend-on g) 1) (d3d8-blend-factor (d8-dest-blend g)) (gfx-code blend-factor zero))
          (gs blend 0 color-op) (if (= (d8-blend-on g) 1) (d3d8-blend-op (d8-blend-op g)) (gfx-code blend-op add))
          (gs blend 0 src-alpha) (gs blend 0 src-color) (gs blend 0 dst-alpha) (gs blend 0 dst-color)
          (gs blend 0 alpha-op) (gs blend 0 color-op)
          (gs blend 0 write-mask) (logand (d8-write-mask g) #xF)
          (gs alpha-test enable) (d8-alpha-test g)
          (gs alpha-test compare) (d3d8-compare (d8-alpha-func g))
          (gs alpha-test reference) (/ (float (logand (d8-alpha-ref g) #xFF) 1.0) 255.0))
    (d3d8-derive-stages g gfx))
  nil)
