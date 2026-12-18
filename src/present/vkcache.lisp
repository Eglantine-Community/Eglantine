;;;; vkcache.lisp - generic Vulkan image-view, sampler, render-target crop, and texture-unit continuation caches.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared by Vulkan GPU front ends over PRESENT:
;;;;   - 64-entry VkImageView ring cache keyed by (image, format, view-type, swizzle, aspect, levels, layers)
;;;;   - 64-entry VkSampler ring cache keyed by an opaque 64-bit key
;;;;   - 16-entry render-target crop image ring cache refreshed from rtcache write generations
;;;;   - 20-unit descriptor binding arrays (views, samplers, layouts) and descriptor emit helper
;;;;   - two-stage texture-unit continuation cache (TexPart) keyed by command buffer, sync-gen, pass, and stage keys

(in-package :present)

(defmacro +vkcache-views+ () 64)
(defmacro +vkcache-samplers+ () 64)
(defmacro +vkcache-crops+ () 16)

(defstruct (present-vkcache (:conc-name vkc-))
  (view-image (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (64)))
  (view-key (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (64)))
  (view-handle (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (64)))
  (view-next 0 :type (unsigned-byte 32))
  (sampler-key (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (64)))
  (sampler-handle (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (64)))
  (sampler-next 0 :type (unsigned-byte 32))
  (crop-rt (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (crop-w (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (crop-h (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (crop-vkf (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (crop-rt-gen (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (16)))
  (crop-image (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (crop-next 0 :type (unsigned-byte 32))
  (views (make-array 20 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (20)))
  (samplers (make-array 20 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (20)))
  (layouts (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (20))))

(declaim (type present-vkcache *present-vkcache*))
(defparameter *present-vkcache* (make-present-vkcache))

(defun present-vkcache-views-drop (p image)
  "destroy all cached VkImageViews referencing IMAGE"
  (declare (type present p) (type (unsigned-byte 32) image))
  (let ((c *present-vkcache*)
        (dev (pr-device p)))
    (declare (type (unsigned-byte 64) dev))
    (flet ((free-view (h)
             (declare (type (unsigned-byte 64) h))
             (vk-destroy-image-view dev h)))
      (gfx-drop-matching i (+vkcache-views+) (vkc-view-image c) image (vkc-view-handle c) free-view
                         (vkc-view-image c))))
  nil)

(defun present-vkcache-view (p image format view-type swizzle aspect &optional (levels 1) (layers 1))
  "cached or newly created VkImageView of IMAGE -> handle, 0 on failure"
  (declare (type present p) (type (unsigned-byte 32) image format view-type swizzle aspect levels layers))
  (let* ((c *present-vkcache*)
         (k0 (present-mix (logior format (ash view-type 32) (ash aspect 40)) swizzle))
         (key (present-mix k0 (logior levels (ash layers 16)))))
    (declare (type (unsigned-byte 64) k0 key))
    (dotimes (i (+vkcache-views+))
      (when (and (= (aref (vkc-view-image c) i) image) (/= (aref (vkc-view-handle c) i) 0)
                 (= (aref (vkc-view-key c) i) key))
        (return-from present-vkcache-view (aref (vkc-view-handle c) i))))
    (let ((v (vk-emit-image-view *present-arena* (pr-device p)
                                 (host-vkp-image-handle image) format view-type swizzle aspect levels layers))
          (slot (vkc-view-next c)))
      (declare (type (unsigned-byte 64) v) (type (unsigned-byte 32) slot))
      (vka-reset *present-arena*)
      (unless (= v 0)
        (unless (= (aref (vkc-view-handle c) slot) 0)
          (vk-destroy-image-view (pr-device p) (aref (vkc-view-handle c) slot)))
        (setf (aref (vkc-view-image c) slot) image (aref (vkc-view-key c) slot) key (aref (vkc-view-handle c) slot) v
              (vkc-view-next c) (mod (+ slot 1) (+vkcache-views+))))
      v)))

(defun present-vkcache-sampler-find (key)
  "find a cached VkSampler handle by KEY -> handle, or 0"
  (declare (type (unsigned-byte 64) key))
  (let ((c *present-vkcache*))
    (dotimes (i (+vkcache-samplers+) 0)
      (when (and (= (aref (vkc-sampler-key c) i) key) (/= (aref (vkc-sampler-handle c) i) 0))
        (return (aref (vkc-sampler-handle c) i))))))

(defun present-vkcache-sampler-store (p key handle)
  "store VkSampler HANDLE under KEY in the ring cache (destroying any evicted entry) -> HANDLE"
  (declare (type present p) (type (unsigned-byte 64) key handle))
  (unless (= handle 0)
    (let* ((c *present-vkcache*)
           (slot (vkc-sampler-next c)))
      (declare (type (unsigned-byte 32) slot))
      (unless (= (aref (vkc-sampler-handle c) slot) 0)
        (vk-destroy-sampler (pr-device p) (aref (vkc-sampler-handle c) slot)))
      (setf (aref (vkc-sampler-key c) slot) key (aref (vkc-sampler-handle c) slot) handle
            (vkc-sampler-next c) (mod (+ slot 1) (+vkcache-samplers+)))))
  handle)

(defun present-vkcache-target-crop (p rt-image w h vkf tex-bytes)
  "cached W x H crop image of render target RT-IMAGE (refreshed if RT-IMAGE was written since) -> crop image, or 0"
  (declare (type present p) (type (unsigned-byte 32) rt-image w h vkf tex-bytes))
  (when (= tex-bytes 0) (return-from present-vkcache-target-crop 0))
  (let ((c *present-vkcache*)
        (gen (rtcache-write-gen rt-image)))
    (declare (type (unsigned-byte 64) gen))
    (flet ((drop-crop (old)
             (declare (type (unsigned-byte 64) old))
             (let ((old32 (wrap 32 old)))
               (declare (type (unsigned-byte 32) old32))
               (present-vkcache-views-drop p old32)
               (host-vkp-image-free old32))))
      (dotimes (i (+vkcache-crops+))
        (let ((crop (aref (vkc-crop-image c) i)))
          (declare (type (unsigned-byte 32) crop))
          (when (and (/= crop 0) (= (aref (vkc-crop-rt c) i) rt-image)
                     (= (aref (vkc-crop-w c) i) w) (= (aref (vkc-crop-h c) i) h)
                     (= (aref (vkc-crop-vkf c) i) vkf))
            (unless (= (aref (vkc-crop-rt-gen c) i) gen)
              (present-refresh-crop p rt-image crop w h tex-bytes)
              (setf (aref (vkc-crop-rt-gen c) i) gen))
            (return-from present-vkcache-target-crop crop))))
      (gfx-ring-store slot (+vkcache-crops+) (vkc-crop-next c) (vkc-crop-image c) drop-crop
                      (let ((img (host-vkp-texture w h 1 1 1 vkf (if (/= (vk-srgb-format vkf) 0) 4 0))))
                        (declare (type (unsigned-byte 32) img))
                        (if (= img 0) 0 (present-refresh-crop p rt-image img w h tex-bytes)))
                      (aref (vkc-crop-rt c) slot) rt-image (aref (vkc-crop-w c) slot) w
                      (aref (vkc-crop-h c) slot) h (aref (vkc-crop-vkf c) slot) vkf
                      (aref (vkc-crop-rt-gen c) slot) gen))))

(defun present-vkcache-set-unit (u view sampler layout)
  "record VIEW, SAMPLER and LAYOUT for draw texture unit U"
  (declare (type (unsigned-byte 32) u layout) (type (unsigned-byte 64) view sampler))
  (let ((c *present-vkcache*))
    (setf (aref (vkc-views c) u) view (aref (vkc-samplers c) u) sampler (aref (vkc-layouts c) u) layout))
  nil)

(defun present-vkcache-stage-alive-p (mask)
  "non-nil when every unit in MASK still holds a live view and sampler in *PRESENT-VKCACHE*"
  (declare (type (unsigned-byte 32) mask))
  (let ((c *present-vkcache*))
    (dotimes (u 20 t)
      (when (logbitp u mask)
        (let ((vh (aref (vkc-views c) u)) (sh (aref (vkc-samplers c) u))
              (v-ok nil) (s-ok nil))
          (declare (type (unsigned-byte 64) vh sh))
          (dotimes (i (+vkcache-views+))
            (when (= (aref (vkc-view-handle c) i) vh) (setq v-ok t) (return)))
          (dotimes (i (+vkcache-samplers+))
            (when (= (aref (vkc-sampler-handle c) i) sh) (setq s-ok t) (return)))
          (unless (and (/= vh 0) (/= sh 0) v-ok s-ok)
            (return-from present-vkcache-stage-alive-p nil)))))))

(defun present-vkcache-bind (p mask)
  "emit texture descriptor writes for unit bitmask MASK from *PRESENT-VKCACHE* -> 1 if written or empty, 0 on overflow"
  (declare (type present p) (type (unsigned-byte 32) mask))
  (when (= mask 0) (return-from present-vkcache-bind 1))
  (let* ((c *present-vkcache*)
         (a *present-arena*)
         (writes (vk-texture-writes a mask (vkc-views c) (vkc-samplers c) (vkc-layouts c) 0)))
    (declare (type (unsigned-byte 64) writes))
    (unless (= writes 0)
      (vk-emit-descriptors a (pr-cb p) (pr-layout p) (pr-device p)
                           (host-vkp-texture-pool) (host-vkp-texture-set-layout)
                           (logcount mask) writes))
    (vka-reset a)
    (if (= writes 0) 0 1)))

(defun present-vkcache-close (p)
  "destroy all cached views, samplers, and crop images on presenter close"
  (declare (type present p))
  (let ((c *present-vkcache*)
        (dev (pr-device p)))
    (declare (type (unsigned-byte 64) dev))
    (flet ((free-view (h) (declare (type (unsigned-byte 64) h)) (vk-destroy-image-view dev h))
           (free-sampler (h) (declare (type (unsigned-byte 64) h)) (vk-destroy-sampler dev h))
           (free-crop (h) (declare (type (unsigned-byte 64) h)) (host-vkp-image-free (wrap 32 h))))
      (gfx-clear-table i (+vkcache-views+) (aref (vkc-view-handle c) i) free-view
                       ((aref (vkc-view-handle c) i) (aref (vkc-view-image c) i)))
      (gfx-clear-table i (+vkcache-samplers+) (aref (vkc-sampler-handle c) i) free-sampler
                       ((aref (vkc-sampler-handle c) i) (aref (vkc-sampler-key c) i)))
      (gfx-clear-table i (+vkcache-crops+) (aref (vkc-crop-image c) i) free-crop
                       ((aref (vkc-crop-image c) i) (aref (vkc-crop-rt c) i) (aref (vkc-crop-rt-gen c) i))))
    (setf (vkc-view-next c) 0 (vkc-sampler-next c) 0 (vkc-crop-next c) 0))
  nil)

;;; ---- two-stage texture-unit continuation cache (TexPart) ----------------------------------------------------

(defstruct (present-texpart (:conc-name ptp-))
  (valid 0 :type (unsigned-byte 8))
  (device 0 :type (unsigned-byte 64))
  (cb 0 :type (unsigned-byte 64))
  (sync-gen 0 :type (unsigned-byte 64))
  (pass-key 0 :type (unsigned-byte 64))
  (tcx-now 0 :type (unsigned-byte 64))
  (tcx-evicts 0 :type (unsigned-byte 32))
  (progs-gen 0 :type (unsigned-byte 64))
  (stage-entry (make-array 2 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (2)))
  (stage-key (make-array 2 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (2)))
  (stage-mask (make-array 2 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (2))))

(declaim (type present-texpart *present-texpart*))
(defparameter *present-texpart* (make-present-texpart))

(defun present-texpart-invalidate ()
  "invalidate cached draw texture-unit bindings"
  (setf (ptp-valid *present-texpart*) 0)
  nil)

(defun present-texpart-env-ok-p (dev cb sgen pk tnow tev pgen)
  "1 when *PRESENT-TEXPART* matches the current device/cb/sync/pass/cache state, else 0"
  (declare (type (unsigned-byte 64) dev cb sgen pk tnow pgen) (type (unsigned-byte 32) tev))
  (let ((tp *present-texpart*))
    (if (and (= (ptp-valid tp) 1) (= (ptp-device tp) dev) (= (ptp-cb tp) cb) (/= cb 0)
             (= (ptp-sync-gen tp) sgen) (= (ptp-pass-key tp) pk)
             (= (ptp-tcx-now tp) tnow) (= (ptp-tcx-evicts tp) tev) (= (ptp-progs-gen tp) pgen))
        1 0)))

(defun present-texpart-miss-why (dev cb pk tnow tev pgen e0 e1)
  "classify a *PRESENT-TEXPART* miss -> 0 cb/dev, 1 pass, 2 prog, 3 texcache, 4 unit-key"
  (declare (type (unsigned-byte 64) dev cb pk tnow pgen) (type (unsigned-byte 32) tev e0 e1))
  (let ((tp *present-texpart*))
    (cond ((or (/= (ptp-valid tp) 1) (/= (ptp-device tp) dev) (/= (ptp-cb tp) cb) (= cb 0)) 0)
          ((/= (ptp-pass-key tp) pk) 1)
          ((or (/= (ptp-progs-gen tp) pgen) (/= (aref (ptp-stage-entry tp) 0) e0)
               (/= (aref (ptp-stage-entry tp) 1) e1)) 2)
          ((or (/= (ptp-tcx-now tp) tnow) (/= (ptp-tcx-evicts tp) tev)) 3)
          (t 4))))

(defun present-texpart-commit (p sgen pk e0 e1 k0 k1 mask0 mask1)
  "record current stage texture-unit keys and masks in *PRESENT-TEXPART*"
  (declare (type present p) (type (unsigned-byte 64) sgen pk k0 k1) (type (unsigned-byte 32) e0 e1 mask0 mask1))
  (let ((tp *present-texpart*))
    (setf (ptp-valid tp) (if (and (/= k0 0) (/= k1 0) (/= (pr-cb p) 0)) 1 0)
          (ptp-device tp) (pr-device p) (ptp-cb tp) (pr-cb p)
          (ptp-sync-gen tp) sgen (ptp-pass-key tp) pk
          (ptp-tcx-now tp) (tcx-now *texcache*)
          (ptp-tcx-evicts tp) (tcx-evicted *texcache*)
          (ptp-progs-gen tp) (progs-gen)
          (aref (ptp-stage-entry tp) 0) e0 (aref (ptp-stage-entry tp) 1) e1
          (aref (ptp-stage-key tp) 0) k0 (aref (ptp-stage-key tp) 1) k1
          (aref (ptp-stage-mask tp) 0) mask0 (aref (ptp-stage-mask tp) 1) mask1))
  nil)
