;;;; pm4vk.lisp - the pair PM4 -> Vulkan: the PS4 GPU's draws through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The command processor (src/isa/pm4) derives the abstract graphics state
;;;; at each draw (derive.lisp); what only Liverpool needs on Vulkan is here,
;;;; as the RSX's is in rsxvk*.lisp. Package PM4VK.
;;;;
;;;;   programs   the VS and PS at SPI_SHADER_PGM_LO_VS/PS, walked with their
;;;;              user SGPRs (SPI_SHADER_USER_DATA_VS/PS_0..15) and
;;;;              translated (amdspvt.lisp); modules cached by stage and the
;;;;              walk's hash (the trace and the formats it read)
;;;;   data       per draw, in the upload buffer: both stages' tables, then
;;;;              every buffer a vector memory instruction reads, copied from
;;;;              guest memory (the vertex data the fetch shader loads among
;;;;              them); bound as set 1 binding 2 (host-vkp-bind-gcn)
;;;;   textures   the images the programs sample (pm4vktx.lisp): T#/S# -> units, uploads (detiled),
;;;;              views, samplers, pushed as set 0
;;;;   targets    the colour targets of the derived state as the presenter's
;;;;              images (one per address); a flip of a buffer that is one
;;;;              shows the image (PRESENT-PS4-TARGET-IMAGE); PRESENT-PS4-READ-TARGET
;;;;              copies one to the write-back buffer (the display re-tiles
;;;;              it into guest memory: src/sys/ps4/display.lisp)
;;;;   state      topology, viewport 0, scissor 0; depth (DB_Z_INFO,
;;;;              DB_DEPTH_CONTROL), blend (CB_BLEND*), cull (PA_SU_SC_MODE_CNTL)
;;;;              as derive.lisp gives them; stencil: TODO
;;;;
;;;; The machine calls PRESENT-PS4-DRAW from its pm4-event (src/sys/ps4/gpu.lisp).

(defpackage :pm4vk
  (:use :cl :core :isa.pm4 :isa.vk :present)
  (:export #:present-ps4-draw #:present-ps4-dispatch #:*ps4-dispatches* #:*ps4-dispatch-skips*
           #:present-ps4-target-image #:present-ps4-read-target #:*ps4-draws* #:*ps4-skips* #:*ps4-why*
           #:*ps4-made* #:*ps4-failed-op*))

(in-package :pm4vk)

(defmacro ps4-modules () 64)

(declaim (type (simple-array u64 (64)) *mod-key* *mod-handle*) (type u32 *mod-count* *mod-next*)
         (type u32 *ps4-draws* *ps4-skips* *ps4-why* *ps4-made* *ps4-failed-op*))
(defparameter *mod-key* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *mod-handle* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *mod-count* 0)
(defparameter *mod-next* 0)
(defparameter *ps4-draws* 0)
(defparameter *ps4-skips* 0)
(defparameter *ps4-why* 0)              ; the last skip's reason: 1 walk, 2 translate, 3 data, 4 pass, 5 pipeline
(defparameter *ps4-made* 0)             ; modules translated
(defparameter *ps4-failed-op* 0)        ; the last opcode index (+ 1) a translation failed on
(defparameter *vs-walk* (isel:make-gcn-walk :stage 0))
(defparameter *ps-walk* (isel:make-gcn-walk :stage 1))
(defparameter *xl* (isel:make-gcn-xl))

(defun present-gpu-open (p)
  "the PS4's modules start empty"
  (declare (type present p) (ignorable p))
  (setq *mod-count* 0 *mod-next* 0)
  (ps4-textures-reset)
  (ps4-compute-reset)
  nil)

(defun present-gpu-close (p)
  (declare (type present p))
  (dotimes (i *mod-count*) (host-vk-destroy-shader-module (pr-device p) (aref *mod-handle* i) 0))
  (dotimes (i *cs-count*) (host-vk-destroy-pipeline (pr-device p) (aref *cs-pipe* i) 0))
  (ps4-compute-reset)
  (setq *mod-count* 0 *mod-next* 0)
  (ps4-textures-close p)
  nil)

(defun ps4-module (p w ps-ena extra)
  "the shader module of the walked program W, cached or translated -> its handle, 0 on failure;
   EXTRA: the hash of the rest of the state its translation reads (SPI_PS_INPUT_CNTL_*)"
  (declare (type present p) (type isel:gcn-walk w) (type u32 ps-ena) (type u64 extra))
  (let ((key (wrap 64 (logxor (isel:gw-hash w) (* ps-ena #x9E3779B9) extra))))
    (dotimes (i *mod-count*)
      (when (= (aref *mod-key* i) key) (return-from ps4-module (aref *mod-handle* i))))
    (let* ((x *xl*) (ok (isel:amdgrv-translate x w ps-ena)) (n 0))
      (declare (type u32 ok n))
      (when (= ok 1)
        (let ((st (cond ((= (isel:gw-stage w) 2) (gfx-code shade-stage compute))
                        ((= (isel:gw-stage w) 1) (gfx-code shade-stage fragment))
                        (t (gfx-code shade-stage vertex)))))
          (declare (type u32 st))
          (isel:amdgrv-copy-iface isel:*gs-iface*)
          (setq isel:*gs-use-iface* 1 isel:*gs-harness* 0
                isel:*gs-nan-preserve* 0 isel:*gs-denorm-preserve* 0
                isel:*gs-sb-set* 1 isel:*gs-sb-base* 2
                isel:*gs-sb-readonly* (if (= (isel:gw-stage w) 2) 0 1)
                isel:*gs-img-set* 0 isel:*gs-img-base* 20
                isel:*gs-lds-dwords* (if (= (isel:gw-stage w) 2) (isel::gx-lds-dwords x) 0)
                isel:*gs-local-x* (if (= (isel:gw-stage w) 2) (isel::gx-cs-x x) 0)
                isel:*gs-local-y* (if (= (isel:gw-stage w) 2) (isel::gx-cs-y x) 0)
                isel:*gs-local-z* (if (= (isel:gw-stage w) 2) (isel::gx-cs-z x) 0))
          (setq n (isel:grvspv-compile-stage st))))
      (when (= n 0)
        ;; the opcode index + 1, #x10000 + a construct's why, #x20000 the module's words did not fit
        (setq *ps4-failed-op* (if (= (isel:gx-failed x) 0) #x20000 (isel:gx-failed x)))
        (return-from ps4-module 0))
      (let* ((a *present-arena*) (code (vk-alloc a "uint32_t" n)) (words isel:*gs-words*))
        (when (= (vka-overflow a) 1) (vka-reset a) (setq *ps4-failed-op* #x20001) (return-from ps4-module 0))
        (dotimes (i n) (vk-set a "uint32_t" (vk-elt "uint32_t" code i) (aref words i)))
        (let ((h (vk-emit-shader-module a (pr-device p) code (* 4 n))))
          (vka-reset a)
          (when (= h 0) (setq *ps4-failed-op* #x20002))
          (unless (= h 0)
            (let ((slot (if (< *mod-count* (ps4-modules))
                            (prog1 *mod-count* (setq *mod-count* (+ *mod-count* 1)))
                            (prog1 *mod-next*
                              (host-vk-destroy-shader-module (pr-device p) (aref *mod-handle* *mod-next*) 0)
                              (setq *mod-next* (mod (+ *mod-next* 1) (ps4-modules)))))))
              (setf (aref *mod-key* slot) key (aref *mod-handle* slot) h)
              (setq *ps4-made* (+ *ps4-made* 1))))
          h)))))

(defun ps4-walk (lvp w pgm user &optional (nuser 16))
  "walk the program whose address register is PGM with the user data from register USER (NUSER
   of them: the SGPRs after them 0, a compute program's workgroup ids) -> 1 or 0"
  (declare (type lvp lvp) (type isel:gcn-walk w) (type u32 pgm user nuser))
  (let ((address (wrap 32 (ash (logior (pm4-reg lvp pgm) (ash (ldb (byte 8 0) (pm4-reg lvp (+ pgm 1))) 32)) 8))))
    (when (= address 0) (return-from ps4-walk 0))
    (dotimes (i 16)
      (let ((v (if (< i nuser) (pm4-reg lvp (+ user i)) 0)))
        (setf (aref (isel:gw-table w) i) v (aref (isel::gw-sgpr w) i) v)))
    (isel:gcn-walk-program w address)))

(defun ps4-index (lvp k)
  "index K of LVP's draw (after its first: DRAW_INDEX_OFFSET_2), 16 or 32-bit as VGT_INDEX_TYPE"
  (declare (type lvp lvp) (type u32 k))
  (let ((i (+ k (lvp-draw-first lvp))))
    (if (= (lvp-index-type lvp) 1) (mem-read 32 (wrap 32 (+ (lvp-index-base lvp) (* 4 i))) :le)
        (mem-read 16 (wrap 32 (+ (lvp-index-base lvp) (* 2 i))) :le))))

(defun ps4-data (p lvp rect)
  "both stages' tables and their buffers into the upload buffer, bound -> 1, or 0 when there is no room;
   RECT 1: a rectangle list, whose indices (when LVP's draw has them) follow as u32 (VS table slot
   +gcn-rect-indices+: their first dword, 0 for none)"
  (declare (type present p) (type lvp lvp) (type u32 rect))
  (let* ((at (logand (+ (pr-upload p) 255) (lognot 255))) (next (* 4 isel:+gcn-data-buffers+)))
    (declare (type u32 at next))
    ;; the buffers first (their offsets go into the tables)
    (dotimes (s 2)
      (let ((w (if (= s 0) *vs-walk* *ps-walk*)))
       (dotimes (b (isel:gw-nbuf w))
        (let ((bytes (logand (+ (aref (isel:gw-buf-bytes w) b) 3) (lognot 3))))
          (when (or (> (+ next bytes) (* 16 1024 1024)) (> (+ at next bytes) (pr-upload-size p)))
            (return-from ps4-data 0))
          (host-vkp-put-guest (+ at next) (wrap 32 (aref (isel:gw-buf-addr w) b)) bytes 0)
          (setf (aref (isel:gw-table w) (aref (isel:gw-buf-slot w) b)) next)
          (setq next (logand (+ next bytes 15) (lognot 15)))))))
    (setf (aref (isel:gw-table *vs-walk*) isel:+gcn-rect-indices+) 0)
    (when (and (= rect 1) (= (lvp-draw-index lvp) 1))
      (let ((count (lvp-draw-count lvp)))
        (when (or (> (+ next (* 4 count)) (* 16 1024 1024)) (> (+ at next (* 4 count)) (pr-upload-size p)))
          (return-from ps4-data 0))
        (dotimes (k count)
          (host-vkp-put32 (+ at next (* 4 k))
                          (ps4-index lvp k)))
        (setf (aref (isel:gw-table *vs-walk*) isel:+gcn-rect-indices+) (floor next 4))
        (setq next (logand (+ next (* 4 count) 15) (lognot 15)))))
    (when (> (+ at next) (pr-upload-size p)) (return-from ps4-data 0))
    (host-vkp-put32 (+ at (* 4 isel:+gcn-rect-indices+)) (aref (isel:gw-table *vs-walk*) isel:+gcn-rect-indices+))
    (dotimes (s 2)
      (let ((w (if (= s 0) *vs-walk* *ps-walk*)))
        (dotimes (i (isel:gw-tn w))
          (host-vkp-put32 (+ at (* 4 (+ i (* s isel:+gcn-table-dwords+)))) (aref (isel:gw-table w) i)))))
    (setf (pr-upload p) (+ at next))
    (host-vkp-bind-gcn at)
    1))

(defun ps4-skip (p why)
  (declare (type present p) (type u32 why))
  (setq *ps4-skips* (+ *ps4-skips* 1) *ps4-why* why)
  (present-skip p 0)
  nil)

(defun present-ps4-draw (lvp)
  "the draw LVP's registers and derived state say, through the presenter"
  (declare (type lvp lvp))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-ps4-draw nil))
    (present-frame p)
    (let* ((g (lvp-gfx lvp)) (pg *present-gfx*) (a *present-arena*) (cb (pr-cb p))
           (count (lvp-draw-count lvp)) (ena (pm4-reg lvp isa.pm4::+spi-ps-input-ena+)) (textures 0) (cntl-hash 0)
           (rect (if (= (pm4-reg lvp isa.pm4::+vgt-primitive-type+) #x11) 1 0)) (dclear 0))
      (declare (type u32 count ena textures rect dclear) (type u64 cntl-hash))
      (when (= count 0) (return-from present-ps4-draw nil))
      ;; a degenerate viewport (0 wide or high, or not a number) is invalid in Vulkan, and a driver
      ;; divides by it (a host crash: SIGFPE in the NVIDIA driver at vkCmdDraw): not drawn
      (let ((vw (gfx-ref g viewport 0 width)) (vh (gfx-ref g viewport 0 height)))
        (unless (and (> (abs vw) 0.5) (> (abs vh) 0.5) (< (abs vw) 32768.0) (< (abs vh) 32768.0))
          (return-from present-ps4-draw (ps4-skip p 6))))
      (when (or (= (ps4-walk lvp *vs-walk* isa.pm4::+spi-shader-pgm-lo-vs+ isa.pm4::+spi-shader-user-data-vs-0+) 0)
                (= (ps4-walk lvp *ps-walk* isa.pm4::+spi-shader-pgm-lo-ps+ isa.pm4::+spi-shader-user-data-ps-0+) 0))
        (return-from present-ps4-draw (ps4-skip p 1)))
      ;; --log 3: the first draws' tables (user SGPRs, then the scalar loads' dwords)
      (when (and (>= lib:*fmt-verbose* 3) (< (lvp-draws lvp) 64))
        (dotimes (s 2)
          (let ((w (if (= s 0) *vs-walk* *ps-walk*)))
            (lib:say 3 "pm4vk: draw " (udec (lvp-draws lvp)) " stage " (udec s) " table")
            (dotimes (i (min 40 (isel:gw-tn w)))
              (lib:say 3 "  " (udec i) " " (hex (aref (isel:gw-table w) i) 8))))))
      (let* ((cntl (isel::gx-ps-cntl *xl*)) (h #xCBF29CE484222325))
        (declare (type u64 h))
        (dotimes (i 32)
          (setf (aref cntl i) (pm4-reg lvp (+ isa.pm4::+spi-ps-input-cntl-0+ i)))
          (setq h (present-mix h (aref cntl i))))
        (setq cntl-hash h))
      (setf (isel:gx-rect *xl*) rect)
      (let ((vs (ps4-module p *vs-walk* 0 (* rect #x52454354))) (fs (ps4-module p *ps-walk* ena cntl-hash)))
        (when (or (= vs 0) (= fs 0)) (return-from present-ps4-draw (ps4-skip p 2)))
        (when (= (ps4-data p lvp rect) 0) (return-from present-ps4-draw (ps4-skip p 3)))
        ;; the images the programs sample: uploads before the rendering, pushed after the pipeline
        (setq textures (logior (ps4-prepare-textures p g *ps-walk* 0) (ps4-prepare-textures p g *vs-walk* 16)))
        (when (= (present-pass p g) 0) (return-from present-ps4-draw (ps4-skip p 4)))
        ;; DB_RENDER_CONTROL.DEPTH_CLEAR_ENABLE [0] with depth test and write on: the draw clears depth to
        ;; DB_DEPTH_CLEAR, as shadPS4 clears the attachment (vk_rasterizer.cpp, is_depth_clear) and draws
        ;; with depth writes off (UpdateDepthStencilState) [SHADPS4]
        ;; DB_RENDER_CONTROL.STENCIL_CLEAR_ENABLE [1] likewise clears stencil to DB_STENCIL_CLEAR [7:0]. A depth
        ;; buffer whose HTILE (DB_Z_INFO.TILE_SURFACE_ENABLE [29], DB_HTILE_DATA_BASE) was filled since its
        ;; last draw is cleared to both (isa.pm4 pm4-meta-take: HTILE fast clears)
        (let* ((rc (pm4-reg lvp #xA000)) (has-stencil (/= (gfx-ref g depth-target stencil-format) 0))
               (fast (and (/= (pr-pass-depth p) 0) (logbitp 29 (pm4-reg lvp isa.pm4::+db-z-info+))
                          (= (pm4-meta-take lvp (ash (pm4-reg lvp #xA005) 8)) 1)))
               (aspects (logior (if (or fast (and (logbitp 0 rc) (/= (pr-pass-depth p) 0) (= (gfx-ref g depth test) 1)
                                                  (= (gfx-ref g depth write) 1)))
                                    2 0)
                                (if (and has-stencil (/= (pr-pass-depth p) 0) (or fast (logbitp 1 rc))) 4 0))))
          (declare (type u32 rc aspects))
          ;; a clear draw writes no depth; a draw after a fast clear does
          (setq dclear (if (and (logbitp 1 aspects) (logbitp 0 rc)) 1 0))
          (unless (= aspects 0)
            (gfx-clear pg aspects 0 0.0 0.0 0.0 0.0 (min 1.0 (max 0.0 (bits-f32 (pm4-reg lvp #xA00B))))
                       (ldb (byte 8 0) (pm4-reg lvp #xA00A)) 0 0 (pr-pass-width p) (pr-pass-height p))
            (let ((gfx pg)) (vk-emit-clear a cb gfx))
            (vka-reset a)))
        (present-copy-gfx pg g)
        ;; a topology Vulkan lacks (Liverpool's quad list, DI_PT_QUADLIST #x13) through the declared
        ;; rewrites (src/core/gfx.lisp defgfxrewrite): a list of the draw's vertices below
        (setf (gfx-ref pg primitive topology) (gfx-rewrite-topology (gfx-ref g primitive topology)))
        (dotimes (i 8)
          (setf (gfx-ref pg color-target i format) (present-surface-vk-format (gfx-ref g color-target i format))))
        (dotimes (i 4)
          (when (= (aref (pr-pass-color p) i) 0) (setf (gfx-ref pg color-target i format) 0)))
        (setf (gfx-ref pg program (gfx-code shade-stage vertex) identity) vs (gfx-ref pg program (gfx-code shade-stage fragment) identity) fs
              (gfx-ref pg viewport count) 1 (gfx-ref pg scissor count) 1 (gfx-ref pg multisample samples) 1
              (gfx-ref pg primitive restart) 0
              (gfx-ref pg depth-target format) (present-surface-vk-format (gfx-ref g depth-target format))
              (gfx-ref pg depth-target stencil-format) (present-surface-vk-format (gfx-ref g depth-target stencil-format)))
        (when (= (pr-pass-depth p) 0)
          (setf (gfx-ref pg depth-target format) 0 (gfx-ref pg depth test) 0 (gfx-ref pg depth write) 0
                (gfx-ref pg depth-target stencil-format) 0))
        (when (= (gfx-ref pg depth-target stencil-format) 0) (setf (gfx-ref pg stencil test) 0))
        (when (= dclear 1) (setf (gfx-ref pg depth write) 0))
        (let ((pipeline (present-pipeline p pg)))
          (when (= pipeline 0) (return-from present-ps4-draw (ps4-skip p 5)))
          (unless (= pipeline (pr-pipeline p))
            (vk-emit-bind-pipeline a cb pipeline)
            (setf (pr-pipeline p) pipeline)))
        (ps4-bind-textures p textures)
        (vk-emit-viewport a cb 0 (gfx-ref g viewport 0 x) (gfx-ref g viewport 0 y) (gfx-ref g viewport 0 width)
                          (gfx-ref g viewport 0 height)
                          ;; [0, 1] without VK_EXT_depth_range_unrestricted
                          (min 1.0 (max 0.0 (gfx-ref g viewport 0 min-depth))) (min 1.0 (max 0.0 (gfx-ref g viewport 0 max-depth))))
        (let* ((x (min (gfx-ref g scissor 0 x) (pr-pass-width p))) (y (min (gfx-ref g scissor 0 y) (pr-pass-height p))))
          (vk-emit-scissor a cb 0 x y (min (gfx-ref g scissor 0 width) (- (pr-pass-width p) x))
                           (min (gfx-ref g scissor 0 height) (- (pr-pass-height p) y))))
        (vk-emit-depth a cb (gfx-ref pg depth test) (gfx-ref pg depth write) (gfx-ref g depth compare))
        ;; rectangles are not culled (shadPS4's liverpool_to_vk.cpp IsPrimitiveCulled: RectList)
        (vk-emit-raster a cb (if (= rect 1) 0 (gfx-ref g raster cull-mode)) (gfx-ref g raster front-face))
        (vk-emit-stencil-reference a cb 1 (gfx-ref g stencil-face 0 reference))
        (vk-emit-stencil-reference a cb 2 (gfx-ref g stencil-face 1 reference))
        ;; CB_BLEND_RED..ALPHA
        (vk-emit-blend-constants a cb (bits-f32 (pm4-reg lvp #xA105)) (bits-f32 (pm4-reg lvp #xA106))
                                 (bits-f32 (pm4-reg lvp #xA107)) (bits-f32 (pm4-reg lvp #xA108)))
        (cond
          ((= rect 1)
           ;; two triangles per rectangle; the vertex stage reads the indices itself (ps4-data)
           (vk-emit-draw a cb (* 6 (floor count 3)) 1 0 0))
          ((or (= (lvp-draw-index lvp) 1) (= (gfx-rewrite-indexed (gfx-ref g primitive topology)) 1))
           ;; the guest's indices (or the vertices in a rewrite's order), as u32
           (let* ((at (present-align p)) (topo (gfx-ref g primitive topology)) (n (gfx-rewrite-count topo count)))
             (declare (type u32 at n) (type u8 topo))
             (when (= n 0) (return-from present-ps4-draw (ps4-skip p 6)))
             (when (> (+ at (* 4 n)) (pr-upload-size p)) (return-from present-ps4-draw (ps4-skip p 3)))
             (dotimes (h n)
               (let ((k (gfx-rewrite-source topo h count)))
                 (host-vkp-put32 (+ at (* 4 h)) (if (= (lvp-draw-index lvp) 1) (ps4-index lvp k) k))))
             (setf (pr-upload p) (+ at (* 4 n)))
             (vk-emit-index-buffer a cb (present-upload-buffer-of p at) (present-upload-local p at) (gfx-code index-type uint32))
             (vk-emit-draw-indexed a cb n 1 0 0 0)))
          (t (vk-emit-draw a cb count 1 0 0)))
        (vka-reset a)
        (setq *ps4-draws* (+ *ps4-draws* 1))
        (setf (pr-draws p) (+ (pr-draws p) 1)))))
  nil)

(defun present-ps4-target-image (address)
  "the presenter's image of the colour target at ADDRESS (a buffer the GPU drew), 0 for none"
  (declare (type u64 address))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-ps4-target-image 0))
    (dotimes (i (pr-target-count p))
      (when (= (aref (pr-target-address p) i) address)
        (return-from present-ps4-target-image (aref (pr-target-image p) i))))
    0))

(defun present-ps4-read-target (address width height bytes)
  "record the copy of the colour target at ADDRESS (WIDTH x HEIGHT, BYTES a texel) to the write-back
   buffer, rows packed -> 1, or 0 when there is none of that size or it does not fit. The frame's
   pass is ended first (a copy is not recorded inside one)"
  (declare (type u64 address) (type u32 width height bytes))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-ps4-read-target 0))
    (dotimes (i (pr-target-count p) 0)
      (when (and (= (aref (pr-target-address p) i) address)
                 (>= (aref (pr-target-width p) i) width) (>= (aref (pr-target-height p) i) height))
        (present-frame p)
        (present-end-pass p)
        (return (if (= (host-vkp-read-image (aref (pr-target-image p) i) width height 0 bytes) 0) 1 0))))))
