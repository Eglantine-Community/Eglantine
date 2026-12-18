;;;; pm4vktx.lisp - the PS4's textures: a draw's T#/S# pairs as Vulkan images, views and samplers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The images a draw's programs sample (the walk's T#/S# pairs, src/isel/amdspvt.lisp) are derived
;;;; into texture and sampler units of the abstract state (isa.pm4:gcn-derive-image: the fragment
;;;; stage's k-th image unit k, the vertex stage's 16 + k), then each unit becomes a view and a
;;;; sampler pushed as set 0 binding u, as the RSX's units are (src/isel/rsxvktx.lisp, whose cache
;;;; this one follows):
;;;;
;;;;   images    guest texture -> image, keyed by address and the shape (format, size, pitch, tile
;;;;             mode); checked against guest memory once per frame when used (a hash of its bytes:
;;;;             all of them up to 64 KiB, else 256 bytes of every 4 KiB) and uploaded again when it
;;;;             differs. A unit whose address is a colour target's samples the target's image
;;;;             (render to texture).
;;;;   upload    level 0: each block read where the tile mode puts it (isa.pm4:tile-offset, addrlib's
;;;;             layouts: the detiling), rows at once when linear; converted by the format's plan
;;;;             (src/isa/vk/format.lisp: copied, or repacked by code generated per format)
;;;;   views     per image, format and component mapping (the T#'s DST_SEL through the plan's
;;;;             mapping; the _SRGB sibling for an sRGB number format)
;;;;   samplers  per S# (and depth compare)

(in-package :pm4vk)

(defmacro ps4-textures () 256)

(defstruct (ps4-texcache (:conc-name ptc-))
  (address (make-array 256 :element-type 'u64 :initial-element 0) :type (simple-array u64 (256)))
  (key (make-array 256 :element-type 'u64 :initial-element 0) :type (simple-array u64 (256)))
  (hash (make-array 256 :element-type 'u64 :initial-element 0) :type (simple-array u64 (256)))
  (image (make-array 256 :element-type 'u32 :initial-element 0) :type (simple-array u32 (256)))
  (vkformat (make-array 256 :element-type 'u32 :initial-element 0) :type (simple-array u32 (256)))
  (checked (make-array 256 :element-type 'u32 :initial-element 0) :type (simple-array u32 (256)))
  (count 0 :type u32) (next 0 :type u32)
  (uploads 0 :type u32) (hits 0 :type u32) (rtt 0 :type u32) (full 0 :type u32) (failed 0 :type u32))

(declaim (type ps4-texcache *ps4-tc*))
(defparameter *ps4-tc* (make-ps4-texcache))

(defun ps4-textures-reset ()
  (let ((c *ps4-tc*))
    (setf (ptc-count c) 0 (ptc-next c) 0 (ptc-uploads c) 0 (ptc-hits c) 0 (ptc-rtt c) 0 (ptc-full c) 0
          (ptc-failed c) 0))
  nil)

;;; ---- images ----------------------------------------------------------------------------------------

(defun ps4-texture-key (g u)
  (declare (type gfx g) (type u8 u))
  (present-mix (present-mix (present-mix #xCBF29CE484222325 (gfx-ref g texture u format))
                            (logior (gfx-ref g texture u width) (ash (gfx-ref g texture u height) 16)
                                    (ash (gfx-ref g texture u depth) 32)))
               (logior (gfx-ref g texture u pitch) (ash (gfx-ref g texture u tile-mode) 16)
                       (ash (gfx-ref g texture u layout) 24))))

(defun ps4-texture-geometry (g u)
  "the level's blocks across (the pitch, aligned for its tile mode) x down -> blocks across in the
   low 32 bits, rows in the high"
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

(defun ps4-texture-bytes (g u)
  (declare (type gfx g) (type u8 u))
  (let ((geo (ps4-texture-geometry g u)))
    (* (ldb (byte 32 0) geo) (ldb (byte 32 32) geo) (gfx-ref g texture u depth)
       (gcn-format-bytes (gfx-ref g texture u format)))))

;; one block converted by a repack plan: the guest's words little-endian
(defmacro ps4-guest-word (bytes offset)
  `(mem-read ,(* 8 bytes) (+ src ,offset) :le))
(defmacro ps4-host-word (bytes offset value)
  `(,(ecase bytes (1 'host-vkp-put8) (2 'host-vkp-put16) (4 'host-vkp-put32)) (+ dst ,offset) ,value))

(defun ps4-convert (code src dst n gbytes hbytes)
  "N blocks of format CODE from guest SRC (GBYTES apart) to upload DST (HBYTES apart)"
  (declare (type u32 code src dst n gbytes hbytes))
  (if (= (vk-format-transform code :texture) 1)
      (dotimes (k n)
        (let ((src (wrap 32 (+ src (* k gbytes)))) (dst (+ dst (* k hbytes))))
          (declare (type u32 src dst) (ignorable src dst))
          (vk-repack code :texture ps4-guest-word ps4-host-word)))
      (host-vkp-put-guest dst src (* n gbytes) 0))
  nil)

(defun ps4-upload (p g u image)
  "level 0 of unit U's texture into IMAGE, detiled -> 0, 1 when the upload buffer is full"
  (declare (type present p) (type gfx g) (type u8 u) (type u32 image))
  (let* ((code (gfx-ref g texture u format)) (side (gcn-format-block-side code))
         (gbytes (gcn-format-bytes code)) (hbytes (vk-format-host-bytes code :texture))
         (w (gfx-ref g texture u width)) (h (gfx-ref g texture u height)) (d (gfx-ref g texture u depth))
         (wb (floor (+ w side -1) side)) (hb (floor (+ h side -1) side))
         (geo (ps4-texture-geometry g u)) (pitch (ldb (byte 32 0) geo)) (rows (ldb (byte 32 32) geo))
         (mode (gfx-ref g texture u tile-mode)) (tiled (= (gfx-ref g texture u layout) (gfx-code texture-layout amd-tiled)))
         (base (wrap 32 (gfx-ref g texture u address)))
         (at (present-align p)) (size (* wb hb d hbytes)))
    (declare (type u32 code side gbytes hbytes w h d wb hb pitch rows mode base at size))
    (when (> (+ at size) (pr-upload-size p)) (return-from ps4-upload 1))
    (dotimes (z d)
      (let ((slice (wrap 32 (+ base (* z pitch rows gbytes)))))     ; thick modes: TODO
        (dotimes (y hb)
          (let ((row (+ at (* hbytes wb (+ y (* hb z))))))
            (if tiled
                (dotimes (x wb)
                  (ps4-convert code (wrap 32 (+ slice (tile-offset mode (* 8 gbytes) x y pitch rows)))
                               (+ row (* x hbytes)) 1 gbytes hbytes))
                (ps4-convert code (wrap 32 (+ slice (* y pitch gbytes))) row wb gbytes hbytes))))))
    (setf (pr-upload p) (+ at size))
    (host-vkp-texture-copy image 0 0 w h d at)
    (host-vkp-image-use image 1)
    (setf (ptc-uploads *ps4-tc*) (+ (ptc-uploads *ps4-tc*) 1))
    0))

(defun ps4-texture-image (p g u)
  "unit U's image, uploaded when new or changed -> its cache entry + 1, 0 when it cannot be made"
  (declare (type present p) (type gfx g) (type u8 u))
  (let* ((c *ps4-tc*) (address (gfx-ref g texture u address)) (key (ps4-texture-key g u))
         (frame (+ (pr-frames p) 1)) (bytes (ps4-texture-bytes g u)) (slot #xFFFFFFFF))
    (declare (type u32 slot))
    (dotimes (i (ptc-count c))
      (when (and (= (aref (ptc-address c) i) address) (= (aref (ptc-key c) i) key))
        (setq slot i)
        (return)))
    (if (/= slot #xFFFFFFFF)
        (progn
          (unless (= (aref (ptc-checked c) slot) frame)
            (setf (aref (ptc-checked c) slot) frame)
            (let ((hash (present-vk-mem-hash (wrap 32 address) bytes)))
              (unless (= hash (aref (ptc-hash c) slot))
                (setf (aref (ptc-hash c) slot) hash)
                (present-end-pass p)
                (unless (= (ps4-upload p g u (aref (ptc-image c) slot)) 0)
                  (setf (aref (ptc-hash c) slot) 0 (ptc-full c) (+ (ptc-full c) 1))))))
          (setf (ptc-hits c) (+ (ptc-hits c) 1))
          (+ slot 1))
        (let* ((code (gfx-ref g texture u format)) (vk (vk-format-of code :texture))
               (flags (logior (if (= (gfx-ref g texture u kind) (gfx-code texture-kind d3)) 2 0)
                              (if (= (vk-srgb-format vk) 0) 0 4))))
          (when (= vk 0) (return-from ps4-texture-image 0))
          (if (< (ptc-count c) (ps4-textures))
              (setq slot (ptc-count c))
              (dotimes (k (ps4-textures))
                (let ((i (mod (+ (ptc-next c) k) (ps4-textures))))
                  (unless (= (aref (ptc-checked c) i) frame) (setq slot i) (return)))))
          (when (= slot #xFFFFFFFF) (return-from ps4-texture-image 0))
          (when (= slot (ptc-count c)) (setf (ptc-count c) (+ (ptc-count c) 1)))
          (setf (ptc-next c) (mod (+ slot 1) (ps4-textures)))
          (unless (= (aref (ptc-image c) slot) 0)
            (pair-forget-views *ps4-pc* p (aref (ptc-image c) slot))
            (host-vkp-image-free (aref (ptc-image c) slot)))
          (let ((image (host-vkp-texture (gfx-ref g texture u width) (gfx-ref g texture u height)
                                         (gfx-ref g texture u depth) 1 1 vk flags)))
            (setf (aref (ptc-address c) slot) address (aref (ptc-key c) slot) key (aref (ptc-image c) slot) image
                  (aref (ptc-vkformat c) slot) vk (aref (ptc-checked c) slot) frame
                  (aref (ptc-hash c) slot) (present-vk-mem-hash (wrap 32 address) bytes))
            (when (= image 0)
              (setf (aref (ptc-address c) slot) 0 (aref (ptc-key c) slot) 0)
              (return-from ps4-texture-image 0))
            (present-end-pass p)
            (unless (= (ps4-upload p g u image) 0)
              (setf (aref (ptc-hash c) slot) 0 (ptc-full c) (+ (ptc-full c) 1)))
            (+ slot 1))))))

;;; ---- views, samplers -------------------------------------------------------------------------------

(defun ps4-depth-swizzle (w)
  "a mapping word W with every channel selected (R G B A) reading R: a depth view's one channel"
  (declare (type u32 w))
  (let ((r 0))
    (declare (type u32 r))
    (dotimes (o 4)
      (let ((v (ldb (byte 8 (* 8 o)) w)))
        (setq r (logior r (ash (if (>= v (gfx-code component-swizzle r)) (gfx-code component-swizzle r) v) (* 8 o))))))
    r))

(defun ps4-prepare-unit (p g u key)
  "unit U's view, sampler and layout for this draw (uploads end the rendering)"
  (declare (type present p) (type gfx g) (type u8 u) (type u64 key))
  (let* ((c *ps4-tc*) (pc *ps4-pc*) (read-only (vk-value VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL))
         (target (if (= (gfx-ref g texture u enable) 1) (present-target-at p (gfx-ref g texture u address)) 0)))
    (setf (aref (pc-layouts pc) u) read-only)
    (cond ((= (gfx-ref g texture u enable) 0)
           (setf (ptc-failed c) (+ (ptc-failed c) 1) (aref (pc-views pc) u) (pair-dummy pc p 0)))
          ((/= target 0)
           ;; render to texture: the target's image, whatever guest memory holds. A depth buffer sampled
           ;; (its Z surface's address in the T#): its depth aspect, every channel the T# selects reading
           ;; the depth, in DEPTH_STENCIL_READ_ONLY_OPTIMAL (as rsxvktx.lisp's depth units)
           (let* ((image (aref (pr-target-image p) (- target 1)))
                  (vk (present-surface-vk-format (aref (pr-target-format p) (- target 1))))
                  (depth (vk-depth-format-p vk)))
             (when (= (aref (pr-sampled p) image) 0)
               (present-end-pass p)
               (host-vkp-image-use image 1)
               (setf (aref (pr-sampled p) image) 1))
             (setf (ptc-rtt c) (+ (ptc-rtt c) 1)
                   (aref (pc-views pc) u) (pair-view-of pc p image vk (vk-value VK_IMAGE_VIEW_TYPE_2D)
                                                        (if depth (ps4-depth-swizzle (present-vk-tex-swizzle 0 g u 1))
                                                            (present-vk-tex-swizzle 0 g u 1))
                                                        (if depth (vk-value VK_IMAGE_ASPECT_DEPTH_BIT)
                                                            (vk-value VK_IMAGE_ASPECT_COLOR_BIT))
                                                        1 1))
             (when depth
               (setf (aref (pc-layouts pc) u) (vk-value VK_IMAGE_LAYOUT_DEPTH_STENCIL_READ_ONLY_OPTIMAL)))))
          (t
           (let ((entry (ps4-texture-image p g u)))
             (if (= entry 0)
                 (setf (ptc-failed c) (+ (ptc-failed c) 1) (aref (pc-views pc) u) (pair-dummy pc p 0))
                 (let* ((code (gfx-ref g texture u format)) (vk (aref (ptc-vkformat c) (- entry 1)))
                        (srgb (and (= (gfx-ref g texture u srgb) 7) (/= (vk-srgb-format vk) 0))))
                   (setf (aref (pc-views pc) u)
                         (pair-view-of pc p (aref (ptc-image c) (- entry 1)) (if srgb (vk-srgb-format vk) vk)
                                       (if (= (gfx-ref g texture u kind) (gfx-code texture-kind d3))
                                           (vk-value VK_IMAGE_VIEW_TYPE_3D) (vk-value VK_IMAGE_VIEW_TYPE_2D))
                                       (present-vk-tex-swizzle code g u 0) (vk-value VK_IMAGE_ASPECT_COLOR_BIT) 1 1)))))))
    (setf (aref (pc-samplers pc) u) (pair-sampler-key pc p g u key))
    nil))

(defun ps4-prepare-textures (p g w first)
  "the walk W's images as units FIRST.. of G, prepared (before the rendering) -> the mask of units"
  (declare (type present p) (type gfx g) (type isel:gcn-walk w) (type u8 first))
  (let ((mask 0) (img (isel:gw-img w)))
    (declare (type u32 mask))
    (dotimes (k (min (isel:gw-nimg w) (if (= first 0) 16 4)))
      (let ((u (+ first k)) (key #xCBF29CE484222325))
        (declare (type u8 u) (type u64 key))
        (gcn-derive-image g u img (* 12 k) (aref (isel:gw-img-shadow w) k))
        (dotimes (i 4) (setq key (present-mix key (aref img (+ (* 12 k) 8 i)))))
        (setq key (present-mix key (aref (isel:gw-img-shadow w) k)))
        (ps4-prepare-unit p g u key)
        (setq mask (logior mask (ash 1 u)))))
    mask))
