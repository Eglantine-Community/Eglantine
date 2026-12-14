;;;; cmd.lisp - SceGxm's commands as instructions: their parameters and their effect on the GPU's state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The SceGxm interface is the Vita's GPU as a program drives it, so its
;;;; calls are this ISA's instructions: a call's arguments are its operands,
;;;; its meaning is what it does to the state of state.lisp, which GXM-DERIVE
;;;; (derive.lisp) gives as the abstract graphics state. One description for
;;;; both roles:
;;;;
;;;;   guest  the HLE's SceGxm (src/sys/vita/hle/gxm.lisp) runs these bodies on the
;;;;          console's state (*SGX*) when a game calls them
;;;;   host   the planner (plan.lisp) inverts them: the commands and arguments that
;;;;          give an abstract state a presenter wants; the platform runs the call
;;;;          (host.lisp: sceGxm on a Vita, the reference executor here)
;;;;
;;;;   (defgxm name "sceGxmName" ((param domain) ...) "doc" body...)
;;;;
;;;; defines (GXM-<NAME> g param...), BODY on the state G. A parameter's domain
;;;; is what the call accepts, from vita-headers' psp2/gxm.h [VITAHEADERS]:
;;;;
;;;;   u32 f32                   any value
;;;;   (enum v ...)              one of the enumeration's values
;;;;   (field pos width)         an enumeration whose values are k << pos (SceGxmDepthFunc ...)
;;;;   (fields (pos width) ...)  a word of fields (SceGxmBlendInfo, SceGxmColorFormat)
;;;;
;;;; A body writes the state through its places ((sgx-x g), (aref (sgx-x g) i)), not through a
;;;; local that holds an array: the planner saves and restores what a body writes from them.
;;;; A body that calls a gfx operation (GFX-DRAW) makes it, with the
;;;; parameters it passes as constants fixed (as DEFVD's and DEFVK's do).
;;;; The values below whose enumerator names gxm.h has but whose numbers
;;;; this file takes from the state's own decoding (state.lisp, derive.lisp)
;;;; are said so.

(in-package :isa.gxm)

(defcallapi gxm :title "SceGxm" :package :isa.gxm :state sgx :place-prefix "SGX-" :fn-prefix "GXM-"
            :make make-sgx :derive gxm-derive :gfx sgx-gfx :host-call gxm-host-call)

;; (defgxm name "sceGxmName" ((param domain) ...) "doc" body...): a SceGxm call, DEFAPICMD's
;; (src/core/callplan.lisp): (GXM-<NAME> g param...) and its -SAVE, -PUT and -NOW for the planner
(defmacro defgxm (name c-name params &body body)
  `(defapicmd gxm ,name ,c-name ,params ,@body))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun gxm-cmds () (callapi-cmds (find-call-api 'gxm)))
  (defun find-gxm-cmd (name) (find-call-cmd 'gxm name))
  (defun gxc-name (c) (callcmd-name c))
  (defun gxc-c-name (c) (callcmd-c-name c))
  (defun gxc-fn (c) (callcmd-fn c))
  (defun gxc-params (c) (callcmd-params c))
  (defun gxm-op-command-p (c) (call-op-command-p c)))

;;; ---- the fixed function ----------------------------------------------------------------------------

(defgxm set-cull-mode "sceGxmSetCullMode" ((mode (enum 0 1 2)))
  "SceGxmCullMode: none, clockwise, counter-clockwise"
  (setf (sgx-cull g) mode))

(defgxm set-two-sided-enable "sceGxmSetTwoSidedEnable" ((enable (enum 0 1)))
  (setf (sgx-two-sided g) enable))

;; SceGxmPolygonMode: the fill and the line and point modes derive.lisp tells apart
(defgxm set-front-polygon-mode "sceGxmSetFrontPolygonMode" ((mode (enum 0 #x8000 #x10000)))
  (setf (aref (sgx-polygon-mode g) 0) mode))
(defgxm set-back-polygon-mode "sceGxmSetBackPolygonMode" ((mode (enum 0 #x8000 #x10000)))
  (setf (aref (sgx-polygon-mode g) 1) mode))

;; SceGxmDepthFunc: the function index in bits 22..24
(defgxm set-front-depth-func "sceGxmSetFrontDepthFunc" ((func (field 22 3)))
  (setf (aref (sgx-depth-func g) 0) func))
(defgxm set-back-depth-func "sceGxmSetBackDepthFunc" ((func (field 22 3)))
  (setf (aref (sgx-depth-func g) 1) func))

;; SceGxmDepthWriteMode: 0 enabled; disabled as derive.lisp reads it, any other value (#x100000)
(defgxm set-front-depth-write-enable "sceGxmSetFrontDepthWriteEnable" ((enable (enum 0 #x100000)))
  (setf (aref (sgx-depth-write g) 0) enable))
(defgxm set-back-depth-write-enable "sceGxmSetBackDepthWriteEnable" ((enable (enum 0 #x100000)))
  (setf (aref (sgx-depth-write g) 1) enable))

(defgxm set-front-stencil-ref "sceGxmSetFrontStencilRef" ((ref (field 0 8)))
  (setf (aref (sgx-stencil-ref g) 0) ref))

;; SceGxmStencilFunc in bits 25..27, SceGxmStencilOp 0..7, the masks a byte
(defgxm set-front-stencil-func "sceGxmSetFrontStencilFunc"
    ((func (field 25 3)) (stencil-fail (enum 0 1 2 3 4 5 6 7)) (depth-fail (enum 0 1 2 3 4 5 6 7))
     (depth-pass (enum 0 1 2 3 4 5 6 7)) (compare-mask (field 0 8)) (write-mask (field 0 8)))
  (setf (aref (sgx-stencil-func g) 0) func (aref (sgx-stencil-fail g) 0) stencil-fail
        (aref (sgx-stencil-zfail g) 0) depth-fail (aref (sgx-stencil-pass g) 0) depth-pass
        (aref (sgx-stencil-cmask g) 0) compare-mask (aref (sgx-stencil-wmask g) 0) write-mask))

;; SceGxmFragmentProgramMode: 0 enabled, as derive.lisp reads it; disabled any other value (#x200000)
(defgxm set-front-fragment-program-enable "sceGxmSetFrontFragmentProgramEnable" ((enable (enum 0 #x200000)))
  (setf (aref (sgx-fragment-enable g) 0) enable))
(defgxm set-back-fragment-program-enable "sceGxmSetBackFragmentProgramEnable" ((enable (enum 0 #x200000)))
  (setf (aref (sgx-fragment-enable g) 1) enable))

(defgxm set-front-point-line-width "sceGxmSetFrontPointLineWidth" ((width (field 0 8)))
  (setf (aref (sgx-point-line-width g) 0) width))

;; SceGxmViewportMode: 0 enabled, 1 disabled (positions are pixels)
(defgxm set-viewport-enable "sceGxmSetViewportEnable" ((mode (enum 0 1)))
  (setf (sgx-viewport-on g) (if (= mode 0) 1 0)))

(defgxm set-viewport "sceGxmSetViewport"
    ((x-offset f32) (x-scale f32) (y-offset f32) (y-scale f32) (z-offset f32) (z-scale f32))
  "the viewport transform; it turns the viewport on"
  (setf (aref (sgx-viewport g) 0) x-offset (aref (sgx-viewport g) 1) x-scale (aref (sgx-viewport g) 2) y-offset
        (aref (sgx-viewport g) 3) y-scale (aref (sgx-viewport g) 4) z-offset (aref (sgx-viewport g) 5) z-scale
        (sgx-viewport-on g) 1))

;; SceGxmRegionClipMode: none 0, all #x40000000, outside #x80000000, inside #xC0000000; the bounds inclusive
(defgxm set-region-clip "sceGxmSetRegionClip"
    ((mode (enum 0 #x40000000 #x80000000 #xC0000000)) (x-min u32) (y-min u32) (x-max u32) (y-max u32))
  (setf (sgx-region-mode g) mode (sgx-clip-x0 g) x-min (sgx-clip-y0 g) y-min (sgx-clip-x1 g) x-max
        (sgx-clip-y1 g) y-max))

;;; ---- the scene ---------------------------------------------------------------------------------------

;; sceGxmColorSurfaceInit's surface, then sceGxmBeginScene with it: SceGxmColorFormat (its fields, as
;; GXM-COLOR-FORMAT reads them), SceGxmColorSurfaceType (linear 0, tiled #x04000000, swizzled #x08000000),
;; the stride in pixels; no depth surface
(defgxm begin-scene "sceGxmBeginScene"
    ((address u32) (format (fields (20 2) (23 2) (28 4))) (type (enum 0 #x04000000 #x08000000))
     (width u32) (height u32) (stride u32))
  "a scene on a colour surface (sceGxmColorSurfaceInit, then sceGxmBeginScene), without depth or stencil"
  (setf (sgx-in-scene g) 1 (sgx-target-width g) width (sgx-target-height g) height (sgx-target-msaa g) 0
        (sgx-color-data g) address (sgx-color-format g) format (sgx-color-type g) type
        (sgx-color-width g) width (sgx-color-height g) height (sgx-color-stride g) stride
        (sgx-color-scale g) 0 (sgx-color-gamma g) 0
        (sgx-depth-format g) 0 (sgx-depth-data g) 0 (sgx-stencil-data g) 0))

(defgxm end-scene "sceGxmEndScene" ()
  (setf (sgx-in-scene g) 0 (sgx-scenes g) (+ (sgx-scenes g) 1)))

;;; ---- programs and streams ------------------------------------------------------------------------------

;; sceGxmShaderPatcherCreateVertexProgram's attribute i (SceGxmVertexAttribute: stream, offset, format,
;; components, register), the streams' strides (SceGxmVertexStream), then sceGxmSetVertexProgram
(defgxm set-vertex-attribute "sceGxmShaderPatcherCreateVertexProgram"
    ((index (field 0 4)) (stream (field 0 4)) (offset u32) (format (field 0 8)) (components (field 0 3))
     (register u32))
  "attribute INDEX of the vertex program the next SET-VERTEX-PROGRAM makes"
  (setf (aref (sgx-attr-stream g) index) stream (aref (sgx-attr-offset g) index) offset
        (aref (sgx-attr-format g) index) format (aref (sgx-attr-components g) index) components
        (aref (sgx-attr-register g) index) register
        (sgx-attr-count g) (max (sgx-attr-count g) (+ index 1))))

(defgxm set-vertex-program "sceGxmSetVertexProgram" ((gxp u32) (attributes (field 0 5)) (stride u32))
  "the vertex program of the GXP at GXP with its first ATTRIBUTES attributes and one stream of STRIDE"
  (setf (sgx-vertex-gxp g) gxp (sgx-attr-count g) attributes (sgx-stream-count g) 1
        (aref (sgx-stream-stride g) 0) stride (aref (sgx-stream-source g) 0) 0))

;; sceGxmShaderPatcherCreateFragmentProgram's output format and blend (SceGxmBlendInfo: the colour mask
;; bits 0..3, the colour and alpha functions 8..11 and 12..15, the factors 16..31; null: no blending),
;; then sceGxmSetFragmentProgram
(defgxm set-fragment-program "sceGxmSetFragmentProgram"
    ((gxp u32) (output-format u32) (blend (enum 0 1))
     (blend-info (fields (0 4) (8 4) (12 4) (16 4) (20 4) (24 4) (28 4))))
  (setf (sgx-fragment-gxp g) gxp (sgx-output-format g) output-format (sgx-blend-on g) blend
        (sgx-blend-info g) (if (= blend 0) #xF blend-info)))

(defgxm set-vertex-stream "sceGxmSetVertexStream" ((index (field 0 4)) (address u32))
  (setf (aref (sgx-stream-address g) index) address))

(defgxm set-fragment-uniform-buffer "sceGxmSetFragmentUniformBuffer" ((index (field 0 4)) (address u32))
  (setf (aref (sgx-uniform g) (+ 16 index)) address))

;;; ---- the draw -----------------------------------------------------------------------------------------

;; SceGxmPrimitiveType in bits 26..28 (triangles 0, lines, points, a strip, a fan); SceGxmIndexFormat
;; U16 0, U32 #x01000000. Every draw is indexed.
(defgxm draw "sceGxmDraw" ((primitive (field 26 3)) (index-format (enum 0 #x01000000)) (indices u32) (count u32))
  (setf (sgx-primitive g) primitive (sgx-index-format g) index-format (sgx-indices g) indices (sgx-count g) count
        (sgx-instances g) 1 (sgx-draws g) (+ (sgx-draws g) 1))
  (gfx-draw (sgx-gfx g) (gfx-code draw-kind indexed) count 1 0 0 0))
