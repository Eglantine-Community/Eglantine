;;;; state.lisp - a Direct3D 8 device's state, as its calls (cmd.lisp) set it: what DERIVE reads.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The device's render states and texture stage states that the described calls set, each a value of the API
;;;; ([MINGW-D3D8] d3d8types.h: D3DCULL, D3DBLEND, D3DBLENDOP, D3DTEXTUREOP, D3DTA_*, ...), and what an object
;;;; (a surface, a texture) is to a draw: its address, format, size and pitch, as the calls give them. The
;;;; defaults are a new device's [D3D8-SDK] *(unverified)*: cull CCW, blending off with ONE and ZERO, ADD,
;;;; Gouraud shading, stage 0 MODULATE (colour) and SELECTARG1 (alpha) of TEXTURE and CURRENT, the other
;;;; stages DISABLE, point filters, WRAP.

(in-package :hostisa.d3d8)

(defconstant +d8-stages+ 4 "the texture stages described: the D600's 855GM has 4 (MaxTextureBlendStages)")

(defmacro d8-stage-array (init)
  `(make-array 4 :element-type 'u32 :initial-element ,init))

(defstruct (d8 (:conc-name d8-))
  (gfx (make-gfx) :type gfx)
  ;; the render target (0 address: none): D3DFORMAT, size, pitch in bytes
  (rt-address 0 :type u32) (rt-format 0 :type u32) (rt-width 0 :type u32) (rt-height 0 :type u32)
  (rt-pitch 0 :type u32)
  ;; D3DVIEWPORT8
  (vp-x 0 :type u32) (vp-y 0 :type u32) (vp-width 0 :type u32) (vp-height 0 :type u32)
  (vp-min-z 0.0 :type single-float) (vp-max-z 1.0 :type single-float)
  ;; render states
  (cull 3 :type u32) (shade 2 :type u32)
  (blend-on 0 :type u32) (src-blend 2 :type u32) (dest-blend 1 :type u32) (blend-op 1 :type u32)
  (write-mask #xF :type u32)
  (alpha-test 0 :type u32) (alpha-func 8 :type u32) (alpha-ref 0 :type u32)
  (tfactor #xFFFFFFFF :type u32)
  ;; the vertex shader (an FVF) and stream 0
  (fvf 0 :type u32) (stream-address 0 :type u32) (stream-stride 0 :type u32)
  ;; texture stage states, a stage an element
  (color-op (let ((a (d8-stage-array 1))) (setf (aref a 0) 4) a) :type (simple-array u32 (4)))
  (color-arg0 (d8-stage-array 1) :type (simple-array u32 (4)))
  (color-arg1 (d8-stage-array 2) :type (simple-array u32 (4)))
  (color-arg2 (d8-stage-array 1) :type (simple-array u32 (4)))
  (alpha-op (let ((a (d8-stage-array 1))) (setf (aref a 0) 2) a) :type (simple-array u32 (4)))
  (alpha-arg0 (d8-stage-array 1) :type (simple-array u32 (4)))
  (alpha-arg1 (d8-stage-array 2) :type (simple-array u32 (4)))
  (alpha-arg2 (d8-stage-array 1) :type (simple-array u32 (4)))
  (mag-filter (d8-stage-array 1) :type (simple-array u32 (4)))
  (min-filter (d8-stage-array 1) :type (simple-array u32 (4)))
  (address-u (d8-stage-array 1) :type (simple-array u32 (4)))
  (address-v (d8-stage-array 1) :type (simple-array u32 (4)))
  ;; the textures (0 address: none): D3DFORMAT, size, pitch in bytes
  (tex-address (d8-stage-array 0) :type (simple-array u32 (4)))
  (tex-format (d8-stage-array 0) :type (simple-array u32 (4)))
  (tex-width (d8-stage-array 0) :type (simple-array u32 (4)))
  (tex-height (d8-stage-array 0) :type (simple-array u32 (4)))
  (tex-pitch (d8-stage-array 0) :type (simple-array u32 (4)))
  ;; the draw: D3DPRIMITIVETYPE, primitives, counters
  (primitive 0 :type u32) (count 0 :type u32) (draws 0 :type u64))

(defun d3d8-reset (g)
  "a new device's state"
  (declare (type d8 g))
  (setf (d8-rt-address g) 0 (d8-cull g) 3 (d8-shade g) 2 (d8-blend-on g) 0 (d8-src-blend g) 2 (d8-dest-blend g) 1
        (d8-blend-op g) 1 (d8-write-mask g) #xF (d8-alpha-test g) 0 (d8-alpha-func g) 8 (d8-alpha-ref g) 0
        (d8-tfactor g) #xFFFFFFFF (d8-fvf g) 0)
  (dotimes (s 4)
    (setf (aref (d8-color-op g) s) (if (= s 0) 4 1) (aref (d8-alpha-op g) s) (if (= s 0) 2 1)
          (aref (d8-color-arg0 g) s) 1 (aref (d8-color-arg1 g) s) 2 (aref (d8-color-arg2 g) s) 1
          (aref (d8-alpha-arg0 g) s) 1 (aref (d8-alpha-arg1 g) s) 2 (aref (d8-alpha-arg2 g) s) 1
          (aref (d8-mag-filter g) s) 1 (aref (d8-min-filter g) s) 1
          (aref (d8-address-u g) s) 1 (aref (d8-address-v g) s) 1 (aref (d8-tex-address g) s) 0))
  nil)
