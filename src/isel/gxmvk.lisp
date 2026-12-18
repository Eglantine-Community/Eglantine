;;;; gxmvk.lisp - the pair GXM -> Vulkan: the PS Vita GPU's scenes and draws through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The GPU's state (src/isa/gxm) is derived into the abstract graphics
;;;; state at each scene and draw (derive.lisp); what only the Vita's GPU
;;;; needs on Vulkan is here, as the PS4's is in pm4vk*.lisp. Package GXMVK.
;;;;
;;;;   programs   each GXP lifted via ISEL:USSEGRV-TRANSLATE-GRAPH and lowered via
;;;;              ISEL:GRVSPV-COMPILE-STAGE (SPIR-V words + SHADE-IFACE) once per
;;;;              stage and key (a USSE-SHADE-KEY: the attributes' kinds, the
;;;;              texture units' formats, VITA-KEY), the Vulkan modules cached by
;;;;              the GXP's address, its bytes and the key's hash; a program that
;;;;              fails is remembered, said once with its reason (*UG-WHY*,
;;;;              *UG-FAIL-OP*, *UG-FAIL-PC*), and its draws skipped
;;;;   vertices   each attribute of the vertex program at its location (its rank
;;;;              among the GXP's attributes: GXP-ATTRIBUTE-LOCATION), binding =
;;;;              location, its elements 0..the largest index read (or the
;;;;              instances, a stream indexed by instance) converted by the
;;;;              format's plan into the upload buffer
;;;;   indices    the guest's, copied, 16 or 32-bit
;;;;   textures   the units the programs sample (over src/present/{paircache,detile}.lisp)
;;;;
;;;; The binding contract with the translation (src/isel/ussegrv.lisp's
;;;; header has the same list; a change goes into both):
;;;;
;;;;   attributes  an attribute parameter's input location is its rank among
;;;;               the GXP's attribute parameters; the shader reads a vec4 of
;;;;               floats (U8..S16 scaled, the N forms normalised, F16 and F32
;;;;               floats)
;;;;   data block  per draw, in the upload buffer, set 1 binding 2 (a storage
;;;;               buffer at a dynamic offset, host-vkp-bind-gcn), 32-bit words:
;;;;               0..15 the vertex program's uniform buffers' word offsets in
;;;;               the block (containers 0..13, 14 the default one; 0 for none),
;;;;               16..31 the fragment program's, 32 and 33 the viewport's z
;;;;               offset and scale (f32), 34 1 when the viewport is on, 35 and
;;;;               36 the pass's width and height (f32); from word 64 each
;;;;               buffer's words, copied from guest memory: as many as its
;;;;               container's size in the GXP (what the program loads into SA)
;;;;               or as its uniforms reach (GXP-CONTAINER-WORDS), whichever is
;;;;               more
;;;;   textures    set 0: the fragment program's unit u at binding u (0..15),
;;;;               the vertex program's unit u at 16 + u (16..19)
;;;;   transform   the depth transform in one of two forms (VITA-DEPTH-FORM): the
;;;;               vertex program applies the viewport's z (z' = zscale z +
;;;;               zoffset w: GXM's [-w, w] into Vulkan's [0, w] for the default
;;;;               0.5 and 0.5), or the viewport's depth range does (zoffset -+
;;;;               zscale, clip z in [-w, w]); with the viewport off it turns the window
;;;;               coordinates into clip coordinates over the pass (x' = 2 x /
;;;;               width - 1, y' alike, z' = w: ScarletNX's); the Vulkan
;;;;               viewport is GXM's x y transform (the pass when off), its
;;;;               depth range [0, 1] in form 0
;;;;   targets    the colour surface and the depth/stencil surface as the
;;;;              presenter's images, one per address; a scene without force
;;;;              load starts with depth and stencil at its background values,
;;;;              as the GPU's on-chip depth does; a display buffer that is a
;;;;              target is shown from its image (PRESENT-VITA-TARGET-IMAGE); the
;;;;              colour surface is loaded from guest memory at a scene's start
;;;;              and written back at its end
;;;;   state      viewport, scissor, cull,
;;;;              depth, stencil (both faces), blend; polygon modes other than
;;;;              fill are drawn filled, counted (*VITA-FILLED*: the feature
;;;;              fillModeNonSolid is not in Vulkan's required set); multisampled
;;;;              targets are drawn at one sample, counted (*VITA-MSAA*)
;;;;
;;;; The machine calls PRESENT-VITA-SCENE-BEGIN, -DRAW and -SCENE-END from its
;;;; GXM-EVENT (src/sys/vita/gpu.lisp).

(defpackage :gxmvk
  (:use :cl :core :isa.gxm :isa.vk :present)
  ;; SX's own operators (src/present/sx.lisp), for the layout's compute shader (gxmvktx.lisp)
  (:import-from :present #:param #:shl #:lsr)
  (:export #:present-vita-draw #:present-vita-scene-begin #:present-vita-scene-end #:present-vita-target-image
           #:*vita-draws* #:*vita-skips* #:*vita-why* #:*vita-filled* #:*vita-msaa* #:vita-say-status))

(in-package :gxmvk)

(declaim (type pair-cache *vita-tc*) (type u64 *vita-detile-pipe*)
         (type u32 *vita-draws* *vita-skips* *vita-why* *vita-filled* *vita-msaa* *vita-made* *vita-failed*
               *vita-tex-dispatches* *vita-tex-yuv*)
         (type (simple-array u32 (9)) *vita-why-count*))
(defparameter *vita-tc* (make-pair-cache))
(defparameter *vita-detile-pipe* 0)
(defparameter *vita-tex-dispatches* 0)
(defparameter *vita-tex-yuv* 0)
(defparameter *vita-draws* 0)
(defparameter *vita-skips* 0)
(defparameter *vita-why* 0)              ; the last skip's reason: 1 program, 2 data, 3 vertices, 4 pass, 5 pipeline,
                                         ; 6 viewport or scissor, 7 indices
(defparameter *vita-why-count* (make-array 9 :element-type 'u32 :initial-element 0))
(defparameter *vita-filled* 0)           ; draws with a line or point polygon mode, drawn filled
(defparameter *vita-msaa* 0)             ; draws to a multisampled target, at one sample
(defparameter *vita-made* 0)             ; modules translated
(defparameter *vita-failed* 0)           ; programs that did not translate
(declaim (type isel:usse-shade-key *vita-key*))
(defparameter *vita-key* (isel:make-usse-shade-key))  ; the key of the program translated next (VITA-KEY)

(define-present-skip vita-skip *vita-skips* *vita-why* *vita-why-count*)

(defun present-gpu-open (p)
  (declare (type present p) (ignorable p))
  (progs-reset)
  (rtcache-reset)
  (setq *vita-write-backs-said* 0)
  (vita-textures-reset)
  nil)

(defun present-gpu-close (p)
  (declare (type present p))
  (present-vk-close-progs p)
  (rtcache-reset)
  (vita-textures-close p)
  nil)

;;; ---- programs ----------------------------------------------------------------------------------------------

(defun vita-module (p gxp stage key)
  "the module of the GXP at GXP for STAGE (0 vertex, 1 fragment) under *VITA-KEY*, whose hash is KEY (VITA-KEY)
   -> its cache slot + 1, 0 when it cannot be made"
  (declare (type present p) (type u32 gxp) (type u8 stage) (type u64 key))
  (when (= (gxp-p gxp) 0) (return-from vita-module 0))
  (let* ((size (gxp-size gxp))
         (bytes (min 65536 (max 16 size)))
         (hash (present-mix (host-mem-hash gxp bytes) size))
         (found (progs-find gxp 0 stage key)))
    (declare (type u32 size bytes found) (type u64 hash))
    (when (and (< found (+progs-entries+)) (= (progs-check found hash) 1))
      (return-from vita-module (if (= (progs-handle found) 0) 0 (+ found 1))))
    (let* ((st-code (if (= stage 0) (gfx-code shade-stage vertex) (gfx-code shade-stage fragment)))
           (ok (isel:ussegrv-translate-graph isel:*gs-iface* gxp st-code *vita-key*))
           (n (if (= ok 1)
                  (isel:grvspv-compile-iface st-code :sb-set 1 :sb-base 0 :sb-readonly 1
                                             :nan-preserve (present-nan-preserve))
                  0))
           (h (if (= n 0) 0 (present-vk-module (pr-device p) isel:*gs-words* n))))
      (declare (type u32 st-code ok n) (type u64 h))
      (if (= h 0)
          (progn (setq *vita-failed* (+ *vita-failed* 1))
                 (when (>= lib:*fmt-verbose* 1)
                   (host-write-string "gxmvk: the program (stage ")
                   (host-write-udec stage)
                   (host-write-string ") at ")
                   (host-write-hex gxp 8)
                   (host-write-string " is not translated (")
                   (host-write-udec isel:*ug-why*)
                   (host-write-string ": ")
                   (isel:ussegrv-say-why isel:*ug-why* isel:*ug-fail-op* isel:*ug-fail-pc*)
                   (host-write-string "); its draws are skipped")
                   (host-newline)))
          (setq *vita-made* (+ *vita-made* 1)))
      (let* ((f isel:*gs-iface*)
             (slot (progs-store gxp 0 stage key hash gxp (max 16 size) h (sif-in-used f)
                                (logior (sif-sampler-used f) (ash (sif-reads-color f) 32)))))
        (declare (type u32 slot))
        (unless (= *progs-evicted* 0)
          (present-retire-shader p *progs-evicted*))
        ;; each buffer's words: as many as the translation reads into SA (the container's size), or as its
        ;; uniforms reach, whichever is more
        (dotimes (c 15)
          (progs-set-unit slot c (min 4096 (gxm-gxp-container-words gxp c))))
        (if (= h 0) 0 (+ slot 1))))))

;;; ---- the depth transform's form ------------------------------------------------------------------------------
;;; GXM's viewport maps z / w in [-1, 1] to zoffset + zscale z / w. Two forms make it on Vulkan:
;;;   0  in the vertex program, z' = zscale z + zoffset w (two words of the data block, two multiplies, an
;;;      add), the viewport's depth range 0..1: every device;
;;;   1  in the viewport, its depth range zoffset - zscale .. zoffset + zscale with clip z in [-w, w]
;;;      (VK_EXT_depth_clip_control, VK_EXT_depth_range_unrestricted): nothing in the program; the
;;;      viewport is set at each draw in both forms.
;;; The forms are ranked when the kit is built, by what their cost models price them (VITA-DEPTH-FORM-COSTS:
;;; the GPU model's units for the program's operations, the Vulkan command costs for what each form adds
;;; to a draw); the run takes the cheapest the device takes (VK-ON of what the form needs: the extensions
;;; it was made with, less what the driver table or --vk-off turns off).

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vita-depth-form-costs ()
    "-> (form-0 form-1): what each form adds to a vertex and a draw, in cost units"
    (flet ((u (op type) (or (isa.spirv::spv-op-cost-units op type) 0)))
      (list (+ (* 2 (u "OpAccessChain" 'isa.spirv::u32)) (* 2 (u "OpLoad" 'isa.spirv::u32))
               (* 2 (u "OpBitcast" 'isa.spirv::f32)) (* 2 (u "OpFMul" 'isa.spirv::f32)) (u "OpFAdd" 'isa.spirv::f32))
            ;; the viewport's depth range rides on the vkCmdSetViewport both forms make
            0))))

(defmacro vita-depth-form-cost (form)
  "what FORM adds, in cost units (a build-time constant)"
  (nth form (vita-depth-form-costs)))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *vita-depth-form-needs*
    '((0) (1 "VK_EXT_depth_clip_control" "VK_EXT_depth_range_unrestricted"))
    "each form of the depth transform, and what the device must take for it"))

(defmacro vita-depth-form-preferred ()
  "the form of the depth transform the build's cost models price lower (0 on a tie)"
  (destructuring-bind (c0 c1) (vita-depth-form-costs) (if (< c1 c0) 1 0)))

(defmacro vita-depth-form-pick ()
  "the cheapest form of the depth transform the device takes (the forms ranked when the kit is built)"
  (let ((forms (stable-sort (copy-list *vita-depth-form-needs*) #'<
                            :key (lambda (f) (nth (car f) (vita-depth-form-costs))))))
    `(cond ,@(mapcar (lambda (f) `((and ,@(mapcar (lambda (e) `(= (vk-on ,e) 1)) (cdr f))) ,(car f))) forms)
           (t 0))))

(declaim (type u32 *vita-depth-form* *vita-depth-said*))
(defparameter *vita-depth-form* 0)
(defparameter *vita-depth-said* 0)

(defun vita-depth-form ()
  "the form of the depth transform this device takes: the build's, or 0"
  (let* ((want (vita-depth-form-preferred)) (form (vita-depth-form-pick)))
    (declare (type u32 want form))
    (when (= *vita-depth-said* 0)
      (setq *vita-depth-said* 1)
      (when (>= lib:*fmt-verbose* 1)
        (host-write-string (if (= form 1) "gxmvk: the depth transform in the viewport (form 1"
                               "gxmvk: the depth transform in the vertex program (form 0"))
        (host-write-string (if (= want 1) "; the build's 1: costs " "; the build's 0: costs "))
        (lib:say 1 (udec (vita-depth-form-cost 0)) " and " (udec (vita-depth-form-cost 1)) ")")))
    form))

(defun vita-key (g stage)
  "the translation's key (*VITA-KEY*, a USSE-SHADE-KEY) for STAGE (0 vertex, 1 fragment) from G -> its hash,
   for the presenter's module cache: each attribute's kind (0, floats: every attribute is fed as its
   format's plan gives, VITA-VERTEX-INPUT) and the SceGxmTextureFormat of each texture unit the stage
   reads (a fragment program's units 0-15, a vertex program's 16-19 as its units 0-3)"
  (declare (type sgx g) (type u32 stage))
  (let ((k *vita-key*))
    (dotimes (i 16)
      (let* ((u (if (= stage 0) (if (< i 4) (+ 16 i) 0) i))
             (t0 (aref (sgx-tex g) (* 4 u))) (t1 (aref (sgx-tex g) (+ (* 4 u) 1))) (t3 (aref (sgx-tex g) (+ (* 4 u) 3))))
        (declare (type u32 u))
        (setf (aref (isel:usk-attr-kind k) i) 0
              (aref (isel:usk-tex-format k) i) (if (and (= stage 0) (>= i 4)) 0 (gxm-tex-format t0 t1 t3)))))
    (setq *vita-depth-form* (vita-depth-form))
    (setf (isel:usk-harness k) 0 (isel:usk-local-read k) (if (= (vk-on "VK_KHR_dynamic_rendering_local_read") 1) 1 0)
          (isel:usk-depth-form k) (if (= *vita-depth-form* 1) 1 0))
    (isel:ussegrv-key-hash k)))

(defun vita-min-depth (g gfx)
  "the viewport's depth range: 0..1 (form 0, or the viewport off), or zoffset -+ zscale (form 1)"
  (declare (type sgx g) (type gfx gfx))
  (if (and (= *vita-depth-form* 1) (= (sgx-viewport-on g) 1))
      (- (aref (sgx-viewport g) 4) (aref (sgx-viewport g) 5))
      (min 1.0 (max 0.0 (gfx-ref gfx viewport 0 min-depth)))))

(defun vita-max-depth (g gfx)
  (declare (type sgx g) (type gfx gfx))
  (if (and (= *vita-depth-form* 1) (= (sgx-viewport-on g) 1))
      (+ (aref (sgx-viewport g) 4) (aref (sgx-viewport g) 5))
      (min 1.0 (max 0.0 (gfx-ref gfx viewport 0 max-depth)))))

;;; ---- the data block ----------------------------------------------------------------------------------------

(defun vita-data (p g vs fs)
  "both programs' uniform buffers into the upload buffer, bound -> 1, or 0 when there is no room"
  (declare (type present p) (type sgx g) (type u32 vs fs))
  (let* ((at (present-reserve-gcn-data p)) (next 64) (v (sgx-viewport g)))
    (declare (type u32 at next))
    (when (= at #xFFFFFFFF) (return-from vita-data 0))
    (dotimes (s 2)
      (let ((slot (- (if (= s 0) vs fs) 1)))
        (declare (type u32 slot))
        (dotimes (c 16)
          (let ((words (if (< c 15) (progs-unit slot c) 0))
                (address (aref (sgx-uniform g) (+ c (* 16 s)))))
            (declare (type u32 words address))
            (if (or (= words 0) (= address 0))
                (host-vkp-put32 (+ at (* 4 (+ c (* 16 s)))) 0)
                (progn
                  (when (> (+ at (* 4 (+ next words))) (pr-upload-size p)) (return-from vita-data 0))
                  (host-vkp-put-guest (+ at (* 4 next)) address (* 4 words) 0)
                  (host-vkp-put32 (+ at (* 4 (+ c (* 16 s)))) next)
                  (setq next (+ next words))))))))
    (host-vkp-put32 (+ at 128) (f32-bits (aref v 4)))
    (host-vkp-put32 (+ at 132) (f32-bits (aref v 5)))
    (host-vkp-put32 (+ at 136) (sgx-viewport-on g))
    (let ((gfx (sgx-gfx g)))
      (host-vkp-put32 (+ at 140) (f32-bits (float (gfx-ref gfx pass width) 1.0)))
      (host-vkp-put32 (+ at 144) (f32-bits (float (gfx-ref gfx pass height) 1.0))))
    (setf (pr-upload p) (+ at (* 4 next)))
    (host-vkp-bind-gcn at)
    1))

;;; ---- vertices and indices ---------------------------------------------------------------------------------

(defun vita-index (g k)
  (declare (type sgx g) (type u32 k))
  (if (= (sgx-index-format g) 0)
      (mem-read 16 (wrap 32 (+ (sgx-indices g) (* 2 k))) :le)
      (mem-read 32 (wrap 32 (+ (sgx-indices g) (* 4 k))) :le)))

(defun vita-max-index (g)
  "the largest index the draw reads"
  (declare (type sgx g))
  (let ((m 0))
    (declare (type u32 m))
    (dotimes (k (sgx-count g)) (setq m (max m (vita-index g k))))
    m))

(defun vita-vertex-input (p g pg last used)
  "every attribute of the vertex program into PG and the upload buffer -> 0, or 1 when the draw cannot
   be made (no room, a format with no host plan, an input the program reads that no attribute feeds)"
  (declare (type present p) (type sgx g) (type gfx pg) (type u32 last used))
  (let ((fed 0) (vgxp (sgx-vertex-gxp g)))
    (declare (type u32 fed vgxp))
    (present-reset-vertex-input pg)
    (dotimes (i 16) (setf (aref (pc-vb-offsets *vita-tc*) i) 0))
    (dotimes (k (sgx-attr-count g))
      (let* ((loc (gxp-attribute-location vgxp (aref (sgx-attr-register g) k)))
             (code (gxm-attribute-format (aref (sgx-attr-format g) k) (aref (sgx-attr-components g) k)))
             (vk (vk-format-of code :vertex)) (s (aref (sgx-attr-stream g) k))
             (instanced (logbitp 1 (aref (sgx-stream-source g) s)))
             (count (if instanced (max 1 (sgx-instances g)) (+ last 1)))
             (stride (aref (sgx-stream-stride g) s))
             (hbytes (vk-format-host-bytes code :vertex)) (gbytes (gxm-format-bytes code))
             (base (wrap 32 (+ (aref (sgx-stream-address g) s) (aref (sgx-attr-offset g) k)))))
        (declare (type u32 loc code vk s count stride hbytes gbytes base))
        (when (< loc 16)
          (when (= vk 0) (return-from vita-vertex-input 1))
          (let ((at (pair-upload-vertex-stream
                      (*vita-tc* p code base count stride gbytes hbytes :v-var v :at-var dst)
                      :packed-form (host-vkp-put-guest dst base (* count gbytes) (vk-format-transform code :vertex))
                      :element-form (present-vk-convert-le :vertex code (wrap 32 (+ base (* v stride)))
                                                           (+ dst (* v hbytes)) 1 gbytes hbytes))))
            (declare (type u32 at))
            (when (= at #xFFFFFFFF) (return-from vita-vertex-input 1))
            (setf (aref (pc-vb-offsets *vita-tc*) loc) at fed (logior fed (ash 1 loc)))
            (pair-vertex-binding-set pg loc loc vk (if (= stride 0) 0 hbytes) 0
                                     (if instanced (gfx-code input-rate instance) (gfx-code input-rate vertex)))))))
    (setf (gfx-ref pg vertex-binding count) 16 (pc-vb-count *vita-tc*) 16)
    (if (= (logand used (lognot fed)) 0) 0 1)))

;;; ---- scenes --------------------------------------------------------------------------------------------------
;;; A scene's colour surface is its memory at the scene's start and goes back to memory at its end, as the console's
;;; GPU loads and stores each tile [SCARLETNX src/vita/gpu/render.c: "a scene's color surface is an image loaded
;;; from its memory when the scene begins and stored back when it ends"]. Linear rows are STRIDE pixels apart; a
;;; 32-bit tiled surface is in 32 x 32 tiles, a 32-bit swizzled one with sides that are powers of two in Z order
;;; (layout.lisp, as ScarletNX lays them out); each pixel in the host bytes the plan gives the guest's format
;;; (VK-FORMAT-TRANSFORM: as they are, or every n swapped). Neither load nor store, counted and said once each: a
;;; format whose host bytes are not the guest's, a multisampled target (drawn at one sample), a surface past the
;;; write-back buffer (16 MiB) or the upload buffer.

(declaim (type u32 *vita-write-backs* *vita-write-backs-refused* *vita-write-backs-said* *vita-loads*))
(defparameter *vita-write-backs* 0)
(defparameter *vita-write-backs-refused* 0)
(defparameter *vita-write-backs-said* 0)   ; a bit for each reason said
(defparameter *vita-loads* 0)

(defun vita-write-back-refused (why address)
  (declare (type u32 why address))
  (setq *vita-write-backs-refused* (+ *vita-write-backs-refused* 1))
  (unless (logbitp why *vita-write-backs-said*)
    (setq *vita-write-backs-said* (logior *vita-write-backs-said* (ash 1 why)))
    (lib:say-on 0 "gxmvk: the colour surface at " (hex address 8) " is not loaded from or written back to guest memory (")
    (host-write-string (case why
                         (0 "its format's host bytes are not the guest's")
                         (1 "it is multisampled, drawn at one sample")
                         (t "it is larger than the write-back or the upload buffer, 16 MiB")))
    (lib:say 0 ")"))
  nil)

(defun vita-surface-refused-p (g code w h address)
  "when the colour surface at ADDRESS of format CODE, W x H, is neither loaded nor stored, report it and return t"
  (declare (type sgx g) (type u32 code w h address))
  (let ((why (cond ((or (= (vk-format-transform code :color) 1) (= (vk-format-of code :color) 0)) 0)
                   ((/= (sgx-target-msaa g) 0) 1)
                   ((> (* w h (gxm-format-bytes code)) (* 16 1024 1024)) 2)
                   (t 3))))
    (declare (type u32 why))
    (when (< why 3) (vita-write-back-refused why address) t)))

(defun vita-transfer-color (g address code w h bytes at load-p)
  "copy the colour surface between guest memory and upload offset AT (LOAD-P: guest -> upload, else upload -> guest)"
  (declare (type sgx g) (type u32 address code w h bytes at) (type boolean load-p))
  (let ((swap (vk-format-transform code :color)) (stride (* (max (sgx-color-stride g) w) bytes))
        (layout (gxm-color-surface-layout (sgx-color-type g) w h bytes)))
    (declare (type u32 swap stride layout))
    (dotimes (y h)
      (if (= layout 0)
          (let ((ga (wrap 32 (+ address (* y stride)))) (ua (+ at (* y w bytes))) (n (* w bytes)))
            (if load-p (host-vkp-put-guest ua ga n swap) (host-vkp-get-guest ga ua n swap)))
          (dotimes (x w)
            (let ((ga (gxm-surface-pixel-address layout address stride x y w h bytes)) (ua (+ at (* 4 (+ x (* y w))))))
              (if load-p (host-vkp-put-guest ua ga 4 swap) (host-vkp-get-guest ga ua 4 swap))))))))

(defun vita-load-color (p g)
  "the scene's colour surface: its memory into the presenter's image of it"
  (declare (type present p) (type sgx g))
  (let* ((gfx (sgx-gfx g)) (address (sgx-color-data g)) (code (gfx-ref gfx color-target 0 format))
         (w (gfx-ref gfx pass width)) (h (gfx-ref gfx pass height)))
    (declare (type u32 address code w h))
    (when (or (= address 0) (= code 0) (= w 0) (= h 0) (vita-surface-refused-p g code w h address))
      (return-from vita-load-color nil))
    (let* ((image (present-target p address w h code)) (bytes (gxm-format-bytes code)) (size (* w h bytes)))
      (declare (type u32 image bytes size))
      (when (= image 0) (return-from vita-load-color nil))
      (unless (present-with-image-upload (p at image 0 0 w h size)
                (vita-transfer-color g address code w h bytes at t))
        (return-from vita-load-color (vita-write-back-refused 2 address)))
      (let* ((cur (rtcache-slot-of image)) (slot (rtcache-pick-slot address))
             (pitch (* (max (sgx-color-stride g) w) bytes)))
        (declare (type u32 cur slot pitch))
        (when (and (< cur (+rtcache-entries+)) (/= cur slot)) (rtcache-clear-slot *rtcache* cur))
        (rtcache-record slot image 1 address w h (present-surface-vk-format code) code
                        (gxm-color-surface-layout (sgx-color-type g) w h bytes) pitch 0 (* (the u64 pitch) h) 0))
      (setq *vita-loads* (+ *vita-loads* 1))))
  nil)

(defun present-vita-scene-begin (g)
  "a scene: its targets, the colour surface loaded from memory; depth and stencil at the background values unless
   the scene loads them"
  (declare (type sgx g))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-vita-scene-begin nil))
    (present-frame p)
    (vita-load-color p g)
    (let ((gfx (sgx-gfx g)))
      (when (and (= (present-pass p gfx) 1) (/= (pr-pass-depth p) 0) (= (sgx-depth-load g) 0))
        (present-clear-pass-rect p (logior 2 (if (= (gfx-ref gfx depth-target stencil-format) 0) 0 4))
                                 0 0.0 0.0 0.0 0.0 (min 1.0 (max 0.0 (bits-f32 (sgx-depth-background g))))
                                 (sgx-stencil-background g) 0 0 (pr-pass-width p) (pr-pass-height p)))))
  nil)

(defun present-vita-scene-end (g)
  "the scene's colour surface: the presenter's image of it into its memory, waited for"
  (declare (type sgx g))
  (let* ((p *present*) (address (sgx-color-data g))
         (slot (if (or (= (pr-open p) 0) (= address 0)) 0 (present-color-target-at p address))))
    (declare (type u32 slot))
    (when (/= slot 0)
      (let* ((i (- slot 1)) (code (aref (pr-target-format p) i)) (image (aref (pr-target-image p) i))
             (w (aref (pr-target-width p) i)) (h (aref (pr-target-height p) i)) (bytes (gxm-format-bytes code))
             (rslot (rtcache-slot-of image)))
        (declare (type u32 i code image w h bytes rslot))
        (cond ((vita-surface-refused-p g code w h address))
              ((/= (present-read-image-wait p image w h bytes) 0)
               (vita-write-back-refused 2 address))
              (t (setq *vita-write-backs* (+ *vita-write-backs* 1))
                 (vita-transfer-color g address code w h bytes 0 nil)
                 (when (< rslot (+rtcache-entries+)) (rtcache-finish-writeback rslot address)))))))
  nil)

;;; ---- draws --------------------------------------------------------------------------------------------------

(defun present-vita-draw (g)
  "the draw of G's state and derived abstract state, through the presenter"
  (declare (type sgx g))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-vita-draw nil))
    (present-frame p)
    (let* ((gfx (sgx-gfx g)) (pg *present-gfx*) (a *present-arena*)
           (vs (vita-module p (sgx-vertex-gxp g) 0 (vita-key g 0)))
           (fs (vita-module p (sgx-fragment-gxp g) 1 (vita-key g 1)))
           (textures 0) (last 0))
      (declare (type u32 vs fs textures last))
      (when (or (= vs 0) (= fs 0)) (return-from present-vita-draw (vita-skip p 1)))
      (unless (present-valid-viewport-p gfx 32768.0 1)
        (return-from present-vita-draw (vita-skip p 6)))
      (when (= (vita-data p g vs fs) 0) (return-from present-vita-draw (vita-skip p 2)))
      (setq last (vita-max-index g))
      ;; the textures first: uploads end the rendering
      (setq textures (vita-prepare-textures p g (logior (logand (ldb (byte 32 0) (progs-extra (- fs 1))) #xFFFF)
                                                        (logand (ldb (byte 32 0) (progs-extra (- vs 1))) #xF0000))))
      (let* ((bytes (* (sgx-count g) (if (= (sgx-index-format g) 0) 2 4)))
             (at (present-upload-block p bytes)))
        (declare (type u32 bytes at))
        (when (= at #xFFFFFFFF) (return-from present-vita-draw (vita-skip p 7)))
        (host-vkp-put-guest at (sgx-indices g) bytes 0)
        (setf (pr-want-read p) (ldb (byte 1 32) (progs-extra (- fs 1))))
        (let ((open (present-pass p gfx)))
          (setf (pr-want-read p) 0)
          (when (= open 0) (return-from present-vita-draw (vita-skip p 4))))
        ;; the pipeline's state: the derived state, with the host's formats, modules, one sample
        (present-prepare-pipeline-gfx p pg gfx (progs-handle (- vs 1)) (progs-handle (- fs 1)))
        ;; the vertex input over the copy (the derived state has none)
        (when (= (vita-vertex-input p g pg last (ldb (byte 32 0) (progs-mask (- vs 1)))) 1)
          (return-from present-vita-draw (vita-skip p 3)))
        (when (> (gfx-ref gfx multisample samples) 1) (setq *vita-msaa* (+ *vita-msaa* 1)))
        (unless (and (= (gfx-ref gfx raster polygon-mode-front) (gfx-code polygon-mode fill))
                     (= (gfx-ref gfx raster polygon-mode-back) (gfx-code polygon-mode fill)))
          (setq *vita-filled* (+ *vita-filled* 1)))
        (setf (gfx-ref pg raster polygon-mode-front) (gfx-code polygon-mode fill)
              (gfx-ref pg raster polygon-mode-back) (gfx-code polygon-mode fill)
              (gfx-ref pg raster depth-negative-one) (if (= *vita-depth-form* 1) 1 0))
        (when (= (present-use-pipeline p a (pr-cb p) pg) 0) (return-from present-vita-draw (vita-skip p 5)))
        ;; a fragment program that reads its pixel's colour: colour target 0 as its input attachment (set 0
        ;; binding 20, with the textures), the earlier writes made visible to its reads
        (let ((reads (ldb (byte 1 32) (progs-extra (- fs 1)))))
          (when (= (pair-bind-textures *vita-tc* p textures
                                       (if (= reads 1) (host-vkp-image-view (aref (pr-pass-color p) 0)) 0))
                   0)
            (return-from present-vita-draw (vita-skip p 8)))
          (when (= reads 1) (host-vkp-read-barrier (pr-cb p))))
        (let* ((cb (pr-cb p))
               (x (min (gfx-ref gfx scissor 0 x) (pr-pass-width p)))
               (y (min (gfx-ref gfx scissor 0 y) (pr-pass-height p))))
          (present-emit-dynamic-state
           p a cb (gfx-ref gfx viewport 0 x) (gfx-ref gfx viewport 0 y) (gfx-ref gfx viewport 0 width)
           (gfx-ref gfx viewport 0 height) (vita-min-depth g gfx) (vita-max-depth g gfx)
           x y (min (gfx-ref gfx scissor 0 width) (- (pr-pass-width p) x))
           (min (gfx-ref gfx scissor 0 height) (- (pr-pass-height p) y))
           (gfx-ref pg depth test) (gfx-ref pg depth write) (gfx-ref gfx depth compare)
           (gfx-ref gfx raster cull-mode) (gfx-ref gfx raster front-face)
           (gfx-ref gfx stencil-face 0 reference) (gfx-ref gfx stencil-face 1 reference) 0 0.0 0.0 0.0 0.0)
          (pair-bind-upload-vbs *vita-tc* p)
          (vk-emit-index-buffer a cb (present-upload-buffer-of p at) (present-upload-local p at)
                                (if (= (sgx-index-format g) 0) (gfx-code index-type uint16) (gfx-code index-type uint32)))
          (vk-emit-draw-indexed a cb (sgx-count g) (max 1 (sgx-instances g)) 0 0 0))
        (vka-reset a)
        (unless (= (aref (pr-pass-color p) 0) 0) (rtcache-mark-dirty (aref (pr-pass-color p) 0)))
        (setq *vita-draws* (+ *vita-draws* 1))
        (setf (pr-draws p) (+ (pr-draws p) 1)))))
  nil)

(defun present-vita-target-image (address)
  "the presenter's image of the colour surface at ADDRESS (one the GPU drew), 0 for none"
  (declare (type u64 address))
  (present-color-target-image *present* address))

(defun vita-say-status ()
  "at the run's end: the draws, the skips by reason, the programs, the textures"
  (lib:say 0 "gxmvk: draws " (udec *vita-draws*) ", skipped " (udec *vita-skips*) " (programs "
           (udec (aref *vita-why-count* 1)) ", data " (udec (aref *vita-why-count* 2)) ", vertices "
           (udec (aref *vita-why-count* 3)) ", pass " (udec (aref *vita-why-count* 4)) ", pipeline "
           (udec (aref *vita-why-count* 5)) ", viewport " (udec (aref *vita-why-count* 6)) ", indices "
           (udec (aref *vita-why-count* 7)) ", descriptors " (udec (aref *vita-why-count* 8)) "), modules " (udec *vita-made*) " made " (udec *vita-failed*)
           " failed, filled " (udec *vita-filled*) ", one-sample " (udec *vita-msaa*) ", surfaces loaded "
           (udec *vita-loads*) ", written back " (udec *vita-write-backs*) " (not: " (udec *vita-write-backs-refused*)
           ")")
  (vita-textures-say)
  nil)

;;; ---- textures (via src/present/{paircache,texup,detile}.lisp) ---------------------------------------------

(defun vita-textures-reset ()
  (pair-cache-open *vita-tc*)
  (setq *vita-detile-pipe* 0 *vita-tex-dispatches* 0 *vita-tex-yuv* 0)
  nil)

(defun vita-textures-close (p)
  (declare (type present p))
  (pair-cache-close *vita-tc* p)
  (unless (= *vita-detile-pipe* 0) (host-vk-destroy-pipeline (pr-device p) *vita-detile-pipe* 0))
  (vita-textures-reset))

(defun vita-textures-say ()
  (let ((c *vita-tc*))
    (lib:say 0 "gxmvk: textures " (udec (pc-tex-count c)) ", uploads " (udec (pc-tex-uploads c))
             " (dispatches " (udec *vita-tex-dispatches*) "), hits " (udec (pc-tex-hits c))
             ", render to texture " (udec (pc-tex-rtt c)) ", full " (udec (pc-tex-full c))
             ", not made " (udec (pc-tex-failed c)) " (YUV " (udec *vita-tex-yuv*) ")"))
  nil)

(defmacro define-vita-layout-sx ()
  "the layouts' forms (isa.gxm:*gxm-layout-forms*) as SX expressions; shifts by a variable as SX's own"
  `(progn
     ,@(mapcar (lambda (f)
                 (destructuring-bind (name params form) f
                   `(present::define-sx ,name ,params
                      ,(sublis (list (cons 'isa.gxm::shl 'present::shl) (cons 'isa.gxm::lsr 'present::lsr)) form))))
               *gxm-layout-forms*)))
(define-vita-layout-sx)

(defun vita-source-element (x y)
  (declare (type u32 x y))
  (present::sx (let ((mode (param 7)))
                 (if (= mode 0) (gxm-morton-yx x y (param 12))
                     (if (= mode 1) (gxm-tile32 x y (param 13)) (+ (* y (param 11)) x))))))

(defun vita-byte (s)
  (declare (type u32 s))
  (present::sx (logand (lsr (param (min (+ (param 1) (lsr s 2)) (param 5))) (shl (logand s 3) 3)) 255)))

(defun vita-detile-body ()
  (let* ((w (present::sx (+ (present::sx-gid 0) (* (present::sx-gid 1) (param 6)))))
         (merge (present::sx-when-begin (present::sx (< w (param 0))))))
    (let ((m2 (present::sx-when-begin (present::sx (and (= (param 10) 0) (>= (param 8) 2))))))
      (let* ((es2 (present::sx (- (param 8) 2))) (e (present::sx (lsr w es2)))
             (x (detile-rem e (present::sx (param 3)))) (y (detile-div e (present::sx (param 3))))
             (se (vita-source-element x y))
             (idx (present::sx (min (+ (param 1) (+ (shl se es2) (logand w (- (shl 1 es2) 1)))) (param 5)))))
        (detile-store (present::sx (+ (param 2) w)) (present::sx (param idx))))
      (present::sx-when-end m2))
    (let ((m2 (present::sx-when-begin (present::sx (and (= (param 10) 0) (< (param 8) 2))))))
      (let ((v (present::sx 0)))
        (dotimes (b 4)
          (let* ((at (present::sx (+ (ash w 2) (present::sx-const b)))) (es (present::sx (param 8)))
                 (e (present::sx (lsr at es)))
                 (x (detile-rem e (present::sx (param 3)))) (y (detile-div e (present::sx (param 3))))
                 (se (vita-source-element x y))
                 (s (present::sx (+ (shl se es) (logand at (- (shl 1 es) 1)))))
                 (bits (present::sx-const (* 8 b))))
            (setq v (present::sx (logior v (shl (vita-byte s) bits))))))
        (detile-store (present::sx (+ (param 2) w)) v))
      (present::sx-when-end m2))
    (let ((m2 (present::sx-when-begin (present::sx (= (param 10) 1)))))
      (let* ((x (detile-rem w (present::sx (param 3)))) (y (detile-div w (present::sx (param 3))))
             (se (vita-source-element x y)))
        (detile-store (present::sx (+ (param 2) w)) (present::sx (param (min (+ (param 9) (vita-byte se)) (param 5))))))
      (present::sx-when-end m2))
    (let ((m2 (present::sx-when-begin (present::sx (= (param 10) 2)))))
      (let* ((x (detile-rem w (present::sx (param 3)))) (y (detile-div w (present::sx (param 3))))
             (se (vita-source-element x y))
             (i (present::sx (logand (lsr (vita-byte (present::sx (lsr se 1))) (shl (logand se 1) 2)) 15))))
        (detile-store (present::sx (+ (param 2) w)) (present::sx (param (min (+ (param 9) i) (param 5))))))
      (present::sx-when-end m2))
    (present::sx-when-end merge))
  nil)

(defun vita-detile-pipeline (p)
  (declare (type present p))
  (when (= *vita-detile-pipe* 0) (detile-begin) (vita-detile-body) (setq *vita-detile-pipe* (detile-pipeline-of p)))
  *vita-detile-pipe*)

(defun vita-convert (code src dst n)
  (declare (type u32 code src dst n))
  (present-vk-convert-le :texture code src dst n (gxm-format-bytes code) (vk-format-host-bytes code :texture))
  nil)

(defun vita-dispatch-block (p at count src dst dw dh pcols prows mode eshift pal kind pitch end image level layer w h)
  (declare (type present p) (type u32 at count src dst dw dh pcols prows mode eshift pal kind pitch end image level layer w h))
  (let ((pipe (vita-detile-pipeline p)))
    (declare (type u64 pipe))
    (when (= pipe 0) (return-from vita-dispatch-block 2))
    (host-vkp-put32 at count) (host-vkp-put32 (+ at 4) src) (host-vkp-put32 (+ at 8) dst)
    (host-vkp-put32 (+ at 20) (- end 1)) (host-vkp-put32 (+ at 32) eshift) (host-vkp-put32 (+ at 36) pal)
    (host-vkp-put32 (+ at 40) kind) (host-vkp-put32 (+ at 44) pitch)
    (host-vkp-put32 (+ at 48) (min (gxm-log2 pcols) (gxm-log2 prows))) (host-vkp-put32 (+ at 52) (floor (+ dw 31) 32))
    (setf (pr-upload p) (+ at (* 4 end)) *detile-out* count *detile-dst* dst)
    (let ((packed (detile-run p pipe at dw dh mode)))
      (declare (type u32 packed))
      (setq *vita-tex-dispatches* (+ *vita-tex-dispatches* 1))
      (host-vkp-texture-copy image level layer w h 1 packed)))
  0)

(defun vita-upload-level (p g u image level layer base)
  (declare (type present p) (type gfx g) (type u8 u) (type u32 image level layer base))
  (let* ((code (gfx-ref g texture u format)) (cls (gfx-ref g texture u tile-mode))
         (entries (gxm-palette-entries cls)) (block (gxm-format-block-side code))
         (hbytes (vk-format-host-bytes code :texture))
         (w (max 1 (ash (gfx-ref g texture u width) (- level)))) (h (max 1 (ash (gfx-ref g texture u height) (- level))))
         (cols (floor (+ w block -1) block)) (rows (floor (+ h block -1) block))
         (mode (gxm-layout-mode (gfx-ref g texture u layout)))
         (pcols (gxm-padded-extent mode cols)) (prows (gxm-padded-extent mode rows))
         (pitch (gfx-ref g texture u pitch)) (block-at (logand (+ (pr-upload p) 255) (lognot 255)))
         (out-bytes (* cols rows hbytes)))
    (declare (type u32 code cls entries block hbytes w h cols rows mode pcols prows pitch block-at out-bytes))
    (cond
      ((/= entries 0)
       (let* ((p4 (= entries 16))
              (src-bytes (if (= mode 2) (* pitch h) (if p4 (floor (+ (* pcols prows) 1) 2) (* pcols prows))))
              (src 16) (pal (+ src (* 4 (floor (+ src-bytes 15) 16)))) (dst (+ pal entries)) (end (+ dst (* w h))))
         (declare (type u32 src-bytes src pal dst end))
         (unless (detile-block-room-p p block-at (* 4 end)) (return-from vita-upload-level 1))
         (host-vkp-put-guest (+ block-at (* 4 src)) base src-bytes 0)
         (host-vkp-put-guest (+ block-at (* 4 pal)) (gfx-ref g texture u clut-address) (* 4 entries) 0)
         (return-from vita-upload-level
           (vita-dispatch-block p block-at (* w h) src dst w h pcols prows mode 0 pal
                                (if p4 2 1) (if (= mode 2) (if p4 (* 2 pitch) pitch) w) end image level layer w h))))
      ((/= cls +gxm-class-plain+) (setq *vita-tex-yuv* (+ *vita-tex-yuv* 1)) (return-from vita-upload-level 2))
      ((= mode 2)
       (when (> (+ block-at out-bytes) (pr-upload-size p)) (return-from vita-upload-level 1))
       (if (and (= pitch (* cols (gxm-format-bytes code))) (= (vk-format-transform code :texture) 0))
           (host-vkp-put-guest block-at base (* pitch rows) 0)
           (dotimes (y rows) (vita-convert code (wrap 32 (+ base (* y pitch))) (+ block-at (* y cols hbytes)) cols)))
       (setf (pr-upload p) (+ block-at out-bytes))
       (host-vkp-texture-copy image level layer w h 1 block-at))
      (t
       (when (/= (ash 1 (gxm-log2 hbytes)) hbytes) (return-from vita-upload-level 2))
       (let* ((src 16) (src-words (floor (+ (* pcols prows hbytes) 15) 16)) (dst (+ src (* 4 src-words)))
              (out-words (floor (+ out-bytes 3) 4)) (end (+ dst (* 4 (floor (+ out-words 3) 4)))))
         (declare (type u32 src src-words dst out-words end))
         (unless (detile-block-room-p p block-at (* 4 end)) (return-from vita-upload-level 1))
         (vita-convert code base (+ block-at (* 4 src)) (* pcols prows))
         (return-from vita-upload-level
           (vita-dispatch-block p block-at out-words src dst cols rows pcols prows mode (gxm-log2 hbytes) 0 0 cols end
                                image level layer w h)))))
    0))

(defun vita-upload (p g u image)
  (declare (type present p) (type gfx g) (type u8 u) (type u32 image))
  (multiple-value-bind (bytes block) (gxm-texture-upload-unit (gfx-ref g texture u format) (gfx-ref g texture u tile-mode))
    (declare (type u32 bytes block))
    (let* ((cube (= (gfx-ref g texture u kind) (gfx-code texture-kind cube)))
           (w (gfx-ref g texture u width)) (h (gfx-ref g texture u height)) (levels (gfx-ref g texture u levels))
           (type (gxm-texture-layout-type (gfx-ref g texture u layout) levels cube))
           (face (if cube (gxm-cube-face-bytes (if (= levels 1) 15 0) w h bytes block) 0)) (r 0))
      (declare (type u32 w h levels type face r))
      (dotimes (f (if cube 6 1))
        (dotimes (l levels)
          (when (= r 0)
            (setq r (vita-upload-level p g u image l f
                                       (wrap 32 (+ (gfx-ref g texture u address) (* f face)
                                                   (gxm-level-offset type (if (= levels 1) 1 0) w h bytes block l))))))))
      (when (= r 0) (host-vkp-image-use image 1) (setf (pc-tex-uploads *vita-tc*) (+ (pc-tex-uploads *vita-tc*) 1)))
      r)))

(defun vita-texture-image (p g u)
  (declare (type present p) (type gfx g) (type u8 u))
  (let* ((c *vita-tc*) (addr (wrap 32 (gfx-ref g texture u address)))
         (key (present-mix (present-mix (present-vk-texture-shape-key g u)
                                        (logior (gfx-ref g texture u levels) (ash (gfx-ref g texture u kind) 16)))
                           (gfx-ref g texture u clut-address)))
         (hbytes (min #x1000000 (* (max 1 (gfx-ref g texture u pitch)) (gfx-ref g texture u height) 2)))
         (vk 0) (cube nil) (flags 0))
    (declare (type u32 addr hbytes vk flags) (type u64 key))
    (pair-texture-ensure
      (c p addr key (+ (pr-frames p) 1) image slot
       :return-slot t :vkfmt vk :w (gfx-ref g texture u width) :h (gfx-ref g texture u height)
       :layers (if cube 6 1) :levels (gfx-ref g texture u levels) :flags flags
       :hash-form (let ((h (present-vk-mem-hash addr hbytes)))
                    (if (= (gfx-ref g texture u clut-address) 0) h
                        (present-mix h (host-mem-hash (wrap 32 (gfx-ref g texture u clut-address)) 1024))))
       :on-hit (setf (pc-tex-hits c) (+ (pc-tex-hits c) 1))
       :on-upload-hit (progn (present-end-pass p)
                             (unless (= (vita-upload p g u image) 0)
                               (setf (aref (pc-tex-hash c) slot) 0 (pc-tex-full c) (+ (pc-tex-full c) 1))))
       :on-upload-new (progn (present-end-pass p)
                             (let ((r (vita-upload p g u image)))
                               (declare (type u32 r))
                               (cond ((= r 1) (setf (aref (pc-tex-hash c) slot) 0 (pc-tex-full c) (+ (pc-tex-full c) 1)))
                                     ((= r 2) (setf (aref (pc-tex-address c) slot) 0 (aref (pc-tex-key c) slot) 0)
                                      (return-from vita-texture-image 0))))))
      (setq vk (vk-format-of (gfx-ref g texture u format) :texture)
            cube (= (gfx-ref g texture u kind) (gfx-code texture-kind cube))
            flags (logior (if cube 1 0) (if (= (vk-srgb-format vk) 0) 0 4)))
      (when (= vk 0) (return-from vita-texture-image 0)))))

(defun vita-prepare-textures (p g mask)
  (declare (type present p) (type sgx g) (type u32 mask))
  (let ((gfx (sgx-gfx g)))
    (dotimes (u 20)
      (when (logbitp u mask)
        (gxm-derive-texture g gfx u)
        (lib:say 2 "gxmvk: texture " (udec u) " at " (hex (gfx-ref gfx texture u address) 8) " "
                 (udec (gfx-ref gfx texture u width)) "x" (udec (gfx-ref gfx texture u height)) " format "
                 (hex (gfx-ref gfx texture u format) 1) " layout " (udec (gfx-ref gfx texture u layout)) " levels "
                 (udec (gfx-ref gfx texture u levels)) " host " (hex (vk-format-of (gfx-ref gfx texture u format) :texture) 1)
                 " enable " (udec (gfx-ref gfx texture u enable)))
        (pair-prepare-sampled-unit (*vita-tc* p gfx u nil (= (gfx-ref gfx texture u enable) 1)
                                    :color-only-rtt t :allow-cube t)
          (vita-texture-image p gfx u)))))
  mask)
