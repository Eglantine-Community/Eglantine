;;;; rdnavk.lisp - the pair RDNA -> Vulkan: the PS5 GPU's draws through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The PS5's command processor is the PS4's (src/isa/pm4, with gfx10's
;;;; packets) and its programs RDNA's; what a draw needs on Vulkan is here,
;;;; as the PS4's is in pm4vk*.lisp (which is GCN's: XSPE_ISEL_NEEDS_PM4VK).
;;;; Package RDNAVK. The registers by Mesa's gfx103.json [MESAREGS] (SH at
;;;; #xB000, context at #x28000, four bytes each):
;;;;
;;;;   programs   the vertex stage, a primitive shader (an NGG GS) at
;;;;              SPI_SHADER_PGM_LO_ES (#x2CC8) with SPI_SHADER_USER_DATA_GS_0..31
;;;;              (#x2C8C), as KytyPS5's agc.cpp sets it [KYTYPS5]; the
;;;;              fragment stage at SPI_SHADER_PGM_LO_PS (#x2C08) with
;;;;              SPI_SHADER_USER_DATA_PS_0.. (#x2C0C); their user SGPR counts
;;;;              SPI_SHADER_PGM_RSRC2_GS/PS (#x2C8B, #x2C0B) USER_SGPR [5:1],
;;;;              USER_SGPR_MSB [27]. Walked and translated by the AMD pair
;;;;              (src/isel/amdspvt.lisp, rdnaspv.lisp: GW-ISA +amd-gfx10+);
;;;;              modules cached by stage and the walk's hash
;;;;   data       the tables and the buffers the programs read, set 1 binding 2,
;;;;              as pm4vk.lisp lays them out
;;;;   textures   each image the fragment stage samples: its T# (gfx10's words,
;;;;              Mesa's gfx10-rsrc.json [MESARSRC]: BASE_ADDRESS word 0 and
;;;;              word 1 [7:0], FORMAT word 1 [28:20] (src/isa/rdna/desc.lisp),
;;;;              WIDTH word 1 [31:30] and word 2 [11:0], HEIGHT word 2 [27:14],
;;;;              DST_SEL_X..W word 3 [11:0], SW_MODE [24:20], TYPE [31:28]) and
;;;;              its S# (the PS4's words): a 2D image of SW_MODE 0 (linear,
;;;;              rows of the width), #x1B (64 KiB R_X, the render-target
;;;;              tiling of src/isa/rdna/tile.lisp) or 1, 5, 9 (the standard
;;;;              swizzles 256B_S, 4KB_S, 64KB_S, the same file) is uploaded;
;;;;              another is a 1 x 1 black image (TODO)
;;;;   target     colour target 0: CB_COLOR0_BASE (#xA318) and CB_COLOR0_BASE_EXT
;;;;              (#xA390) << 8, CB_COLOR0_INFO's FORMAT, NUMBER_TYPE and
;;;;              COMP_SWAP (#xA31C, GCN's fields), its size CB_COLOR0_ATTRIB2
;;;;              (#xA3B0: MIP0_HEIGHT [13:0], MIP0_WIDTH [27:14], each less 1),
;;;;              as a presenter image (one per address); a flip of a buffer at
;;;;              that address shows the image (PRESENT-PS5-TARGET-IMAGE,
;;;;              src/sys/ps5/display.lisp). Targets 1..7 and depth: TODO
;;;;   viewport   PA_CL_VPORT_* always, PA_CL_VTE_CNTL ignored (PS5-VIEWPORT,
;;;;              as KytyPS5)
;;;;   state      the rest as isa.pm4's derive.lisp gives it (the blending, culling, the primitive type and the
;;;;              indices: registers that gfx10 keeps where gfx7 has them)
;;;;
;;;; Compute dispatches: PRESENT-PS5-DISPATCH, at the end of this file.
;;;;
;;;; The machine calls PRESENT-PS5-DRAW and PRESENT-PS5-DISPATCH from its pm4-event (src/sys/ps5/gpu.lisp).

(defpackage :rdnavk
  (:use :cl :core :isa.pm4 :isa.vk :present)
  (:export #:present-ps5-draw #:present-ps5-target-image #:*ps5-draws* #:*ps5-skips* #:*ps5-why*
           #:*ps5-made* #:*ps5-failed-op* #:present-ps5-dispatch #:*ps5-dispatches* #:*ps5-dispatch-skips*
           #:*ps5-dispatch-why* #:*ps5-dispatch-w32*))

(in-package :rdnavk)

(defconstant +pgm-lo-es+ #x2CC8)
(defconstant +rsrc2-gs+ #x2C8B)
(defconstant +user-data-gs+ #x2C8C)
(defconstant +pgm-lo-ps+ #x2C08)
(defconstant +rsrc2-ps+ #x2C0B)
(defconstant +user-data-ps+ #x2C0C)
(defconstant +ps-input-ena+ #xA1B3)
(defconstant +ps-input-cntl-0+ #xA191)
(defconstant +cb-color0-base+ #xA318)
(defconstant +cb-color0-base-ext+ #xA390)
(defconstant +cb-color0-attrib2+ #xA3B0)
(defconstant +pa-cl-vport-xscale+ #xA10F)    ; 6: xscale xoffset yscale yoffset zscale zoffset
(defconstant +pa-cl-clip-cntl+ #xA204)
(defconstant +cb-target-mask+ #xA08E)

(defmacro ps5-modules () 64)

(declaim (type (simple-array u64 (64)) *mod-key* *mod-handle*) (type u32 *mod-count* *mod-next*)
         (type u32 *ps5-draws* *ps5-skips* *ps5-why* *ps5-made* *ps5-failed-op*))
(defparameter *mod-key* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *mod-handle* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *mod-count* 0)
(defparameter *mod-next* 0)
(defparameter *ps5-draws* 0)
(defparameter *ps5-skips* 0)
(defparameter *ps5-why* 0)              ; the last skip's reason: 1 walk, 2 translate, 3 data, 4 pass, 5 pipeline, 6 viewport
(defparameter *ps5-made* 0)             ; modules translated
(defparameter *ps5-failed-op* 0)        ; the last opcode index (+ 1) a translation failed on
(defparameter *gs-walk* (isel:make-gcn-walk :stage 0 :isa isel:+amd-gfx10+))
(defparameter *ps-walk* (isel:make-gcn-walk :stage 1 :isa isel:+amd-gfx10+))
(defparameter *xl* (isel:make-gcn-xl))

;; compute dispatches (the section at the end of this file)
(defconstant +compute-dispatch-initiator+ #x2E00)
(defconstant +compute-num-thread-x+ #x2E07)
(defconstant +compute-pgm-lo+ #x2E0C)
(defconstant +compute-pgm-rsrc2+ #x2E13)
(defconstant +compute-user-data-0+ #x2E40)

(defmacro ps5-cs-pipes () 32)

(declaim (type (simple-array u64 (32)) *cs-key* *cs-pipe*) (type u32 *cs-count* *cs-next*)
         (type u32 *ps5-dispatches* *ps5-dispatch-skips* *ps5-dispatch-why* *ps5-dispatch-w32*)
         (type (simple-array u32 (192)) *cs-img*)
         (type (simple-array u32 (4)) *sto-image* *sto-target*) (type (simple-array u64 (4)) *sto-view*)
         (type (simple-array u32 (32)) *cs-buf-off*))
(defparameter *cs-key* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *cs-pipe* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *cs-count* 0)
(defparameter *cs-next* 0)
(defparameter *ps5-dispatches* 0)       ; dispatches run
(defparameter *ps5-dispatch-skips* 0)
(defparameter *ps5-dispatch-why* 0)     ; the last skip's reason: 1 walk, 2 translate, 3 data, 5 pipeline,
                                        ; 6 LDS too large, 7 a storage image that cannot be made
(defparameter *ps5-dispatch-w32* 0)     ; dispatches in wave32 (CS_W32_EN)
(defparameter *cs-walk* (isel:make-gcn-walk :stage 2 :isa isel:+amd-gfx10+))
(defparameter *cs-img* (make-array 192 :element-type 'u32 :initial-element 0))
(defparameter *sto-image* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *sto-target* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *sto-view* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *cs-buf-off* (make-array 32 :element-type 'u32 :initial-element 0))

;;; ---- textures --------------------------------------------------------------------------------------

(defmacro ps5-textures () 64)
(defmacro ps5-views () 128)

(declaim (type (simple-array u64 (64)) *tex-key* *tex-hash*) (type (simple-array u32 (64)) *tex-image* *tex-vk*)
         (type (simple-array u32 (128)) *view-image*) (type (simple-array u64 (128)) *view-key* *view-handle*)
         (type (simple-array u64 (20)) *unit-view* *unit-sampler*)
         (type (simple-array u32 (20)) *unit-layout*)
         (type u32 *tex-count* *tex-next* *view-count* *view-next* *dummy*)
         (type (simple-array u64 (16)) *smp-key* *smp-handle*) (type u32 *smp-count*))
(defparameter *tex-key* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *tex-hash* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *tex-image* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *tex-vk* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *view-image* (make-array 128 :element-type 'u32 :initial-element 0))
(defparameter *view-key* (make-array 128 :element-type 'u64 :initial-element 0))
(defparameter *view-handle* (make-array 128 :element-type 'u64 :initial-element 0))
(defparameter *tex-count* 0)
(defparameter *tex-next* 0)
(defparameter *view-count* 0)
(defparameter *view-next* 0)
(defparameter *dummy* 0)
(defparameter *dummy-view* 0)
(defparameter *smp-key* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *smp-handle* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *smp-count* 0)
(defparameter *unit-view* (make-array 20 :element-type 'u64 :initial-element 0))     ; vk-texture-writes' 20 units
(defparameter *unit-sampler* (make-array 20 :element-type 'u64 :initial-element 0))
(defparameter *unit-layout* (make-array 20 :element-type 'u32 :initial-element 0))
(declaim (type u64 *dummy-view*))

(defun ps5-textures-close (p)
  (declare (type present p))
  (dotimes (i *view-count*)
    (unless (= (aref *view-handle* i) 0) (vk-destroy-image-view (pr-device p) (aref *view-handle* i))))
  (unless (= *dummy-view* 0) (vk-destroy-image-view (pr-device p) *dummy-view*))
  (dotimes (i *smp-count*) (vk-destroy-sampler (pr-device p) (aref *smp-handle* i)))
  (setq *tex-count* 0 *tex-next* 0 *view-count* 0 *view-next* 0 *dummy* 0 *dummy-view* 0 *smp-count* 0)
  nil)

(defun ps5-target-at (p address)
  "the colour target image at guest ADDRESS -> its slot + 1, 0 for none"
  (declare (type present p) (type u64 address))
  (dotimes (i (pr-target-count p) 0)
    (when (= (aref (pr-target-address p) i) address) (return (+ i 1)))))

(defun ps5-forget-views (p image)
  (declare (type present p) (type u32 image))
  (dotimes (i *view-count*)
    (when (= (aref *view-image* i) image)
      (unless (= (aref *view-handle* i) 0) (vk-destroy-image-view (pr-device p) (aref *view-handle* i)))
      (setf (aref *view-image* i) 0 (aref *view-key* i) 0 (aref *view-handle* i) 0)))
  nil)

(defun ps5-view (p image format view-type swizzle aspect)
  "a view of IMAGE (level 0, layer 0), from the cache or made -> its handle, 0 on failure"
  (declare (type present p) (type u32 image format view-type swizzle aspect))
  (let ((key (present-mix (logior format (ash view-type 32) (ash aspect 40)) swizzle)))
    (declare (type u64 key))
    (dotimes (i *view-count*)
      (when (and (= (aref *view-image* i) image) (= (aref *view-key* i) key))
        (return-from ps5-view (aref *view-handle* i))))
    (let ((v (vk-emit-image-view *present-arena* (pr-device p) (host-vkp-image-handle image) format view-type
                                 swizzle aspect 1 1)))
      (vka-reset *present-arena*)
      (unless (= v 0)
        (let ((slot (if (< *view-count* (ps5-views))
                        (prog1 *view-count* (setq *view-count* (+ *view-count* 1)))
                        (prog1 *view-next* (setq *view-next* (mod (+ *view-next* 1) (ps5-views)))))))
          (unless (= (aref *view-handle* slot) 0)
            (vk-destroy-image-view (pr-device p) (aref *view-handle* slot)))
          (setf (aref *view-image* slot) image (aref *view-key* slot) key (aref *view-handle* slot) v)))
      v)))

(defun ps5-derive-image (g u img base)
  "texture unit U and sampler U of G from the walk's T# at IMG[BASE..BASE+7] and the S# after it -> the
   SW_MODE + 1 of a 2D image this uploads, 0 otherwise"
  (declare (type gfx g) (type u8 u) (type (simple-array u32 (192)) img) (type u32 base))
  (let* ((t0 (aref img base)) (t1 (aref img (+ base 1))) (t2 (aref img (+ base 2))) (t3 (aref img (+ base 3)))
         (s0 (aref img (+ base 8))) (s1 (aref img (+ base 9))) (s2 (aref img (+ base 10))) (s3 (aref img (+ base 11)))
         (f (isa.rdna:rdna-desc-format (ldb (byte 9 20) t1)))
         (code (gcn-texture-format (ldb (byte 6 0) f) (ldb (byte 4 8) f)))
         (ty (ldb (byte 4 28) t3)) (sw (ldb (byte 5 20) t3)))
    (declare (type u32 t0 t1 t2 t3 s0 s1 s2 s3 f code ty sw))
    (setf (gfx-ref g texture u enable) 0)
    (setf (gfx-ref g texture u kind) (gfx-code texture-kind d2)
          (gfx-ref g texture u format) code
          (gfx-ref g texture u address) (ash (logior t0 (ash (ldb (byte 8 0) t1) 32)) 8)
          (gfx-ref g texture u layout) (gfx-code texture-layout linear)
          (gfx-ref g texture u tile-mode) sw
          (gfx-ref g texture u width) (+ 1 (logior (ldb (byte 2 30) t1) (ash (ldb (byte 12 0) t2) 2)))
          (gfx-ref g texture u height) (if (= ty 8) 1 (+ 1 (ldb (byte 14 14) t2)))
          (gfx-ref g texture u depth) 1
          (gfx-ref g texture u pitch) (+ 1 (logior (ldb (byte 2 30) t1) (ash (ldb (byte 12 0) t2) 2)))
          (gfx-ref g texture u levels) 1
          (gfx-ref g texture u swizzle-r) (isa.pm4::gcn-dst-sel (ldb (byte 3 0) t3))
          (gfx-ref g texture u swizzle-g) (isa.pm4::gcn-dst-sel (ldb (byte 3 3) t3))
          (gfx-ref g texture u swizzle-b) (isa.pm4::gcn-dst-sel (ldb (byte 3 6) t3))
          (gfx-ref g texture u swizzle-a) (isa.pm4::gcn-dst-sel (ldb (byte 3 9) t3))
          (gfx-ref g texture u srgb) (if (= (ldb (byte 4 8) f) 9) 7 0)
          (gfx-ref g texture u unnormalized) (ldb (byte 1 15) s0)
          (gfx-ref g sampler u address-u) (isa.pm4::gcn-clamp (ldb (byte 3 0) s0))
          (gfx-ref g sampler u address-v) (isa.pm4::gcn-clamp (ldb (byte 3 3) s0))
          (gfx-ref g sampler u address-w) (isa.pm4::gcn-clamp (ldb (byte 3 6) s0))
          (gfx-ref g sampler u mag-filter) (if (logbitp 20 s2) (gfx-code filter linear) (gfx-code filter nearest))
          (gfx-ref g sampler u min-filter) (if (logbitp 22 s2) (gfx-code filter linear) (gfx-code filter nearest))
          (gfx-ref g sampler u mipmap-mode) (gfx-code mipmap-mode none)
          (gfx-ref g sampler u lod-bias) 0.0
          (gfx-ref g sampler u min-lod) 0.0
          (gfx-ref g sampler u max-lod) (/ (float (ldb (byte 12 12) s1) 1.0) 256.0)
          (gfx-ref g sampler u anisotropy) 1.0
          (gfx-ref g sampler u compare-enable) 0
          (gfx-ref g sampler u compare) (isa.pm4::gcn-compare (ldb (byte 3 12) s0)))
    (let ((b (ldb (byte 2 30) s3)))
      (setf (gfx-ref g sampler u border-r) (if (= b 2) 1.0 0.0) (gfx-ref g sampler u border-g) (if (= b 2) 1.0 0.0)
            (gfx-ref g sampler u border-b) (if (= b 2) 1.0 0.0)
            (gfx-ref g sampler u border-a) (if (or (= b 1) (= b 2)) 1.0 0.0)))
    (if (and (/= code 0) (or (= ty 8) (= ty 9))
             (or (= sw 0) (= sw isa.rdna:+tile-mode-render-target+) (= sw isa.rdna:+tile-mode-std-256b+)
                 (= sw isa.rdna:+tile-mode-std-4kb+) (= sw isa.rdna:+tile-mode-std-64kb+))
             (= (gcn-format-block-side code) 1)
             (let ((b (gcn-format-bytes code))) (or (= b 1) (= b 2) (= b 4) (= b 8) (= b 16))))
        (progn (setf (gfx-ref g texture u enable) 1) (+ sw 1))
        0)))

(defmacro ps5-guest-word (bytes offset)
  `(mem-read ,(* 8 bytes) (+ src ,offset) :le))
(defmacro ps5-host-word (bytes offset value)
  `(,(ecase bytes (1 'host-vkp-put8) (2 'host-vkp-put16) (4 'host-vkp-put32)) (+ dst ,offset) ,value))

(defun ps5-convert (code src dst gbytes)
  "one texel of format CODE from guest SRC to upload DST"
  (declare (type u32 code src dst gbytes))
  (if (= (vk-format-transform code :texture) 1)
      (vk-repack code :texture ps5-guest-word ps5-host-word)
      (host-vkp-put-guest dst src gbytes 0))
  nil)

(defun ps5-texture-at (g u x y)
  "the guest address of texel (X, Y) of unit U"
  (declare (type gfx g) (type u8 u) (type u32 x y))
  (let ((b (gcn-format-bytes (gfx-ref g texture u format))) (w (gfx-ref g texture u width))
        (base (wrap 32 (gfx-ref g texture u address))))
    (declare (type u32 b w base))
    (let ((mode (gfx-ref g texture u tile-mode)))
      (declare (type u32 mode))
      (cond ((= mode 0) (wrap 32 (+ base (* b (+ x (* y w))))))
            ((= mode isa.rdna:+tile-mode-render-target+) (wrap 32 (+ base (isa.rdna:rt-tile-offset b x y w))))
            (t (wrap 32 (+ base (isa.rdna:std-tile-offset mode b x y w))))))))

(defun ps5-swizzle-word (code g u rtt)
  "the view's component mapping of unit U: its swizzle over the format's channels, through the plan's
   mapping (a render target's channels as they are)"
  (declare (type u32 code) (type gfx g) (type u8 u) (type u1 rtt))
  (let ((sw 0))
    (declare (type u32 sw))
    (dotimes (o 4)
      (let ((s (case o (0 (gfx-ref g texture u swizzle-r)) (1 (gfx-ref g texture u swizzle-g))
                 (2 (gfx-ref g texture u swizzle-b)) (otherwise (gfx-ref g texture u swizzle-a)))))
        (setq sw (logior sw (ash (if (or (< s (gfx-code component-swizzle r)) (= rtt 1)) s
                                     (vk-texture-channel code (- s (gfx-code component-swizzle r))))
                                 (* 8 o))))))
    sw))

(defun ps5-texture-image (p g u)
  "unit U's image from the cache, uploaded when new or changed -> its cache entry + 1, 0 when it cannot
   be made. Non-sRGB images are created without MUTABLE_FORMAT so compute may bind them as storage"
  (declare (type present p) (type gfx g) (type u8 u))
  (let* ((code (gfx-ref g texture u format)) (vk (vk-format-of code :texture))
         (srgb-flag (if (and (= (gfx-ref g texture u srgb) 7) (/= (vk-srgb-format vk) 0)) 1 0))
         (w (gfx-ref g texture u width)) (h (gfx-ref g texture u height)) (gbytes (gcn-format-bytes code))
         (hbytes (vk-format-host-bytes code :texture))
         (key (present-mix (present-mix (gfx-ref g texture u address) (logior code (ash w 16) (ash h 32)))
                           (logior (gfx-ref g texture u tile-mode) (ash srgb-flag 8))))
         (hash #xCBF29CE484222325) (slot #xFFFFFFFF))
    (declare (type u32 code vk srgb-flag w h gbytes hbytes slot) (type u64 key hash))
    (when (or (= vk 0) (> (* w h) (* 4096 4096))) (return-from ps5-texture-image 0))
    ;; the content: 256 bytes of every 4 KiB of the rows' span
    (let ((span (* w h gbytes)) (base (wrap 32 (gfx-ref g texture u address))))
      (declare (type u32 span base))
      (loop for o of-type u32 from 0 below span by #x1000
            do (setq hash (present-mix hash (host-mem-hash (wrap 32 (+ base o)) (min 256 (- span o)))))))
    (dotimes (i *tex-count*)
      (when (= (aref *tex-key* i) key) (setq slot i) (return)))
    (when (and (/= slot #xFFFFFFFF) (= (aref *tex-hash* slot) hash))
      (return-from ps5-texture-image (+ slot 1)))
    (when (= slot #xFFFFFFFF)
      (if (< *tex-count* (ps5-textures))
          (setq slot *tex-count* *tex-count* (+ *tex-count* 1))
          (setq slot *tex-next* *tex-next* (mod (+ *tex-next* 1) (ps5-textures))))
      (unless (= (aref *tex-image* slot) 0)
        (ps5-forget-views p (aref *tex-image* slot))
        (host-vkp-image-free (aref *tex-image* slot)))
      (setf (aref *tex-key* slot) key (aref *tex-vk* slot) vk
            (aref *tex-image* slot) (host-vkp-texture w h 1 1 1 vk (if (= srgb-flag 1) 4 0)))
      (when (= (aref *tex-image* slot) 0) (setf (aref *tex-key* slot) 0) (return-from ps5-texture-image 0)))
    (let ((image (aref *tex-image* slot)) (at (present-align p)))
      (declare (type u32 image at))
      (when (> (+ at (* w h hbytes)) (pr-upload-size p)) (return-from ps5-texture-image 0))
      (dotimes (y h)
        (dotimes (x w)
          (ps5-convert code (ps5-texture-at g u x y) (+ at (* hbytes (+ x (* y w)))) gbytes)))
      (setf (pr-upload p) (+ at (* w h hbytes)))
      (present-end-pass p)
      (host-vkp-texture-copy image 0 0 w h 1 at)
      (host-vkp-image-use image 1)
      (setf (aref *tex-hash* slot) hash)
      (+ slot 1))))

(defun ps5-texture-view (p g u)
  "unit U's sampled view: its colour target or cached texture -> the view, 0 when it cannot be made"
  (declare (type present p) (type gfx g) (type u8 u))
  (let ((target (ps5-target-at p (gfx-ref g texture u address))))
    (declare (type u32 target))
    (if (/= target 0)
        (let* ((image (aref (pr-target-image p) (- target 1)))
               (vk (present-surface-vk-format (aref (pr-target-format p) (- target 1)))))
          (declare (type u32 image vk))
          (when (= (aref (pr-sampled p) image) 0)
            (present-end-pass p)
            (host-vkp-image-use image 1)
            (setf (aref (pr-sampled p) image) 1))
          (ps5-view p image vk (vk-value VK_IMAGE_VIEW_TYPE_2D) (ps5-swizzle-word 0 g u 1)
                    (vk-value VK_IMAGE_ASPECT_COLOR_BIT)))
        (let ((entry (ps5-texture-image p g u)))
          (declare (type u32 entry))
          (when (= entry 0) (return-from ps5-texture-view 0))
          (let* ((code (gfx-ref g texture u format)) (vk (aref *tex-vk* (- entry 1)))
                 (srgb (and (= (gfx-ref g texture u srgb) 7) (/= (vk-srgb-format vk) 0))))
            (ps5-view p (aref *tex-image* (- entry 1)) (if srgb (vk-srgb-format vk) vk)
                      (vk-value VK_IMAGE_VIEW_TYPE_2D) (ps5-swizzle-word code g u 0)
                      (vk-value VK_IMAGE_ASPECT_COLOR_BIT)))))))

(defun ps5-dummy (p)
  "a 1 x 1 image of (0, 0, 0, 0) for a unit not uploaded -> its view"
  (declare (type present p))
  (let ((format (vk-value VK_FORMAT_R8G8B8A8_UNORM)))
    (when (= *dummy* 0)
      (let ((image (host-vkp-texture 1 1 1 1 1 format 0)) (at (present-align p)))
        (when (= image 0) (return-from ps5-dummy 0))
        (host-vkp-put32 at 0)
        (setf (pr-upload p) (+ at 4))
        (present-end-pass p)
        (host-vkp-texture-copy image 0 0 1 1 1 at)
        (host-vkp-image-use image 1)
        (setq *dummy* image
              *dummy-view* (vk-emit-image-view *present-arena* (pr-device p) (host-vkp-image-handle image) format
                                               (vk-value VK_IMAGE_VIEW_TYPE_2D) #x06050403
                                               (vk-value VK_IMAGE_ASPECT_COLOR_BIT) 1 1))
        (vka-reset *present-arena*)))
    *dummy-view*))

(defun ps5-sampler (p g u key)
  (declare (type present p) (type gfx g) (type u8 u) (type u64 key))
  (dotimes (i *smp-count*)
    (when (= (aref *smp-key* i) key) (return-from ps5-sampler (aref *smp-handle* i))))
  (let ((s (vk-emit-sampler *present-arena* (pr-device p) g u)))
    (vka-reset *present-arena*)
    (when (and (/= s 0) (< *smp-count* 16))
      (setf (aref *smp-key* *smp-count*) key (aref *smp-handle* *smp-count*) s *smp-count* (+ *smp-count* 1)))
    s))

(defun ps5-prepare-textures (p g w)
  "the fragment stage's images as units 0.. of G, uploaded (before the rendering) -> the mask of units"
  (declare (type present p) (type gfx g) (type isel:gcn-walk w))
  (let ((mask 0) (img (isel:gw-img w)))
    (declare (type u32 mask))
    (dotimes (k (min (isel:gw-nimg w) 16))
      (let ((u k) (key #xCBF29CE484222325))
        (declare (type u8 u) (type u64 key))
        (let ((sw (ps5-derive-image g u img (* 12 k))))
          (lib:say 3 "rdnavk: image " (udec k) " T# " (hex (aref img (* 12 k)) 8) " " (hex (aref img (+ (* 12 k) 1)) 8)
                   " " (hex (aref img (+ (* 12 k) 2)) 8) " " (hex (aref img (+ (* 12 k) 3)) 8) " "
                   (udec (gfx-ref g texture u width)) "x" (udec (gfx-ref g texture u height)) " format "
                   (hex (gfx-ref g texture u format) 1) " tiling " (udec sw))
          (setf (aref *unit-layout* u) (vk-value VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL))
          (let ((v (if (= sw 0) 0 (ps5-texture-view p g u))))
            (setf (aref *unit-view* u) (if (= v 0) (ps5-dummy p) v))))
        (dotimes (i 4) (setq key (present-mix key (aref img (+ (* 12 k) 8 i)))))
        (setf (aref *unit-sampler* u) (ps5-sampler p g u key))
        (setq mask (logior mask (ash 1 u)))))
    mask))

(defun ps5-bind-textures (p mask)
  "the prepared units of MASK for the draw (after the pipeline)"
  (declare (type present p) (type u32 mask))
  (let ((m mask))
    (declare (type u32 m))
    (unless (= m 0)
      (dotimes (u 16)
        (when (or (= (aref *unit-view* u) 0) (= (aref *unit-sampler* u) 0))
          (setq m (logand m (lognot (ash 1 u))))))
      (let ((writes (vk-texture-writes *present-arena* m *unit-view* *unit-sampler* *unit-layout* 0)))
        (declare (type (unsigned-byte 64) writes))
        (unless (= writes 0)
          (vk-emit-descriptors *present-arena* (pr-cb p) (pr-layout p) (pr-device p) (host-vkp-texture-pool)
                               (host-vkp-texture-set-layout) (logcount m) writes)))
      (vka-reset *present-arena*)))
  nil)

;;; ---- the presenter's GPU hooks, modules, walks, data ---------------------------------------------

(defun present-gpu-open (p)
  "the PS5's modules and textures start empty"
  (declare (type present p) (ignorable p))
  (setq *mod-count* 0 *mod-next* 0 *tex-count* 0 *tex-next* 0 *view-count* 0 *view-next* 0
        *dummy* 0 *dummy-view* 0 *smp-count* 0 *cs-count* 0 *cs-next* 0)
  nil)

(defun present-gpu-close (p)
  (declare (type present p))
  (dotimes (i *mod-count*) (host-vk-destroy-shader-module (pr-device p) (aref *mod-handle* i) 0))
  (dotimes (i *cs-count*) (host-vk-destroy-pipeline (pr-device p) (aref *cs-pipe* i) 0))
  (setq *mod-count* 0 *mod-next* 0 *cs-count* 0 *cs-next* 0)
  (ps5-textures-close p)
  nil)

(defun ps5-module (p w ps-ena extra)
  "the shader module of the walked program W, cached or translated -> its handle, 0 on failure"
  (declare (type present p) (type isel:gcn-walk w) (type u32 ps-ena) (type u64 extra))
  (let ((key (wrap 64 (logxor (isel:gw-hash w) (* ps-ena #x9E3779B9) extra))))
    (dotimes (i *mod-count*)
      (when (= (aref *mod-key* i) key) (return-from ps5-module (aref *mod-handle* i))))
    (setq isel::*gx-lds-why* 0 isel::*gx-buf-why* 0)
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
        (setq *ps5-failed-op* (if (= (isel:gx-failed x) 0) #x20000 (isel:gx-failed x)))
        (lib:say 2 "rdnavk: stage " (udec (isel:gw-stage w)) " not translated: " (hex *ps5-failed-op* 1))
        (when (< (isel:gx-failed x) #x10000)
          (when (>= lib:*fmt-verbose* 2)
            (lib:say-on 2 "rdnavk:   the opcode ")
            (isa.rdna:rdna-say-op (- (isel:gx-failed x) 1))
            (lib:say 2 ""))
          (unless (= isel::*gx-buf-why* 0)
            (lib:say 2 "rdnavk:   a buffer instruction of format " (hex (logand isel::*gx-buf-why* #xFF) 2)
                     " (dfmt [3:0], nfmt [6:4]) stride " (udec (ldb (byte 14 8) isel::*gx-buf-why*))))
          (unless (= isel::*gx-lds-why* 0)
            (lib:say 2 "rdnavk:   a DS instruction: why " (udec isel::*gx-lds-why*) " (1 GDS, 2 no LDS, 3 its opcode), LDS "
                     (udec (isel::gx-lds-dwords x)) " dwords")))
        (return-from ps5-module 0))
      (let* ((a *present-arena*) (code (vk-alloc a "uint32_t" n)) (words isel:*gs-words*))
        (when (= (vka-overflow a) 1) (vka-reset a) (setq *ps5-failed-op* #x20001) (return-from ps5-module 0))
        (dotimes (i n) (vk-set a "uint32_t" (vk-elt "uint32_t" code i) (aref words i)))
        ;; --log 3: the module's words, 8 a line, for spirv-dis and spirv-val
        (when (>= lib:*fmt-verbose* 3)
          (lib:say 3 "rdnavk: spv stage " (udec (isel:gw-stage w)) " key " (hex key 16) " words " (udec n))
          (loop for i of-type u32 from 0 below n by 8
                do (lib:say-on 3 "rdnavk: spv")
                   (dotimes (j (min 8 (- n i))) (lib:say-on 3 " " (hex (aref words (+ i j)) 8)))
                   (lib:say 3 "")))
        (let ((h (vk-emit-shader-module a (pr-device p) code (* 4 n))))
          (vka-reset a)
          (when (= h 0) (setq *ps5-failed-op* #x20002))
          (unless (= h 0)
            (let ((slot (if (< *mod-count* (ps5-modules))
                            (prog1 *mod-count* (setq *mod-count* (+ *mod-count* 1)))
                            (prog1 *mod-next*
                              (host-vk-destroy-shader-module (pr-device p) (aref *mod-handle* *mod-next*) 0)
                              (setq *mod-next* (mod (+ *mod-next* 1) (ps5-modules)))))))
              (setf (aref *mod-key* slot) key (aref *mod-handle* slot) h)
              (setq *ps5-made* (+ *ps5-made* 1))))
          h)))))

(defun ps5-user-sgprs (lvp rsrc2)
  "the user SGPRs a graphics stage's SPI_SHADER_PGM_RSRC2 register RSRC2 says: USER_SGPR [5:1] and USER_SGPR_MSB [27]"
  (declare (type lvp lvp) (type u32 rsrc2))
  (min 32 (logior (ldb (byte 5 1) (pm4-reg lvp rsrc2)) (ash (ldb (byte 1 27) (pm4-reg lvp rsrc2)) 5))))

(defun ps5-walk (lvp w pgm user n ngg)
  "walk the program whose address register is PGM with N user data from register USER (of 32), NGG 1 the
   vertex stage's start -> 1 or 0"
  (declare (type lvp lvp) (type isel:gcn-walk w) (type u32 pgm user n ngg))
  (let ((address (wrap 32 (ash (logior (pm4-reg lvp pgm) (ash (ldb (byte 8 0) (pm4-reg lvp (+ pgm 1))) 32)) 8))))
    (declare (type u32 address))
    (when (= address 0) (return-from ps5-walk 0))
    (dotimes (i 128) (setf (aref (isel:gw-sgpr w) i) 0))
    (dotimes (i 32)
      (let ((v (if (< i n) (pm4-reg lvp (+ user i)) 0)))
        (setf (aref (isel:gw-table w) i) v (aref (isel:gw-sgpr w) i) v)))
    (when (= ngg 1) (isel::rdna-ngg-walk-start (isel:gw-sgpr w) 32))
    (let ((r (isel:gcn-walk-program w address)))
      (when (= r 0)
        (lib:say 2 "rdnavk: stage " (udec (isel:gw-stage w)) " at " (hex address 8) " not walked: why "
                 (udec (isel:gw-why w)) " after " (udec (isel:gw-n w)) " instructions"))
      r)))

(defun ps5-index (lvp k)
  "index K of LVP's draw, 16 or 32-bit"
  (declare (type lvp lvp) (type u32 k))
  (let ((i (+ k (lvp-draw-first lvp))))
    (if (= (lvp-index-type lvp) 1) (mem-read 32 (wrap 32 (+ (lvp-index-base lvp) (* 4 i))) :le)
        (mem-read 16 (wrap 32 (+ (lvp-index-base lvp) (* 2 i))) :le))))

(defun ps5-data (p)
  "both stages' tables and their buffers into the upload buffer, bound -> 1, or 0 when there is no room"
  (declare (type present p))
  (let* ((at (logand (+ (pr-upload p) 255) (lognot 255))) (next (* 4 isel:+gcn-data-buffers+)))
    (declare (type u32 at next))
    (dotimes (s 2)
      (let ((w (if (= s 0) *gs-walk* *ps-walk*)))
       (dotimes (b (isel:gw-nbuf w))
        (let ((bytes (logand (+ (aref (isel:gw-buf-bytes w) b) 3) (lognot 3))))
          (when (or (> (+ next bytes) (* 16 1024 1024)) (> (+ at next bytes) (pr-upload-size p)))
            (return-from ps5-data 0))
          (host-vkp-put-guest (+ at next) (wrap 32 (aref (isel:gw-buf-addr w) b)) bytes 0)
          (setf (aref (isel:gw-table w) (aref (isel:gw-buf-slot w) b)) next)
          (setq next (logand (+ next bytes 15) (lognot 15)))))))
    (when (> (+ at next) (pr-upload-size p)) (return-from ps5-data 0))
    (dotimes (s 2)
      (let ((w (if (= s 0) *gs-walk* *ps-walk*)))
        (dotimes (i (isel:gw-tn w))
          (host-vkp-put32 (+ at (* 4 (+ i (* s isel:+gcn-table-dwords+)))) (aref (isel:gw-table w) i)))))
    (setf (pr-upload p) (+ at next))
    (host-vkp-bind-gcn at)
    1))

(defun ps5-skip (p why)
  (declare (type present p) (type u32 why))
  (setq *ps5-skips* (+ *ps5-skips* 1) *ps5-why* why)
  (lib:say 3 "rdnavk: draw skipped: " (udec why))
  (present-skip p 0)
  nil)

;;; ---- the draw -------------------------------------------------------------------------------------

(defun ps5-target (lvp g)
  "colour target 0 of the draw into G (the derived state's target 0 replaced by gfx10's), 1..7 off"
  (declare (type lvp lvp) (type gfx g))
  (let* ((base (logior (pm4-reg lvp +cb-color0-base+) (ash (ldb (byte 8 0) (pm4-reg lvp +cb-color0-base-ext+)) 32)))
         (a2 (pm4-reg lvp +cb-color0-attrib2+))
         (on (and (/= base 0) (/= (ldb (byte 4 0) (pm4-reg lvp +cb-target-mask+)) 0)))
         (w (+ 1 (ldb (byte 14 14) a2))) (h (+ 1 (ldb (byte 14 0) a2))))
    (declare (type u64 base) (type u32 a2 w h))
    (setf (gfx-ref g color-target count) (if on 1 0) (gfx-ref g blend count) (if on 1 0)
          (gfx-ref g color-target 0 format) (if on (isa.pm4::lvp-target-format lvp 0) 0)
          (gfx-ref g attachment 0 address) (ash base 8)
          (gfx-ref g attachment 0 pitch) (* 4 w)
          (gfx-ref g pass width) (if on w 0) (gfx-ref g pass height) (if on h 0)
          ;; depth: gfx10's DB registers, TODO
          (gfx-ref g depth-target format) 0 (gfx-ref g depth-target stencil-format) 0
          (gfx-ref g depth-attachment address) 0 (gfx-ref g depth test) 0 (gfx-ref g depth write) 0
          (gfx-ref g stencil test) 0))
  nil)

(defun ps5-viewport (lvp g)
  "viewport 0 from PA_CL_VPORT_XSCALE.. always: gfx10 as KytyPS5 runs it, PA_CL_VTE_CNTL's enables
ignored (renderDraw.cpp, *unverified* on hardware [KYTYPS5]); PA_CL_CLIP_CNTL.DX_CLIP_SPACE_DEF [19]
as derive.lisp"
  (declare (type lvp lvp))
  (macrolet ((f (i) `(bits-f32 (pm4-reg lvp (+ +pa-cl-vport-xscale+ ,i)))))
    (let ((x (f 0)) (xo (f 1)) (y (f 2)) (yo (f 3)) (z (f 4)) (zo (f 5))
          (dx (logbitp 19 (pm4-reg lvp +pa-cl-clip-cntl+))))
      (setf (gfx-ref g viewport count) 1
            (gfx-ref g viewport 0 x) (- xo x) (gfx-ref g viewport 0 width) (* 2.0 x)
            (gfx-ref g viewport 0 y) (- yo y) (gfx-ref g viewport 0 height) (* 2.0 y)
            (gfx-ref g viewport 0 min-depth) (if dx zo (- zo z)) (gfx-ref g viewport 0 max-depth) (+ zo z))))
  nil)

(defun present-ps5-draw (lvp)
  "the draw LVP's registers and derived state say, through the presenter"
  (declare (type lvp lvp))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-ps5-draw nil))
    (present-frame p)
    (let* ((g (lvp-gfx lvp)) (pg *present-gfx*) (a *present-arena*) (cb (pr-cb p))
           (count (lvp-draw-count lvp)) (ena (pm4-reg lvp +ps-input-ena+)) (textures 0) (cntl-hash 0))
      (declare (type u32 count ena textures) (type u64 cntl-hash))
      (when (= count 0) (return-from present-ps5-draw nil))
      (ps5-target lvp g)
      (ps5-viewport lvp g)
      (lib:say 3 "rdnavk: PA_CL_VTE_CNTL " (hex (pm4-reg lvp #xA206) 8) " PA_CL_CLIP_CNTL " (hex (pm4-reg lvp #xA204) 8)
               " PA_CL_VPORT_0 " (hex (pm4-reg lvp #xA10F) 8) " " (hex (pm4-reg lvp #xA110) 8) " "
               (hex (pm4-reg lvp #xA111) 8) " " (hex (pm4-reg lvp #xA112) 8) " " (hex (pm4-reg lvp #xA113) 8) " "
               (hex (pm4-reg lvp #xA114) 8) " CB_COLOR0_ATTRIB2 " (hex (pm4-reg lvp +cb-color0-attrib2+) 8)
               " CB_BLEND0 " (hex (pm4-reg lvp #xA1E0) 8))
      (let ((vw (gfx-ref g viewport 0 width)) (vh (gfx-ref g viewport 0 height)))
        (unless (and (> (abs vw) 0.5) (> (abs vh) 0.5) (< (abs vw) 32768.0) (< (abs vh) 32768.0))
          (return-from present-ps5-draw (ps5-skip p 6))))
      (when (or (= (ps5-walk lvp *gs-walk* +pgm-lo-es+ +user-data-gs+ (ps5-user-sgprs lvp +rsrc2-gs+) 1) 0)
                (= (ps5-walk lvp *ps-walk* +pgm-lo-ps+ +user-data-ps+ (ps5-user-sgprs lvp +rsrc2-ps+) 0) 0))
        (return-from present-ps5-draw (ps5-skip p 1)))
      (let* ((cntl (isel::gx-ps-cntl *xl*)) (h #xCBF29CE484222325))
        (declare (type u64 h))
        (dotimes (i 32)
          (setf (aref cntl i) (pm4-reg lvp (+ +ps-input-cntl-0+ i)))
          (setq h (present-mix h (aref cntl i))))
        (setq cntl-hash h))
      (setf (isel:gx-rect *xl*) 0)
      (let ((vs (ps5-module p *gs-walk* 0 0)) (fs (ps5-module p *ps-walk* ena cntl-hash)))
        (when (or (= vs 0) (= fs 0)) (return-from present-ps5-draw (ps5-skip p 2)))
        (when (= (ps5-data p) 0) (return-from present-ps5-draw (ps5-skip p 3)))
        (setq textures (ps5-prepare-textures p g *ps-walk*))
        (when (= (present-pass p g) 0) (return-from present-ps5-draw (ps5-skip p 4)))
        (present-copy-gfx pg g)
        (setf (gfx-ref pg primitive topology) (gfx-rewrite-topology (gfx-ref g primitive topology)))
        (dotimes (i 8)
          (setf (gfx-ref pg color-target i format) (present-surface-vk-format (gfx-ref g color-target i format))))
        (dotimes (i 4)
          (when (= (aref (pr-pass-color p) i) 0) (setf (gfx-ref pg color-target i format) 0)))
        (setf (gfx-ref pg program (gfx-code shade-stage vertex) identity) vs
              (gfx-ref pg program (gfx-code shade-stage fragment) identity) fs
              (gfx-ref pg viewport count) 1 (gfx-ref pg scissor count) 1 (gfx-ref pg multisample samples) 1
              (gfx-ref pg primitive restart) 0
              (gfx-ref pg depth-target format) 0 (gfx-ref pg depth test) 0 (gfx-ref pg depth write) 0
              (gfx-ref pg depth-target stencil-format) 0 (gfx-ref pg stencil test) 0)
        (let ((pipeline (present-pipeline p pg)))
          (when (= pipeline 0) (return-from present-ps5-draw (ps5-skip p 5)))
          (unless (= pipeline (pr-pipeline p))
            (vk-emit-bind-pipeline a cb pipeline)
            (setf (pr-pipeline p) pipeline)))
        (ps5-bind-textures p textures)
        (vk-emit-viewport a cb 0 (gfx-ref g viewport 0 x) (gfx-ref g viewport 0 y) (gfx-ref g viewport 0 width)
                          (gfx-ref g viewport 0 height)
                          (min 1.0 (max 0.0 (gfx-ref g viewport 0 min-depth))) (min 1.0 (max 0.0 (gfx-ref g viewport 0 max-depth))))
        (let* ((x (min (gfx-ref g scissor 0 x) (pr-pass-width p))) (y (min (gfx-ref g scissor 0 y) (pr-pass-height p))))
          (vk-emit-scissor a cb 0 x y (min (gfx-ref g scissor 0 width) (- (pr-pass-width p) x))
                           (min (gfx-ref g scissor 0 height) (- (pr-pass-height p) y))))
        (vk-emit-depth a cb 0 0 (gfx-ref g depth compare))
        (vk-emit-raster a cb (gfx-ref g raster cull-mode) (gfx-ref g raster front-face))
        (vk-emit-stencil-reference a cb 1 0)
        (vk-emit-stencil-reference a cb 2 0)
        (vk-emit-blend-constants a cb (bits-f32 (pm4-reg lvp #xA105)) (bits-f32 (pm4-reg lvp #xA106))
                                 (bits-f32 (pm4-reg lvp #xA107)) (bits-f32 (pm4-reg lvp #xA108)))
        (if (or (= (lvp-draw-index lvp) 1) (= (gfx-rewrite-indexed (gfx-ref g primitive topology)) 1))
            (let* ((at (present-align p)) (topo (gfx-ref g primitive topology)) (n (gfx-rewrite-count topo count)))
              (declare (type u32 at n) (type u8 topo))
              (when (= n 0) (return-from present-ps5-draw (ps5-skip p 6)))
              (when (> (+ at (* 4 n)) (pr-upload-size p)) (return-from present-ps5-draw (ps5-skip p 3)))
              (dotimes (h n)
                (let ((k (gfx-rewrite-source topo h count)))
                  (host-vkp-put32 (+ at (* 4 h)) (if (= (lvp-draw-index lvp) 1) (ps5-index lvp k) k))))
              (setf (pr-upload p) (+ at (* 4 n)))
              (vk-emit-index-buffer a cb (present-upload-buffer-of p at) (present-upload-local p at) (gfx-code index-type uint32))
              (vk-emit-draw-indexed a cb n 1 0 0 0))
            (vk-emit-draw a cb count 1 0 0))
        (vka-reset a)
        (setq *ps5-draws* (+ *ps5-draws* 1))
        (lib:say 3 "rdnavk: draw " (udec *ps5-draws*) " of " (udec count) " to " (hex (gfx-ref g attachment 0 address) 8)
                 " " (udec (gfx-ref g pass width)) "x" (udec (gfx-ref g pass height)))
        (setf (pr-draws p) (+ (pr-draws p) 1)))))
  nil)

;;; ---- compute dispatches ---------------------------------------------------------------------------
;;; DISPATCH_DIRECT and DISPATCH_INDIRECT (src/isa/pm4/packet.lisp) run the program at COMPUTE_PGM_LO/HI
;;; over DIM_X x DIM_Y x DIM_Z workgroups of COMPUTE_NUM_THREAD_X x Y x Z invocations, as the PS4's
;;; (pm4vkwg.lisp), through the same translator (amdspvt.lisp's compute stage, GW-ISA +amd-gfx10+). The
;;; registers by Mesa's gfx103.json [MESAREGS]: COMPUTE_DISPATCH_INITIATOR #x2E00 (CS_W32_EN [15]: the
;;; packet's initiator dword, packet.lisp), COMPUTE_NUM_THREAD_X..Z #x2E07.. (NUM_THREAD_FULL [15:0]),
;;; COMPUTE_PGM_LO/HI #x2E0C, #x2E0D, COMPUTE_PGM_RSRC2 #x2E13 (USER_SGPR [5:1], of COMPUTE_USER_DATA_0..15
;;; #x2E40..; TGID_X/Y/Z_EN [9:7]; TIDIG_COMP_CNT [12:11]; LDS_SIZE [23:15] in 128 dwords: gfx7's places,
;;; no USER_SGPR_MSB). gfx10's differences from the PS4's:
;;;
;;;   wave size  CS_W32_EN says wave32, which RADV sets for a wave32 program (radv_cmd_buffer.c,
;;;              radv_compute_dispatch params [MESARADV]); libSceAgc's sceAgcCbDispatch keeps the caller's
;;;              modifier bits #xA038, [15] among them, in the initiator ([KYTYPS5] agc.cpp, AgcCbDispatch;
;;;              src/sys/ps5/hle/agcdcb.lisp). The translation does not read it: an invocation is
;;;              one lane and keeps its bit of a lane mask in bit 0 (amdspv.lisp), the same in wave32 and
;;;              wave64. Counted (*ps5-dispatch-w32*); what crosses lanes is not modelled in either
;;;   initial    v0, v1, v2 the local invocation ids: gfx10.3 does not pack them, only gfx11 (Mesa's
;;;   VGPRs      ac_gpu_info.c local_invocation_ids_packed, radv_shader_args.c [MESARADV]): gfx7's layout
;;;   images     sampled images (image_sample*) as units 0.. of the fragment stage's textures above;
;;;              image_load*/image_store* of a T#: a storage image (set 0, binding 20 + k) of the colour
;;;              target at its address or of the texture cache's image, in GENERAL for the dispatch and
;;;              moved back after (attachment, sampled), as pm4vkwg.lisp's
;;;
;;; The data and the stores: the tables and buffers into the upload buffer, as a draw's; the buffers the
;;; program stored to are copied back to guest memory once the frame is submitted and waited for. So a
;;; dispatch runs where the command buffer has it, after the draws before it, and the packets after it (a
;;; RELEASE_MEM's or a WRITE_DATA's label, an EOP) run once its stores are in guest memory: the GPU is
;;; synchronous with the CPU (src/sys/ps5/gpu.lisp).

(defun ps5-cs-skip (why)
  (declare (type u32 why))
  (setq *ps5-dispatch-skips* (+ *ps5-dispatch-skips* 1) *ps5-dispatch-why* why)
  (lib:say 2 "rdnavk: dispatch skipped: why " (udec why))
  nil)

(defun ps5-cs-pipeline (key module)
  "the compute pipeline of MODULE (cached by KEY, the module's) -> its handle, 0 on failure"
  (declare (type u64 key module))
  (dotimes (i *cs-count*)
    (when (= (aref *cs-key* i) key) (return-from ps5-cs-pipeline (aref *cs-pipe* i))))
  (let ((h (host-vkp-compute-pipeline module)))
    (unless (= h 0)
      ;; a pipeline replaced may still be in the frame being recorded: kept (a few are made)
      (let ((slot (if (< *cs-count* (ps5-cs-pipes))
                      (prog1 *cs-count* (setq *cs-count* (+ *cs-count* 1)))
                      (prog1 *cs-next* (setq *cs-next* (mod (+ *cs-next* 1) (ps5-cs-pipes)))))))
        (setf (aref *cs-key* slot) key (aref *cs-pipe* slot) h)))
    h))

(defun ps5-cs-data (p)
  "the compute stage's table and its buffers into the upload buffer -> the data's offset + 1, 0 when there
   is no room. *CS-BUF-OFF* gets each buffer's byte offset in the data"
  (declare (type present p))
  (let* ((w *cs-walk*) (at (logand (+ (pr-upload p) 255) (lognot 255))) (next (* 4 isel:+gcn-data-buffers+)))
    (declare (type u32 at next))
    (dotimes (b (isel:gw-nbuf w))
      (let ((bytes (logand (+ (aref (isel:gw-buf-bytes w) b) 3) (lognot 3))))
        (when (or (> (+ next bytes) (* 16 1024 1024)) (> (+ at next bytes) (pr-upload-size p)))
          (return-from ps5-cs-data 0))
        (host-vkp-put-guest (+ at next) (wrap 32 (aref (isel:gw-buf-addr w) b)) bytes 0)
        (setf (aref (isel:gw-table w) (aref (isel:gw-buf-slot w) b)) next (aref *cs-buf-off* b) next)
        (setq next (logand (+ next bytes 15) (lognot 15)))))
    (when (> (+ at next) (pr-upload-size p)) (return-from ps5-cs-data 0))
    (dotimes (i (isel:gw-tn w))
      (host-vkp-put32 (+ at (* 4 i)) (aref (isel:gw-table w) i)))
    (setf (pr-upload p) (+ at next))
    (+ at 1)))

(defun ps5-storage-format (vk)
  "the SPIR-V ImageFormat of storage images of VkFormat VK: the formats every Vulkan device stores
   without shaderStorageImageExtendedFormats, floats (Rgba32f 1, Rgba16f 2, R32f 3, Rgba8 4,
   Rgba8Snorm 5); 0 for another"
  (declare (type u32 vk))
  (cond ((= vk (vk-value VK_FORMAT_R32G32B32A32_SFLOAT)) 1)
        ((= vk (vk-value VK_FORMAT_R16G16B16A16_SFLOAT)) 2)
        ((= vk (vk-value VK_FORMAT_R32_SFLOAT)) 3)
        ((= vk (vk-value VK_FORMAT_R8G8B8A8_UNORM)) 4)
        ((= vk (vk-value VK_FORMAT_R8G8B8A8_SNORM)) 5)
        (t 0)))

(defun ps5-storage-images (p g)
  "the walk's storage images as images, views and formats (*STO-IMAGE* ..., the translator's
   gx-sto-format) -> 1, or 0 when one cannot be a storage image"
  (declare (type present p) (type gfx g))
  (let ((w *cs-walk*) (img *cs-img*))
    (dotimes (k (isel:gw-nsto w))
      (let ((u (+ 16 k)) (image 0) (vk 0) (target 0))
        (declare (type u8 u) (type u32 image vk target))
        (dotimes (i 12) (setf (aref img (+ (* 12 k) i)) (if (< i 8) (aref (isel:gw-sto w) (+ (* 8 k) i)) 0)))
        (when (= (ps5-derive-image g u img (* 12 k)) 0) (return-from ps5-storage-images 0))
        (setq target (ps5-target-at p (gfx-ref g texture u address)))
        (if (/= target 0)
            (setq image (aref (pr-target-image p) (- target 1))
                  vk (present-surface-vk-format (aref (pr-target-format p) (- target 1))))
            (progn
              ;; an sRGB image is created MUTABLE_FORMAT and cannot be a storage image (present.c)
              (when (= (gfx-ref g texture u srgb) 7) (return-from ps5-storage-images 0))
              (let ((entry (ps5-texture-image p g u)))
                (when (= entry 0) (return-from ps5-storage-images 0))
                (setq image (aref *tex-image* (- entry 1)) vk (aref *tex-vk* (- entry 1))))))
        (let ((fmt (ps5-storage-format vk)))
          (when (or (= fmt 0) (= image 0) (not (logbitp 5 (host-vkp-format-features vk))))
            (return-from ps5-storage-images 0))
          (let ((view (ps5-view p image vk (vk-value VK_IMAGE_VIEW_TYPE_2D) #x06050403
                                (vk-value VK_IMAGE_ASPECT_COLOR_BIT))))
            (when (= view 0) (return-from ps5-storage-images 0))
            (setf (aref *sto-image* k) image (aref *sto-target* k) (if (= target 0) 0 1) (aref *sto-view* k) view
                  (aref (isel::gx-sto-format *xl*) k) fmt))))))
  1)

(defun ps5-compute-writes (mask)
  "set 0 of the dispatch: the prepared texture units of MASK, then the storage images -> the
   VkWriteDescriptorSet array (in the arena), 0 when there is none or the arena is full"
  (declare (type u32 mask))
  (let* ((a *present-arena*) (ns (isel:gw-nsto *cs-walk*)) (n (+ (logcount mask) ns))
         (writes (vk-alloc a VkWriteDescriptorSet (max n 1))) (infos (vk-alloc a VkDescriptorImageInfo (max n 1)))
         (k 0))
    (declare (type u32 ns n k))
    (when (or (= n 0) (= (vka-overflow a) 1)) (return-from ps5-compute-writes 0))
    (dotimes (b 16)
      (when (logbitp b mask)
        (let ((info (vk-elt VkDescriptorImageInfo infos k)))
          (vk-set a VkDescriptorImageInfo info :sampler (aref *unit-sampler* b) :image-view (aref *unit-view* b)
                  :image-layout (aref *unit-layout* b))
          (vk-set a VkWriteDescriptorSet (vk-elt VkWriteDescriptorSet writes k)
                  :dst-binding b :descriptor-count 1
                  :descriptor-type (vk-value VK_DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER) :p-image-info info)
          (setq k (+ k 1)))))
    (dotimes (s ns)
      (let ((info (vk-elt VkDescriptorImageInfo infos k)))
        (vk-set a VkDescriptorImageInfo info :sampler 0 :image-view (aref *sto-view* s)
                :image-layout (vk-value VK_IMAGE_LAYOUT_GENERAL))
        (vk-set a VkWriteDescriptorSet (vk-elt VkWriteDescriptorSet writes k)
                :dst-binding (+ 20 s) :descriptor-count 1
                :descriptor-type (vk-value VK_DESCRIPTOR_TYPE_STORAGE_IMAGE) :p-image-info info)
        (setq k (+ k 1))))
    writes))

(defun present-ps5-dispatch (lvp)
  "the dispatch LVP's registers say, through the presenter; its buffer stores in guest memory on return"
  (declare (type lvp lvp))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-ps5-dispatch nil))
    (present-frame p)
    (let* ((g (lvp-gfx lvp)) (w *cs-walk*) (x *xl*)
           (rsrc2 (pm4-reg lvp +compute-pgm-rsrc2+))
           (w32 (ldb (byte 1 15) (pm4-reg lvp +compute-dispatch-initiator+)))
           (tx (ldb (byte 16 0) (pm4-reg lvp +compute-num-thread-x+)))
           (ty (ldb (byte 16 0) (pm4-reg lvp (+ +compute-num-thread-x+ 1))))
           (tz (ldb (byte 16 0) (pm4-reg lvp (+ +compute-num-thread-x+ 2))))
           (gx (lvp-dispatch-x lvp)) (gy (lvp-dispatch-y lvp)) (gz (lvp-dispatch-z lvp))
           (lds (* 128 (ldb (byte 9 15) rsrc2))) (textures 0) (extra #xCBF29CE484222325))
      (declare (type u32 rsrc2 w32 tx ty tz gx gy gz lds textures) (type u64 extra))
      (when (or (= gx 0) (= gy 0) (= gz 0)) (return-from present-ps5-dispatch nil))
      ;; the SGPRs after the user SGPRs (the workgroup ids) are not known to the walk
      (setf (isel::gw-vary-from w) (min 16 (ldb (byte 5 1) rsrc2)))
      (when (= (ps5-walk lvp w +compute-pgm-lo+ +compute-user-data-0+ (min 16 (ldb (byte 5 1) rsrc2)) 0) 0)
        (return-from present-ps5-dispatch (ps5-cs-skip 1)))
      (when (> (* 4 lds) (or (vk-limit isa.vk::max-compute-shared-memory-size) 16384))
        (return-from present-ps5-dispatch (ps5-cs-skip 6)))
      ;; outside a rendering: images are uploaded, the layouts move
      (present-end-pass p)
      (dotimes (k 4) (setf (aref (isel::gx-sto-format x) k) 0))
      (when (= (ps5-storage-images p g) 0) (return-from present-ps5-dispatch (ps5-cs-skip 7)))
      (setq textures (ps5-prepare-textures p g w))
      (setf (isel::gx-cs-rsrc2 x) rsrc2 (isel::gx-cs-x x) tx (isel::gx-cs-y x) ty (isel::gx-cs-z x) tz
            (isel::gx-lds-dwords x) lds)
      (setq extra (present-mix (present-mix (present-mix extra rsrc2) (logior tx (ash ty 16) (ash tz 32)))
                               (logior (aref (isel::gx-sto-format x) 0) (ash (aref (isel::gx-sto-format x) 1) 8)
                                       (ash (aref (isel::gx-sto-format x) 2) 16) (ash (aref (isel::gx-sto-format x) 3) 24))))
      (let* ((module (ps5-module p w 0 extra)) (key (wrap 64 (logxor (isel:gw-hash w) extra))))
        (when (= module 0) (return-from present-ps5-dispatch (ps5-cs-skip 2)))
        (let ((pipe (ps5-cs-pipeline key module)) (data (ps5-cs-data p)))
          (when (= pipe 0) (return-from present-ps5-dispatch (ps5-cs-skip 5)))
          (when (= data 0) (return-from present-ps5-dispatch (ps5-cs-skip 3)))
          (let ((m textures) (ns (isel:gw-nsto w)))
            (declare (type u32 m ns))
            (dotimes (u 16)
              (when (or (= (aref *unit-view* u) 0) (= (aref *unit-sampler* u) 0))
                (setq m (logand m (lognot (ash 1 u))))))
            (let* ((nw (+ (logcount m) ns)) (writes (if (= nw 0) 0 (ps5-compute-writes m))))
              (declare (type u32 nw) (type u64 writes))
              (when (and (/= nw 0) (= writes 0))
                (vka-reset *present-arena*)
                (return-from present-ps5-dispatch (ps5-cs-skip 3)))
              (dotimes (k ns)
                (host-vkp-image-use (aref *sto-image* k) 4)
                (when (= (aref *sto-target* k) 1) (setf (aref (pr-sampled p) (aref *sto-image* k)) 0)))
              (host-vkp-compute-dispatch pipe (- data 1) nw writes gx gy gz)
              (vka-reset *present-arena*)
              ;; the images back to what they are used as: attachments, sampled textures
              (dotimes (k ns)
                (host-vkp-image-use (aref *sto-image* k) (if (= (aref *sto-target* k) 1) 0 1)))))
          (setq *ps5-dispatches* (+ *ps5-dispatches* 1) *ps5-dispatch-w32* (+ *ps5-dispatch-w32* w32))
          ;; what it stored to buffers, into guest memory
          (let ((stored 0))
            (declare (type u32 stored))
            (dotimes (b (isel:gw-nbuf w)) (setq stored (logior stored (aref (isel:gw-buf-wr w) b))))
            (unless (= stored 0)
              (present-flush p)
              (host-vkp-wait)
              (dotimes (b (isel:gw-nbuf w))
                (unless (= (aref (isel:gw-buf-wr w) b) 0)
                  (pm4-meta-cleared lvp (aref (isel:gw-buf-addr w) b))
                  (host-vkp-upload-to-guest (wrap 32 (aref (isel:gw-buf-addr w) b)) (+ (- data 1) (aref *cs-buf-off* b))
                                            (aref (isel:gw-buf-bytes w) b))))))
          (lib:say 3 "rdnavk: dispatch " (udec *ps5-dispatches*) " " (udec gx) "x" (udec gy) "x" (udec gz) " of "
                   (udec tx) "x" (udec ty) "x" (udec tz) " wave32 " (udec w32) " buffers "
                   (udec (isel:gw-nbuf w)) " images " (udec (isel:gw-nimg w)) " storage " (udec (isel:gw-nsto w)))))))
  nil)

(defun present-ps5-target-image (address)
  "the presenter's image of the colour target at ADDRESS (a buffer the GPU drew), 0 for none"
  (declare (type u64 address))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-ps5-target-image 0))
    (let ((slot (ps5-target-at p address)))
      (declare (type u32 slot))
      (if (= slot 0) 0 (aref (pr-target-image p) (- slot 1))))))
