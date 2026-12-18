;;;; pm4vkwg.lisp - the PS4's compute dispatches (workgroups) through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; DISPATCH_DIRECT and DISPATCH_INDIRECT (src/isa/pm4/packet.lisp) run the program at
;;;; COMPUTE_PGM_LO/HI over DIM_X x DIM_Y x DIM_Z workgroups of COMPUTE_NUM_THREAD_X x Y x Z
;;;; invocations, as shadPS4's rasterizer dispatches one (video_core/renderer_vulkan/
;;;; vk_rasterizer.cpp DispatchDirect, regs_shader.h ComputeProgram [SHADPS4]):
;;;;
;;;;   program   walked with its user SGPRs (COMPUTE_USER_DATA_0.., COMPUTE_PGM_RSRC2.USER_SGPR of
;;;;             them; the workgroup ids after them are 0 to the walk) and translated as a GLCompute
;;;;             module (amdspvt.lisp: LocalSize = the thread counts, WorkgroupId and
;;;;             LocalInvocationId as the hardware's initial SGPRs and VGPRs, LDS of
;;;;             RSRC2.LDS_SIZE x 128 dwords); modules and pipelines cached by the walk's hash and
;;;;             what else the translation reads (RSRC2, the thread counts, the storage formats)
;;;;   images    image_load*/image_store* of a T#: a storage image (set 0, binding 20 + k) of the
;;;;             colour target at its address, or of the texture cache's image (pm4vktx.lisp), in
;;;;             the GENERAL layout for the dispatch and moved back after (attachment, sampled);
;;;;             image_sample*: units 0.. as a fragment stage's (combined image samplers)
;;;;   data      the tables and the buffers it reads or stores to (copied from guest memory, as
;;;;             a draw's: set 1 binding 2); the buffers it stored to are copied back to guest
;;;;             memory once the dispatch has run (the frame is submitted and waited for: the GPU
;;;;             is synchronous with the CPU here, src/sys/ps4/gpu.lisp)
;;;;
;;;; Results are seen by the draws and dispatches that follow (a barrier after each dispatch). A
;;;; storage image's texels are not written back to guest memory (TODO, with the render targets').

(in-package :pm4vk)

(declaim (type u32 *ps4-dispatches* *ps4-dispatch-skips* *ps4-dispatch-why*)
         (type (simple-array u32 (192)) *cs-img*)
         (type (simple-array u32 (4)) *sto-image* *sto-target*) (type (simple-array u64 (4)) *sto-view*)
         (type (simple-array u32 (32)) *cs-buf-off*))
(defparameter *ps4-dispatches* 0)
(defparameter *ps4-dispatch-skips* 0)
(defparameter *ps4-dispatch-why* 0)     ; the last skip's reason: 1 walk, 2 translate, 3 data, 5 pipeline,
                                        ; 6 LDS too large, 7 a storage image that cannot be made
(defparameter *cs-walk* (isel:make-gcn-walk :stage 2))
(defparameter *cs-img* (make-array 192 :element-type 'u32 :initial-element 0))
(defparameter *sto-image* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *sto-target* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *sto-view* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *cs-buf-off* (make-array 32 :element-type 'u32 :initial-element 0))

(defun ps4-cs-skip (why)
  (declare (type u32 why))
  (setq *ps4-dispatch-skips* (+ *ps4-dispatch-skips* 1) *ps4-dispatch-why* why)
  nil)

(defun ps4-cs-data (p)
  "the compute stage's table and its buffers into the upload buffer -> the data's offset + 1, 0 when
   there is no room. *CS-BUF-OFF* gets each buffer's byte offset in the data"
  (declare (type present p))
  (let* ((w *cs-walk*) (at (logand (+ (pr-upload p) 255) (lognot 255))) (next (* 4 isel:+gcn-data-buffers+)))
    (declare (type u32 at next))
    (dotimes (b (isel:gw-nbuf w))
      (let ((bytes (logand (+ (aref (isel:gw-buf-bytes w) b) 3) (lognot 3))))
        (when (or (> (+ next bytes) (* 16 1024 1024)) (> (+ at next bytes) (pr-upload-size p)))
          (return-from ps4-cs-data 0))
        (host-vkp-put-guest (+ at next) (wrap 32 (aref (isel:gw-buf-addr w) b)) bytes 0)
        (setf (aref (isel:gw-table w) (aref (isel:gw-buf-slot w) b)) next (aref *cs-buf-off* b) next)
        (setq next (logand (+ next bytes 15) (lognot 15)))))
    (when (> (+ at next) (pr-upload-size p)) (return-from ps4-cs-data 0))
    (dotimes (i (isel:gw-tn w))
      (host-vkp-put32 (+ at (* 4 i)) (aref (isel:gw-table w) i)))
    (setf (pr-upload p) (+ at next))
    (+ at 1)))

(defun ps4-storage-images (p g)
  "the walk's storage images as images, views and formats (*STO-IMAGE* ..., the translator's
   gx-sto-format) -> 1, or 0 when one cannot be a storage image"
  (declare (type present p) (type gfx g))
  (let ((w *cs-walk*) (img *cs-img*))
    (dotimes (k (isel:gw-nsto w))
      (let ((u (+ 16 k)) (image 0) (vk 0) (target 0))
        (declare (type u8 u) (type u32 image vk target))
        (dotimes (i 12) (setf (aref img (+ (* 12 k) i)) (if (< i 8) (aref (isel:gw-sto w) (+ (* 8 k) i)) 0)))
        (when (= (gcn-derive-image g u img (* 12 k) 0) 0) (return-from ps4-storage-images 0))
        (setq target (present-target-at p (gfx-ref g texture u address)))
        (if (/= target 0)
            (setq image (aref (pr-target-image p) (- target 1))
                  vk (present-surface-vk-format (aref (pr-target-format p) (- target 1))))
            (let ((entry (ps4-texture-image p g u)))
              (when (= entry 0) (return-from ps4-storage-images 0))
              (setq image (aref (ptc-image *ps4-tc*) (- entry 1)) vk (aref (ptc-vkformat *ps4-tc*) (- entry 1)))
              ;; an image whose views may be sRGB is not made with storage (present.c host_vkp_texture)
              (unless (= (vk-srgb-format vk) 0) (return-from ps4-storage-images 0))))
        (let ((fmt (present-vk-storage-format vk)))
          (when (or (= fmt 0) (= image 0) (not (logbitp 5 (host-vkp-format-features vk))))
            (return-from ps4-storage-images 0))
          (let ((view (pair-view-of *ps4-pc* p image vk (vk-value VK_IMAGE_VIEW_TYPE_2D) #x06050403
                                    (vk-value VK_IMAGE_ASPECT_COLOR_BIT) 1 1)))
            (when (= view 0) (return-from ps4-storage-images 0))
            (setf (aref *sto-image* k) image (aref *sto-target* k) (if (= target 0) 0 1) (aref *sto-view* k) view
                  (aref (isel::gx-sto-format *xl*) k) fmt))))))
  1)

(defun present-ps4-dispatch (lvp)
  "the dispatch LVP's registers say, through the presenter"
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
           (lds (* 128 (ldb (byte 9 15) rsrc2))) (textures 0) (extra #xCBF29CE484222325))
      (declare (type u32 rsrc2 tx ty tz gx gy gz lds textures) (type u64 extra))
      (when (or (= gx 0) (= gy 0) (= gz 0)) (return-from present-ps4-dispatch nil))
      (when (= (ps4-walk lvp w isa.pm4::+compute-pgm-lo+ isa.pm4::+compute-user-data-0+ (ldb (byte 5 1) rsrc2)) 0)
        (return-from present-ps4-dispatch (ps4-cs-skip 1)))
      (when (> (* 4 lds) (or (vk-limit isa.vk::max-compute-shared-memory-size) 16384))
        (return-from present-ps4-dispatch (ps4-cs-skip 6)))
      ;; outside a rendering: the layouts move, images are uploaded
      (present-end-pass p)
      (dotimes (k 4) (setf (aref (isel::gx-sto-format x) k) 0))
      (when (= (ps4-storage-images p g) 0) (return-from present-ps4-dispatch (ps4-cs-skip 7)))
      (setq textures (ps4-prepare-textures p g w 0))
      (setf (isel::gx-cs-rsrc2 x) rsrc2 (isel::gx-cs-x x) tx (isel::gx-cs-y x) ty (isel::gx-cs-z x) tz
            (isel::gx-lds-dwords x) lds)
      (setq extra (present-mix (present-mix (present-mix extra rsrc2) (logior tx (ash ty 16) (ash tz 32)))
                               (logior (aref (isel::gx-sto-format x) 0) (ash (aref (isel::gx-sto-format x) 1) 8)
                                       (ash (aref (isel::gx-sto-format x) 2) 16) (ash (aref (isel::gx-sto-format x) 3) 24))))
      (let* ((module (ps4-module p w 0 extra)) (key (wrap 64 (logxor (isel:gw-hash w) extra))))
        (when (= module 0) (return-from present-ps4-dispatch (ps4-cs-skip 2)))
        (let ((pipe (pair-cs-pipeline *ps4-pc* key module)) (data (ps4-cs-data p)) (pc *ps4-pc*))
          (when (= pipe 0) (return-from present-ps4-dispatch (ps4-cs-skip 5)))
          (when (= data 0) (return-from present-ps4-dispatch (ps4-cs-skip 3)))
          (dotimes (k (isel:gw-nsto w))
            (host-vkp-image-use (aref *sto-image* k) 4)
            (when (= (aref *sto-target* k) 1) (setf (aref (pr-sampled p) (aref *sto-image* k)) 0)))
          (host-vkp-compute-dispatch
           pipe (- data 1) (+ (logcount textures) (isel:gw-nsto w))
           (present-vk-compute-writes textures 20 (pc-samplers pc) (pc-views pc) (pc-layouts pc)
                                      (isel:gw-nsto w) *sto-view*)
           gx gy gz)
          (vka-reset *present-arena*)
          ;; the images back to what they are used as: attachments, sampled textures
          (dotimes (k (isel:gw-nsto w))
            (host-vkp-image-use (aref *sto-image* k) (if (= (aref *sto-target* k) 1) 0 1)))
          (setq *ps4-dispatches* (+ *ps4-dispatches* 1))
          ;; what it stored to buffers, into guest memory
          (let ((stored 0))
            (declare (type u32 stored))
            (dotimes (b (isel:gw-nbuf w)) (setq stored (logior stored (aref (isel:gw-buf-wr w) b))))
            (unless (= stored 0)
              (present-flush p)
              (host-vkp-wait)
              (dotimes (b (isel:gw-nbuf w))
                (unless (= (aref (isel:gw-buf-wr w) b) 0)
                  ;; a store to a metadata surface (an HTILE) is taken as its clear (pm4-meta-cleared)
                  (pm4-meta-cleared lvp (aref (isel:gw-buf-addr w) b))
                  (host-vkp-upload-to-guest (wrap 32 (aref (isel:gw-buf-addr w) b)) (+ (- data 1) (aref *cs-buf-off* b))
                                            (aref (isel:gw-buf-bytes w) b)))))))))
    nil))
