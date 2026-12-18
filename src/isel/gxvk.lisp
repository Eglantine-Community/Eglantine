;;;; gxvk.lisp - the pair GX -> Vulkan: the GameCube's triangles through the presenter, the EFB a Vulkan image.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; GX (src/isa/gx) transforms the vertices on the CPU, as its reference
;;;; rasterizer does, and hands each triangle to its host (GX-HOST-TRIANGLE,
;;;; bound here by src/sys/gc/gpuvk.lisp); the registers are derived into the
;;;; abstract graphics state (ISA.GX:GX-DERIVE). What only GX needs on
;;;; Vulkan is here. Package GXVK. The binding contract with the shaders is
;;;; in src/present/envgx.lisp's header (envshade's GX mode, in integers).
;;;;
;;;;   batch      triangles are kept until a register changes (GX-HOST-FLUSH),
;;;;              a copy or the CPU reads the EFB, or the batch is full; then
;;;;              drawn in one draw. A vertex is 44 floats: the clip position
;;;;              (the reference's screen position over the EFB's 640 x 528,
;;;;              depth over 2^24 - 1, times w), colour 0 and 1 (each channel
;;;;              / 255), texture coordinates 0-7 (s t q 0)
;;;;   targets    the EFB's colour, an RGBA8 image of 640 x 528 (gx-efb-rgba8),
;;;;              and its depth (gx-efb-z24), the presenter's targets at keys no
;;;;              guest address has; the viewport the whole EFB, depth 0 to 1
;;;;   fragments  the TEV in integers (PRESENT-GX-MODULE), one module per
;;;;              state (PRESENT-GX-KEY), cached
;;;;   textures   texture maps 0-7 decoded on the CPU (ISA.GX:TEX-TEXEL, every
;;;;              format, TLUTs) into RGBA8 images, image row r = texture row
;;;;              r; cached by address, format, size and TLUT, checked by a
;;;;              hash of their bytes once a frame; the base level only. The
;;;;              modules, samplers, views and textures are kept in the
;;;;              presenter's PAIR-CACHE (src/present/paircache.lisp), as the
;;;;              PICA's pair keeps its own
;;;;   copies     a copy is drawn on the GPU and kept there (PRESENT-GX-COPY):
;;;;              a draw over its texels (src/present/envgx.lisp's copy shader)
;;;;              into two images of its size, the filtered colours and what a
;;;;              texture of its own format samples (a display copy: the
;;;;              colours the VI shows), its clear a clear of the EFB's images.
;;;;              Memory behind it keeps what it held: the pages it covers are
;;;;              counted (ISA.GX:FL-HOST-PAGES), and any access there that
;;;;              overlaps it, the CPU's, a DMA's, GX's own reads, has it
;;;;              written back first (PRESENT-GX-WRITE-BACK: the filtered
;;;;              colours read back and stored as src/isa/gx/copy.lisp stores
;;;;              them) and forgotten. A texture of the copy's format, size and
;;;;              address samples its image; a VI whose picture is the display
;;;;              copy's lines shows its image (PRESENT-GX-XFB-IMAGE). A copy
;;;;              again to the same place in the same shape draws into the same
;;;;              images; one that overlaps another has the other written back
;;;;              first. At most 32 are kept (the oldest written back for a new
;;;;              one). Made on the CPU's side instead, counted by reason: a
;;;;              depth copy (its depth read back), a format copy.lisp does not
;;;;              describe, a copy past MEM1, one the GPU could not draw
;;;;   coherence  the EFB is the GPU's: before the CPU's side reads it (a copy
;;;;              made there, the CPU's read: GX-HOST-SYNC, GX-HOST-SYNC-DEPTH)
;;;;              its colour or depth is read back into the reference's
;;;;              (FL-COLOR, FL-DEPTH), and what that side changes (such a
;;;;              copy's clear, the CPU's write: GX-HOST-CLEAR, GX-HOST-POKED) is
;;;;              loaded back before the next draw
;;;;   check      with --raster-check N the reference rasterizer draws beside
;;;;              the GPU and owns memory (every copy is made on its side), and
;;;;              every N-th sync after a draw compares the GPU's EFB with its
;;;;              EFB, then carries on from the reference's pixels (GV-CHECK)

(defpackage :gxvk
  (:use :cl :core :isa.vk :present)
  (:export #:present-gx-triangle #:present-gx-flush #:present-gx-sync #:present-gx-clear #:gx-vk-say-status
           #:present-gx-copy #:present-gx-write-back #:present-gx-write-back-all #:present-gx-forget-all
           #:present-gx-sync-depth #:present-gx-poked #:present-gx-xfb-image
           #:*gv-draws* #:*gv-skips* #:*gv-syncs* #:*gv-loads* #:*gv-check-every* #:*gv-checks* #:*gv-differ*
           #:*gv-kept* #:*gv-writebacks* #:*gv-xfb-shown*))

(in-package :gxvk)

(defconstant +gv-floats+ 44)              ; a vertex
(defconstant +gv-batch+ 12288)            ; vertices a batch holds
(defconstant +gv-efb+ #xF0000000)         ; the EFB's colour image's key: no guest address
(defconstant +gv-zbuf+ #xF1000000)        ; its depth's
(defconstant +gv-color-code+ #x18100)     ; gx-efb-rgba8 (src/isa/gx/state.lisp)
(defconstant +gv-depth-code+ #x18200)     ; gx-efb-z24
(defconstant +gv-rgba8+ 37)               ; VK_FORMAT_R8G8B8A8_UNORM

(declaim (type u32 *gv-draws* *gv-skips* *gv-why* *gv-syncs* *gv-loads* *gv-pending* *gv-dirty* *gv-cpu-newer*
               *gv-count* *gv-vs* *gv-tex-decoded* *gv-check-every* *gv-sync-number* *gv-checks* *gv-zdirty*
               *gv-zcpu-newer* *gv-zsyncs* *gv-zloads*)
         (type u64 *gv-differ*)
         (type (simple-array u32 (9)) *gv-why-count*)
         (type (simple-array single-float (540672)) *gv-batch*)
         (type pair-cache *gv-cache*))

(defparameter *gv-draws* 0)
(defparameter *gv-skips* 0)
(defparameter *gv-why* 0)                 ; the last skip's reason: 1 modules, 2 data, 3 vertices, 4 pass,
                                          ; 5 pipeline, 6 the EFB's images, 7 textures, 8 descriptors
(defparameter *gv-why-count* (make-array 9 :element-type 'u32 :initial-element 0))
(defparameter *gv-syncs* 0)               ; EFB colour read back
(defparameter *gv-loads* 0)               ; EFB colour loaded from the CPU's side
(defparameter *gv-pending* 0)             ; 1: draws recorded since the last flush
(defparameter *gv-dirty* 0)               ; 1: the EFB drawn since it was last read back
(defparameter *gv-cpu-newer* 1)           ; 1: the CPU's side is newer (load it before the next draw)
(defparameter *gv-count* 0)               ; vertices in the batch
(defparameter *gv-batch* (make-array 540672 :element-type 'single-float :initial-element 0.0))
(defparameter *gv-vs* 0)                  ; the vertex shader's module: its slot + 1
;; the modules (by PRESENT-GX-KEY), samplers, views and decoded textures (src/present/paircache.lisp)
(defparameter *gv-cache* (make-pair-cache))
(defparameter *gv-tex-decoded* 0)
;; --raster-check: every N-th sync compared (0 never); the syncs so far; the compares and the pixels that differed
(defparameter *gv-check-every* 0)
(defparameter *gv-sync-number* 0)
(defparameter *gv-checks* 0)
(defparameter *gv-differ* 0)
(defparameter *gv-zdirty* 0)              ; 1: the EFB's depth drawn since it was last read back
(defparameter *gv-zcpu-newer* 1)          ; 1: the CPU's side of the depth is newer (load it before the next draw)
(defparameter *gv-zsyncs* 0)              ; EFB depth read back
(defparameter *gv-zloads* 0)              ; EFB depth loaded from the CPU's side

;;; the copies kept on the GPU: their place, shape, the copy's control word, the shader's mode (envgx.lisp),
;;; their images; the bytes from DEST they cover; a copy number, the oldest replaced first
(defconstant +gv-keep+ 32)
(defconstant +gv-copy-key+ #x100000000)   ; a kept copy's filtered colours' image: this + its address
(defconstant +gv-shown-key+ #x200000000)  ; its sampled (or shown) colours' image
(declaim (type (simple-array u32 (32)) *gk-dest* *gk-span* *gk-ctl* *gk-stride* *gk-w* *gk-h* *gk-mode* *gk-cimg*
               *gk-simg* *gk-age*)
         (type (simple-array u8 (32)) *gk-used*)
         (type u32 *gv-kept* *gv-copy-number* *gv-writebacks* *gv-xfb-shown* *gv-reused* *gv-lost*)
         (type (simple-array u32 (6)) *gv-cpu-copies*)
         (type gfx *gv-copy-gfx* *gv-copy-pass*))
(defparameter *gk-dest* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-span* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-ctl* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-stride* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-w* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-h* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-mode* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-cimg* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-simg* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-age* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gk-used* (make-array 32 :element-type 'u8 :initial-element 0))
(defparameter *gv-kept* 0)                ; copies drawn on the GPU and kept there
(defparameter *gv-copy-number* 0)
(defparameter *gv-writebacks* 0)          ; kept copies written back to memory
(defparameter *gv-reused* 0)              ; copies drawn into the images of one of the same place and shape
(defparameter *gv-xfb-shown* 0)           ; pictures shown from a kept display copy's image
(defparameter *gv-lost* 0)                ; kept copies whose images could not be read back
;; copies made on the CPU's side, by reason: 0 the check (the reference owns memory), 1 a depth copy,
;; 2 a format not described, 3 past MEM1, 4 the GPU's EFB images, 5 the copy's draw
(defparameter *gv-cpu-copies* (make-array 6 :element-type 'u32 :initial-element 0))
(defparameter *gv-copy-gfx* (make-gfx))   ; a copy's pipeline
(defparameter *gv-copy-pass* (make-gfx))  ; a copy's targets

(defun gv-skip (p why)
  (declare (type present p) (type u32 why))
  (setq *gv-skips* (+ *gv-skips* 1) *gv-why* why)
  (when (< why 9) (setf (aref *gv-why-count* why) (+ (aref *gv-why-count* why) 1)))
  (present-skip p 0)
  nil)

(defun present-gpu-open (p)
  (declare (type present p) (ignorable p))
  (pair-cache-open *gv-cache*)
  (dotimes (i +gv-keep+) (setf (aref *gk-used* i) 0))
  (setq *gv-vs* 0 *gv-pending* 0 *gv-dirty* 0 *gv-cpu-newer* 1 *gv-zdirty* 0 *gv-zcpu-newer* 1 *gv-count* 0)
  nil)

;; the kept copies go with the presenter's images, unwritten: the run's end closes it after its last
;; read of memory (--peek); the pages they leave counted are cleared at their next touch
;; (PRESENT-GX-WRITE-BACK)
(defun present-gpu-close (p)
  (declare (type present p))
  (dotimes (i +gv-keep+) (setf (aref *gk-used* i) 0))
  (pair-cache-close *gv-cache* p)
  (setq *gv-vs* 0)
  nil)

;;; ---- the batch ----------------------------------------------------------------------------------

(defun gv-put-vertex (g slot)
  "vertex SLOT of the reference's primitive into the batch (the header's layout)"
  (declare (type isa.gx:flipper g) (type (unsigned-byte 2) slot))
  (let* ((at (* +gv-floats+ *gv-count*)) (b *gv-batch*)
         (w (aref (isa.gx:fl-vw g) slot))
         (c0 (aref (isa.gx:fl-vc0 g) slot)) (c1 (aref (isa.gx:fl-vc1 g) slot)) (vt (isa.gx:fl-vt g)))
    (declare (type u32 at c0 c1) (type single-float w))
    (setf (aref b at) (* w (- (/ (* 2.0 (aref (isa.gx:fl-vx g) slot)) 640.0) 1.0))
          (aref b (+ at 1)) (* w (- (/ (* 2.0 (aref (isa.gx:fl-vy g) slot)) 528.0) 1.0))
          (aref b (+ at 2)) (* w (/ (aref (isa.gx:fl-vz g) slot) 16777215.0))
          (aref b (+ at 3)) w)
    (dotimes (i 4)
      (setf (aref b (+ at 4 i)) (/ (float (ldb (byte 8 (- 24 (* 8 i))) c0) 1.0) 255.0)
            (aref b (+ at 8 i)) (/ (float (ldb (byte 8 (- 24 (* 8 i))) c1) 1.0) 255.0)))
    (dotimes (n 8)
      (setf (aref b (+ at 12 (* 4 n))) (aref vt (+ (* 24 slot) (* 3 n)))
            (aref b (+ at 13 (* 4 n))) (aref vt (+ (* 24 slot) (* 3 n) 1))
            (aref b (+ at 14 (* 4 n))) (aref vt (+ (* 24 slot) (* 3 n) 2))
            (aref b (+ at 15 (* 4 n))) 0.0))
    (setq *gv-count* (+ *gv-count* 1)))
  nil)

;;; ---- kept copies as textures ----------------------------------------------------------------------

(defun gv-copy-format (mode)
  "the texture format a kept texture copy of MODE (envgx.lisp's copy mode) is sampled as: its texels' own"
  (declare (type u32 mode))
  (let ((fmt (ldb (byte 4 0) mode)))
    (declare (type (unsigned-byte 4) fmt))
    (if (logbitp 4 mode) fmt (case fmt ((1 7 8 9 10) 1) (t fmt)))))

(defun gv-texture-units (fmt w)
  "a texture of GX format FMT, W texels wide: its rows of tiles in 32-byte units"
  (declare (type (unsigned-byte 4) fmt) (type u32 w))
  (case fmt
    ((0 1 2 8 9 14) (ash (+ w 7) -3))
    (6 (* 2 (ash (+ w 3) -2)))
    (t (ash (+ w 3) -2))))

(defun gv-kept-texture (p g map)
  "texture map MAP's kept copy, one of its format, size, address and rows -> its sampled image (made
   ready to sample), or 0"
  (declare (type present p) (type isa.gx:flipper g) (type (unsigned-byte 3) map))
  (let* ((hi (if (>= map 4) #x20 0)) (m (logand map 3)) (bp (isa.gx:fl-bp g))
         (img0 (aref bp (+ #x88 hi m))) (address (ash (ldb (byte 24 0) (aref bp (+ #x94 hi m))) 5))
         (w (+ (ldb (byte 10 0) img0) 1)) (h (+ (ldb (byte 10 10) img0) 1)) (fmt (ldb (byte 4 20) img0)))
    (declare (type u32 img0 address w h) (type (unsigned-byte 4) fmt))
    (dotimes (i +gv-keep+ 0)
      (when (and (= (aref *gk-used* i) 1) (= (aref *gk-dest* i) address) (not (logbitp 6 (aref *gk-mode* i)))
                 (= (gv-copy-format (aref *gk-mode* i)) fmt) (= (aref *gk-w* i) w) (= (aref *gk-h* i) h)
                 (= (aref *gk-stride* i) (gv-texture-units fmt w)))
        (let ((image (aref *gk-simg* i)))
          (declare (type u32 image))
          (present-sample-image p image)
          (return image))))))

;;; ---- modules, textures, samplers ------------------------------------------------------------------

(define-pair-module gv-module *gv-cache* present-gx-module g (present-gx-key g) "gxvk")

(defun gv-texture-bytes (fmt w h)
  "the bytes of a texture of GX format FMT, W x H, in whole tiles"
  (declare (type (unsigned-byte 4) fmt) (type u32 w h))
  (case fmt
    ((0 8 14) (* 32 (ash (+ w 7) -3) (ash (+ h 7) -3)))
    ((1 2 9) (* 32 (ash (+ w 7) -3) (ash (+ h 3) -2)))
    (6 (* 64 (ash (+ w 3) -2) (ash (+ h 3) -2)))
    (t (* 32 (ash (+ w 3) -2) (ash (+ h 3) -2)))))

(defun gv-hash (g address bytes tlut fmt)
  "an FNV-1a hash of a texture's BYTES at ADDRESS and, for an indexed FMT, its TLUT's entries"
  (declare (type isa.gx:flipper g) (type u32 address bytes tlut) (type (unsigned-byte 4) fmt))
  (let ((h #xCBF29CE484222325))
    (declare (type u64 h))
    (dotimes (i bytes)
      (setq h (wrap 64 (* (logxor h (isa.gx:gx-read8 g (+ address i))) #x100000001B3))))
    (when (or (= fmt 8) (= fmt 9) (= fmt 10))
      (dotimes (i (case fmt (8 32) (9 512) (t 2048)))
        (setq h (wrap 64 (* (logxor h (aref (isa.gx:fl-tmem g) (logand (+ (* 512 (ldb (byte 10 0) tlut)) i) #x7FFFF)))
                            #x100000001B3)))))
    h))

(defun gv-swap-rgba (c)
  "swap #xRRGGBBAA <-> little-endian RGBA8 bytes"
  (declare (type u32 c))
  (logior (ldb (byte 8 24) c) (ash (ldb (byte 8 16) c) 8) (ash (ldb (byte 8 8) c) 16) (ash (ldb (byte 8 0) c) 24)))

(defun gv-decode (p g image map)
  "texture map MAP decoded into IMAGE (the base level) -> 1, or 0 with no room"
  (declare (type present p) (type isa.gx:flipper g) (type u32 image) (type (unsigned-byte 3) map))
  (let* ((hi (if (>= map 4) #x20 0)) (m (logand map 3)) (bp (isa.gx:fl-bp g))
         (img0 (aref bp (+ #x88 hi m))) (base (ash (ldb (byte 24 0) (aref bp (+ #x94 hi m))) 5))
         (tlut (aref bp (+ #x98 hi m)))
         (w (+ (ldb (byte 10 0) img0) 1)) (h (+ (ldb (byte 10 10) img0) 1)) (fmt (ldb (byte 4 20) img0)))
    (declare (type u32 img0 base tlut w h) (type (unsigned-byte 4) fmt))
    (if (present-with-image-upload (p at image 0 0 w h (* 4 w h))
          (dotimes (y h)
            (dotimes (x w)
              (host-vkp-put32 (+ at (* 4 (+ x (* y w)))) (gv-swap-rgba (isa.gx:tex-texel g fmt base w x y tlut))))))
        (progn (host-vkp-image-use image 1) (setq *gv-tex-decoded* (wrap 32 (+ *gv-tex-decoded* 1))) 1)
        0)))

(defun gv-texture-image (p g map)
  "texture map MAP's image: a kept copy's of its format, size and address, or decoded when new or changed
   -> the image, 0 when it cannot be made"
  (declare (type present p) (type isa.gx:flipper g) (type (unsigned-byte 3) map))
  (let ((kept (gv-kept-texture p g map)))
    (declare (type u32 kept))
    (unless (= kept 0) (return-from gv-texture-image kept)))
  (let* ((c *gv-cache*) (hi (if (>= map 4) #x20 0)) (m (logand map 3)) (bp (isa.gx:fl-bp g))
         (img0 (aref bp (+ #x88 hi m))) (address (ash (ldb (byte 24 0) (aref bp (+ #x94 hi m))) 5))
         (tlut (aref bp (+ #x98 hi m)))
         (w (+ (ldb (byte 10 0) img0) 1)) (h (+ (ldb (byte 10 10) img0) 1)) (fmt (ldb (byte 4 20) img0))
         (key (logior fmt (ash w 4) (ash h 14) (ash (ldb (byte 12 0) tlut) 24)))
         (bytes (gv-texture-bytes fmt w h)) (frame (+ (pr-frames p) 1)) (slot (pair-texture-find c address key)))
    (declare (type u32 img0 address tlut w h bytes slot) (type (unsigned-byte 4) fmt) (type u64 key))
    (if (/= slot #xFFFFFFFF)
        (progn
          (when (= (pair-texture-check c slot frame) 1)
            (let ((hash (gv-hash g address bytes tlut fmt)))
              (unless (= hash (aref (pc-tex-hash c) slot))
                (setf (aref (pc-tex-hash c) slot) hash)
                (when (= (gv-decode p g (aref (pc-tex-image c) slot) map) 0)
                  (setf (aref (pc-tex-hash c) slot) 0)))))
          (aref (pc-tex-image c) slot))
        (progn
          (setq slot (pair-texture-new c p frame))
          (when (= slot #xFFFFFFFF) (return-from gv-texture-image 0))
          (let ((image (host-vkp-texture w h 1 1 1 +gv-rgba8+ 0)))
            (setf (aref (pc-tex-address c) slot) address (aref (pc-tex-key c) slot) key (aref (pc-tex-image c) slot) image
                  (aref (pc-tex-checked c) slot) frame (aref (pc-tex-hash c) slot) (gv-hash g address bytes tlut fmt))
            (when (or (= image 0) (= (gv-decode p g image map) 0))
              (setf (aref (pc-tex-address c) slot) 0 (aref (pc-tex-key c) slot) 0)
              (return-from gv-texture-image 0))
            image)))))

(defun gv-wrap-mode (w)
  "GX's wrap (0 clamp, 1 repeat, 2 mirror) as the abstract state's address mode"
  (declare (type (unsigned-byte 2) w))
  (case w (1 (gfx-code address-mode repeat)) (2 (gfx-code address-mode mirrored-repeat))
    (t (gfx-code address-mode clamp-to-edge))))

(defun gv-sampler (p g map)
  "texture map MAP's VkSampler (wraps and filters from SETMODE0, the base level), from the cache or made"
  (declare (type present p) (type isa.gx:flipper g) (type (unsigned-byte 3) map))
  (let ((mode0 (aref (isa.gx:fl-bp g) (+ #x80 (if (>= map 4) #x20 0) (logand map 3)))) (gfx (isa.gx:fl-gfx g)))
    (declare (type u32 mode0))
    (setf (gfx-ref gfx sampler 0 address-u) (gv-wrap-mode (ldb (byte 2 0) mode0))
          (gfx-ref gfx sampler 0 address-v) (gv-wrap-mode (ldb (byte 2 2) mode0))
          (gfx-ref gfx sampler 0 address-w) (gfx-code address-mode clamp-to-edge)
          (gfx-ref gfx sampler 0 mag-filter) (if (logbitp 4 mode0) (gfx-code filter linear) (gfx-code filter nearest))
          (gfx-ref gfx sampler 0 min-filter) (if (logbitp 4 mode0) (gfx-code filter linear) (gfx-code filter nearest))
          (gfx-ref gfx sampler 0 mipmap-mode) (gfx-code mipmap-mode none)
          (gfx-ref gfx sampler 0 max-lod) 0.0)
    (pair-sampler *gv-cache* p gfx 0)))

(defun gv-prepare-textures (p g)
  "the eight maps' views and samplers (before the rendering: decoding ends it) -> the mask of bindings"
  (declare (type present p) (type isa.gx:flipper g))
  (let ((used 0) (gfx (isa.gx:fl-gfx g)))
    (declare (type u32 used))
    (dotimes (s (min 16 (gfx-ref gfx tev-stage count)))
      (when (= (gfx-ref gfx tev-stage s texture-enable) 1)
        (setq used (logior used (ash 1 (logand (gfx-ref gfx tev-stage s texture) 7))))))
    (dotimes (u 8)
      (setf (aref (pc-layouts *gv-cache*) u) (vk-value VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL))
      (if (logbitp u used)
          (let ((image (gv-texture-image p g u)))
            (declare (type u32 image))
            (setf (aref (pc-views *gv-cache*) u)
                  (if (= image 0) (pair-dummy *gv-cache* p #xFFFFFFFF) (pair-view *gv-cache* p image 1 0))
                  (aref (pc-samplers *gv-cache*) u) (gv-sampler p g u)))
          (setf (aref (pc-views *gv-cache*) u) (pair-dummy *gv-cache* p #xFFFFFFFF)
                (aref (pc-samplers *gv-cache*) u) (gv-sampler p g u))))
    (let ((mask 0))
      (declare (type u32 mask))
      (dotimes (u 8)
        (unless (or (= (aref (pc-views *gv-cache*) u) 0) (= (aref (pc-samplers *gv-cache*) u) 0)) (setq mask (logior mask (ash 1 u)))))
      mask)))

;;; ---- the draw's data and vertices -----------------------------------------------------------------

(defun gv-words (p)
  "room for a data block of 64 words in the upload buffer, bound by the caller once written (HOST-VKP-BIND-GCN)
   -> its offset, or #xFFFFFFFF when there is none"
  (declare (type present p))
  (let ((at (present-reserve-gcn-data p)))
    (declare (type u32 at))
    (unless (= at #xFFFFFFFF) (setf (pr-upload p) (+ at 256)))
    at))

(defun gv-data (p g)
  "the data block (envgx.lisp's header) into the upload buffer, bound -> 1, or 0 when there is no room"
  (declare (type present p) (type isa.gx:flipper g))
  (let ((at (gv-words p)))
    (declare (type u32 at))
    (when (= at #xFFFFFFFF) (return-from gv-data 0))
    (dotimes (k 21) (host-vkp-put32 (+ at (* 4 k)) (isa.gx:gx-draw-word g k)))
    (host-vkp-bind-gcn at)
    1))

(defun gv-vertices (p)
  "the batch into the upload buffer -> its offset, or #xFFFFFFFF when there is no room"
  (declare (type present p))
  (let* ((n (* *gv-count* +gv-floats+)) (at (present-upload-block p (* 4 n))) (b *gv-batch*))
    (declare (type u32 n at))
    (unless (= at #xFFFFFFFF)
      (dotimes (i n) (host-vkp-put32 (+ at (* 4 i)) (f32-bits (aref b i)))))
    at))

(defun gv-vertex-input (pg)
  "the batch's layout into PG: eleven vec4s, 176 bytes a vertex"
  (declare (type gfx pg))
  (present-reset-vertex-input pg)
  (dotimes (loc 11)
    (setf (gfx-ref pg vertex-attribute loc enable) 1 (gfx-ref pg vertex-attribute loc binding) 0
          (gfx-ref pg vertex-attribute loc format) (vk-value VK_FORMAT_R32G32B32A32_SFLOAT)
          (gfx-ref pg vertex-attribute loc offset) (* 16 loc)))
  (setf (gfx-ref pg vertex-binding 0 stride) (* 4 +gv-floats+) (gfx-ref pg vertex-binding count) 1)
  nil)

;;; ---- the EFB's images -----------------------------------------------------------------------------

(defun gv-efb-images (p)
  "the EFB's colour and depth images -> the colour's in the low half, the depth's in the high, 0 when
   either cannot be made"
  (declare (type present p))
  (let ((c (present-target p +gv-efb+ isa.gx:+efb-width+ isa.gx:+efb-height+ +gv-color-code+))
        (d (present-target p +gv-zbuf+ isa.gx:+efb-width+ isa.gx:+efb-height+ +gv-depth-code+)))
    (declare (type u32 c d))
    (if (or (= c 0) (= d 0)) 0 (logior c (ash d 32)))))

(defun gv-load (p g image)
  "the CPU's side of the EFB's colour (FL-COLOR) into IMAGE"
  (declare (type present p) (type isa.gx:flipper g) (type u32 image))
  (let ((color (isa.gx:fl-color g)))
    (if (present-with-image-upload (p at image 0 0 isa.gx:+efb-width+ isa.gx:+efb-height+
                                      (* 4 isa.gx:+efb-width+ isa.gx:+efb-height+))
          (dotimes (i (* isa.gx:+efb-width+ isa.gx:+efb-height+))
            (host-vkp-put32 (+ at (* 4 i)) (gv-swap-rgba (aref color i)))))
        (progn (setq *gv-loads* (wrap 32 (+ *gv-loads* 1)) *gv-cpu-newer* 0) 1)
        0)))

(defun gv-load-depth (p g image)
  "the CPU's side of the EFB's depth (FL-DEPTH, 24 bits) into IMAGE"
  (declare (type present p) (type isa.gx:flipper g) (type u32 image))
  (let* ((vkf (present-surface-vk-format +gv-depth-code+)) (tb (pair-depth-texel vkf)) (depth (isa.gx:fl-depth g)))
    (declare (type u32 vkf tb))
    (if (present-with-image-upload (p at image 0 0 isa.gx:+efb-width+ isa.gx:+efb-height+
                                      (* tb isa.gx:+efb-width+ isa.gx:+efb-height+))
          (dotimes (i (* isa.gx:+efb-width+ isa.gx:+efb-height+))
            (let ((v (pair-depth-from-bits vkf (aref depth i) 24)))
              (declare (type u32 v))
              (if (= tb 2) (host-vkp-put16 (+ at (* 2 i)) v) (host-vkp-put32 (+ at (* 4 i)) v)))))
        (progn (setq *gv-zloads* (wrap 32 (+ *gv-zloads* 1)) *gv-zcpu-newer* 0) 1)
        0)))

(defun gv-clear-depth (p g x y w h)
  "the EFB's depth in the rectangle cleared to BP 51h's value, inside a rendering of the EFB"
  (declare (type present p) (type isa.gx:flipper g) (type u32 x y w h))
  (when (and (= (present-pass p (isa.gx:fl-gfx g)) 1) (/= (pr-pass-depth p) 0))
    (present-clear-pass-rect p 2 0 0.0 0.0 0.0 0.0
                             (/ (float (ldb (byte 24 0) (aref (isa.gx:fl-bp g) #x51)) 1.0) 16777215.0) 0 x y w h))
  nil)

(defun gv-targets (gfx)
  "the EFB as the state's colour target 0 and depth target"
  (declare (type gfx gfx))
  (setf (gfx-ref gfx pass width) isa.gx:+efb-width+ (gfx-ref gfx pass height) isa.gx:+efb-height+
        (gfx-ref gfx color-target count) 1 (gfx-ref gfx attachment 0 address) +gv-efb+
        (gfx-ref gfx color-target 0 format) +gv-color-code+
        (gfx-ref gfx depth-attachment address) +gv-zbuf+ (gfx-ref gfx depth-target format) +gv-depth-code+)
  nil)

;;; ---- the draw -----------------------------------------------------------------------------------

(defun gv-draw (g)
  "the batch's triangles with the state G's registers say, through the presenter"
  (declare (type isa.gx:flipper g))
  (let ((p *present*))
    (when (or (= (pr-open p) 0) (< *gv-count* 3)) (setq *gv-count* 0) (return-from gv-draw nil))
    (present-frame p)
    (let* ((gfx (isa.gx:fl-gfx g)) (pg *present-gfx*) (a *present-arena*)
           (images (gv-efb-images p)) (cimg (ldb (byte 32 0) images))
           (textures 0) (vertices 0))
      (declare (type u64 images) (type u32 cimg textures vertices))
      (when (= images 0) (setq *gv-count* 0) (return-from gv-draw (gv-skip p 6)))
      (isa.gx:gx-derive g gfx)
      (gv-targets gfx)
      ;; the CPU's side first when it is newer (a load ends the rendering)
      (when (= *gv-cpu-newer* 1) (gv-load p g cimg))
      (when (= *gv-zcpu-newer* 1) (gv-load-depth p g (ldb (byte 32 32) images)))
      (when (= *gv-vs* 0) (setq *gv-vs* (gv-module p gfx 0)))
      (let ((fs (gv-module p gfx 1)))
        (declare (type u32 fs))
        (when (or (= *gv-vs* 0) (= fs 0)) (setq *gv-count* 0) (return-from gv-draw (gv-skip p 1)))
        (setq textures (gv-prepare-textures p g))
        (when (= (gv-data p g) 0) (setq *gv-count* 0) (return-from gv-draw (gv-skip p 2)))
        (setq vertices (gv-vertices p))
        (when (= vertices #xFFFFFFFF) (setq *gv-count* 0) (return-from gv-draw (gv-skip p 3)))
        (when (= (present-pass p gfx) 0) (setq *gv-count* 0) (return-from gv-draw (gv-skip p 4)))
        (present-prepare-pipeline-gfx p pg gfx (pair-module-at *gv-cache* (- *gv-vs* 1))
                                      (pair-module-at *gv-cache* (- fs 1)))
        (gv-vertex-input pg)
        (setf (gfx-ref pg primitive topology) (gfx-code topology triangle-list)
              (gfx-ref pg depth-target stencil-format) 0 (gfx-ref pg stencil test) 0
              (gfx-ref pg raster depth-negative-one) 0)
        ;; a logic op of COPY is no logic op (the feature logicOp is not required)
        (when (= (gfx-ref pg logic-op op) (gfx-code logic-op copy)) (setf (gfx-ref pg logic-op enable) 0))
        (when (= (present-use-pipeline p a (pr-cb p) pg) 0) (setq *gv-count* 0) (return-from gv-draw (gv-skip p 5)))
        (when (= (pair-bind-textures *gv-cache* p textures) 0) (setq *gv-count* 0) (return-from gv-draw (gv-skip p 8)))
        (let ((cb (pr-cb p)))
          (present-emit-dynamic-state
           p a cb 0.0 0.0 (float isa.gx:+efb-width+ 1.0) (float isa.gx:+efb-height+ 1.0) 0.0 1.0
           (gfx-ref gfx scissor 0 x) (gfx-ref gfx scissor 0 y) (gfx-ref gfx scissor 0 width) (gfx-ref gfx scissor 0 height)
           (gfx-ref pg depth test) (gfx-ref pg depth write) (gfx-ref gfx depth compare)
           (gfx-ref gfx raster cull-mode) (gfx-ref gfx raster front-face) 0 0 1 0.0 0.0 0.0 0.0)
          (present-emit-vertex-buffer p a cb 0 (present-upload-buffer-of p vertices) (present-upload-local p vertices))
          (vk-emit-draw a cb *gv-count* 1 0 0))
        (vka-reset a)
        (setq *gv-pending* 1 *gv-dirty* 1 *gv-draws* (+ *gv-draws* 1) *gv-count* 0)
        (when (= (gfx-ref pg depth write) 1) (setq *gv-zdirty* 1))
        (setf (pr-draws p) (+ (pr-draws p) 1)))))
  nil)

(defun present-gx-triangle (g ia ib ic)
  "a triangle of the reference's slots IA IB IC into the batch, drawn first when the batch is full"
  (declare (type isa.gx:flipper g) (type (unsigned-byte 2) ia ib ic))
  (when (> (+ *gv-count* 3) +gv-batch+) (gv-draw g))
  (gv-put-vertex g ia) (gv-put-vertex g ib) (gv-put-vertex g ic)
  nil)

(defun present-gx-flush (g)
  "the batch drawn, before a register changes"
  (declare (type isa.gx:flipper g))
  (unless (= *gv-count* 0) (gv-draw g))
  nil)

;;; ---- coherence and the check ----------------------------------------------------------------------

(defun gv-read-image (p image w h texel)
  "IMAGE (W x H, TEXEL bytes a texel) read into the host's buffer, the frame's commands done -> 1, or 0
   when it could not be"
  (declare (type present p) (type u32 image w h texel))
  (let ((r (present-read-image-wait p image w h texel)))
    (declare (type (signed-byte 32) r))
    (unless (= r 0)
      (lib:say 0 "gxvk: an image of the EFB (" (udec w) "x" (udec h) ", " (udec texel) " bytes a texel) was not read back ("
               (dec r) "): the CPU's side keeps what it last read")
      (return-from gv-read-image 0)))
  (setq *gv-pending* 0)
  1)

(defun gv-gpu-pixel (i)
  "pixel I of the read-back EFB as #xRRGGBBAA"
  (declare (type u32 i))
  (gv-swap-rgba (host-vkp-get (* 4 i) 4)))

(defun gv-check (g)
  "the GPU's EFB against the reference's (FL-COLOR, drawn beside it): the pixels that differ in red,
   green or blue counted and said; the GPU's EFB then carries on from the reference's"
  (declare (type isa.gx:flipper g))
  (let ((color (isa.gx:fl-color g)) (differ 0) (first #xFFFFFFFF))
    (declare (type u32 differ first))
    (dotimes (i (* isa.gx:+efb-width+ isa.gx:+efb-height+))
      (unless (= (logand (gv-gpu-pixel i) #xFFFFFF00) (logand (aref color i) #xFFFFFF00))
        (when (= differ 0) (setq first i))
        (setq differ (+ differ 1))))
    (setq *gv-checks* (wrap 32 (+ *gv-checks* 1)) *gv-differ* (wrap 64 (+ *gv-differ* differ)) *gv-cpu-newer* 1)
    (if (= differ 0)
        (lib:say 0 "raster check copy " (udec *gv-sync-number*) ": EFB equal")
        (lib:say 0 "raster check copy " (udec *gv-sync-number*) ": " (udec differ) " of "
                 (udec (* isa.gx:+efb-width+ isa.gx:+efb-height+)) " pixels differ, the first ("
                 (udec (mod first isa.gx:+efb-width+)) "," (udec (floor first isa.gx:+efb-width+)) ") gpu "
                 (hex (ash (gv-gpu-pixel first) -8) 6) ", reference " (hex (ash (aref color first) -8) 6))))
  nil)

(defun present-gx-sync (g)
  "before the EFB's colour is read on the CPU's side: the batch drawn, then the GPU's EFB read back into
   FL-COLOR, or, on a sync --raster-check names, compared with it"
  (declare (type isa.gx:flipper g))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-gx-sync nil))
    (present-gx-flush g)
    ;; the syncs that follow a draw are counted: a read of an EFB nothing drew on since is not
    (when (= *gv-dirty* 1) (setq *gv-sync-number* (+ *gv-sync-number* 1)))
    ;; with the check on, the reference draws beside the GPU and its side stays its own: the GPU's
    ;; EFB is read only on the syncs it names, compared, then loaded from the reference's
    (if (/= *gv-check-every* 0)
        (when (= *gv-dirty* 1)
          (setq *gv-dirty* 0)
          (when (= (mod *gv-sync-number* *gv-check-every*) 0)
            (let ((images (gv-efb-images p)))
              (declare (type u64 images))
              (unless (or (= images 0)
                          (= (gv-read-image p (ldb (byte 32 0) images) isa.gx:+efb-width+ isa.gx:+efb-height+ 4) 0))
                (setq *gv-syncs* (wrap 32 (+ *gv-syncs* 1)))
                (gv-check g)))))
        (when (= *gv-dirty* 1)
          (let ((images (gv-efb-images p)))
            (declare (type u64 images))
            (unless (or (= images 0)
                        (= (gv-read-image p (ldb (byte 32 0) images) isa.gx:+efb-width+ isa.gx:+efb-height+ 4) 0))
              (setq *gv-syncs* (wrap 32 (+ *gv-syncs* 1)) *gv-dirty* 0)
              (let ((color (isa.gx:fl-color g)))
                (dotimes (i (* isa.gx:+efb-width+ isa.gx:+efb-height+))
                  (setf (aref color i) (gv-gpu-pixel i)))))))))
  nil)

(defun present-gx-sync-depth (g)
  "before the EFB's depth is read on the CPU's side: the batch drawn, then the GPU's depth, drawn since it
   was last read, read back into FL-DEPTH; with --raster-check the reference's stays its own"
  (declare (type isa.gx:flipper g))
  (let ((p *present*))
    (when (or (= (pr-open p) 0) (/= *gv-check-every* 0)) (return-from present-gx-sync-depth nil))
    (present-gx-flush g)
    (when (= *gv-zdirty* 1)
      (let ((images (gv-efb-images p)) (vkf (present-surface-vk-format +gv-depth-code+)))
        (declare (type u64 images) (type u32 vkf))
        (unless (or (= images 0)
                    (= (gv-read-image p (ldb (byte 32 32) images) isa.gx:+efb-width+ isa.gx:+efb-height+
                                      (pair-depth-texel vkf))
                       0))
          (let ((depth (isa.gx:fl-depth g)) (tb (pair-depth-texel vkf)))
            (declare (type u32 tb))
            (dotimes (i (* isa.gx:+efb-width+ isa.gx:+efb-height+))
              (setf (aref depth i) (pair-depth-to-bits vkf (host-vkp-get (* tb i) tb) 24))))
          (setq *gv-zsyncs* (wrap 32 (+ *gv-zsyncs* 1)) *gv-zdirty* 0)))))
  nil)

(defun present-gx-poked (g depth)
  "the CPU wrote the CPU's side of the EFB's colour (DEPTH 0) or depth (1), brought up to date first:
   loaded before the next draw"
  (declare (type isa.gx:flipper g) (type (unsigned-byte 1) depth) (ignorable g))
  (if (= depth 1) (setq *gv-zcpu-newer* 1) (setq *gv-cpu-newer* 1))
  nil)

(defun present-gx-clear (g x0 y0 w h)
  "the CPU's side changed the EFB's colour in the rectangle (a copy's clear): loaded before the next
   draw; its depth, when the clear writes it, cleared on the GPU too"
  (declare (type isa.gx:flipper g) (type u32 x0 y0 w h))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-gx-clear nil))
    (let ((images (gv-efb-images p)))
      (declare (type u64 images))
      (unless (= images 0)
        (gv-load p g (ldb (byte 32 0) images))
        (when (logbitp 4 (aref (isa.gx:fl-bp g) #x40))
          (gv-targets (isa.gx:fl-gfx g))
          (gv-clear-depth p g x0 y0 w h)))))
  nil)

;;; ---- copies kept on the GPU ------------------------------------------------------------------------

(declaim (type u8 *gv-copy-said*))
(defparameter *gv-copy-said* 0)           ; 1: a copy's draw failed once and was said

(defun gv-cpu-copy (reason)
  "a copy made on the CPU's side for REASON (*GV-CPU-COPIES*' places) -> 0, what GX-HOST-COPY answers then"
  (declare (type u32 reason))
  (when (< reason 6) (setf (aref *gv-cpu-copies* reason) (wrap 32 (+ (aref *gv-cpu-copies* reason) 1))))
  0)

(defun gv-copy-mode (g)
  "the copy BP 52h asks for as envgx.lisp's copy mode, or #xFFFFFF00 + the reason it is made on the CPU's side:
   1 a depth copy (the pixel format Z24), 2 a format copy.lisp does not describe"
  (declare (type isa.gx:flipper g))
  (let* ((bp (isa.gx:fl-bp g)) (ctl (aref bp #x52)) (pf (ldb (byte 3 0) (aref bp #x43)))
         (fmt (logior (ldb (byte 3 4) ctl) (logand ctl 8))) (intensity (ldb (byte 1 15) ctl))
         (common (logior (ash (ldb (byte 2 0) ctl) 7) (if (= pf 1) (ash 1 9) 0))))
    (declare (type u32 ctl common) (type (unsigned-byte 3) pf) (type (unsigned-byte 4) fmt) (type (unsigned-byte 1) intensity))
    (cond ((logbitp 14 ctl) (logior common (ash 1 6)))
          ((= pf 3) (+ #xFFFFFF00 1))
          ((if (= intensity 1) (< fmt 4) (< fmt 11))
           (logior common fmt (ash intensity 4) (ash (ldb (byte 1 9) ctl) 5)))
          (t (+ #xFFFFFF00 2)))))

(defun gv-copy-span (mode w h stride)
  "the bytes from its destination a copy of MODE covers, W x H texels (a display copy's pixels), its rows of tiles
   (or lines) STRIDE 32-byte units apart"
  (declare (type u32 mode w h stride))
  (if (logbitp 6 mode)
      (+ (* (- h 1) stride 32) (* 4 (ash w -1)))
      (let* ((bits (case (ldb (byte 4 0) mode) (0 4) ((1 2 7 8 9 10) 8) ((3 4 5) 16) (t 32)))
             (tw (if (<= bits 8) 8 4)) (th (if (= bits 4) 8 4)) (tile (if (= bits 32) 64 32)))
        (declare (type u32 bits tw th tile))
        (+ (* (- (floor (+ h th -1) th) 1) stride 32) (* (floor (+ w tw -1) tw) tile)))))

(defun gv-pages (g dest span delta)
  "the 4 KiB pages BYTES SPAN from DEST cover counted one copy more (DELTA 1) or less (0)"
  (declare (type isa.gx:flipper g) (type u32 dest span) (type (unsigned-byte 1) delta))
  (let ((pages (isa.gx:fl-host-pages g)))
    (loop for k from (ash dest -12) to (ash (+ dest span -1) -12)
          do (setf (aref pages k) (if (= delta 1) (min 255 (+ (aref pages k) 1)) (max 0 (- (aref pages k) 1))))))
  nil)

(defun gv-copy-module (p mode)
  "the copy shader of MODE (envgx.lisp): its slot + 1 in the pair cache, 0 when it cannot be made"
  (declare (type present p) (type u32 mode))
  (let* ((key (present-gx-copy-key mode)) (found (pair-module-find *gv-cache* key)))
    (declare (type u64 key) (type u32 found))
    (if (/= found 0)
        found
        (let ((h (present-gx-copy-module *present-arena* (pr-device p) mode)))
          (declare (type u64 h))
          (vka-reset *present-arena*)
          (if (= h 0) 0 (pair-module-store *gv-cache* p key h))))))

(defun gv-nearest-sampler (p)
  "a VkSampler of the nearest texel, clamped: a copy's fetches of the EFB"
  (declare (type present p))
  (let ((cg *gv-copy-gfx*))
    (setf (gfx-ref cg sampler 0 address-u) (gfx-code address-mode clamp-to-edge)
          (gfx-ref cg sampler 0 address-v) (gfx-code address-mode clamp-to-edge)
          (gfx-ref cg sampler 0 address-w) (gfx-code address-mode clamp-to-edge)
          (gfx-ref cg sampler 0 mag-filter) (gfx-code filter nearest)
          (gfx-ref cg sampler 0 min-filter) (gfx-code filter nearest)
          (gfx-ref cg sampler 0 mipmap-mode) (gfx-code mipmap-mode none)
          (gfx-ref cg sampler 0 max-lod) 0.0)
    (pair-sampler *gv-cache* p cg 0)))

(defun gv-copy-vertices (p)
  "three vertices whose triangle covers a target, in the batch's layout -> their offset, #xFFFFFFFF with no room"
  (declare (type present p))
  (let ((at (present-upload-block p (* 4 3 +gv-floats+))))
    (declare (type u32 at))
    (unless (= at #xFFFFFFFF)
      (dotimes (i (* 3 +gv-floats+)) (host-vkp-put32 (+ at (* 4 i)) 0))
      (dotimes (v 3)
        (let ((o (+ at (* 4 +gv-floats+ v))))
          (declare (type u32 o))
          (host-vkp-put32 o (f32-bits (if (= v 1) 3.0 -1.0)))
          (host-vkp-put32 (+ o 4) (f32-bits (if (= v 2) 3.0 -1.0)))
          (host-vkp-put32 (+ o 12) (f32-bits 1.0)))))
    at))

(defun gv-copy-draw (p g mode x0 y0 h ow oh dest efb)
  "the copy of MODE, its texels OW x OH from the EFB's (X0, Y0) over H lines, drawn into the images at DEST's keys
   from the EFB's colour image EFB -> 1, or 0 when a part of it could not be made"
  (declare (type present p) (type isa.gx:flipper g) (type u32 mode x0 y0 h ow oh dest efb))
  (let* ((fs (gv-copy-module p mode)) (cg *gv-copy-gfx*) (cp *gv-copy-pass*) (a *present-arena*)
         (bp (isa.gx:fl-bp g)) (k0 (aref bp #x53)) (k1 (aref bp #x54)) (words 0) (vertices 0))
    (declare (type u32 fs k0 k1 words vertices))
    (when (= *gv-vs* 0) (setq *gv-vs* (gv-module p (isa.gx:fl-gfx g) 0)))
    (when (or (= fs 0) (= *gv-vs* 0)) (return-from gv-copy-draw 0))
    (present-frame p)
    ;; the EFB's colour, sampled at its texels
    (present-end-pass p)
    (host-vkp-image-use efb 1)
    (when (< efb (present-max-images)) (setf (aref (pr-sampled p) efb) 1))
    (setf (aref (pc-layouts *gv-cache*) 0) (vk-value VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL)
          (aref (pc-views *gv-cache*) 0) (pair-view *gv-cache* p efb 1 0)
          (aref (pc-samplers *gv-cache*) 0) (gv-nearest-sampler p))
    ;; its words (envgx.lisp's copy section): the origin, the first and last lines, the filter's weights
    (setq words (gv-words p))
    (when (= words #xFFFFFFFF) (return-from gv-copy-draw 0))
    (host-vkp-put32 words x0)
    (host-vkp-put32 (+ words 4) y0)
    (host-vkp-put32 (+ words 8) y0)
    (host-vkp-put32 (+ words 12) (+ y0 h -1))
    (host-vkp-put32 (+ words 16) (+ (ldb (byte 6 0) k0) (ldb (byte 6 6) k0)))
    (host-vkp-put32 (+ words 20) (+ (ldb (byte 6 12) k0) (ldb (byte 6 18) k0) (ldb (byte 6 0) k1)))
    (host-vkp-put32 (+ words 24) (+ (ldb (byte 6 6) k1) (ldb (byte 6 12) k1)))
    (setq vertices (gv-copy-vertices p))
    (when (= vertices #xFFFFFFFF) (return-from gv-copy-draw 0))
    ;; the rendering to its two images
    (setf (gfx-ref cp pass width) ow (gfx-ref cp pass height) oh (gfx-ref cp color-target count) 2
          (gfx-ref cp attachment 0 address) (+ +gv-copy-key+ dest) (gfx-ref cp color-target 0 format) +gv-color-code+
          (gfx-ref cp attachment 1 address) (+ +gv-shown-key+ dest) (gfx-ref cp color-target 1 format) +gv-color-code+
          (gfx-ref cp depth-attachment address) 0 (gfx-ref cp depth-target format) 0)
    (when (= (present-pass p cp) 0) (return-from gv-copy-draw 0))
    (host-vkp-bind-gcn words)
    ;; its pipeline: no depth, no blending, both images written whole
    (present-copy-gfx cg (isa.gx:fl-gfx g))
    (gv-vertex-input cg)
    ;; every attachment's blend the same (the feature independentBlend is not required)
    (dotimes (i 8)
      (setf (gfx-ref cg color-target i format) (if (< i 2) (present-surface-vk-format +gv-color-code+) 0)
            (gfx-ref cg blend i enable) 0 (gfx-ref cg blend i write-enable) 1 (gfx-ref cg blend i write-mask) #xF
            (gfx-ref cg blend i src-color) (gfx-code blend-factor one) (gfx-ref cg blend i dst-color) (gfx-code blend-factor zero)
            (gfx-ref cg blend i color-op) (gfx-code blend-op add)
            (gfx-ref cg blend i src-alpha) (gfx-code blend-factor one) (gfx-ref cg blend i dst-alpha) (gfx-code blend-factor zero)
            (gfx-ref cg blend i alpha-op) (gfx-code blend-op add) (gfx-ref cg blend i write-bits) #xFFFFFFFF))
    (setf (gfx-ref cg color-target count) 2 (gfx-ref cg blend count) 2
          (gfx-ref cg depth-target format) 0 (gfx-ref cg depth-target stencil-format) 0
          (gfx-ref cg program (gfx-code shade-stage vertex) identity) (pair-module-at *gv-cache* (- *gv-vs* 1))
          (gfx-ref cg program (gfx-code shade-stage fragment) identity) (pair-module-at *gv-cache* (- fs 1))
          (gfx-ref cg primitive topology) (gfx-code topology triangle-list) (gfx-ref cg primitive restart) 0
          (gfx-ref cg raster discard) 0 (gfx-ref cg raster cull-mode) (gfx-code cull-mode none)
          (gfx-ref cg raster polygon-mode-front) (gfx-code polygon-mode fill)
          (gfx-ref cg raster polygon-mode-back) (gfx-code polygon-mode fill) (gfx-ref cg raster depth-negative-one) 0
          (gfx-ref cg depth test) 0 (gfx-ref cg depth write) 0 (gfx-ref cg depth bounds-test) 0
          (gfx-ref cg stencil test) 0 (gfx-ref cg alpha-test enable) 0 (gfx-ref cg logic-op enable) 0
          (gfx-ref cg multisample samples) 1 (gfx-ref cg multisample alpha-to-coverage) 0
          (gfx-ref cg viewport count) 1 (gfx-ref cg scissor count) 1)
    (when (= (present-use-pipeline p a (pr-cb p) cg) 0) (return-from gv-copy-draw 0))
    (when (= (pair-bind-textures *gv-cache* p 1) 0) (return-from gv-copy-draw 0))
    (let ((cb (pr-cb p)))
      (present-emit-dynamic-state
       p a cb 0.0 0.0 (float ow 1.0) (float oh 1.0) 0.0 1.0 0 0 ow oh
       0 0 (gfx-code compare-op always) (gfx-code cull-mode none) (gfx-code front-face counter-clockwise)
       0 0 1 0.0 0.0 0.0 0.0)
      (present-emit-vertex-buffer p a cb 0 (present-upload-buffer-of p vertices) (present-upload-local p vertices))
      (vk-emit-draw a cb 3 1 0 0))
    (vka-reset a)
    (setq *gv-pending* 1)
    1))

(defun gv-write-back-kept (p i)
  "kept copy I's filtered colours read back and stored in memory as copy.lisp stores them; a read back that
   fails is said, memory there left as it was before the copy"
  (declare (type present p) (type u32 i))
  (let ((dest (aref *gk-dest* i)) (stride (aref *gk-stride* i)) (ctl (aref *gk-ctl* i)) (mode (aref *gk-mode* i))
        (w (aref *gk-w* i)) (h (aref *gk-h* i)))
    (declare (type u32 dest stride ctl mode w h))
    (if (= (gv-read-image p (aref *gk-cimg* i) w h 4) 0)
        (progn
          (setq *gv-lost* (wrap 32 (+ *gv-lost* 1)))
          (lib:say 0 "gxvk: the copy kept at " (hex dest 8) " (" (udec w) "x" (udec h)
                   ") was not read back: memory there keeps what it held before the copy"))
        (progn
          (if (logbitp 6 mode)
              (dotimes (y h)
                (dotimes (pair (ash w -1))
                  (isa.gx:gx-copy-store-xfb dest stride (* 2 pair) y (gv-gpu-pixel (+ (* 2 pair) (* y w)))
                                            (gv-gpu-pixel (+ (* 2 pair) 1 (* y w))))))
              (dotimes (ty h)
                (dotimes (tx w)
                  (isa.gx:gx-copy-store ctl dest stride tx ty (gv-gpu-pixel (+ tx (* ty w)))))))
          (setq *gv-writebacks* (wrap 32 (+ *gv-writebacks* 1))))))
  nil)

(defun gv-forget-images (p dest)
  "the images at DEST's keys, their views first"
  (declare (type present p) (type u32 dest))
  (dotimes (k 2)
    (let ((key (+ (if (= k 0) +gv-copy-key+ +gv-shown-key+) dest)))
      (declare (type u64 key))
      (dotimes (t0 (pr-target-count p))
        (when (= (aref (pr-target-address p) t0) key)
          (pair-forget-views *gv-cache* p (aref (pr-target-image p) t0))))
      (present-target-forget p key)))
  nil)

(defun gv-drop (p g i)
  "kept copy I forgotten: its pages counted one less, its images freed, the textures over its bytes checked again"
  (declare (type present p) (type isa.gx:flipper g) (type u32 i))
  (let ((dest (aref *gk-dest* i)) (span (aref *gk-span* i)))
    (declare (type u32 dest span))
    (gv-pages g dest span 0)
    (gv-forget-images p dest)
    (pair-texture-recheck *gv-cache* dest (+ dest span))
    (setf (aref *gk-used* i) 0))
  nil)

(defun gv-keep-slot (p g dest span mode w h stride)
  "a record for a copy of MODE to DEST covering SPAN bytes: one of the same place and shape (its images drawn
   again), else a free one, the copies it overlaps written back and forgotten first, the oldest when none is free"
  (declare (type present p) (type isa.gx:flipper g) (type u32 dest span mode w h stride))
  (let ((same #xFFFFFFFF) (free #xFFFFFFFF) (oldest #xFFFFFFFF))
    (declare (type u32 same free oldest))
    (dotimes (i +gv-keep+)
      (when (and (= (aref *gk-used* i) 1) (< dest (+ (aref *gk-dest* i) (aref *gk-span* i)))
                 (< (aref *gk-dest* i) (+ dest span)))
        (if (and (= same #xFFFFFFFF) (= (aref *gk-dest* i) dest) (= (aref *gk-mode* i) mode) (= (aref *gk-w* i) w)
                 (= (aref *gk-h* i) h) (= (aref *gk-stride* i) stride))
            (setq same i)
            (progn (gv-write-back-kept p i) (gv-drop p g i)))))
    (if (/= same #xFFFFFFFF)
        (progn (setq *gv-reused* (wrap 32 (+ *gv-reused* 1))) same)
        (progn
          (dotimes (i +gv-keep+)
            (if (= (aref *gk-used* i) 0)
                (when (= free #xFFFFFFFF) (setq free i))
                (when (or (= oldest #xFFFFFFFF) (< (aref *gk-age* i) (aref *gk-age* oldest))) (setq oldest i))))
          (when (= free #xFFFFFFFF)
            (gv-write-back-kept p oldest)
            (gv-drop p g oldest)
            (setq free oldest))
          free))))

(defun gv-efb-clear (p g x0 y0 w h)
  "a kept copy's clear of the EFB's rectangle on its images: colour and alpha as BP 41h's updates allow, depth as
   BP 40h's"
  (declare (type present p) (type isa.gx:flipper g) (type u32 x0 y0 w h))
  (let* ((bp (isa.gx:fl-bp g)) (gfx (isa.gx:fl-gfx g)) (cm (aref bp #x41))
         (mask (logior (if (logbitp 3 cm) 7 0) (if (logbitp 4 cm) 8 0)))
         (r (/ (float (ldb (byte 8 0) (aref bp #x4F)) 1.0) 255.0)) (al (/ (float (ldb (byte 8 8) (aref bp #x4F)) 1.0) 255.0))
         (b (/ (float (ldb (byte 8 0) (aref bp #x50)) 1.0) 255.0)) (gr (/ (float (ldb (byte 8 8) (aref bp #x50)) 1.0) 255.0))
         (z (/ (float (ldb (byte 24 0) (aref bp #x51)) 1.0) 16777215.0)))
    (declare (type u32 cm mask) (type single-float r al b gr z))
    (gv-targets gfx)
    (unless (= mask 0)
      (gfx-clear-masked gfx 1 0 mask r gr b al 0.0 0 x0 y0 w h)
      (present-clear p gfx)
      (setq *gv-dirty* 1))
    (when (logbitp 4 (aref bp #x40))
      (gfx-clear gfx 2 0 0.0 0.0 0.0 0.0 z 0 x0 y0 w h)
      (present-clear p gfx)
      (setq *gv-zdirty* 1))
    (setq *gv-pending* 1))
  nil)

(defun present-gx-copy (g)
  "the copy BP 52h asks for and its clear, drawn on the GPU and kept there -> 1; or 0, the CPU's side to make it
   (counted by reason: --raster-check, a depth copy, a format not described, past MEM1, the EFB's images, the draw)"
  (declare (type isa.gx:flipper g))
  (let ((p *present*))
    (when (= (pr-open p) 0) (return-from present-gx-copy 0))
    (when (/= *gv-check-every* 0) (return-from present-gx-copy (gv-cpu-copy 0)))
    (let* ((bp (isa.gx:fl-bp g)) (ctl (aref bp #x52)) (mode (gv-copy-mode g))
           (x0 (ldb (byte 10 0) (aref bp #x49))) (y0 (ldb (byte 10 10) (aref bp #x49)))
           (w (+ (ldb (byte 10 0) (aref bp #x4A)) 1)) (h (+ (ldb (byte 10 10) (aref bp #x4A)) 1))
           (dest (ash (ldb (byte 24 0) (aref bp #x4B)) 5)) (stride (ldb (byte 10 0) (aref bp #x4D))))
      (declare (type u32 ctl mode x0 y0 w h dest stride))
      (when (>= mode #xFFFFFF00) (return-from present-gx-copy (gv-cpu-copy (- mode #xFFFFFF00))))
      (let* ((half (if (logbitp 6 mode) 0 (ldb (byte 1 5) mode)))
             (ow (if (= half 1) (ash w -1) w)) (oh (if (= half 1) (ash h -1) h))
             (span (if (and (> ow 0) (> oh 0)) (gv-copy-span mode ow oh stride) 0)))
        (declare (type u32 ow oh span))
        (when (> (+ dest span) isa.gx:+mem-size+) (return-from present-gx-copy (gv-cpu-copy 3)))
        (present-gx-flush g)
        (let ((images (gv-efb-images p)))
          (declare (type u64 images))
          (when (= images 0) (return-from present-gx-copy (gv-cpu-copy 4)))
          ;; the EFB as the CPU's side last changed it
          (when (= *gv-cpu-newer* 1) (gv-load p g (ldb (byte 32 0) images)))
          (when (= *gv-zcpu-newer* 1) (gv-load-depth p g (ldb (byte 32 32) images)))
          (when (and (> ow 0) (> oh 0))
            (let* ((slot (gv-keep-slot p g dest span mode ow oh stride))
                   (fresh (= (aref *gk-used* slot) 0))
                   (cimg (present-target p (+ +gv-copy-key+ dest) ow oh +gv-color-code+))
                   (simg (present-target p (+ +gv-shown-key+ dest) ow oh +gv-color-code+)))
              (declare (type u32 slot cimg simg))
              (setq *gv-copy-number* (wrap 32 (+ *gv-copy-number* 1)))
              (when (or (= cimg 0) (= simg 0)
                        (= (gv-copy-draw p g mode x0 y0 h ow oh dest (ldb (byte 32 0) images)) 0))
                ;; the CPU's side makes it: an earlier copy there of its shape is all overwritten
                (if fresh (gv-forget-images p dest) (gv-drop p g slot))
                (when (= *gv-copy-said* 0)
                  (setq *gv-copy-said* 1)
                  (lib:say 0 "gxvk: a copy to " (hex dest 8) " (" (udec ow) "x" (udec oh) ", mode " (hex mode 3)
                           ") could not be drawn on the GPU: it and those like it are made on the CPU's side"))
                (return-from present-gx-copy (gv-cpu-copy 5)))
              (setf (aref *gk-dest* slot) dest (aref *gk-span* slot) span (aref *gk-ctl* slot) ctl
                    (aref *gk-stride* slot) stride (aref *gk-w* slot) ow (aref *gk-h* slot) oh (aref *gk-mode* slot) mode
                    (aref *gk-cimg* slot) cimg (aref *gk-simg* slot) simg (aref *gk-age* slot) *gv-copy-number*
                    (aref *gk-used* slot) 1)
              (when fresh (gv-pages g dest span 1))
              (pair-texture-recheck *gv-cache* dest (+ dest span))
              (setq *gv-kept* (wrap 32 (+ *gv-kept* 1)))))
          (when (logbitp 11 ctl) (gv-efb-clear p g x0 y0 w h))
          1)))))

(defun present-gx-write-back (g pa bytes)
  "before an access of BYTES at PA in a page a kept copy covers: the copies those bytes overlap written back and
   forgotten; with the presenter closed (its images gone), the pages no longer counted"
  (declare (type isa.gx:flipper g) (type u32 pa bytes))
  (let ((p *present*))
    (if (= (pr-open p) 0)
        (let ((pages (isa.gx:fl-host-pages g)))
          (dotimes (k isa.gx:+host-pages+) (setf (aref pages k) 0)))
        (dotimes (i +gv-keep+)
          (when (and (= (aref *gk-used* i) 1) (< pa (+ (aref *gk-dest* i) (aref *gk-span* i)))
                     (< (aref *gk-dest* i) (+ pa bytes)))
            (gv-write-back-kept p i)
            (gv-drop p g i)))))
  nil)

(defun present-gx-write-back-all (g)
  "every kept copy written back and forgotten (a state about to be saved)"
  (declare (type isa.gx:flipper g))
  (let ((p *present*))
    (unless (= (pr-open p) 0)
      (dotimes (i +gv-keep+)
        (when (= (aref *gk-used* i) 1) (gv-write-back-kept p i) (gv-drop p g i)))))
  nil)

(defun present-gx-forget-all (g)
  "every kept copy forgotten, unwritten (a state about to load over memory)"
  (declare (type isa.gx:flipper g))
  (let ((p *present*))
    (if (= (pr-open p) 0)
        (let ((pages (isa.gx:fl-host-pages g))) (dotimes (k isa.gx:+host-pages+) (setf (aref pages k) 0)))
        (dotimes (i +gv-keep+)
          (when (= (aref *gk-used* i) 1) (gv-drop p g i)))))
  nil)

(defun present-gx-xfb-image (top bottom stride w h interlaced)
  "the image of the colours the VI shows of a kept display copy whose lines are the picture's: W x H pixels, the
   top field's lines at TOP, the bottom's at BOTTOM, STRIDE bytes apart (INTERLACED 1: woven, the copy's every
   other line each) -> it, or 0 for none"
  (declare (type u32 top bottom stride w h) (type (unsigned-byte 1) interlaced))
  (dotimes (i +gv-keep+ 0)
    (let ((lines (* 32 (aref *gk-stride* i))))
      (declare (type u32 lines))
      (when (and (= (aref *gk-used* i) 1) (logbitp 6 (aref *gk-mode* i)) (= (aref *gk-dest* i) top)
                 (= (aref *gk-w* i) w) (= (aref *gk-h* i) h)
                 (if (= interlaced 1) (and (= bottom (+ top lines)) (= stride (* 2 lines))) (= stride lines)))
        (setq *gv-xfb-shown* (wrap 32 (+ *gv-xfb-shown* 1)))
        (return (aref *gk-simg* i))))))

(defun gx-vk-say-status ()
  "at the run's end: the draws, the skips by reason, the textures, the EFB's traffic, the checks"
  (lib:say 0 "gxvk: draws " (udec *gv-draws*) ", skipped " (udec *gv-skips*) " (modules "
           (udec (aref *gv-why-count* 1)) ", data " (udec (aref *gv-why-count* 2)) ", vertices "
           (udec (aref *gv-why-count* 3)) ", pass " (udec (aref *gv-why-count* 4)) ", pipeline "
           (udec (aref *gv-why-count* 5)) ", EFB images " (udec (aref *gv-why-count* 6)) ", descriptors "
           (udec (aref *gv-why-count* 8)) "), fragment modules " (udec (pc-mod-count *gv-cache*)) ", textures decoded "
           (udec *gv-tex-decoded*) ", EFB read back " (udec *gv-syncs*) ", loaded " (udec *gv-loads*)
           ", its depth read back " (udec *gv-zsyncs*) ", loaded " (udec *gv-zloads*))
  (lib:say 0 "gxvk: copies kept on the GPU " (udec *gv-kept*) " (drawn again into the images of their place and shape "
           (udec *gv-reused*) "), written back " (udec *gv-writebacks*) ", not read back " (udec *gv-lost*)
           ", made on the CPU's side for the check " (udec (aref *gv-cpu-copies* 0)) ", a depth copy "
           (udec (aref *gv-cpu-copies* 1)) ", a format " (udec (aref *gv-cpu-copies* 2)) ", past MEM1 "
           (udec (aref *gv-cpu-copies* 3)) ", the EFB's images " (udec (aref *gv-cpu-copies* 4)) ", the draw "
           (udec (aref *gv-cpu-copies* 5)) "; pictures shown from a kept display copy " (udec *gv-xfb-shown*))
  (unless (= *gv-check-every* 0)
    (lib:say 0 "raster check: " (udec *gv-checks*) " compares, " (udec *gv-differ*) " pixels differed"))
  nil)
