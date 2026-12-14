;;;; cmd.lisp - Direct3D 8's device calls as instructions: their parameters and their effect on its state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The calls of IDirect3DDevice8 a fixed-function draw makes, described as SceGxm's are (src/isa/gxm/cmd.lisp):
;;;; a call's arguments are its operands, its meaning what it does to the state of state.lisp, which D3D8-DERIVE
;;;; (derive.lisp) gives as the abstract graphics state. The shared planner (src/core/callplan.lisp) inverts them:
;;;; the calls and arguments that give the state a presenter wants. A render state or texture stage state is a
;;;; call of its own (SetRenderState and SetTextureStageState with that state's name), its value's domain the
;;;; values derive.lisp describes ([MINGW-D3D8] d3d8types.h):
;;;;
;;;;   (defd3d8 name "IDirect3DDevice8::Method(STATE)" ((param domain) ...) "doc" body...)
;;;;
;;;; defines (D3D8-<NAME> g param...). Domains: u32 f32 any value, (enum v ...) one of the values, (field pos
;;;; width) the values k << pos. An object (a surface, a texture) is its address, D3DFORMAT, size and pitch:
;;;; the resolute keeps the objects and gives a call the one at the address.
;;;;
;;;; Not described, so no plan makes them: D3DBLEND_BOTHSRCALPHA and BOTHINVSRCALPHA (they set DESTBLEND too),
;;;; D3DTA_SPECULAR and TEMP, the texture ops derive.lisp names as not described, depth buffers, index buffers.

(in-package :hostisa.d3d8)

(defcallapi d3d8 :title "Direct3D 8" :package :hostisa.d3d8 :state d8 :place-prefix "D8-" :fn-prefix "D3D8-"
            :make make-d8 :derive d3d8-derive :gfx d8-gfx :host-call d3d8-host-call)

;; (defd3d8 name "IDirect3DDevice8::Method" ((param domain) ...) "doc" body...): a call, DEFAPICMD's
(defmacro defd3d8 (name c-name params &body body)
  `(defapicmd d3d8 ,name ,c-name ,params ,@body))

;;; ---- the target and the viewport ----------------------------------------------------------------------

;; a render target of D3DFORMAT A8R8G8B8 X8R8G8B8 R5G6B5 X1R5G5B5 A1R5G5B5 (21..25), PITCH bytes a row
(defd3d8 set-render-target "IDirect3DDevice8::SetRenderTarget"
    ((address u32) (format (enum 21 22 23 24 25)) (width u32) (height u32) (pitch u32))
  "the render target, without a depth surface"
  (setf (d8-rt-address g) address (d8-rt-format g) format (d8-rt-width g) width (d8-rt-height g) height
        (d8-rt-pitch g) pitch))

(defd3d8 set-viewport "IDirect3DDevice8::SetViewport"
    ((x u32) (y u32) (width u32) (height u32) (min-z f32) (max-z f32))
  "D3DVIEWPORT8: with pretransformed vertices, the rectangle drawn in (derive.lisp)"
  (setf (d8-vp-x g) x (d8-vp-y g) y (d8-vp-width g) width (d8-vp-height g) height (d8-vp-min-z g) min-z
        (d8-vp-max-z g) max-z))

;;; ---- render states ------------------------------------------------------------------------------------

;; D3DCULL: none 1, CW 2, CCW 3
(defd3d8 set-cull-mode "IDirect3DDevice8::SetRenderState(D3DRS_CULLMODE)" ((mode (enum 1 2 3)))
  (setf (d8-cull g) mode))

;; D3DSHADEMODE: flat 1, Gouraud 2
(defd3d8 set-shade-mode "IDirect3DDevice8::SetRenderState(D3DRS_SHADEMODE)" ((mode (enum 1 2)))
  (setf (d8-shade g) mode))

(defd3d8 set-alpha-blend-enable "IDirect3DDevice8::SetRenderState(D3DRS_ALPHABLENDENABLE)" ((on (enum 0 1)))
  (setf (d8-blend-on g) on))

;; D3DBLEND 1..11 (ZERO ... SRCALPHASAT)
(defd3d8 set-src-blend "IDirect3DDevice8::SetRenderState(D3DRS_SRCBLEND)"
    ((factor (enum 1 2 3 4 5 6 7 8 9 10 11)))
  (setf (d8-src-blend g) factor))

(defd3d8 set-dest-blend "IDirect3DDevice8::SetRenderState(D3DRS_DESTBLEND)"
    ((factor (enum 1 2 3 4 5 6 7 8 9 10 11)))
  (setf (d8-dest-blend g) factor))

;; D3DBLENDOP: add 1, subtract 2, revsubtract 3, min 4, max 5 (D3DPMISCCAPS_BLENDOP: the 855GM has it)
(defd3d8 set-blend-op "IDirect3DDevice8::SetRenderState(D3DRS_BLENDOP)" ((op (enum 1 2 3 4 5)))
  (setf (d8-blend-op g) op))

;; D3DCOLORWRITEENABLE_RED 1, GREEN 2, BLUE 4, ALPHA 8 (D3DPMISCCAPS_COLORWRITEENABLE: the 855GM has it)
(defd3d8 set-color-write-enable "IDirect3DDevice8::SetRenderState(D3DRS_COLORWRITEENABLE)" ((mask (field 0 4)))
  (setf (d8-write-mask g) mask))

(defd3d8 set-alpha-test-enable "IDirect3DDevice8::SetRenderState(D3DRS_ALPHATESTENABLE)" ((on (enum 0 1)))
  (setf (d8-alpha-test g) on))

;; D3DCMPFUNC 1..8
(defd3d8 set-alpha-func "IDirect3DDevice8::SetRenderState(D3DRS_ALPHAFUNC)" ((func (enum 1 2 3 4 5 6 7 8)))
  (setf (d8-alpha-func g) func))

(defd3d8 set-alpha-ref "IDirect3DDevice8::SetRenderState(D3DRS_ALPHAREF)" ((ref (field 0 8)))
  (setf (d8-alpha-ref g) ref))

;; a D3DCOLOR, #xAARRGGBB
(defd3d8 set-texture-factor "IDirect3DDevice8::SetRenderState(D3DRS_TEXTUREFACTOR)" ((color u32))
  (setf (d8-tfactor g) color))

;;; ---- vertices -----------------------------------------------------------------------------------------

;; the FVFs described: D3DFVF_XYZRHW (4), with DIFFUSE (#x40), with TEX1 (#x100)
(defd3d8 set-vertex-shader "IDirect3DDevice8::SetVertexShader" ((fvf (enum 4 #x44 #x104 #x144)))
  "the fixed function of a flexible vertex format"
  (setf (d8-fvf g) fvf))

;;; ---- texture stages -----------------------------------------------------------------------------------

;; D3DTEXTUREOP, the ops derive.lisp describes
(defd3d8 set-color-op "IDirect3DDevice8::SetTextureStageState(D3DTSS_COLOROP)"
    ((stage (field 0 2)) (op (enum 1 2 3 4 5 6 7 8 9 10 12 13 14 16 24 25 26)))
  (setf (aref (d8-color-op g) stage) op))

(defd3d8 set-alpha-op "IDirect3DDevice8::SetTextureStageState(D3DTSS_ALPHAOP)"
    ((stage (field 0 2)) (op (enum 1 2 3 4 5 6 7 8 9 10 12 13 14 16 25 26)))
  (setf (aref (d8-alpha-op g) stage) op))

;; D3DTA: DIFFUSE 0, CURRENT 1, TEXTURE 2, TFACTOR 3, with COMPLEMENT #x10 and ALPHAREPLICATE #x20
(defd3d8 set-color-arg0 "IDirect3DDevice8::SetTextureStageState(D3DTSS_COLORARG0)"
    ((stage (field 0 2)) (arg (enum 0 1 2 3 16 17 18 19 32 33 34 35 48 49 50 51)))
  (setf (aref (d8-color-arg0 g) stage) arg))

(defd3d8 set-color-arg1 "IDirect3DDevice8::SetTextureStageState(D3DTSS_COLORARG1)"
    ((stage (field 0 2)) (arg (enum 0 1 2 3 16 17 18 19 32 33 34 35 48 49 50 51)))
  (setf (aref (d8-color-arg1 g) stage) arg))

(defd3d8 set-color-arg2 "IDirect3DDevice8::SetTextureStageState(D3DTSS_COLORARG2)"
    ((stage (field 0 2)) (arg (enum 0 1 2 3 16 17 18 19 32 33 34 35 48 49 50 51)))
  (setf (aref (d8-color-arg2 g) stage) arg))

(defd3d8 set-alpha-arg0 "IDirect3DDevice8::SetTextureStageState(D3DTSS_ALPHAARG0)"
    ((stage (field 0 2)) (arg (enum 0 1 2 3 16 17 18 19)))
  (setf (aref (d8-alpha-arg0 g) stage) arg))

(defd3d8 set-alpha-arg1 "IDirect3DDevice8::SetTextureStageState(D3DTSS_ALPHAARG1)"
    ((stage (field 0 2)) (arg (enum 0 1 2 3 16 17 18 19)))
  (setf (aref (d8-alpha-arg1 g) stage) arg))

(defd3d8 set-alpha-arg2 "IDirect3DDevice8::SetTextureStageState(D3DTSS_ALPHAARG2)"
    ((stage (field 0 2)) (arg (enum 0 1 2 3 16 17 18 19)))
  (setf (aref (d8-alpha-arg2 g) stage) arg))

;; D3DTEXTUREFILTERTYPE: point 1, linear 2
(defd3d8 set-mag-filter "IDirect3DDevice8::SetTextureStageState(D3DTSS_MAGFILTER)"
    ((stage (field 0 2)) (filter (enum 1 2)))
  (setf (aref (d8-mag-filter g) stage) filter))

(defd3d8 set-min-filter "IDirect3DDevice8::SetTextureStageState(D3DTSS_MINFILTER)"
    ((stage (field 0 2)) (filter (enum 1 2)))
  (setf (aref (d8-min-filter g) stage) filter))

;; D3DTEXTUREADDRESS: wrap 1, mirror 2, clamp 3, border 4
(defd3d8 set-address-u "IDirect3DDevice8::SetTextureStageState(D3DTSS_ADDRESSU)"
    ((stage (field 0 2)) (mode (enum 1 2 3 4)))
  (setf (aref (d8-address-u g) stage) mode))

(defd3d8 set-address-v "IDirect3DDevice8::SetTextureStageState(D3DTSS_ADDRESSV)"
    ((stage (field 0 2)) (mode (enum 1 2 3 4)))
  (setf (aref (d8-address-v g) stage) mode))

;; a texture of one level (0 ADDRESS: none), D3DFORMAT 21..25, PITCH bytes a row
(defd3d8 set-texture "IDirect3DDevice8::SetTexture"
    ((stage (field 0 2)) (address u32) (format (enum 21 22 23 24 25)) (width u32) (height u32) (pitch u32))
  (setf (aref (d8-tex-address g) stage) address (aref (d8-tex-format g) stage) format
        (aref (d8-tex-width g) stage) width (aref (d8-tex-height g) stage) height
        (aref (d8-tex-pitch g) stage) pitch))

;;; ---- the draw -----------------------------------------------------------------------------------------

;; D3DPRIMITIVETYPE: points 1, lines 2, a line strip 3, triangles 4, a strip 5, a fan 6; COUNT primitives from
;; the vertices at ADDRESS, STRIDE bytes apart. The vertices it reads: COUNT points, 2 COUNT, COUNT + 1,
;; 3 COUNT, COUNT + 2 for a strip or a fan
(defd3d8 draw-primitive-up "IDirect3DDevice8::DrawPrimitiveUP"
    ((primitive (enum 1 2 3 4 5 6)) (count u32) (address u32) (stride u32))
  (setf (d8-primitive g) primitive (d8-count g) count (d8-stream-address g) address
        (d8-stream-stride g) stride (d8-draws g) (+ (d8-draws g) 1))
  (gfx-draw (d8-gfx g) (gfx-code draw-kind direct)
            (case primitive (1 count) (2 (* 2 count)) (3 (+ count 1)) (4 (* 3 count)) (otherwise (+ count 2)))
            1 0 0 0))
