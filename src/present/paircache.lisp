;;;; paircache.lisp - what a GPU's pair onto Vulkan keeps between draws: its shader modules, samplers, image views, decoded textures, a dummy image.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The pairs src/isel/picavk.lisp (the 3DS's PICA200) and src/isel/gxvk.lisp
;;;; (the GameCube's GX) each keep one PAIR-CACHE: shader modules by the key
;;;; of the state they were written from (64; the vertex shader, made first,
;;;; keeps slot 0 when the cache is full), VkSamplers by the key of a
;;;; sampler's fields (32), image views by image (64), decoded textures by
;;;; address and key (32, each checked against a hash of its bytes once a
;;;; frame by the pair: a full cache replaces one not used this frame), the
;;;; descriptor writes of a draw's textures, and a 1 x 1 image for a unit
;;;; nothing samples. What a pair hashes and decodes is its own; what each reads
;;;; back or loads of a depth image, its texels as integers, is shared.

(in-package :present)

(defmacro pair-modules () 64)
(defmacro pair-textures () 1024)
(defmacro pair-samplers () 128)
(defmacro pair-views () 2048)
(defmacro pair-cs-pipes () 64)

(defstruct (pair-cache (:conc-name pc-))
  (mod-key (make-array 64 :element-type 'u64 :initial-element 0) :type (simple-array u64 (64)))
  (mod-handle (make-array 64 :element-type 'u64 :initial-element 0) :type (simple-array u64 (64)))
  (mod-count 0 :type u32) (mod-next 0 :type u32)
  (cs-key (make-array 64 :element-type 'u64 :initial-element 0) :type (simple-array u64 (64)))
  (cs-pipe (make-array 64 :element-type 'u64 :initial-element 0) :type (simple-array u64 (64)))
  (cs-count 0 :type u32) (cs-next 0 :type u32)
  (tex-key (make-array 1024 :element-type 'u64 :initial-element 0) :type (simple-array u64 (1024)))
  (tex-hash (make-array 1024 :element-type 'u64 :initial-element 0) :type (simple-array u64 (1024)))
  (tex-address (make-array 1024 :element-type 'u64 :initial-element 0) :type (simple-array u64 (1024)))
  (tex-image (make-array 1024 :element-type 'u32 :initial-element 0) :type (simple-array u32 (1024)))
  (tex-vkformat (make-array 1024 :element-type 'u32 :initial-element 0) :type (simple-array u32 (1024)))
  (tex-checked (make-array 1024 :element-type 'u32 :initial-element 0) :type (simple-array u32 (1024)))
  (tex-count 0 :type u32) (tex-next 0 :type u32)
  (smp-key (make-array 128 :element-type 'u64 :initial-element 0) :type (simple-array u64 (128)))
  (smp-handle (make-array 128 :element-type 'u64 :initial-element 0) :type (simple-array u64 (128)))
  (smp-count 0 :type u32) (smp-next 0 :type u32)
  (view-key (make-array 2048 :element-type 'u64 :initial-element 0) :type (simple-array u64 (2048)))
  (view-handle (make-array 2048 :element-type 'u64 :initial-element 0) :type (simple-array u64 (2048)))
  (view-image (make-array 2048 :element-type 'u32 :initial-element 0) :type (simple-array u32 (2048)))
  (view-count 0 :type u32) (view-next 0 :type u32)
  (dummy 0 :type u32)
  ;; a draw's textures: per binding its view, sampler and layout
  (views (make-array 20 :element-type 'u64 :initial-element 0) :type (simple-array u64 (20)))
  (samplers (make-array 20 :element-type 'u64 :initial-element 0) :type (simple-array u64 (20)))
  (layouts (make-array 20 :element-type 'u32 :initial-element 0) :type (simple-array u32 (20))))

(defun pair-cache-open (c)
  "the presenter opened: everything the cache held is gone with the old device"
  (declare (type pair-cache c))
  (setf (pc-mod-count c) 0 (pc-mod-next c) 0 (pc-cs-count c) 0 (pc-cs-next c) 0
        (pc-tex-count c) 0 (pc-tex-next c) 0 (pc-smp-count c) 0
        (pc-smp-next c) 0 (pc-view-count c) 0 (pc-view-next c) 0 (pc-dummy c) 0)
  nil)

(defun pair-cache-close (c p)
  "the presenter is closing: the modules, views, samplers and textures destroyed"
  (declare (type pair-cache c) (type present p))
  (dotimes (i (pc-mod-count c))
    (unless (= (aref (pc-mod-handle c) i) 0) (host-vk-destroy-shader-module (pr-device p) (aref (pc-mod-handle c) i) 0))
    (setf (aref (pc-mod-handle c) i) 0 (aref (pc-mod-key c) i) 0))
  (dotimes (i (pc-cs-count c))
    (unless (= (aref (pc-cs-pipe c) i) 0) (host-vk-destroy-pipeline (pr-device p) (aref (pc-cs-pipe c) i) 0))
    (setf (aref (pc-cs-pipe c) i) 0 (aref (pc-cs-key c) i) 0))
  (dotimes (i (pc-view-count c))
    (unless (= (aref (pc-view-handle c) i) 0) (vk-destroy-image-view (pr-device p) (aref (pc-view-handle c) i)))
    (setf (aref (pc-view-handle c) i) 0 (aref (pc-view-image c) i) 0))
  (dotimes (i (pc-smp-count c))
    (unless (= (aref (pc-smp-handle c) i) 0) (vk-destroy-sampler (pr-device p) (aref (pc-smp-handle c) i)))
    (setf (aref (pc-smp-handle c) i) 0 (aref (pc-smp-key c) i) 0))
  (dotimes (i (pc-tex-count c))
    (unless (= (aref (pc-tex-image c) i) 0) (host-vkp-image-free (aref (pc-tex-image c) i)))
    (setf (aref (pc-tex-image c) i) 0 (aref (pc-tex-address c) i) 0 (aref (pc-tex-key c) i) 0
          (aref (pc-tex-vkformat c) i) 0))
  (setf (pc-mod-count c) 0 (pc-cs-count c) 0 (pc-cs-next c) 0
        (pc-view-count c) 0 (pc-tex-count c) 0 (pc-smp-count c) 0 (pc-dummy c) 0)
  nil)

;;; ---- modules --------------------------------------------------------------------------------------

(defun pair-module-find (c key)
  "the module of KEY -> its slot + 1, 0 when the cache has none"
  (declare (type pair-cache c) (type u64 key))
  (dotimes (i (pc-mod-count c) 0)
    (when (= (aref (pc-mod-key c) i) key) (return (+ i 1)))))

(defun pair-module-store (c p key handle &optional (keep-first 1))
  "the module HANDLE of KEY kept -> its slot + 1; when KEEP-FIRST = 1 a full cache replaces from slot 1
   (the vertex shader, made first, keeps slot 0), else from slot 0, destroying what it replaces"
  (declare (type pair-cache c) (type present p) (type u64 key handle) (type u1 keep-first))
  (let* ((base keep-first)
         (span (- (pair-modules) base))
         (slot (if (< (pc-mod-count c) (pair-modules))
                   (prog1 (pc-mod-count c) (setf (pc-mod-count c) (+ (pc-mod-count c) 1)))
                   (prog1 (+ base (pc-mod-next c)) (setf (pc-mod-next c) (mod (+ (pc-mod-next c) 1) span))))))
    (declare (type u32 base span slot))
    (let ((old (aref (pc-mod-handle c) slot)))
      (declare (type u64 old))
      (unless (= old 0) (host-vk-destroy-shader-module (pr-device p) old 0)))
    (setf (aref (pc-mod-key c) slot) key (aref (pc-mod-handle c) slot) handle)
    (+ slot 1)))

(defun pair-cs-pipeline (c key module)
  "compute pipeline of MODULE cached in C by KEY -> its handle, 0 on failure"
  (declare (type pair-cache c) (type u64 key module))
  (dotimes (i (pc-cs-count c))
    (when (= (aref (pc-cs-key c) i) key) (return-from pair-cs-pipeline (aref (pc-cs-pipe c) i))))
  (let ((h (host-vkp-compute-pipeline module)))
    (unless (= h 0)
      (let ((slot (if (< (pc-cs-count c) (pair-cs-pipes))
                      (prog1 (pc-cs-count c) (setf (pc-cs-count c) (+ (pc-cs-count c) 1)))
                      (prog1 (pc-cs-next c) (setf (pc-cs-next c) (mod (+ (pc-cs-next c) 1) (pair-cs-pipes)))))))
        (setf (aref (pc-cs-key c) slot) key (aref (pc-cs-pipe c) slot) h)))
    h))

(defmacro define-pair-module (name cache maker g fragment-key pair)
  "(NAME p G kind): the vertex shader (KIND 0) or the fragment shader of state G -> its slot + 1 in CACHE, 0 on
   failure (said, as PAIR's); made by (MAKER arena device G kind), the fragment shader kept by FRAGMENT-KEY, a
   form of the caller's symbol G"
  `(defun ,name (p ,g kind)
     (declare (type present p) (type gfx ,g) (type u8 kind))
     (let* ((key (if (= kind 0) 1 ,fragment-key)) (found (pair-module-find ,cache key)))
       (declare (type u64 key) (type u32 found))
       (unless (= found 0) (return-from ,name found))
       (let ((h (,maker *present-arena* (pr-device p) ,g kind)))
         (declare (type u64 h))
         (vka-reset *present-arena*)
         (when (= h 0)
           (host-write-string (if (= kind 0)
                                  ,(concatenate 'string pair ": the vertex shader could not be made")
                                  ,(concatenate 'string pair ": a fragment shader could not be made")))
           (host-newline)
           (return-from ,name 0))
         (pair-module-store ,cache p key h)))))

(defun pair-module-at (c i)
  (declare (type pair-cache c) (type u32 i))
  (aref (pc-mod-handle c) i))

;;; ---- samplers -------------------------------------------------------------------------------------

(defun pair-sampler-key (c p g u key)
  "the VkSampler of state G's sampler U keyed by KEY, from cache C or made (0 on failure)"
  (declare (type pair-cache c) (type present p) (type gfx g) (type u8 u) (type u64 key))
  (dotimes (i (pc-smp-count c))
    (when (= (aref (pc-smp-key c) i) key) (return-from pair-sampler-key (aref (pc-smp-handle c) i))))
  (let ((s (vk-emit-sampler *present-arena* (pr-device p) g u)))
    (vka-reset *present-arena*)
    (unless (= s 0)
      (let ((slot (if (< (pc-smp-count c) (pair-samplers))
                      (prog1 (pc-smp-count c) (setf (pc-smp-count c) (+ (pc-smp-count c) 1)))
                      (prog1 (pc-smp-next c) (setf (pc-smp-next c) (mod (+ (pc-smp-next c) 1) (pair-samplers)))))))
        (setf (aref (pc-smp-key c) slot) key (aref (pc-smp-handle c) slot) s)))
    s))

(defun pair-sampler (c p g u)
  "the VkSampler of state G's sampler U, from the cache or made (0 on failure)"
  (declare (type pair-cache c) (type present p) (type gfx g) (type u8 u))
  (let* ((k0 (present-mix (present-mix #xCBF29CE484222325
                                       (logior (gfx-ref g sampler u address-u) (ash (gfx-ref g sampler u address-v) 8)
                                               (ash (gfx-ref g sampler u min-filter) 16)
                                               (ash (gfx-ref g sampler u mag-filter) 24)
                                               (ash (gfx-ref g sampler u mipmap-mode) 32)))
                          (logior (f32-bits (gfx-ref g sampler u border-r)) (ash (f32-bits (gfx-ref g sampler u border-a)) 32))))
         (k1 (present-mix k0 (logior (f32-bits (gfx-ref g sampler u border-g))
                                     (ash (f32-bits (gfx-ref g sampler u border-b)) 32))))
         (k2 (present-mix k1 (logior (f32-bits (gfx-ref g sampler u min-lod))
                                     (ash (f32-bits (gfx-ref g sampler u max-lod)) 32))))
         (key (present-mix k2 (f32-bits (gfx-ref g sampler u lod-bias)))))
    (declare (type u64 k0 k1 k2 key))
    (pair-sampler-key c p g u key)))

;;; ---- views and the dummy image --------------------------------------------------------------------

(defun pair-forget-views (c p image)
  "IMAGE's views destroyed (before the image is freed)"
  (declare (type pair-cache c) (type present p) (type u32 image))
  (dotimes (i (pc-view-count c))
    (when (= (aref (pc-view-image c) i) image)
      (vk-destroy-image-view (pr-device p) (aref (pc-view-handle c) i))
      (setf (aref (pc-view-image c) i) 0 (aref (pc-view-key c) i) 0 (aref (pc-view-handle c) i) 0)))
  nil)

(defun pair-view-of (c p image format view-type swizzle aspect levels layers)
  "a view of IMAGE with FORMAT, VIEW-TYPE, SWIZZLE, ASPECT, LEVELS, LAYERS, from cache C or made -> its
   handle, 0 on failure"
  (declare (type pair-cache c) (type present p) (type u32 image format view-type swizzle aspect levels layers))
  (let ((key (present-mix (present-mix (logior format (ash view-type 32) (ash aspect 40) (ash levels 48))
                                       swizzle)
                          layers)))
    (declare (type u64 key))
    (dotimes (i (pc-view-count c))
      (when (and (= (aref (pc-view-image c) i) image) (= (aref (pc-view-key c) i) key))
        (return-from pair-view-of (aref (pc-view-handle c) i))))
    (let ((v (vk-emit-image-view *present-arena* (pr-device p) (host-vkp-image-handle image)
                                 format view-type swizzle aspect levels layers)))
      (vka-reset *present-arena*)
      (unless (= v 0)
        (let ((slot (if (< (pc-view-count c) (pair-views))
                        (prog1 (pc-view-count c) (setf (pc-view-count c) (+ (pc-view-count c) 1)))
                        (prog1 (pc-view-next c)
                          (setf (pc-view-next c) (mod (+ (pc-view-next c) 1) (pair-views)))))))
          (unless (= (aref (pc-view-handle c) slot) 0)
            (vk-destroy-image-view (pr-device p) (aref (pc-view-handle c) slot)))
          (setf (aref (pc-view-image c) slot) image (aref (pc-view-key c) slot) key
                (aref (pc-view-handle c) slot) v)))
      v)))

(defun pair-view (c p image levels cube)
  "an RGBA8 view of IMAGE's LEVELS levels (CUBE 1: its six layers as a cube), from the cache or made -> its
   handle, 0 on failure"
  (declare (type pair-cache c) (type present p) (type u32 image levels cube))
  (pair-view-of c p image 37 (if (= cube 1) (vk-value VK_IMAGE_VIEW_TYPE_CUBE) (vk-value VK_IMAGE_VIEW_TYPE_2D))
                #x06050403 (vk-value VK_IMAGE_ASPECT_COLOR_BIT) levels (if (= cube 1) 6 1)))

(defun pair-dummy (c p texel)
  "a 1 x 1 RGBA8 image of TEXEL (its bytes R G B A from the low one) for a unit nothing samples -> its view"
  (declare (type pair-cache c) (type present p) (type u32 texel))
  (when (= (pc-dummy c) 0)
    (let ((image (host-vkp-texture 1 1 1 1 1 37 0)))
      (when (= image 0) (return-from pair-dummy 0))
      (present-end-pass p)
      (let ((at (present-align p)))
        (host-vkp-put32 at texel)
        (setf (pr-upload p) (+ at 4))
        (host-vkp-texture-copy image 0 0 1 1 1 at))
      (host-vkp-image-use image 1)
      (setf (pc-dummy c) image)))
  (pair-view c p (pc-dummy c) 1 0))

;;; ---- decoded textures -----------------------------------------------------------------------------

(defun pair-texture-find (c address key)
  "the slot of the texture at ADDRESS of KEY, or #xFFFFFFFF"
  (declare (type pair-cache c) (type u64 address key))
  (dotimes (i (pc-tex-count c) #xFFFFFFFF)
    (when (and (= (aref (pc-tex-address c) i) address) (= (aref (pc-tex-key c) i) key)) (return i))))

(defun pair-texture-check (c slot frame)
  "1 when SLOT's texture is to be checked against its bytes (not yet this FRAME: now it is), else 0"
  (declare (type pair-cache c) (type u32 slot frame))
  (if (= (aref (pc-tex-checked c) slot) frame)
      0
      (progn (setf (aref (pc-tex-checked c) slot) frame) 1)))

(defun pair-texture-new (c p frame)
  "a slot for a new texture: a free one, or one not used this FRAME, its image and views freed -> the slot,
   or #xFFFFFFFF when every one was used this frame"
  (declare (type pair-cache c) (type present p) (type u32 frame))
  (let ((slot #xFFFFFFFF))
    (declare (type u32 slot))
    (if (< (pc-tex-count c) (pair-textures))
        (setf slot (pc-tex-count c) (pc-tex-count c) (+ (pc-tex-count c) 1))
        (dotimes (k (pair-textures))
          (let ((i (mod (+ (pc-tex-next c) k) (pair-textures))))
            (when (and (= slot #xFFFFFFFF) (/= (aref (pc-tex-checked c) i) frame)) (setq slot i)))))
    (unless (= slot #xFFFFFFFF)
      (setf (pc-tex-next c) (mod (+ slot 1) (pair-textures)))
      (unless (= (aref (pc-tex-image c) slot) 0)
        (pair-forget-views c p (aref (pc-tex-image c) slot))
        (host-vkp-image-free (aref (pc-tex-image c) slot))
        (setf (aref (pc-tex-image c) slot) 0)))
    slot))

;; a texture whose bytes may have changed under it this frame: checked against them at its next use
(defun pair-texture-recheck (c start end)
  "every texture at an address from START up to END to be checked against its bytes at its next use"
  (declare (type pair-cache c) (type u64 start end))
  (dotimes (i (pc-tex-count c))
    (when (and (>= (aref (pc-tex-address c) i) start) (< (aref (pc-tex-address c) i) end))
      (setf (aref (pc-tex-checked c) i) 0)))
  nil)

(defmacro pair-texture-ensure
    ((cache p address key frame img-var slot-var
      &key (check-once t) (return-slot nil) (vkfmt 37) (w 1) (h 1) (d 1) (layers 1) (levels 1) (flags 0)
           hash-form on-hit on-upload-hit on-upload-new)
     &body miss-setup)
  "Look up or allocate a texture in pair-cache CACHE for (ADDRESS, KEY) in FRAME.
   On hit: checks HASH-FORM (once per frame when CHECK-ONCE), runs ON-UPLOAD-HIT on change, runs ON-HIT, and
   returns IMG-VAR (or SLOT-VAR + 1 when RETURN-SLOT). On miss: executes MISS-SETUP (may return early from
   PAIR-TEX-ENSURE), allocates a slot, creates the VkImage, records metadata, runs ON-UPLOAD-NEW, and returns."
  (let ((cv (gensym "C")) (pv (gensym "P")) (av (gensym "ADDR")) (kv (gensym "KEY"))
        (fv (gensym "FR")) (hv (gensym "H")) (vfv (gensym "VK")))
    `(block pair-tex-ensure
       (let* ((,cv ,cache) (,pv ,p) (,av ,address) (,kv ,key) (,fv ,frame)
              (,slot-var (pair-texture-find ,cv ,av ,kv)))
         (declare (type pair-cache ,cv) (type present ,pv) (type u64 ,av ,kv) (type u32 ,fv ,slot-var))
         (if (/= ,slot-var #xFFFFFFFF)
             (let ((,img-var (aref (pc-tex-image ,cv) ,slot-var)))
               (declare (type u32 ,img-var) (ignorable ,img-var))
               ,(if check-once
                    `(when (= (pair-texture-check ,cv ,slot-var ,fv) 1)
                       (let ((,hv ,hash-form))
                         (declare (type u64 ,hv))
                         (unless (= ,hv (aref (pc-tex-hash ,cv) ,slot-var))
                           (setf (aref (pc-tex-hash ,cv) ,slot-var) ,hv)
                           ,on-upload-hit)))
                    `(let ((,hv ,hash-form))
                       (declare (type u64 ,hv))
                       (setf (aref (pc-tex-checked ,cv) ,slot-var) ,fv)
                       (unless (= ,hv (aref (pc-tex-hash ,cv) ,slot-var))
                         (setf (aref (pc-tex-hash ,cv) ,slot-var) ,hv)
                         ,on-upload-hit)))
               ,@(when on-hit `(,on-hit))
               ,(if return-slot `(+ ,slot-var 1) img-var))
             (progn
               ,@miss-setup
               (setq ,slot-var (pair-texture-new ,cv ,pv ,fv))
               (when (= ,slot-var #xFFFFFFFF) (return-from pair-tex-ensure 0))
               (let* ((,vfv ,vkfmt)
                      (,img-var (host-vkp-texture ,w ,h ,d ,layers ,levels ,vfv ,flags)))
                 (declare (type u32 ,vfv ,img-var))
                 (setf (aref (pc-tex-address ,cv) ,slot-var) ,av (aref (pc-tex-key ,cv) ,slot-var) ,kv
                       (aref (pc-tex-image ,cv) ,slot-var) ,img-var (aref (pc-tex-vkformat ,cv) ,slot-var) ,vfv
                       (aref (pc-tex-checked ,cv) ,slot-var) ,fv (aref (pc-tex-hash ,cv) ,slot-var) ,hash-form)
                 (when (= ,img-var 0)
                   (setf (aref (pc-tex-address ,cv) ,slot-var) 0 (aref (pc-tex-key ,cv) ,slot-var) 0)
                   (return-from pair-tex-ensure 0))
                 ,on-upload-new
                 ,(if return-slot `(+ ,slot-var 1) img-var))))))))

;;; ---- depth texels ---------------------------------------------------------------------------------
;;; A depth image's texel as a copy to or from a buffer holds it: 2 bytes for D16, 4 for the
;;; 24-bit formats (the depth in the low 24 bits) and D32_SFLOAT (its float's bits)

(defun pair-depth-texel (vkf)
  "the bytes of a texel of the depth aspect of Vulkan format VKF in a copy to or from a buffer"
  (declare (type u32 vkf))
  (if (or (= vkf (vk-value VK_FORMAT_D16_UNORM)) (= vkf (vk-value VK_FORMAT_D16_UNORM_S8_UINT))) 2 4))

(defun pair-depth-float-p (vkf)
  (declare (type u32 vkf))
  (or (= vkf (vk-value VK_FORMAT_D32_SFLOAT)) (= vkf (vk-value VK_FORMAT_D32_SFLOAT_S8_UINT))))

(defun pair-depth-to-bits (vkf texel bits)
  "a depth TEXEL of Vulkan format VKF as an integer depth of BITS (16 or 24) bits"
  (declare (type u32 vkf texel) (type u8 bits))
  (let ((top (- (ash 1 bits) 1)))
    (declare (type u32 top))
    (cond ((pair-depth-float-p vkf)
           (let ((d (min 1.0 (max 0.0 (bits-f32 texel)))))
             (declare (type single-float d))
             (min top (truncate (+ (* d (float top 1.0)) 0.5)))))
          ((= (pair-depth-texel vkf) 2)
           (if (= bits 16) (ldb (byte 16 0) texel) (logior (ash (ldb (byte 16 0) texel) 8) (ldb (byte 8 8) texel))))
          (t (let ((v (ldb (byte 24 0) texel)))
               (if (= bits 24) v (ash v -8)))))))

(defun pair-depth-from-bits (vkf v bits)
  "an integer depth V of BITS (16 or 24) bits as a texel of Vulkan format VKF's depth aspect"
  (declare (type u32 vkf v) (type u8 bits))
  (let* ((top (- (ash 1 bits) 1)) (v (min v top)))
    (declare (type u32 top v))
    (cond ((pair-depth-float-p vkf) (f32-bits (/ (float v 1.0) (float top 1.0))))
          ((= (pair-depth-texel vkf) 2) (if (= bits 16) v (ash v -8)))
          (t (if (= bits 24) v (logior (ash v 8) (ash v -8)))))))

(defun pair-put-depth-texel (at idx tb vkf v bits)
  "encode integer depth V (BITS wide) for Vulkan format VKF and write texel IDX (TB bytes) into upload AT"
  (declare (type u32 at idx tb vkf v) (type u8 bits))
  (let ((d (pair-depth-from-bits vkf v bits)) (o (+ at (* tb idx))))
    (declare (type u32 d o))
    (if (= tb 2) (host-vkp-put16 o d) (host-vkp-put32 o d)))
  nil)

(defun pair-get-depth-texel (idx tb vkf bits)
  "read depth texel IDX (TB bytes) of Vulkan format VKF from the readback buffer as a BITS-wide integer"
  (declare (type u32 idx tb vkf) (type u8 bits))
  (pair-depth-to-bits vkf (host-vkp-get (* tb idx) tb) bits))

(defun pair-ready-mask (c n)
  "bitmask of texture units 0..N-1 in pair-cache C having both a non-zero view and a non-zero sampler"
  (declare (type pair-cache c) (type u32 n))
  (let ((m 0))
    (declare (type u32 m))
    (dotimes (u n m)
      (unless (or (= (aref (pc-views c) u) 0) (= (aref (pc-samplers c) u) 0))
        (setq m (logior m (ash 1 u)))))))

;;; ---- a draw's textures ----------------------------------------------------------------------------

(defun pair-bind-textures (c p mask &optional (color-view 0))
  "set 0's descriptors for the draw (after the pipeline) from the bindings in MASK, and with COLOR-VIEW not 0
   that colour attachment read in place (binding 20) -> 1, or 0 when none could be made"
  (declare (type pair-cache c) (type present p) (type u32 mask) (type u64 color-view))
  (let ((m mask) (ok 1))
    (declare (type u32 m ok))
    (dotimes (u 20)
      (when (or (= (aref (pc-views c) u) 0) (= (aref (pc-samplers c) u) 0))
        (setq m (logand m (lognot (ash 1 u))))))
    (unless (and (= m 0) (= color-view 0))
      (let ((writes (vk-texture-writes *present-arena* m (pc-views c) (pc-samplers c) (pc-layouts c) color-view)))
        (declare (type u64 writes))
        (setq ok (if (= writes 0)
                     0
                     (vk-emit-descriptors *present-arena* (pr-cb p) (pr-layout p) (pr-device p) (host-vkp-texture-pool)
                                          (host-vkp-texture-set-layout)
                                          (+ (logcount m) (if (= color-view 0) 0 1)) writes))))
      (vka-reset *present-arena*))
    ok))

(defun pair-dispatch-compute (c p pipe data mask nunits nsto sto-image sto-target sto-view gx gy gz)
  "transition NSTO storage images to GENERAL, emit set-0 descriptor writes for sampled units of MASK
   (0..NUNITS-1) plus storage images, dispatch compute PIPE at DATA over GX x GY x GZ, and restore storage
   image layouts -> 1 on dispatch, 0 if descriptor arena overflowed"
  (declare (type pair-cache c) (type present p) (type u64 pipe) (type u32 data mask nunits nsto gx gy gz)
           (type (simple-array u32 (4)) sto-image sto-target) (type (simple-array u64 (4)) sto-view))
  (let ((m mask))
    (declare (type u32 m))
    (dotimes (u nunits)
      (when (or (= (aref (pc-views c) u) 0) (= (aref (pc-samplers c) u) 0))
        (setq m (logand m (lognot (ash 1 u))))))
    (let* ((nw (+ (logcount m) nsto))
           (writes (if (= nw 0) 0
                       (present-vk-compute-writes m nunits (pc-samplers c) (pc-views c) (pc-layouts c)
                                                  nsto sto-view))))
      (declare (type u32 nw) (type u64 writes))
      (when (and (/= nw 0) (= writes 0))
        (vka-reset *present-arena*)
        (return-from pair-dispatch-compute 0))
      (dotimes (k nsto)
        (host-vkp-image-use (aref sto-image k) 4)
        (when (= (aref sto-target k) 1) (setf (aref (pr-sampled p) (aref sto-image k)) 0)))
      (host-vkp-compute-dispatch pipe data nw writes gx gy gz)
      (vka-reset *present-arena*)
      (dotimes (k nsto)
        (host-vkp-image-use (aref sto-image k) (if (= (aref sto-target k) 1) 0 1)))
      1)))

(defun pair-storage-image-view (c p image vk)
  "validate IMAGE/VK as a Vulkan storage image and return its 2D identity color VkImageView, or 0"
  (declare (type pair-cache c) (type present p) (type u32 image vk))
  (if (or (= image 0) (= (present-vk-storage-format vk) 0) (not (logbitp 5 (host-vkp-format-features vk))))
      0
      (pair-view-of c p image vk (vk-value VK_IMAGE_VIEW_TYPE_2D) #x06050403
                    (vk-value VK_IMAGE_ASPECT_COLOR_BIT) 1 1)))

(defmacro pair-stage-compute-data (p nbuf buf-addr buf-bytes buf-slot table tn buf-off base-words)
  "Stage a compute stage's uniform/descriptor TABLE (TN words) and NBUF guest buffers into P's upload buffer
   at a 256-byte boundary starting after BASE-WORDS dwords, recording each buffer's byte offset in BUF-OFF
   and TABLE[BUF-SLOT] -> upload offset + 1, or 0 when there is no room."
  (let ((pv (gensym "P")) (at (gensym "AT")) (next (gensym "NEXT")) (b (gensym "B"))
        (bytes (gensym "BYTES")) (i (gensym "I")))
    `(block pair-stage-cs
       (let* ((,pv ,p) (,at (logand (+ (pr-upload ,pv) 255) (lognot 255))) (,next (* 4 ,base-words)))
         (declare (type present ,pv) (type u32 ,at ,next))
         (dotimes (,b ,nbuf)
           (let ((,bytes (logand (+ (aref ,buf-bytes ,b) 3) (lognot 3))))
             (declare (type u32 ,bytes))
             (when (or (> (+ ,next ,bytes) (* 16 1024 1024)) (> (+ ,at ,next ,bytes) (pr-upload-size ,pv)))
               (return-from pair-stage-cs 0))
             (host-vkp-put-guest (+ ,at ,next) (wrap 32 (aref ,buf-addr ,b)) ,bytes 0)
             (setf (aref ,table (aref ,buf-slot ,b)) ,next (aref ,buf-off ,b) ,next)
             (setq ,next (logand (+ ,next ,bytes 15) (lognot 15)))))
         (when (> (+ ,at ,next) (pr-upload-size ,pv)) (return-from pair-stage-cs 0))
         (dotimes (,i ,tn)
           (host-vkp-put32 (+ ,at (* 4 ,i)) (aref ,table ,i)))
         (setf (pr-upload ,pv) (+ ,at ,next))
         (+ ,at 1)))))
