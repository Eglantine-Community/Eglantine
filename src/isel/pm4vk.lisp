;;;; pm4vk.lisp - the pair PM4 -> Vulkan: the PS4 GPU's draws through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The command processor (src/isa/pm4) derives the abstract graphics state
;;;; at each draw (derive.lisp); what only Liverpool needs on Vulkan is here,
;;;; as the RSX's is in rsxvk*.lisp. Package PM4VK.
;;;;
;;;;   programs   the VS, PS and CS walked with their user SGPRs and translated via
;;;;              amdgrv -> grvspv; modules cached by stage and walk hash
;;;;   data       per draw/dispatch, in the upload buffer: stages' tables and
;;;;              guest buffers via pair-stage-draw-data / pair-stage-compute-data
;;;;   textures   sampled T#/S# units and compute storage images via src/present/
;;;;              (pair-upload-blocks-le, pair-prepare-sampled-unit, pair-prepare-storage-images)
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

(declaim (type pair-cache *ps4-pc*)
         (type u32 *ps4-draws* *ps4-skips* *ps4-why* *ps4-made* *ps4-failed-op*
               *ps4-dispatches* *ps4-dispatch-skips* *ps4-dispatch-why*)
         (type (simple-array u32 (192)) *cs-img*))
(defparameter *ps4-pc* (make-pair-cache))
(defparameter *ps4-draws* 0)
(defparameter *ps4-skips* 0)
(defparameter *ps4-why* 0)              ; 1 walk, 2 translate, 3 data, 4 pass, 5 pipeline, 6 viewport
(defparameter *ps4-made* 0)             ; modules translated
(defparameter *ps4-failed-op* 0)        ; the last opcode index (+ 1) a translation failed on
(defparameter *ps4-dispatches* 0)
(defparameter *ps4-dispatch-skips* 0)
(defparameter *ps4-dispatch-why* 0)     ; 1 walk, 2 translate, 3 data, 5 pipeline, 6 LDS, 7 storage image
(defparameter *vs-walk* (isel:make-gcn-walk :stage 0))
(defparameter *ps-walk* (isel:make-gcn-walk :stage 1))
(defparameter *cs-walk* (isel:make-gcn-walk :stage 2))
(defparameter *xl* (isel:make-gcn-xl))
(defparameter *cs-img* (make-array 192 :element-type 'u32 :initial-element 0))

(defun present-gpu-open (p)
  "the PS4's modules and caches start empty"
  (declare (type present p) (ignorable p))
  (pair-cache-open *ps4-pc*)
  nil)

(defun present-gpu-close (p)
  (declare (type present p))
  (pair-cache-close *ps4-pc* p)
  nil)

(defun ps4-module (p w ps-ena extra)
  "the shader module of the walked program W, cached or translated -> its handle, 0 on failure;
   EXTRA: the hash of the rest of the state its translation reads (SPI_PS_INPUT_CNTL_*)"
  (declare (type present p) (type isel:gcn-walk w) (type u32 ps-ena) (type u64 extra))
  (let* ((key (wrap 64 (logxor (isel:gw-hash w) (* ps-ena #x9E3779B9) extra)))
         (found (pair-module-find *ps4-pc* key)))
    (declare (type u64 key) (type u32 found))
    (unless (= found 0) (return-from ps4-module (pair-module-at *ps4-pc* (- found 1))))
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
      (let ((h (present-vk-module (pr-device p) isel:*gs-words* n)))
        (when (= h 0) (setq *ps4-failed-op* #x20002))
        (unless (= h 0)
          (pair-module-store *ps4-pc* p key h 0)
          (setq *ps4-made* (+ *ps4-made* 1)))
        h))))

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
   RECT 1: a rectangle list, whose indices (when LVP's draw has them) follow as u32"
  (declare (type present p) (type lvp lvp) (type u32 rect))
  (pair-stage-draw-data
    (p isel:+gcn-data-buffers+ isel:+gcn-table-dwords+ *vs-walk* *ps-walk*
     isel:gw-nbuf isel:gw-buf-addr isel:gw-buf-bytes isel:gw-buf-slot isel:gw-table isel:gw-tn at next)
    (setf (aref (isel:gw-table *vs-walk*) isel:+gcn-rect-indices+) 0)
    (when (and (= rect 1) (= (lvp-draw-index lvp) 1))
      (let ((count (lvp-draw-count lvp)))
        (when (or (> (+ next (* 4 count)) (* 16 1024 1024)) (> (+ at next (* 4 count)) (pr-upload-size p)))
          (return-from ps4-data 0))
        (dotimes (k count) (host-vkp-put32 (+ at next (* 4 k)) (ps4-index lvp k)))
        (setf (aref (isel:gw-table *vs-walk*) isel:+gcn-rect-indices+) (floor next 4))
        (setq next (logand (+ next (* 4 count) 15) (lognot 15)))))
    (when (> (+ at next) (pr-upload-size p)) (return-from ps4-data 0))
    (host-vkp-put32 (+ at (* 4 isel:+gcn-rect-indices+)) (aref (isel:gw-table *vs-walk*) isel:+gcn-rect-indices+))))

;;; ---- textures & compute dispatches (via src/present/ subsystems) ----------------------------------

(defun ps4-texture-geometry (g u)
  "level-0 blocks across (low 32) and rows (high 32), aligned for the tile mode"
  (declare (type gfx g) (type u8 u))
  (let* ((code (gfx-ref g texture u format)) (side (gcn-format-block-side code))
         (bits (* 8 (gcn-format-bytes code))) (mode (gfx-ref g texture u tile-mode))
         (pa (tile-pitch-align mode bits)) (ha (tile-height-align mode bits))
         (pitch (floor (+ (max (gfx-ref g texture u pitch) (gfx-ref g texture u width)) side -1) side))
         (rows (floor (+ (gfx-ref g texture u height) side -1) side)))
    (declare (type u32 code side bits mode pa ha pitch rows))
    (when (= (gfx-ref g texture u layout) (gfx-code texture-layout amd-tiled))
      (setq pitch (* pa (floor (+ pitch pa -1) pa)) rows (* ha (floor (+ rows ha -1) ha))))
    (logior pitch (ash rows 32))))

(defun ps4-upload-tex (p g u image)
  "detile and upload level 0 of unit U into IMAGE -> 1 on fit, 0 when the upload buffer is full"
  (declare (type present p) (type gfx g) (type u8 u) (type u32 image))
  (let* ((code (gfx-ref g texture u format)) (side (gcn-format-block-side code))
         (gbytes (gcn-format-bytes code)) (hbytes (vk-format-host-bytes code :texture))
         (w (gfx-ref g texture u width)) (h (gfx-ref g texture u height)) (d (gfx-ref g texture u depth))
         (wb (floor (+ w side -1) side)) (hb (floor (+ h side -1) side))
         (geo (ps4-texture-geometry g u)) (pitch (ldb (byte 32 0) geo)) (rows (ldb (byte 32 32) geo))
         (mode (gfx-ref g texture u tile-mode)) (base (wrap 32 (gfx-ref g texture u address))))
    (declare (type u32 code side gbytes hbytes w h d wb hb pitch rows mode base))
    (pair-upload-blocks-le
      (p image code w h d wb hb gbytes hbytes (= (gfx-ref g texture u layout) (gfx-code texture-layout amd-tiled))
       x y z *ps4-pc*)
      (wrap 32 (+ base (* (+ (* z pitch rows) (* y pitch)) gbytes)))
      (wrap 32 (+ base (* z pitch rows gbytes) (tile-offset mode (* 8 gbytes) x y pitch rows))))))

(defun ps4-texture-image (p g u)
  "unit U's cached image, uploaded when new or changed -> cache entry + 1, or 0"
  (declare (type present p) (type gfx g) (type u8 u))
  (let* ((pc *ps4-pc*) (address (gfx-ref g texture u address)) (geo (ps4-texture-geometry g u))
         (bytes (* (ldb (byte 32 0) geo) (ldb (byte 32 32) geo) (gfx-ref g texture u depth)
                   (gcn-format-bytes (gfx-ref g texture u format))))
         (vk 0) (flags 0))
    (declare (type u32 bytes vk flags))
    (pair-texture-ensure
      (pc p address (present-vk-texture-shape-key g u) (+ (pr-frames p) 1) image slot
       :return-slot t :vkfmt vk :w (gfx-ref g texture u width) :h (gfx-ref g texture u height)
       :d (gfx-ref g texture u depth) :flags flags
       :hash-form (present-vk-mem-hash (wrap 32 address) bytes)
       :on-hit (setf (pc-tex-hits pc) (+ (pc-tex-hits pc) 1))
       :on-upload-hit (when (= (ps4-upload-tex p g u image) 0)
                        (setf (aref (pc-tex-hash pc) slot) 0 (pc-tex-full pc) (+ (pc-tex-full pc) 1)))
       :on-upload-new (when (= (ps4-upload-tex p g u image) 0)
                        (setf (aref (pc-tex-hash pc) slot) 0 (pc-tex-full pc) (+ (pc-tex-full pc) 1))))
      (setq vk (vk-format-of (gfx-ref g texture u format) :texture)
            flags (logior (if (= (gfx-ref g texture u kind) (gfx-code texture-kind d3)) 2 0)
                          (if (= (vk-srgb-format vk) 0) 0 4)))
      (when (= vk 0) (return-from ps4-texture-image 0)))))

(defun ps4-prepare-textures (p g w first)
  "the walk W's images as units FIRST.. of G, prepared (before the rendering) -> unit bitmask"
  (declare (type present p) (type gfx g) (type isel:gcn-walk w) (type u8 first))
  (let ((mask 0) (img (isel:gw-img w)))
    (declare (type u32 mask))
    (dotimes (k (min (isel:gw-nimg w) (if (= first 0) 16 4)))
      (let ((u (+ first k)) (key #xCBF29CE484222325))
        (declare (type u8 u) (type u64 key))
        (gcn-derive-image g u img (* 12 k) (aref (isel:gw-img-shadow w) k))
        (dotimes (i 4) (setq key (present-mix key (aref img (+ (* 12 k) 8 i)))))
        (setq key (present-mix key (aref (isel:gw-img-shadow w) k)))
        (pair-prepare-sampled-unit (*ps4-pc* p g u key (= (gfx-ref g texture u enable) 1) :depth-rtt t :allow-3d t)
          (ps4-texture-image p g u))
        (setq mask (logior mask (ash 1 u)))))
    mask))

(defun ps4-cs-skip (why)
  (declare (type u32 why))
  (setq *ps4-dispatch-skips* (+ *ps4-dispatch-skips* 1) *ps4-dispatch-why* why)
  nil)

(defun present-ps4-dispatch (lvp)
  "the compute dispatch LVP's registers say, through the presenter"
  (declare (type lvp lvp))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-ps4-dispatch nil))
    (present-frame p)
    (let* ((g (lvp-gfx lvp)) (w *cs-walk*) (x *xl*)
           (rsrc2 (pm4-reg lvp (+ isa.pm4::+compute-pgm-rsrc1+ 1)))
           (tx (ldb (byte 16 0) (pm4-reg lvp isa.pm4::+compute-num-thread-x+)))
           (ty (ldb (byte 16 0) (pm4-reg lvp (+ isa.pm4::+compute-num-thread-x+ 1))))
           (tz (ldb (byte 16 0) (pm4-reg lvp (+ isa.pm4::+compute-num-thread-x+ 2))))
           (gx (lvp-dispatch-x lvp)) (gy (lvp-dispatch-y lvp)) (gz (lvp-dispatch-z lvp))
           (lds (* 128 (ldb (byte 9 15) rsrc2))))
      (declare (type u32 rsrc2 tx ty tz gx gy gz lds))
      (when (or (= gx 0) (= gy 0) (= gz 0)) (return-from present-ps4-dispatch nil))
      (when (= (ps4-walk lvp w isa.pm4::+compute-pgm-lo+ isa.pm4::+compute-user-data-0+ (ldb (byte 5 1) rsrc2)) 0)
        (return-from present-ps4-dispatch (ps4-cs-skip 1)))
      (setf (isel::gx-cs-rsrc2 x) rsrc2 (isel::gx-cs-x x) tx (isel::gx-cs-y x) ty (isel::gx-cs-z x) tz
            (isel::gx-lds-dwords x) lds)
      (let ((data (pair-run-compute-dispatch
                    (*ps4-pc* p 20 (isel:gw-nsto w) (isel::gx-sto-format x) (isel:gw-hash w)
                     rsrc2 tx ty tz lds gx gy gz extra)
                    :prepare-storage
                    (pair-prepare-storage-images
                      (*ps4-pc* p g (isel:gw-nsto w) (isel::gx-sto-format x) 16 k u :post-reject-vk t)
                      (progn
                        (dotimes (i 12) (setf (aref *cs-img* (+ (* 12 k) i)) (if (< i 8) (aref (isel:gw-sto w) (+ (* 8 k) i)) 0)))
                        (gcn-derive-image g u *cs-img* (* 12 k) 0))
                      (ps4-texture-image p g u))
                    :prepare-textures (ps4-prepare-textures p g w 0)
                    :compile-module (ps4-module p w 0 extra)
                    :stage-data (pair-stage-compute-data p (isel:gw-nbuf w) (isel:gw-buf-addr w) (isel:gw-buf-bytes w)
                                                         (isel:gw-buf-slot w) (isel:gw-table w) (isel:gw-tn w)
                                                         (pc-cs-buf-off *ps4-pc*) isel:+gcn-data-buffers+)
                    :on-skip ps4-cs-skip)))
        (declare (type u32 data))
        (unless (= data 0)
          (setq *ps4-dispatches* (+ *ps4-dispatches* 1))
          (present-readback-compute-buffers
           (p (isel:gw-nbuf w) (isel:gw-buf-wr w) (isel:gw-buf-addr w) (isel:gw-buf-bytes w)
              (pc-cs-buf-off *ps4-pc*) (- data 1) addr)
            (pm4-meta-cleared lvp addr))))))
  nil)

(define-present-skip ps4-skip *ps4-skips* *ps4-why*)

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
      (unless (present-valid-viewport-p g 32768.0)
        (return-from present-ps4-draw (ps4-skip p 6)))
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
            (present-clear-pass-rect p aspects 0 0.0 0.0 0.0 0.0 (min 1.0 (max 0.0 (bits-f32 (pm4-reg lvp #xA00B))))
                                     (ldb (byte 8 0) (pm4-reg lvp #xA00A)) 0 0 (pr-pass-width p) (pr-pass-height p))))
        (present-prepare-pipeline-gfx p pg g vs fs)
        ;; a topology Vulkan lacks (Liverpool's quad list, DI_PT_QUADLIST #x13) through the declared
        ;; rewrites (src/core/gfx.lisp defgfxrewrite): a list of the draw's vertices below
        (setf (gfx-ref pg primitive topology) (gfx-rewrite-topology (gfx-ref g primitive topology)))
        (when (= dclear 1) (setf (gfx-ref pg depth write) 0))
        (when (= (present-use-pipeline p a cb pg) 0) (return-from present-ps4-draw (ps4-skip p 5)))
        (pair-bind-textures *ps4-pc* p textures)
        (let* ((x (min (gfx-ref g scissor 0 x) (pr-pass-width p))) (y (min (gfx-ref g scissor 0 y) (pr-pass-height p))))
          (present-emit-dynamic-state
           p a cb (gfx-ref g viewport 0 x) (gfx-ref g viewport 0 y) (gfx-ref g viewport 0 width)
           (gfx-ref g viewport 0 height)
           (min 1.0 (max 0.0 (gfx-ref g viewport 0 min-depth))) (min 1.0 (max 0.0 (gfx-ref g viewport 0 max-depth)))
           x y (min (gfx-ref g scissor 0 width) (- (pr-pass-width p) x))
           (min (gfx-ref g scissor 0 height) (- (pr-pass-height p) y))
           (gfx-ref pg depth test) (gfx-ref pg depth write) (gfx-ref g depth compare)
           (if (= rect 1) 0 (gfx-ref g raster cull-mode)) (gfx-ref g raster front-face)
           (gfx-ref g stencil-face 0 reference) (gfx-ref g stencil-face 1 reference) 0
           (bits-f32 (pm4-reg lvp #xA105)) (bits-f32 (pm4-reg lvp #xA106))
           (bits-f32 (pm4-reg lvp #xA107)) (bits-f32 (pm4-reg lvp #xA108))))
        (if (= rect 1)
            ;; two triangles per rectangle; the vertex stage reads the indices itself (ps4-data)
            (vk-emit-draw a cb (* 6 (floor count 3)) 1 0 0)
            (present-emit-rewritten-draw
             (p a cb (gfx-ref g primitive topology) count (= (lvp-draw-index lvp) 1) k
              (return-from present-ps4-draw (ps4-skip p 6))
              (return-from present-ps4-draw (ps4-skip p 3)))
             (ps4-index lvp k)))
        (vka-reset a)
        (setq *ps4-draws* (+ *ps4-draws* 1))
        (setf (pr-draws p) (+ (pr-draws p) 1)))))
  nil)

(defun present-ps4-target-image (address)
  "the presenter's image of the colour target at ADDRESS (a buffer the GPU drew), 0 for none"
  (declare (type u64 address))
  (present-color-target-image *present* address))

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
