;;;; rsxvk.lisp - the pair RSX -> Vulkan: the RSX's draws and flips through the presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The presenter (src/present) draws the abstract graphics state on Vulkan
;;;; whatever GPU wrote it; what only the RSX needs is this pair's
;;;; (src/isel/rsxvk*.lisp, loaded when the build's GPUs include the RSX):
;;;;
;;;;   rsxvk.lisp    draws, flips, vertex input & surface write-back (over src/present/)
;;;;   rsxvkpg.lisp  the RSX's programs as shader modules (src/isel/rsxgrv.lisp -> grvspv)
;;;;   rsxvktx.lisp  the texture cache: RSX textures as images, views, samplers
;;;;
;;;; The RSX calls (rsx-event rsx kind) after each clear, draw and flip
;;;; (src/isa/rsx/state.lisp); the PS3 machine defines it again over
;;;; PRESENT-CLEAR (the presenter's, of the state), PRESENT-DRAW and
;;;; PRESENT-FLIP below (src/sys/ps3/present.lisp). Package RSXVK.

(defpackage :rsxvk
  (:use :cl :core :isa.rsx :isa.vk :present)
  (:export
    #:present-draw #:present-flip #:present-sync
    ;; textures (rsxvktx.lisp): the shader translation's interface
    #:present-texture-kind #:present-texture-control #:present-texture-remap #:present-prepare-textures #:present-bind-textures
    #:present-texture-view #:present-texture-sampler #:*texcache* #:tc-uploads #:tc-hits #:tc-rtt #:tc-full #:tc-no-format #:tc-decoded
    ;; surfaces & write-back
    #:*present-write-back*
    ;; the translated programs (rsxvkpg.lisp)
    #:present-program-texture-mask #:*present-shaders* #:psh-made #:psh-failed #:psh-untranslated))

(in-package :rsxvk)

;;; ---- the presenter's hooks -----------------------------------------------------------------------

(defun present-gpu-open (p)
  "the RSX's caches start empty: translated programs, textures"
  (declare (type present p) (ignorable p))
  (present-shaders-reset *present-shaders* 0)
  (texcache-reset *texcache*)
  nil)

(defun present-gpu-close (p)
  "the RSX's textures, views, samplers and shader modules destroyed"
  (declare (type present p))
  (present-close-textures p)
  (texdec-close p)
  (present-shaders-reset *present-shaders* (pr-device p))
  nil)

;;; ---- draws ---------------------------------------------------------------------------------------

(defun present-topology (topology)
  "the Vulkan topology (a canonical code) a draw of TOPOLOGY is drawn as: its own, or its
   rewrite (DEFGFXREWRITE, src/core/gfx.lisp); #xFF: not drawn"
  (declare (type u8 topology))
  (let ((h (gfx-rewrite-topology topology)))
    (if (> h (gfx-code topology triangle-fan)) #xFF h)))

(defun present-guest-index (rsx k)
  "index K of the RSX's index array (big-endian u16 or u32), with the restart index as #xFFFFFFFF"
  (declare (type rsx rsx) (type u32 k))
  (let* ((g (rsx-gfx rsx))
         (wide (= (gfx-ref g index type) (gfx-code index-type uint32)))
         (at (wrap 32 (+ (gfx-ref g index address) (* (if wide 4 2) k))))
         (i (if wide (mem-read 32 at) (mem-read 16 at))))
    (if (and (= (gfx-ref g primitive restart) 1)
             (= i (logand (gfx-ref g primitive restart-index) (if wide #xFFFFFFFF #xFFFF))))
        #xFFFFFFFF
        i)))

(defun present-upload-indices (p rsx topology indexed count first)
  "the list a draw of COUNT vertices of TOPOLOGY from FIRST is drawn over
   (GFX-REWRITE-SOURCE), as u32 indices in the upload buffer: the guest's
   (INDEXED 1: its index array, the restart index as all ones) or the
   vertices' numbers -> the largest index, or #xFFFFFFFF when there is no room"
  (declare (type present p) (type rsx rsx) (type u8 topology) (type u1 indexed) (type u32 count first))
  (let ((n (gfx-rewrite-count topology count)) (at (present-align p)) (largest 0))
    (declare (type u32 n largest))
    (when (> (+ at (* 4 n)) (pr-upload-size p))
      (return-from present-upload-indices #xFFFFFFFF))
    ;; the guest's indices of a topology drawn as it is: in one call, not one an index
    (let* ((g (rsx-gfx rsx))
           (wide (if (= (gfx-ref g index type) (gfx-code index-type uint32)) 1 0))
           (ea (wrap 32 (+ (gfx-ref g index address) (* (if (= wide 1) 4 2) first)))))
      (when (and (= indexed 1) (= (gfx-rewrite-indexed topology) 0)
                 (<= (the (unsigned-byte 64) (+ ea (* (if (= wide 1) 4 2) n))) #x100000000))
        (setq largest (host-vkp-put-indices at ea n wide (gfx-ref g primitive restart)
                                            (logand (gfx-ref g primitive restart-index) (if (= wide 1) #xFFFFFFFF #xFFFF))))
        (unless (= largest #xFFFFFFFF)
          (setf (pr-upload p) (+ at (* 4 n))))
        (return-from present-upload-indices largest)))
    ;; non-indexed quad-list expansion in one C call
    (when (and (= indexed 0) (= topology (gfx-code topology quad-list)))
      (let ((q (floor count 4)))
        (declare (type u32 q))
        (when (= (host-vkp-put-quad-indices at q first) 0)
          (setf (pr-upload p) (+ at (* 4 n)))
          (return-from present-upload-indices (if (= q 0) 0 (+ first (* 4 q) -1))))
        (return-from present-upload-indices #xFFFFFFFF)))
    (dotimes (h n)
      (let* ((k (+ first (gfx-rewrite-source topology h count)))
             (i (if (= indexed 1) (present-guest-index rsx k) k)))
        (unless (= i #xFFFFFFFF)
          (setq largest (max largest i)))
        (host-vkp-put32 (+ at (* 4 h)) i)))
    (setf (pr-upload p) (+ at (* 4 n)))
    largest))

(defun present-draw (p rsx)
  (declare (type present p) (type rsx rsx))
  (present-frame p)
  (let* ((g (rsx-gfx rsx)) (pg *present-gfx*) (a *present-arena*) (cb (pr-cb p))
         (guest (gfx-ref g primitive topology))
         (topology (present-topology guest))
         (listed (gfx-rewrite-indexed guest))               ; drawn over a list of its vertices
         (indexed (= (gfx-ref g draw kind) (gfx-code draw-kind indexed)))
         (count (gfx-ref g draw count)) (first (gfx-ref g draw first))
         (vertex-offset (max 0 (gfx-ref g draw vertex-offset)))
         (first-base 0) (last 0) (indices 0) (index-count count))
    (declare (type u32 first-base last indices index-count))
    ;; the translated programs (program.lisp), their constants bound; then the
    ;; textures they sample: uploads and layout changes end the rendering
    (unless (or (= topology #xFF) (= count 0))
      (when (= (present-programs p rsx) 0)
        (return-from present-draw (present-skip p 0)))
      (setf (pr-want-read p) 0)
      (present-prepare-textures p rsx (present-program-texture-mask p)))
    (let ((pass-ok (if (or (= topology #xFF) (= count 0)
                           (<= (gfx-ref g viewport 0 width) 0.0) (= (gfx-ref g viewport 0 height) 0.0)
                           (= (gfx-ref g scissor 0 width) 0) (= (gfx-ref g scissor 0 height) 0))
                       0
                       (present-pass p g))))
      (setf (pr-want-read p) 0)
      (when (= pass-ok 0)
        (return-from present-draw (present-skip p 1))))
    ;; non-indexed draws with frequency <= 1 slice vertex uploads to FIRST..FIRST+COUNT-1
    (when (and (not indexed) (= (rsx-immediate-count rsx) 0) (> first 0))
      (let ((ok 1) (used (aref (psh-vs-inputs *present-shaders*) (psh-vs-entry *present-shaders*))))
        (declare (type u1 ok) (type u32 used))
        (dotimes (i 16)
          (when (and (logbitp i used) (= (gfx-ref g vertex-attribute i enable) 1)
                     (> (gfx-ref g vertex-buffer i frequency) 1))
            (setq ok 0)))
        (when (= ok 1)
          (setq first-base first))))
    ;; indices: the guest's, converted, or the list a rewritten topology is drawn over
    (if (or indexed (= listed 1))
        (progn
          (setq indices (present-align p))
          (let ((largest (present-upload-indices p rsx guest (if indexed 1 0) count (- first first-base))))
            (when (= largest #xFFFFFFFF)
              (return-from present-draw (present-skip p 2)))
            (setq last (+ first-base largest (if indexed vertex-offset 0))
                  index-count (gfx-rewrite-count guest count))))
        (setq last (+ first count -1)))
    ;; the pipeline state: the RSX's, with the translated programs and their inputs
    (present-prepare-pipeline-gfx p pg g (psh-vs *present-shaders*) (psh-fs *present-shaders*))
    (unless (= (present-vertex-input p rsx pg first-base last) 0)
      (return-from present-draw (present-skip p 3)))
    (setf (gfx-ref pg primitive topology) topology)
    (when (and (/= topology (gfx-code topology triangle-list))
               (/= topology (gfx-code topology line-list))
               (/= topology (gfx-code topology point-list)))
      (setf (gfx-ref pg primitive restart) (gfx-ref g primitive restart)))
    (progn
      (when (= (present-use-pipeline p a cb pg) 0)
        (return-from present-draw (present-skip p 4)))
      ;; the dynamic state, from the RSX's (deduplicated per command buffer); the viewport is the pass,
      ;; the vertex program puts positions where the RSX's viewport does (isel::rsxspv-vp-window)
      (let* ((x (min (max (gfx-ref g scissor 0 x) 0) (pr-pass-width p)))
             (y (min (max (gfx-ref g scissor 0 y) 0) (pr-pass-height p)))
             (sw (min (gfx-ref g scissor 0 width) (- (pr-pass-width p) x)))
             (sh (min (gfx-ref g scissor 0 height) (- (pr-pass-height p) y))))
        (present-emit-dynamic-state
         p a cb
         0.0 0.0 (float (pr-pass-width p) 1.0) (float (pr-pass-height p) 1.0)
         (gfx-ref g viewport 0 min-depth) (gfx-ref g viewport 0 max-depth)
         x y sw sh
         (gfx-ref pg depth test) (gfx-ref pg depth write) (gfx-ref g depth compare)
         (gfx-ref g raster cull-mode) (gfx-ref g raster front-face)
         (gfx-ref g stencil-face 0 reference) (gfx-ref g stencil-face 0 reference) 1
         (gfx-ref g blend-constant r) (gfx-ref g blend-constant g)
         (gfx-ref g blend-constant b) (gfx-ref g blend-constant a)))
      ;; vertex buffers, and the textures the programs sample
      (pair-bind-upload-vbs *rsx-pc* p)
      (present-bind-textures p rsx (present-program-texture-mask p))
      (if (or indexed (= listed 1))
          (progn
            (vk-emit-index-buffer a cb (present-upload-buffer-of p indices) (present-upload-local p indices)
                                  (gfx-code index-type uint32))
            (vk-emit-draw-indexed a cb index-count 1 0 (if indexed vertex-offset 0) 0))
          (vk-emit-draw a cb count 1 (- first first-base) 0))
      (vka-reset a)
      (present-note-main-targets p rsx)
      (setf (pr-draws p) (+ (pr-draws p) 1))))
  nil)

;;; ---- vertex input (via src/present/paircache.lisp) -----------------------------------------------

(defun present-convert-vertex (code src dst n gbytes hbytes)
  "N vertices of format CODE from big-endian guest SRC (GBYTES apart) to upload DST (HBYTES apart)"
  (declare (type u32 code src dst n gbytes hbytes))
  (present-vk-convert-be :vertex code src dst n gbytes hbytes)
  nil)

(defun present-vertex-element (g i v)
  "the element of array I vertex V reads"
  (declare (type gfx g) (type u8 i) (type u32 v))
  (let ((f (gfx-ref g vertex-buffer i frequency)))
    (cond ((<= f 1) v) ((= (gfx-ref g vertex-buffer i modulo) 1) (mod v f)) (t (floor v f)))))

(defun present-upload-vertices (p rsx g i first-base last)
  "vertices FIRST-BASE..LAST of array I, converted or reused -> upload offset, #xFFFFFFFF when full"
  (declare (type present p) (type rsx rsx) (type gfx g) (type u8 i) (type u32 first-base last))
  (let* ((code (gfx-ref g vertex-attribute i format)) (stride (gfx-ref g vertex-binding i stride))
         (raw-address (wrap 32 (gfx-ref g vertex-buffer i address)))
         (address (if (or (= stride 0) (= first-base 0)) raw-address (wrap 32 (+ raw-address (* stride first-base)))))
         (gbytes (rsx-format-bytes code)) (hbytes (vk-format-host-bytes code :vertex))
         (count (if (= stride 0) 1 (- (+ last 1) first-base)))
         (freq (gfx-ref g vertex-buffer i frequency))
         (fmt (logior code (ash freq 8) (ash (gfx-ref g vertex-buffer i modulo) 31))))
    (declare (type u32 code stride raw-address address gbytes hbytes count freq fmt))
    (pair-upload-vertex-stream
      (*rsx-pc* p code address count stride gbytes hbytes :freq freq :key-fmt fmt
       :run (rsx-runs rsx) :writes (wrap 32 (+ (rsx-transfers rsx) (rsx-blits rsx))) :cache-p t :v-var v :at-var at)
      :packed-form (present-convert-vertex code address at count gbytes hbytes)
      :element-form (present-convert-vertex code (wrap 32 (+ raw-address (* stride (present-vertex-element g i (+ first-base v)))))
                                            (+ at (* v hbytes)) 1 gbytes hbytes))))

(defun present-upload-immediate (p rsx i count)
  "attribute I of the RSX's COUNT immediate vertices, four floats each -> upload offset, #xFFFFFFFF when full"
  (declare (type present p) (type rsx rsx) (type u8 i) (type u32 count))
  (let ((at (present-align p)))
    (when (> (+ at (* count 16)) (pr-upload-size p)) (return-from present-upload-immediate #xFFFFFFFF))
    (dotimes (v count)
      (dotimes (k 4) (host-vkp-put32 (+ at (* 16 v) (* 4 k)) (aref (rsx-immediate rsx) (+ (* 64 v) (* 4 i) k)))))
    (setf (pr-upload p) (+ at (* count 16)))
    at))

(defun present-vertex-constant (p rsx i)
  "attribute I's constant as four floats in the upload buffer -> offset"
  (declare (type present p) (type rsx rsx) (type u8 i))
  (let ((at (present-align p)) (zero 1))
    (declare (type u1 zero))
    (dotimes (k 4) (unless (= (aref (rsx-regs rsx) (+ (ash #x1C00 -2) (* 4 i) k)) 0) (setq zero 0)))
    (dotimes (k 4)
      (host-vkp-put32 (+ at (* 4 k))
                      (if (and (= i 3) (= zero 1)) #x3F800000 (aref (rsx-regs rsx) (+ (ash #x1C00 -2) (* 4 i) k)))))
    (setf (pr-upload p) (+ at 16))
    at))

(defun present-vertex-input (p rsx pg first-base last)
  "every attribute the vertex shader reads into PG and the upload buffer -> 0, or 1 on failure"
  (declare (type present p) (type rsx rsx) (type gfx pg) (type u32 first-base last))
  (let* ((g (rsx-gfx rsx)) (immediate (rsx-immediate-count rsx))
         (used (aref (psh-vs-inputs *present-shaders*) (psh-vs-entry *present-shaders*))) (nbind 0))
    (declare (type u32 immediate used nbind))
    (present-reset-vertex-input pg)
    (dotimes (i 16)
      (when (logbitp i used)
        (let* ((code (gfx-ref g vertex-attribute i format)) (vk (vk-format-of code :vertex))
               (on (and (= immediate 0) (= (gfx-ref g vertex-attribute i enable) 1) (/= code 0))))
          (when (and on (= vk 0)) (return-from present-vertex-input 1))
          (let ((at (cond ((/= immediate 0) (present-upload-immediate p rsx i immediate))
                          (on (present-upload-vertices p rsx g i first-base last))
                          (t (present-vertex-constant p rsx i)))))
            (when (= at #xFFFFFFFF) (return-from present-vertex-input 1))
            (setf (aref (pc-vb-offsets *rsx-pc*) nbind) at)
            (pair-vertex-binding-set pg i nbind (if on vk (vk-value VK_FORMAT_R32G32B32A32_SFLOAT))
                                     (cond ((/= immediate 0) 16)
                                           ((and on (/= (gfx-ref g vertex-binding i stride) 0)) (vk-format-host-bytes code :vertex))
                                           (t 0)))
            (setq nbind (+ nbind 1))))))
    (setf (gfx-ref pg vertex-binding count) nbind (pc-vb-count *rsx-pc*) nbind)
    0))

;;; ---- surfaces, write-back & flips (via src/present/frame.lisp) -----------------------------------

(declaim (type (unsigned-byte 8) *present-write-back*) (type gfx *present-display-gfx*))
(defvar *present-write-back* 1 "1: display buffers are written back to guest memory at each flip")
(defvar *present-display-gfx* (make-gfx) "scratch: a display buffer as texture unit 0")

(defun present-display-target (p rsx)
  "the colour target slot + 1 of the display buffer of the last flip, 0 for none"
  (declare (type present p) (type rsx rsx))
  (let ((b (ldb (byte 3 0) (rsx-flip-buffer rsx))))
    (present-color-target-at p (wrap 32 (+ (rsx-local-base rsx) (aref (rsx-display-offset rsx) b))))))

(defun present-cpu-display-image (p rsx)
  "the display buffer of the last flip uploaded from guest memory -> its image, 0 for none"
  (declare (type present p) (type rsx rsx))
  (let* ((b (ldb (byte 3 0) (rsx-flip-buffer rsx))) (g *present-display-gfx*)
         (w (aref (rsx-display-width rsx) b)) (h (aref (rsx-display-height rsx) b)))
    (when (or (= w 0) (= h 0) (>= b (max 1 (rsx-display-count rsx)))) (return-from present-cpu-display-image 0))
    (setf (gfx-ref g texture 0 enable) 1 (gfx-ref g texture 0 kind) (gfx-code texture-kind d2)
          (gfx-ref g texture 0 format) (rsx-color-format-code 8)
          (gfx-ref g texture 0 address) (wrap 32 (+ (rsx-local-base rsx) (aref (rsx-display-offset rsx) b)))
          (gfx-ref g texture 0 layout) (gfx-code texture-layout linear) (gfx-ref g texture 0 pitch) (aref (rsx-display-pitch rsx) b)
          (gfx-ref g texture 0 width) w (gfx-ref g texture 0 height) h (gfx-ref g texture 0 depth) 1
          (gfx-ref g texture 0 levels) 1 (gfx-ref g texture 0 border) 0)
    (let ((entry (present-texture-image p g 0 2)))
      (if (= entry 0) 0 (aref (pc-tex-image *rsx-pc*) (- entry 1))))))

(defun present-write-back-record (p rsx)
  "record an eager display-buffer readback when synchronous write-back is forced -> target slot + 1, or 0"
  (declare (type present p) (type rsx rsx))
  (when (or (= (present-writeback-sync-p *present-write-back*) 0) (= *present-write-back* 0))
    (return-from present-write-back-record 0))
  (let ((slot (present-display-target p rsx)))
    (when (= slot 0) (return-from present-write-back-record 0))
    (let* ((i (- slot 1)) (code (aref (pr-target-format p) i)))
      (when (= (vk-format-transform code :color) 1) (return-from present-write-back-record 0))
      (if (= (host-vkp-read-image (aref (pr-target-image p) i) (aref (pr-target-width p) i)
                                  (aref (pr-target-height p) i) 0 (rsx-format-bytes code))
             0)
          slot 0))))

(defun present-write-back-slot (p rsx slot pitch)
  "read back colour target SLOT into guest memory at PITCH -> 1 if written back, 0 otherwise"
  (declare (type present p) (type rsx rsx) (type u32 slot pitch))
  (let* ((i (- slot 1)) (code (aref (pr-target-format p) i))
         (wrote (present-writeback-slot p slot (rsx-format-bytes code) pitch)))
    (declare (type u32 i code wrote))
    (when (= wrote 0) (return-from present-write-back-slot 0))
    (rsx-display-wrote rsx (wrap 32 (aref (pr-target-address p) i)) wrote)
    1))

(defun present-write-back-display (p rsx slot finish-p)
  "defer (FINISH-P nil) or finish (FINISH-P t) display write-back for target SLOT"
  (declare (type present p) (type rsx rsx) (type u32 slot))
  (unless (= slot 0)
    (let* ((i (- slot 1)) (code (aref (pr-target-format p) i))
           (b (ldb (byte 3 0) (rsx-flip-buffer rsx)))
           (wrote (present-writeback-display p slot (rsx-format-bytes code) (aref (rsx-display-pitch rsx) b)
                                             *present-write-back* finish-p)))
      (declare (type u32 i code b wrote))
      (rsx-display-wrote rsx (wrap 32 (aref (pr-target-address p) i)) wrote)))
  nil)

(defun present-note-main-targets (p rsx)
  "record any small main-memory colour attachment drawn in this pass for flip write-back"
  (declare (type present p) (type rsx rsx))
  (let* ((pc *rsx-pc*) (g (rsx-gfx rsx)) (n (min 4 (gfx-ref g color-target count)))
         (w (gfx-ref g pass width)) (h (gfx-ref g pass height)) (local (rsx-local-base rsx)))
    (declare (type u32 n w h local))
    (dotimes (i n)
      (unless (= (aref (pr-pass-color p) i) 0)
        (let ((addr (gfx-ref g attachment i address)))
          (when (and (/= addr 0) (< addr local))
            (let* ((code (gfx-ref g color-target i format)) (size (* w h (rsx-format-bytes code))))
              (when (and (> size 0) (<= size 65536) (/= (vk-format-transform code :color) 1))
                (let ((found 0))
                  (declare (type u1 found))
                  (dotimes (k (pc-main-count pc))
                    (when (= (aref (pc-main-addrs pc) k) addr)
                      (setf (aref (pc-main-pitches pc) k) (gfx-ref g attachment i pitch))
                      (setq found 1)))
                  (when (and (= found 0) (< (pc-main-count pc) 8))
                    (let ((k (pc-main-count pc)))
                      (setf (aref (pc-main-addrs pc) k) addr (aref (pc-main-pitches pc) k) (gfx-ref g attachment i pitch)
                            (pc-main-count pc) (+ k 1))))))))))))
  nil)

(defun present-flush-main-targets (p rsx)
  "write back small main-memory colour targets rendered this frame into guest RAM"
  (declare (type present p) (type rsx rsx))
  (let* ((pc *rsx-pc*) (n (pc-main-count pc)))
    (declare (type u32 n))
    (setf (pc-main-count pc) 0)
    (unless (or (= *present-write-back* 0) (= n 0))
      (dotimes (k n)
        (let ((slot (present-target-at-for p (aref (pc-main-addrs pc) k) 0)))
          (unless (= slot 0) (present-write-back-slot p rsx slot (aref (pc-main-pitches pc) k)))))))
  nil)

(defun present-target-containing (p address)
  "the colour target slot + 1 whose memory range contains guest ADDRESS, 0 for none"
  (declare (type present p) (type u64 address))
  (dotimes (i (pr-target-count p) 0)
    (let* ((base (aref (pr-target-address p) i)) (code (aref (pr-target-format p) i))
           (size (* (aref (pr-target-width p) i) (aref (pr-target-height p) i) (rsx-format-bytes code))))
      (when (and (>= address base) (< address (+ base size))
                 (not (vk-depth-format-p (present-surface-vk-format code))))
        (return (+ i 1))))))

(defun present-sync (p rsx)
  "write back the colour target to guest memory on sync / NV3089_IMAGE_IN"
  (declare (type present p) (type rsx rsx))
  (let* ((pc *rsx-pc*) (req (rsx-sync-addr rsx)) (g (rsx-gfx rsx)) (c0 (gfx-ref g attachment 0 address))
         (main-c0 (if (and (= req 0) (/= c0 0) (< c0 (rsx-local-base rsx))) 1 0)))
    (declare (type u32 req) (type u64 c0) (type u1 main-c0))
    (when (or (= *present-write-back* 0) (= (pr-draws p) (pc-sync-draws pc))
              (and (= req 0) (= main-c0 0) (= (present-writeback-sync-p *present-write-back*) 0)))
      (return-from present-sync nil))
    (let ((address (if (/= req 0) req c0)) (pitch (if (/= req 0) 0 (gfx-ref g attachment 0 pitch))))
      (when (= address 0) (return-from present-sync nil))
      (let ((slot (if (/= req 0) (present-target-containing p address) (present-target-at-for p address 0))))
        (when (and (/= slot 0) (= (present-write-back-slot p rsx slot pitch) 1))
          (let ((base (aref (pr-target-address p) (- slot 1))))
            (setf (pc-sync-draws pc) (pr-draws p))
            (dotimes (k (pc-main-count pc))
              (when (= (aref (pc-main-addrs pc) k) base) (setf (aref (pc-main-addrs pc) k) 0))))))))
  nil)

(defun present-display-image (p rsx)
  "the image the display buffer of the last flip is: the colour target at its address, or its memory uploaded"
  (declare (type present p) (type rsx rsx))
  (let ((slot (present-display-target p rsx)))
    (if (= slot 0) (present-cpu-display-image p rsx) (aref (pr-target-image p) (- slot 1)))))

(defun present-flip (p rsx)
  (declare (type present p) (type rsx rsx))
  (present-frame p)
  (present-flush-main-targets p rsx)
  (let* ((slot (present-display-target p rsx)) (sync (present-writeback-sync-p *present-write-back*)))
    (declare (type u32 slot) (type u1 sync))
    (when (or (= slot 0) (= sync 1)) (present-end-pass p))
    (let* ((image (if (= slot 0) (present-cpu-display-image p rsx) (aref (pr-target-image p) (- slot 1))))
           (written (if (= sync 1) (present-write-back-record p rsx) 0)))
      (present-frame-end p image)
      (if (/= written 0)
          (present-write-back-display p rsx written t)
          (present-write-back-display p rsx slot nil))))
  nil)
