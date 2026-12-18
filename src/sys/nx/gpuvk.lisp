;;;; gpuvk.lisp - the Switch's GPU drawn through the presenter: the 3D engine's events bound to src/present.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors (render-target corner read in place, kept texture parts,
;;;;   and vertex-texture continuations, [SCARLETNX]).
;;;;
;;;; The 3D engine (src/dev/gpu/nvgpu/draw.lisp) derives the abstract graphics
;;;; state (src/core/gfx.lisp) at each draw and clear, and calls
;;;; (MX-EVENT CH KIND). On the Switch the presenter is its consumer, so
;;;; this file defines MX-EVENT again over the presenter's entry points, as
;;;; the PS3's src/sys/ps3/present.lisp does for the RSX. There is no pair
;;;; file between the Maxwell GPU and Vulkan: the state that reaches the
;;;; presenter is the abstract one, and the presenter's own code does the
;;;; rest, as for every GPU.
;;;;
;;;;   clear    PRESENT-CLEAR of the state: the rendering to its targets (one
;;;;            image for each address, size and format; the formats are
;;;;            src/dev/gpu/nvgpu/fmtgfx.lisp's DEFTEXFMTs, their Vulkan formats
;;;;            the build's plans), then vkCmdClearAttachments, or a draw of
;;;;            the rectangle for a clear of some colour channels only
;;;;   draw     the two programs translated (step 9f: MXSPV, below; slot 0,
;;;;            VertexA, as the vertex stage's prefix, its header joined
;;;;            with B's by MX-SPH-DUAL), cached by the program cache
;;;;            (src/present/progs.lisp), the data block of the constant
;;;;            banks bound, and the draw made by PRESENT-DRAW
;;;;            (src/present/pdraw.lisp). A draw whose program is not
;;;;            translated is refused: counted in *MX-VK-UNSHADED* by reason
;;;;            (*MX-VK-WHY*) and in the presenter's skipped draws (reason
;;;;            0), said once. A program whose control flow the translator
;;;;            refuses is refused (spvxlf.lisp), as is a draw with no pixel
;;;;            program. Integer vertex attributes, integer colour targets and
;;;;            integer textures adapt the translated SPIR-V module's interface
;;;;            types (UINT / SINT with OpBitcast) keyed by the program cache
;;;;   launch   a compute launch is not run (counted by compute.lisp)
;;;;
;;;; The GPU engines' writes to memory (MX-WROTE, puller.lisp) go to the
;;;; presenter's texture cache (src/present/texcache.lisp) by GPU address,
;;;; the address a texture header names: a texture they write over is
;;;; uploaded again at its next use, and to the program cache through the
;;;; same page buckets. The CPU's stores are not sent yet: the program cache
;;;; checks a program's bytes at each use (progs.lisp).
;;;;
;;;; A draw's vertex buffers and constant buffers are named by GPU address
;;;; in the abstract state; the presenter's generic input (src/present/
;;;; input.lisp) stages their bytes through PRESENT-GUEST-PUT, which this
;;;; file defines over the GPU's address space: page by page through the
;;;; GMMU (the pages of a buffer need not be adjacent in guest memory), a
;;;; page not mapped read as zeros (counted by the puller's MX-UNMAPPED).
;;;; The bytes go a word at a time through HOST-VKP-PUT32 (TODO: one copy
;;;; of a page from the wide space, a host of the device layer, when the
;;;; open changes to src/present/hosts.lisp are in).
;;;;
;;;; A block linear texture is laid out in rows on the GPU by the detile
;;;; shader that src/present/detile.lisp writes from MX-BL-OFFSET itself
;;;; (MX-BL-DETILE, below): its four words are the row's bytes, the rows,
;;;; and the block's height and depth (log2 GOBs).
;;;;
;;;; A texture unit is made by a handle (MX-VK-TEXTURE: which handles a
;;;; draw reads is its programs' to say, a later step; a caller gives them).
;;;; A texture goes through the presenter's generic cache: when it is new or
;;;; written over, every face (6 for a cube) and mip level is put into the
;;;; upload space page by page, laid out by MX-BL-DETILE (block linear, with
;;;; GM20B per-level block height/depth shrinking and cube layer-stride
;;;; alignment) or as it is (pitch, one put a row), and copied into its image.
;;;; Not made yet (the unit off, counted in *MX-VK-TEX-REFUSED*, said once):
;;;; a format with no Vulkan or decode plan, a non-square cube, a texture
;;;; whose level 0 exceeds the detile window (even slice by slice), or one
;;;; with no room in the frame's upload space.
;;;;
;;;; The guest memory behind a target is not read or written, as for the RSX
;;;; (src/present/README.md, "Images"): a target the CPU draws or reads
;;;; shows the presenter's image only. NVN's QueuePresentTexture shows one
;;;; (MX-SHOW, below, through vi's VI-SHOW-GPU): the target at the window
;;;; texture's GPU address, of its size, as the frame's end. The binder's
;;;; frames (vi's buffer queue) are not shown yet.

(in-package :dev.gpu.nvgpu)

(declaim (type (unsigned-byte 64) *mx-vk-unshaded* *mx-vk-drawn*)
         (type (simple-array (unsigned-byte 64) (10)) *mx-vk-why*))
(defparameter *mx-vk-unshaded* 0)        ; draws not drawn: a program not translated (the reasons in *MX-VK-WHY*)
(defparameter *mx-vk-drawn* 0)           ; draws drawn
;; the programs refused, by reason: 0 the slot off, 1 the header (MX-SPH-IFACE), 2 the translator (its reason
;; said: flow, a word with no place in the interface, ...), 3 the module, 4 a vertex attribute of an integer type,
;; 5 the data block, 6 an integer colour target, 7 a texture unit not made (MX-VK-UNITS: the handle, the header, the
;; image, or a form the texture's kind or format cannot take), 8 an integer texture (the modules sample floats)
(defparameter *mx-vk-why* (make-array 10 :element-type '(unsigned-byte 64) :initial-element 0))

(declaim (type (unsigned-byte 64) *mx-vk-corner-in-place* *mx-vk-corner-copy*)
         (type (simple-array (unsigned-byte 64) (8)) *mx-vk-corner-why*)
         (type (unsigned-byte 32) *mx-vk-fs-corner* *mx-vk-fixed-data* *mx-vk-data-at*))
(defparameter *mx-vk-corner-in-place* 0)
(defparameter *mx-vk-corner-copy* 0)
(defparameter *mx-vk-corner-why* (make-array 8 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-vk-fs-corner* 0)
(defparameter *mx-vk-fixed-data* 0)
(defparameter *mx-vk-data-at* 0)

(defun mx-vk-unshaded (p why)
  "a draw whose programs are not translated, or whose data is not made: refused, counted, said once"
  (declare (type present:present p) (type (unsigned-byte 8) why))
  (setq *mx-vk-unshaded* (+ *mx-vk-unshaded* 1))
  (setf (aref *mx-vk-why* why) (+ (aref *mx-vk-why* why) 1))
  (present:present-skip p 0)
  (when (mx-say-once 46)
    (say 0 "maxwell: a draw is not drawn: a program of it is not translated to SPIR-V (counted by reason)"))
  nil)

(declaim (type (simple-array (unsigned-byte 32) (20)) *mx-sph-a* *mx-sph-b* *mx-sph*)
         (type (simple-array (unsigned-byte 64) (2)) *mx-vk-mask*))
(defvar *mx-sph-a* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-sph-b* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *mx-sph* (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *mx-vk-mask* (make-array 2 :element-type '(unsigned-byte 64) :initial-element 0)) ; this draw's banks
(declaim (type (simple-array (unsigned-byte 32) (2)) *mx-vk-entry*))
(defparameter *mx-vk-entry* (make-array 2 :element-type '(unsigned-byte 32) :initial-element 0)) ; their cache entries

(defun mx-vk-vs-base-key (ch)
  "bitmask of enabled vertex attribute numeric kinds (bits 0..31), fixed point-size mode (bits 40..41),
   and non-default viewport coordinate swizzle (bits 44..59, bit 60 active)"
  (declare (type (unsigned-byte 32) ch))
  (let ((gfx *mx-gfx*) (key 0))
    (declare (type (unsigned-byte 64) key))
    (dotimes (i 16)
      (when (= (gs vertex-attribute i enable) 1)
        (let ((nk (isa.vk:vk-format-numeric-kind (isa.vk:vk-format-of (gs vertex-attribute i format) :vertex))))
          (declare (type (unsigned-byte 8) nk))
          (unless (= nk 0)
            (setq key (logior key (ash nk (* 2 i))))))))
    (let ((fps (mx-fixed-point-size-p ch gfx)))
      (declare (type (unsigned-byte 8) fps))
      (unless (= fps 0)
        (setq key (logior key (ash fps 40)))))
    (logior key (mx-vs-swizzle-key ch))))

(defun mx-vk-fs-base-key ()
  "bitmask of active colour target numeric kinds (bits 16..23 for targets 0..3) plus alpha-test op (bits 24..26)"
  (let ((gfx *mx-gfx*) (key 0))
    (declare (type (unsigned-byte 64) key))
    (dotimes (i (min 4 (gs color-target count)))
      (let ((nk (isa.vk:vk-format-numeric-kind (present:present-surface-vk-format (gs color-target i format)))))
        (declare (type (unsigned-byte 8) nk))
        (unless (= nk 0)
          (setq key (logior key (ash nk (+ 16 (* 2 i))))))))
    (let ((at (gfx-alpha-test-code gfx)))
      (declare (type (unsigned-byte 8) at))
      (unless (= at 0)
        (setq key (logior key (ash at 24)))))
    key))

(defmacro mx-say-op (op)
  "write the active shader ISA instruction index OP's lowercase mnemonic"
  (let ((g (gensym "OP"))
        (isa (if (find-package :sm86vk)
                 (or (find-symbol "SM86" :isa.nvsass) (error "isa.nvsass lacks SM86"))
                 (or (find-symbol "SM53" :isa.nvsass) (error "isa.nvsass lacks SM53")))))
    `(let ((,g ,op))
       (declare (type (signed-byte 32) ,g))
       (case ,g
         ,@(loop for i in (isa-insn-list isa)
                 collect `(,(insn-index i) (host-write-string ,(string-downcase (symbol-name (insn-name i))))))
         (otherwise (host-write-string "?")))
       nil)))

(defmacro mx-sm86vk-why-form ()
  "Expand to the active shader translator's failure reason slot at macroexpansion time."
  (let ((pkg (find-package :sm86vk)))
    (if pkg
        `(,(or (find-symbol "SM86SPV-WHY" :isel) (error "isel lacks SM86SPV-WHY"))
          ,(or (find-symbol "*SM86VK-XL*" pkg) (error "sm86vk lacks *SM86VK-XL*")))
        `(isel::mxspv-why ,(or (find-symbol "*MX-XL*" :isa.nvsass) (error "isa.nvsass lacks *MX-XL*"))))))

(defmacro mx-define-vk-translate ()
  "Define MX-VK-TRANSLATE parameterized over the active SPVXL translator (SM86VK when loaded, else SM53 MXSPV)."
  (let* ((pkg (find-package :sm86vk))
         (sm86 (not (null pkg)))
         (pfx (if sm86 "SM86SPV-" "MXSPV-"))
         (hdr (if sm86 32 20))
         (stride (if sm86 4 2))
         (xl (if sm86 (or (find-symbol "*SM86VK-XL*" pkg) (error "sm86vk lacks *SM86VK-XL*")) (or (find-symbol "*MX-XL*" :isa.nvsass) (error "isa.nvsass lacks *MX-XL*"))))
         (refused (if sm86
                      (or (find-symbol "*SM86-SPH4-REFUSED*" :isa.nvsass) (error "isa.nvsass lacks *SM86-SPH4-REFUSED*"))
                      '*mx-sph-refused*)))
    (flet ((slot (name)
             (or (find-symbol (concatenate 'string pfx name) :isel)
                 (error "isel lacks ~A~A" pfx name)))
           (s86 (name)
             (or (find-symbol name pkg) (error "sm86vk lacks ~A" name))))
      `(defun mx-vk-translate (p stage a b &optional (key 0))
         "the module of STAGE's program at GPU address B (A its VertexA, 0 for none), translated with KEY -> its cache
          entry, its handle 0 when it failed"
         (declare (type present:present p) (type (unsigned-byte 8) stage) (type (unsigned-byte 64) a b key))
         (let* ((x ,xl) (half (if (= a 0) 4096 2048)) (h 0))
           (declare (type (unsigned-byte 32) half) (type (unsigned-byte 64) h))
           ;; set 0's units: the fragment stage's 0 .. 15, the vertex stage's 16 .. 19 (docs/shade.md)
           (multiple-value-bind (ubase ucount) (isel:mxgfx-stage-unit-range stage)
             (declare (type (unsigned-byte 8) ubase ucount))
             (setf (,(slot "ARRAY-BASE") x) (* 18 (isel:mxgfx-stage-cbuf-group stage))
                   (,(slot "UNIT-BASE") x) ubase
                   (,(slot "UNIT-COUNT") x) ucount
                   (,(slot "CORNER-SLOTS") x) (if (= stage (gfx-code shade-stage fragment)) (logand key #xFFFF) 0)
                   (,(slot "FIXED-POINT-SIZE") x) (if (= stage (gfx-code shade-stage vertex)) (ldb (byte 2 40) key) 0)
                   (,(slot "ALPHA-TEST") x) (if (= stage (gfx-code shade-stage fragment)) (ldb (byte 3 24) key) 0)))
           (if (= ,(if sm86
                       `(,(s86 "SM86VK-SETUP") stage a b half)
                       `(progn
                          (setf (,(slot "STAGE") x) stage)
                          (isel:mxgfx-sph-prepare a b *mx-sph-a* *mx-sph-b* *mx-sph* stage
                                                  (,(slot "IFACE") x) (,(slot "IN-MAP") x)
                                                  (,(slot "IN-SCALE") x) (,(slot "OUT-WORD") x) (,(slot "OUT-REG") x))))
                  0)
               (setf (,(slot "WHY") x) 255)
               (progn
                 ;; the parts' words: VertexA's from word 0, the program's after it (or from word 0)
                 ,@(if sm86
                       `((let ((k 0))
                           (declare (type (unsigned-byte 32) k))
                           (unless (= a 0)
                             (,(s86 "SM86VK-LOAD-CODE") a 0 half)
                             (setq k 1))
                           (,(s86 "SM86VK-LOAD-CODE") b (* k half) half)
                           (when (= k 0)
                             (setf (aref (,(slot "PART-ENTRY") x) 0) 0 (aref (,(slot "PART-END") x) 0) half))))
                       `((setf (,(slot "PARTS") x)
                               (mx-load-shader-parts a b half (,(slot "CODE") x)
                                                     (,(slot "PART-ENTRY") x) (,(slot "PART-END") x)))))
                 (let ((n (,(slot "TRANSLATE-PARTS") x 0)))
                   (declare (type (unsigned-byte 32) n))
                   (when (and (/= n 0)
                              (if (= stage (gfx-code shade-stage vertex))
                                  (or (/= (logand key #x000000FFFFFFFFFF) 0)
                                      (= (ldb (byte 1 60) key) 1))
                                  (/= (logand key #xFFFFFFFF00FF0000) 0)))
                     (setq n (present:present-spv-adapt-interface (,(slot "SH") x) stage key
                                                                  (,(slot "UNIT-BASE") x) (,(slot "UNIT-COUNT") x)
                                                                  (,(slot "WORDS") x) n))
                     (when (= n 0) (setf (,(slot "WHY") x) 254)))
                   (unless (= n 0)
                     (let* ((ar present::*present-arena*) (code (isa.vk:vk-alloc ar "uint32_t" n)))
                       (if (= (isa.vk:vka-overflow ar) 1)
                           (isa.vk:vka-reset ar)
                           (progn
                             (dotimes (i n)
                               (isa.vk:vk-set ar "uint32_t" (isa.vk:vk-elt "uint32_t" code i)
                                              (aref (,(slot "WORDS") x) i)))
                             (setq h (isa.vk:vk-emit-shader-module ar (present:pr-device p) code (* 4 n)))
                             (isa.vk:vka-reset ar))))
                     (when (= h 0) (setf (,(slot "WHY") x) 254))))))
           ;; the bytes it read: the headers and each part to its last word (or to fail-pc on translation failure so a
           ;; different shader loaded at the same address with the same SPH header never hits a cached failure)
           (let* ((why (,(slot "WHY") x))
                  (fpc (,(slot "FAIL-PC") x))
                  (last-p (if (> (,(slot "PARTS") x) 0) (- (,(slot "PARTS") x) 1) 0)))
             (declare (type (unsigned-byte 32) why fpc last-p))
             (multiple-value-bind (wb wa hash lo span)
                 (mx-prog-span-hash a b ,hdr ,stride half why fpc
                                            (aref (,(slot "PART-ENTRY") x) last-p)
                                            (aref (,(slot "PART-LAST") x) last-p)
                                            (aref (,(slot "PART-LAST") x) 0))
               (declare (type (unsigned-byte 32) wb wa) (type (unsigned-byte 64) hash lo span))
               (let ((i (present::progs-store b a stage key hash lo span h
                                              (if (= h 0) 0 (,(slot "BANK-MASK") x))
                                              (logior wb (ash wa 32)))))
               (declare (type (unsigned-byte 32) i))
               (unless (= present::*progs-evicted* 0)
                 (present:present-retire-shader p present::*progs-evicted*))
               ;; the units the module samples: the handle word, the sample's flags and dimension (MX-VK-UNITS)
               (unless (= h 0)
                 (when (= stage (gfx-code shade-stage fragment))
                   (present::progs-set-corner i (,(slot "TEX-CORNER-MASK") x)))
                 (let ((f (isa.spirv::sps-iface (,(slot "SH") x))))
                   (dotimes (k (,(slot "UNIT-COUNT") x))
                     (let ((w (aref (,(slot "TEX-WORD") x) k))
                           (bt (aref (,(slot "TEX-BINDLESS") x) k))
                           (u (+ (,(slot "UNIT-BASE") x) k)))
                       (declare (type (unsigned-byte 32) w u) (type (unsigned-byte 64) bt))
                       (unless (= w #xFFFFFFFF)
                         (present::progs-set-unit-bindless i u bt)
                         (present::progs-set-unit i u (isel:mxgfx-pack-unit-word w (aref (sif-sampler-flags f) u)
                                                                                 (aref (sif-sampler-dim f) u))))))))
               ;; reason 255: the translator did not run, so its word is not said; the header's reason is (sph.lisp)
               (when (and (= h 0) (>= lib:*fmt-verbose* 1))
                 (if (= (,(slot "WHY") x) 255)
                     (let ((r ,refused))
                       (declare (type (unsigned-byte 32) r))
                       (say-on 0 "maxwell: the program at 0x" (hex b 10) " (stage " (udec stage) ") is not translated: reason 255, ")
                       (case (ash r -12)
                         (1 (say 0 "the header's output word at 0x" (hex (logand r #xFFF) 3) " has no place"))
                         (2 (say 0 "the header's input word at 0x" (hex (logand r #xFFF) 3) " has no place"))
                         (3 (say 0 "two interpolations in the generic vector at 0x" (hex (logand r #xFFF) 3)))
                         (4 (say 0 "the header's type is not the stage's"))
                         (otherwise (say 0 "more than 32 slots"))))
                     (progn
                       (say 0 "maxwell: the program at 0x" (hex b 10) " (stage " (udec stage) ") is not translated: reason "
                            (udec (,(slot "WHY") x)) " at word " (udec (,(slot "FAIL-PC") x)))
                       (when (>= lib:*fmt-verbose* 2)
                         (say-on 2 "maxwell:   op ")
                         (mx-say-op (,(slot "FAIL-OP") x))
                         ,(if sm86
                              `(let ((w (aref (,(slot "CODE") x) (,(slot "FAIL-PC") x))))
                                 (say 2 " word 0x" (hex (ldb (byte 64 64) w) 16) (hex (ldb (byte 64 0) w) 16)))
                              `(say 2 " word 0x" (hex (aref (,(slot "CODE") x) (,(slot "FAIL-PC") x)) 16)))))))
               i))))))))

(mx-define-vk-translate)

(defun mx-vk-program (p ch stage &optional (key 0))
  "the module of channel CH's program of STAGE in *MX-GFX* -> its handle, 0 when refused (counted by reason); its
   banks in *MX-VK-MASK*"
  (declare (type present:present p) (type (unsigned-byte 32) ch) (type (unsigned-byte 8) stage)
           (type (unsigned-byte 64) key) (ignorable ch))
  (let* ((gfx *mx-gfx*) (b (gs program stage identity)) (a (gs program stage prefix)))
    (declare (type (unsigned-byte 64) b a))
    (macrolet ((unshaded (r) `(mx-vk-unshaded p ,r)))
      (present::progs-resolve b a stage key mx-program-hash
                              (mx-vk-translate p stage a b key)
                              *mx-vk-mask* *mx-vk-entry* (mx-sm86vk-why-form) unshaded))))

;; the upload space at AT := BYTES from GPU address GVA, a page at a time (the upload buffer zeroed where no page is)
(defun present::present-guest-put (at gva bytes)
  (declare (type (unsigned-byte 32) at bytes) (type (unsigned-byte 64) gva))
  (let ((done 0))
    (declare (type (unsigned-byte 32) done))
    (loop while (< done bytes)
          do (let* ((va (+ gva done)) (n (min (- bytes done) (- 4096 (logand va 4095)))) (cpu (gmmu-translate va)))
               (declare (type (unsigned-byte 64) va cpu) (type (unsigned-byte 32) n))
               (if (= cpu 0)
                   (progn (mx-unmapped va) (dotimes (k n) (present:host-vkp-put8 (+ at done k) 0)))
                   (let ((a (ldb (byte 39 0) cpu)) (k 0))
                     (declare (type (unsigned-byte 64) a) (type (unsigned-byte 32) k))
                     ;; words, then the bytes past the last whole word
                     (loop while (<= (+ k 4) n)
                           do (present:host-vkp-put32 (+ at done k) (wmem-read 32 (+ a k))) (setq k (+ k 4)))
                     (loop while (< k n)
                           do (present:host-vkp-put8 (+ at done k) (wmem-read 8 (+ a k))) (setq k (+ k 1)))))
               (setq done (+ done n)))))
  1)

;; *PRESENT-IDX-SCRATCH* at 0 := BYTES from GPU address GVA, page by page (zeroed where no page is)
(defun present::present-guest-get (gva bytes)
  (declare (type (unsigned-byte 32) bytes) (type (unsigned-byte 64) gva))
  (when (> bytes present::+present-input-most+)
    (return-from present::present-guest-get 0))
  (let ((done 0) (buf present::*present-idx-scratch*))
    (declare (type (unsigned-byte 32) done))
    (loop while (< done bytes)
          do (let* ((va (+ gva done)) (n (min (- bytes done) (- 4096 (logand va 4095)))) (cpu (gmmu-translate va)))
               (declare (type (unsigned-byte 64) va cpu) (type (unsigned-byte 32) n))
               (if (= cpu 0)
                   (progn (mx-unmapped va) (dotimes (k n) (setf (aref buf (+ done k)) 0)))
                   (let ((a (ldb (byte 39 0) cpu)) (k 0))
                     (declare (type (unsigned-byte 64) a) (type (unsigned-byte 32) k))
                     (loop while (<= (+ k 4) n)
                           do (let ((w (wmem-read 32 (+ a k))))
                                (declare (type (unsigned-byte 32) w))
                                (setf (aref buf (+ done k)) (logand w #xFF)
                                      (aref buf (+ done k 1)) (logand (ash w -8) #xFF)
                                      (aref buf (+ done k 2)) (logand (ash w -16) #xFF)
                                      (aref buf (+ done k 3)) (logand (ash w -24) #xFF)))
                              (setq k (+ k 4)))
                     (loop while (< k n)
                           do (setf (aref buf (+ done k)) (wmem-read 8 (+ a k))) (setq k (+ k 1)))))
               (setq done (+ done n)))))
  1)

;; the block linear layout's detile shader: (x y z) and the layout's words WB H BH BD
(present::define-detile mx-bl-detile mx-bl-offset 4)

(defmacro mx-vk-valid-va-p (addr)
  "true when ADDR is a non-zero 40-bit Maxwell GMMU virtual address"
  `(/= (isel:mxgfx-valid-va-p ,addr) 0))

(defun mx-wrote (gva bytes)
  "an engine's or CPU flush's write: invalidate textures and any cached render target over [GVA, GVA + BYTES)"
  (declare (type (unsigned-byte 64) gva bytes))
  (present:texcache-mark-dirty-range gva bytes gmmu-translate)
  (present:present-invalidate-targets present:*present* gva bytes present:present-vkcache-views-drop)
  nil)

(defun mx-before-read (gva bytes)
  "flush any dirty render target overlapping [GVA, GVA + BYTES) back to guest memory"
  (declare (type (unsigned-byte 64) gva bytes))
  (let ((p present:*present*))
    (when (and (= (present:pr-open p) 1) (> bytes 0) (/= (present:rtcache-dirty-p) 0))
      (mx-vk-sync-targets p gva bytes)))
  nil)

(defun mx-flush-targets ()
  "flush all dirty render targets back to guest memory"
  (let ((p present:*present*))
    (when (and (= (present:pr-open p) 1) (/= (present:rtcache-dirty-p) 0))
      (mx-vk-sync-targets p 0 0)))
  nil)

(defun mx-query-zpass-p ()
  "1 when the Vulkan presenter is open and supports ZPASS_PIXEL_CNT occlusion queries"
  (if (= (present:pr-open present:*present*) 1) 1 0))

(defun mx-query-zpass ()
  "flush pending draws, wait for GPU completion, and return the accumulated ZPASS_PIXEL_CNT sample count"
  (let ((p present:*present*))
    (when (= (present:pr-open p) 0)
      (return-from mx-query-zpass 0))
    (present:present-flush p)
    (present:host-vkp-wait)
    (present:host-vkp-query-read)))

(defun mx-query-zpass-clear ()
  "reset the accumulated ZPASS_PIXEL_CNT sample count"
  (when (= (present:pr-open present:*present*) 1)
    (present:host-vkp-query-clear))
  nil)

(declaim (type (unsigned-byte 64) *mx-vk-tex-refused* *mx-vk-tex-made*))
(defparameter *mx-vk-tex-refused* 0)    ; texture units the presenter could not make (the reasons above)
(defparameter *mx-vk-tex-made* 0)       ; images uploaded (new or written over)

(defmacro mx-tex-uput (bytes base off val)
  (case bytes
    (1 `(present:host-vkp-put8 (+ ,base ,off) ,val))
    (2 `(present:host-vkp-put16 (+ ,base ,off) ,val))
    (4 `(present:host-vkp-put32 (+ ,base ,off) ,val))
    (8 `(let ((v64 ,val))
          (present:host-vkp-put32 (+ ,base ,off) (ldb (byte 32 0) v64))
          (present:host-vkp-put32 (+ ,base ,off 4) (ldb (byte 32 32) v64))))))

(defun mx-vk-tex-refuse (gfx u why)
  "unit U not made: counted, its reason WHY said once (bits 56 to 59 of the puller's) -> 0"
  (declare (type gfx gfx) (type (unsigned-byte 32) u) (type (unsigned-byte 8) why))
  (setf (gs texture u enable) 0)
  (setq *mx-vk-tex-refused* (+ *mx-vk-tex-refused* 1))
  (when (mx-say-once (+ 56 why))
    (case why
      (0 (say 0 "maxwell: a texture whose host format needs a repack is not made yet (counted)"))
      (1 (say 0 "maxwell: a non-square cube texture is not made (counted)"))
      (2 (say 0 "maxwell: a texture past 16 MiB of guest bytes, or its image, is not made (counted)"))
      (otherwise (say 0 "maxwell: a texture with no room in the frame's upload space is not made (counted)"))))
  0)

(defun mx-vk-upload-region (p image gva code host-vkf dec-kind out-bpp tx-mode host-bpp bpp w h
                            base-w base-h base-d layers-total levels-total tex-flags level layer
                            d-slice y-base z-base reg-size lin-bytes dec-bytes repack-bytes
                            wb rows full-rows bl bh bd pitch srgb-astc st-off has-ds-stencil
                            can-flush gather-slice gather-band band-gy0 band-ngobs)
  "stage, detile/decode and upload a sub-region at LEVEL, LAYER, (0, Y-BASE, Z-BASE) of size W x H x D-SLICE
   (creating IMAGE if 0) -> image, 0 if upload space exhausted, or #xFFFFFFFE if texture creation fails"
  (declare (type present:present p)
           (type (unsigned-byte 32) image code host-vkf dec-kind out-bpp tx-mode host-bpp bpp w h
                 base-w base-h base-d layers-total levels-total tex-flags level layer
                 d-slice y-base z-base wb rows full-rows bh bd pitch srgb-astc band-gy0 band-ngobs)
           (type (unsigned-byte 64) gva reg-size lin-bytes dec-bytes repack-bytes)
           (type (signed-byte 32) st-off)
           (type u8 bl has-ds-stencil can-flush gather-slice gather-band))
  (let* ((lin-words (logand (+ (floor (+ (wrap 32 lin-bytes) 3) 4) 3) (lognot 3)))
         (hdr-bytes (if (/= dec-kind 0) (if (= bl 1) (* 256 (+ 1 d-slice)) (if (> d-slice 1) (* 256 d-slice) 64)) 64))
         (at (cond ((/= tx-mode 0)
                    (present:present-reserve-upload p image 0 (wrap 32 repack-bytes) 0 can-flush))
                   ((/= dec-kind 0)
                    (if (= bl 1)
                        (present:present-reserve-upload p image 1 (+ (wrap 32 reg-size) (- hdr-bytes 64))
                                                        (wrap 32 (+ (* 4 lin-words) dec-bytes)) can-flush)
                        (present:present-reserve-upload p image 1 (+ (wrap 32 lin-bytes) (- hdr-bytes 64))
                                                        (wrap 32 dec-bytes) can-flush)))
                   ((= bl 1)
                    (present:present-reserve-upload p image 1 (wrap 32 reg-size) (wrap 32 lin-bytes) can-flush))
                   (t
                    (present:present-reserve-upload p image 0 (wrap 32 lin-bytes) 0 can-flush))))
         (dst 0)
         (detile-bh (if (= gather-band 1) 0 bh))
         (detile-bd (if (or (= gather-slice 1) (= gather-band 1)) 0 bd))
         (pitch64 pitch) (rows64 rows)
         (pitch-slice (* pitch64 rows64)))
    (declare (type (unsigned-byte 32) lin-words hdr-bytes at dst detile-bh detile-bd)
             (type (unsigned-byte 64) pitch64 rows64 pitch-slice))
    (when (= at #xFFFFFFFF) (return-from mx-vk-upload-region 0))
    (cond
      ((/= tx-mode 0)
       (setq dst at)
       (dotimes (lz d-slice)
         (let* ((gz (+ z-base lz)) (gz64 gz))
           (declare (type (unsigned-byte 32) gz) (type (unsigned-byte 64) gz64))
           (dotimes (y h)
             (let ((gy (if (= gather-band 1) (+ y-base y) y)))
               (declare (type (unsigned-byte 32) gy))
               (dotimes (x w)
                 (let ((src (wrap 64 (+ gva
                                        (if (= bl 1)
                                            (mx-bl-offset (* x bpp) gy gz wb full-rows bh bd)
                                            (+ (* gz64 pitch-slice) (* y pitch) (* x bpp))))))
                       (uoff (+ dst (* host-bpp (+ x (* y w) (* lz w h))))))
                   (declare (type (unsigned-byte 64) src) (type (unsigned-byte 32) uoff))
                   (if (= tx-mode 1)
                       (macrolet ((rd (bytes off)
                                    (case bytes
                                      (1 `(isel:mxgfx-read8 (wrap 64 (+ src ,off))))
                                      (2 `(isel:mxgfx-read16 (wrap 64 (+ src ,off))))
                                      (4 `(isel:mxgfx-read32 (wrap 64 (+ src ,off))))
                                      (8 `(isel:mxgfx-read64 (wrap 64 (+ src ,off))))))
                                  (wr (bytes off val) `(mx-tex-uput ,bytes uoff ,off ,val)))
                         (isa.vk:vk-repack code :texture rd wr))
                       (isel:mxgfx-bswap-copy host-bpp tx-mode present:host-vkp-put8 isel:mxgfx-read8 uoff src)))))))))
      ((/= dec-kind 0)
       (let ((lin-base-w (floor hdr-bytes 4))
             (dec-dst-w 0)
             (slice-lin-w (floor (* wb rows) 4))
             (slice-dec-w (floor (* w h out-bpp) 4))
             (dec-flags (logior srgb-astc (if (= (isa.vk:vk-decode-float-p code) 1) 2 0)))
             (bw (present:texdec-format-block-w code))
             (fbh (present:texdec-format-block-h code)))
         (declare (type (unsigned-byte 32) lin-base-w dec-dst-w slice-lin-w slice-dec-w dec-flags bw fbh))
         (if (= bl 1)
             (let ((src-w (floor hdr-bytes 4))
                   (size-w (floor (+ (wrap 32 reg-size) 3) 4)))
               (declare (type (unsigned-byte 32) src-w size-w))
               (setq lin-base-w present::*detile-dst*)
               (setf present::*detile-out* (floor (+ (wrap 32 lin-bytes) 3) 4))
               (present:host-vkp-put32 at present::*detile-out*)
               (present:host-vkp-put32 (+ at 4) src-w)
               (present:host-vkp-put32 (+ at 20) (- (+ src-w size-w) 1))
               (cond ((= gather-band 1)
                      (mx-stage-bl-gob-rows present::present-guest-put (+ at hdr-bytes) gva wb bh band-gy0 band-ngobs))
                     ((= gather-slice 1)
                      (mx-stage-bl-slice present::present-guest-put (+ at hdr-bytes) gva reg-size wb rows bh bd z-base))
                     (t (present::present-guest-put (+ at hdr-bytes) gva (wrap 32 reg-size))))
               (when (= (mx-bl-detile p at wb rows (if (= (logand wb 3) 0) 1 0) wb rows detile-bh detile-bd) #xFFFFFFFF)
                 (return-from mx-vk-upload-region 0))
               (setq dec-dst-w (+ lin-base-w lin-words)))
             (let* ((zb64 z-base) (src-gva (wrap 64 (+ gva (* zb64 pitch-slice)))))
               (declare (type (unsigned-byte 64) zb64 src-gva))
               (setq dec-dst-w present::*detile-dst*)
               (if (= pitch wb)
                   (present::present-guest-put (+ at hdr-bytes) src-gva (wrap 32 lin-bytes))
                   (dotimes (r (* rows d-slice))
                     (present::present-guest-put (+ at hdr-bytes (* r wb)) (+ src-gva (* r pitch)) wb)))))
         (dotimes (lz d-slice)
           (let* ((slot-idx (if (= bl 1) (+ 1 lz) (if (> d-slice 1) lz 0)))
                  (atz (+ at (* 256 slot-idx)))
                  (off-w (* 64 slot-idx))
                  (sw (- (+ lin-base-w (* lz slice-lin-w)) off-w))
                  (dw (- (+ dec-dst-w (* lz slice-dec-w)) off-w)))
             (declare (type (unsigned-byte 32) slot-idx atz off-w sw dw))
             (present:host-vkp-put32 (+ atz 4) sw)
             (present:host-vkp-put32 (+ atz 20) (- (+ sw slice-lin-w) 1))
             (present:host-vkp-put32 (+ atz 8) dw)
             (setf present::*detile-dst* dw)
             (present:texdec-dispatch-block p dec-kind atz w h bw fbh dec-flags)))
         (setq dst (+ at (* 4 dec-dst-w)))))
      ((= bl 1)
       (cond ((= gather-band 1)
              (mx-stage-bl-gob-rows present::present-guest-put (+ at 64) gva wb bh band-gy0 band-ngobs))
             ((= gather-slice 1)
              (mx-stage-bl-slice present::present-guest-put (+ at 64) gva reg-size wb rows bh bd z-base))
             (t (present::present-guest-put (+ at 64) gva (wrap 32 reg-size))))
       (setq dst (mx-bl-detile p at wb rows (if (= (logand wb 3) 0) 1 0) wb rows detile-bh detile-bd))
       (when (= dst #xFFFFFFFF) (return-from mx-vk-upload-region 0)))
      (t
       (setq dst at)
       (let* ((zb64 z-base) (src-gva (wrap 64 (+ gva (* zb64 pitch-slice)))))
         (declare (type (unsigned-byte 64) zb64 src-gva))
         (if (= pitch wb)
             (present::present-guest-put at src-gva (wrap 32 lin-bytes))
             (dotimes (r (* rows d-slice))
               (present::present-guest-put (+ at (* r wb)) (+ src-gva (* r pitch)) wb))))))
    (when (= image 0)
      (setq image (present:host-vkp-texture base-w base-h base-d layers-total levels-total host-vkf tex-flags))
      (when (= image 0) (return-from mx-vk-upload-region #xFFFFFFFE)))
    (present:host-vkp-image-use image 3)
    (if (and (= y-base 0) (= z-base 0) (= gather-slice 0) (= gather-band 0) (= has-ds-stencil 0))
        (present:host-vkp-texture-copy image level layer w h d-slice dst)
        (present:host-vkp-texture-copy-box image level layer 0 y-base z-base w h d-slice dst 0))
    (when (= has-ds-stencil 1)
      (let ((sat (present:present-reserve-upload p image 0 (wrap 32 (* w h d-slice)) 0 can-flush)))
        (declare (type (unsigned-byte 32) sat))
        (unless (= sat #xFFFFFFFF)
          (dotimes (lz d-slice)
            (let* ((gz (+ z-base lz)) (gz64 gz))
              (declare (type (unsigned-byte 32) gz) (type (unsigned-byte 64) gz64))
              (dotimes (y h)
                (let ((gy (if (= gather-band 1) (+ y-base y) y)))
                  (declare (type (unsigned-byte 32) gy))
                  (dotimes (x w)
                    (let ((src (wrap 64 (+ gva
                                           (if (= bl 1)
                                               (mx-bl-offset (* x bpp) gy gz wb full-rows bh bd)
                                               (+ (* gz64 pitch-slice) (* y pitch) (* x bpp)))
                                           st-off))))
                      (declare (type (unsigned-byte 64) src))
                      (present:host-vkp-put8 (+ sat (+ x (* y w) (* lz w h))) (mx-gmmu-read8 src))))))))
          (present:host-vkp-texture-copy-box image level layer 0 y-base z-base w h d-slice sat
                                             (isa.vk:vk-value VK_IMAGE_ASPECT_STENCIL_BIT))))))
  image)

(defun mx-vk-texture-at (p ch u handle corner)
  "texture and sampler unit U of *MX-GFX* from HANDLE through channel CH's pools; when CORNER is 1, a sub-rect
   of a compatible active render target binds the target itself instead of cropping -> image, or 0"
  (declare (type present:present p) (type (unsigned-byte 32) ch u handle corner))
  (present:present-frame p)
  (let ((gfx *mx-gfx*))
    (when (= (isel:mxgfx-sync-texture ch gfx u handle) 0) (return-from mx-vk-texture-at 0))
    (when (>= (gs texture u address) #x10000000000)
      (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 1)))
    (let* ((code (gs texture u format)) (vkf (isa.vk:vk-format-of code :texture))
           (dec-vkf (if (= vkf 0) (isa.vk:vk-decode-format-of code) 0))
           (host-vkf (if (/= vkf 0) vkf dec-vkf))
           (dec-kind (if (/= dec-vkf 0) (present:texdec-format-kind code) 0))
           (out-bpp (if (/= dec-kind 0) (isa.vk:vk-decode-bytes-of code) 0))
           (tx-mode (if (/= vkf 0) (isa.vk:vk-format-transform code :texture) 0))
           (host-bpp (if (/= vkf 0) (isa.vk:vk-format-host-bytes code :texture) 0))
           (comps (logand (mx-texfmt-gpu code) #x7F))
           (bpp (mx-tex-bytes comps))
           (fmt-bh (max 1 (mx-tex-bh comps)))
           (kind (gs texture u kind))
           (is-cube (gfx-texture-cube-p kind))
           (is-cube-arr (gfx-texture-cube-array-p kind))
           (is-d2-arr (gfx-texture-d2-array-p kind))
           (is-3d (gfx-texture-3d-p kind))
           (layers (isel:mxgfx-tex-layers is-3d is-cube (gs texture u layers)))
           (w (gs texture u width)) (h (gs texture u height)) (d (if is-3d (gs texture u depth) 1))
           (wb (mx-tex-row-bytes comps w)) (rows (mx-tex-block-rows comps h))
           (bl (= (gs texture u layout) (gfx-code texture-layout block-linear)))
           (bl-flag (if bl 1 0))
           (eff-levels (if bl (gfx-tex-levels w h (if is-3d d 1) nil (gs texture u levels)) 1))
           (tile (gs texture u tile-mode)) (bh (logand tile 15)) (bd (if is-3d (ash tile -4) 0))
           (pitch (gs texture u pitch))
           (w64 w) (h64 h) (d64 d) (wb64 wb) (rows64 rows) (pitch64 pitch) (layers64 layers)
           (out-bpp64 out-bpp) (host-bpp64 host-bpp)
           (size0 (if bl (mx-bl-size wb rows d bh bd) (* pitch64 rows64 d64)))
           (lin-bytes0 (* wb64 rows64 d64))
           (dec-bytes0 (* w64 h64 d64 out-bpp64))
           (repack-bytes0 (* w64 h64 d64 host-bpp64))
           (slice-size0 (if bl (mx-bl-size wb rows 1 bh 0) (* pitch64 rows64)))
           (slice-lin-bytes0 (* wb64 rows64))
           (slice-dec-bytes0 (* w64 h64 out-bpp64))
           (slice-repack-bytes0 (* w64 h64 host-bpp64))
           (full-fits0 (gfx-detile-region-full-fits-p present::+detile-window+ bl (/= vkf 0) dec-kind tx-mode d size0 lin-bytes0 dec-bytes0 repack-bytes0))
           (slice-fits0 (and (not full-fits0)
                             (gfx-detile-region-slice-fits-p present::+detile-window+ bl (/= vkf 0) dec-kind tx-mode d slice-size0 slice-lin-bytes0
                                                             slice-dec-bytes0 slice-repack-bytes0)))
           (band-plan0 (if (and (not full-fits0) (= d 1))
                           (mx-band-step present::+detile-window+ bl (/= vkf 0) dec-kind tx-mode w h wb rows bh fmt-bh out-bpp host-bpp)
                           0))
           (band-fits0 (/= band-plan0 0))
           (layer-stride (isel:mxgfx-tex-layer-bytes comps w h d eff-levels bl pitch bh bd is-3d nil))
           (total-bytes (* layers64 layer-stride))
           (srgb-astc (if (= dec-kind present:+texdec-astc+) (logand (gs texture u srgb) 1) 0))
           (kind-tag (cond (is-cube-arr 4) (is-d2-arr 3) (is-cube 2) (is-3d 1) (t 0)))
           (tile-key (logior (logand tile #xFF) (ash kind-tag 8) (ash (logand srgb-astc 1) 11)))
           (tex-flags (logior (if (or is-cube is-cube-arr) 1 0) (if is-3d 2 0)
                              (if (/= (isa.vk:vk-srgb-format host-vkf) 0) 4 0))))
      (declare (type (unsigned-byte 8) kind bl-flag)
               (type (unsigned-byte 32) code vkf dec-vkf host-vkf dec-kind out-bpp tx-mode host-bpp
                     comps bpp fmt-bh layers w h d wb rows eff-levels tile bh bd pitch srgb-astc kind-tag tile-key
                     tex-flags band-plan0)
               (type (unsigned-byte 64) w64 h64 d64 wb64 rows64 pitch64 layers64 out-bpp64 host-bpp64
                     size0 lin-bytes0 dec-bytes0 repack-bytes0
                     slice-size0 slice-lin-bytes0 slice-dec-bytes0 slice-repack-bytes0
                     layer-stride total-bytes))
      (cond ((or (= host-vkf 0)
                 (and (= vkf 0) (= dec-kind 0))
                 (and (/= vkf 0) (/= tx-mode 0) (or (= bpp 0) (= host-bpp 0)))
                 (and (/= dec-kind 0) (> d 1) (/= (logand (* w h out-bpp) 3) 0)))
             (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 0)))
            ((and (or is-cube is-cube-arr) (/= w h))
             (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 1)))
            ((and (not full-fits0) (not slice-fits0) (not band-fits0))
             (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 2))))
      (let ((target (mx-vk-target-at p (gs texture u address))))
        (declare (type (unsigned-byte 32) target))
        (unless (= target 0)
          (let* ((rt-image (aref (present:pr-target-image p) (- target 1)))
                 (rw (aref (present:pr-target-width p) (- target 1)))
                 (rh (aref (present:pr-target-height p) (- target 1)))
                 (rlayers (aref (present::pr-target-layers p) (- target 1)))
                 (tvkf (present:present-surface-vk-format (aref (present:pr-target-format p) (- target 1))))
                 (alias-vkf (if (and (or (= comps #x0D) (= comps #x0E))
                                     (= tvkf (isa.vk:vk-value VK_FORMAT_D24_UNORM_S8_UINT)))
                                tvkf
                                host-vkf)))
            (declare (type (unsigned-byte 32) rt-image rw rh rlayers tvkf alias-vkf))
            (when (and is-d2-arr (= d 1) (= eff-levels 1) (/= tvkf 0) (= tvkf alias-vkf)
                       (= w rw) (= h rh) (<= layers rlayers)
                       (not (mx-vk-target-attached-p p rt-image)))
              (return-from mx-vk-texture-at rt-image))
            (when (and (= kind (gfx-code texture-kind d2)) (= d 1) (= eff-levels 1)
                       (/= tvkf 0) (= tvkf alias-vkf) (<= w rw) (<= h rh))
              (when (and (or (and (= w rw) (= h rh)) (= corner 1))
                         (not (mx-vk-target-attached-p p rt-image)))
                (return-from mx-vk-texture-at rt-image))
              (return-from mx-vk-texture-at (mx-vk-target-crop p rt-image w h alias-vkf comps))))))
      (mx-before-read (gs texture u address) total-bytes)
      (present:present-frame p)
      (let* ((i (present::texcache-find (gs texture u address) code w h (if is-3d d layers) eff-levels
                                        (gs texture u layout) tile-key pitch total-bytes))
             (gen (present:texcache-sync-gen (present:pr-uploads p) *mx-jobs* *mx-now*))
             (check-hash-p (<= total-bytes (* 4 1024 1024)))
             (pitch-banded-p (and (not bl) (not check-hash-p) (= eff-levels 1) (= layers 1) (= d 1) band-fits0
                                  (<= (floor (+ rows (logand band-plan0 #x7FFFFFFF) -1)
                                             (logand band-plan0 #x7FFFFFFF))
                                      64)))
             (tex-hash 0))
        (declare (type (unsigned-byte 32) i) (type (unsigned-byte 64) gen tex-hash))
        (unless (= present::*texcache-evicted* 0)
          (present:present-vkcache-views-drop p present::*texcache-evicted*)
          (present:host-vkp-image-free present::*texcache-evicted*))
        ;; Small textures (<= 4 MiB): revalidate CPU writes via full-content hash once per sync-gen
        (when (and (= present::*texcache-fresh* 0) check-hash-p (/= (present:texcache-check-serial i) gen))
          (setq tex-hash (mx-bytes-hash (gs texture u address) (wrap 32 total-bytes)))
          (when (/= (present:texcache-hash i) tex-hash)
            (present:texcache-mark-dirty i 0 #xFFFFFFFFFFFFFFFF)
            (present:texcache-invalidate i))
          (present:texcache-set-check-serial i gen))
        ;; Large pitch-linear textures (> 4 MiB): revalidate CPU writes band-by-band so only modified bands upload
        (when (and pitch-banded-p (/= (present::texcache-image i) 0)
                   (or (= present::*texcache-fresh* 1) (/= (present:texcache-check-serial i) gen)))
          (let* ((image (present::texcache-image i))
                 (step (logand band-plan0 #x7FFFFFFF))
                 (nbands (floor (+ rows step -1) step))
                 (pslot (present:texcache-pitch-find i))
                 (base-gva (gs texture u address))
                 (dlo (present:texcache-dirty-lo i))
                 (dhi (present:texcache-dirty-hi i))
                 (st-off (mx-tex-stencil-offset comps))
                 (has-ds-stencil (if (and (/= st-off -1)
                                          (or (= host-vkf (isa.vk:vk-value VK_FORMAT_D24_UNORM_S8_UINT))
                                              (= host-vkf (isa.vk:vk-value VK_FORMAT_D32_SFLOAT_S8_UINT))))
                                     1 0))
                 (uploaded-any 0))
            (declare (type (unsigned-byte 32) image step nbands pslot) (type (signed-byte 32) st-off)
                     (type (unsigned-byte 8) has-ds-stencil uploaded-any)
                     (type (unsigned-byte 64) base-gva dlo dhi))
            (when (or (= pslot 4) (/= (present:texcache-pitch-nbands pslot) nbands))
              (setq pslot (present:texcache-pitch-alloc i nbands)))
            (dotimes (b nbands)
              (let* ((row0 (* b step))
                     (brows (min step (- rows row0)))
                     (y0 (* row0 fmt-bh))
                     (bh-tex (min (- h y0) (* brows fmt-bh)))
                     (r064 row0) (br64 brows) (bh64 bh-tex)
                     (bgva (wrap 64 (+ base-gva (* r064 pitch64))))
                     (bsz (* pitch64 br64))
                     (bend (wrap 64 (+ bgva bsz)))
                     (hnew (mx-pitch-band-hash bgva wb pitch brows))
                     (hold (present:texcache-pitch-hash pslot b))
                     (overlaps (and (< dlo dhi) (< dlo bend) (< bgva dhi))))
                (declare (type (unsigned-byte 32) row0 brows y0 bh-tex)
                         (type (unsigned-byte 64) r064 br64 bh64 bgva bsz bend hnew hold))
                (when (or (/= hnew hold) overlaps)
                  (when (= uploaded-any 0)
                    (present:present-end-pass p)
                    (setq uploaded-any 1))
                  (let* ((blin (* wb64 br64))
                         (bdec (* w64 bh64 out-bpp64))
                         (brep (* w64 bh64 host-bpp64))
                         (res (mx-vk-upload-region p image bgva code host-vkf dec-kind out-bpp
                                                   tx-mode host-bpp bpp w bh-tex w h d layers eff-levels tex-flags
                                                   0 0 1 y0 0 bsz blin bdec brep
                                                   wb brows rows 0 0 0 pitch srgb-astc st-off
                                                   has-ds-stencil 1 0 0 0 0)))
                    (declare (type (unsigned-byte 64) blin bdec brep) (type (unsigned-byte 32) res))
                    (when (= res 0) (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 3)))
                    (when (= res #xFFFFFFFE) (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 2))))
                  (present:texcache-set-pitch-hash pslot b hnew))))
            (when (= uploaded-any 1)
              (present:host-vkp-image-use image 1)
              (setq *mx-vk-tex-made* (+ *mx-vk-tex-made* 1)))
            (when (= present::*texcache-fresh* 1)
              (present::texcache-uploaded i)
              (setq present::*texcache-fresh* 0))
            (present:texcache-clear-dirty i)
            (present:texcache-set-check-serial i gen)))
        (when (= present::*texcache-fresh* 1)
          (let* ((image (present::texcache-image i))
                 (dlo (present:texcache-dirty-lo i))
                 (dhi (present:texcache-dirty-hi i))
                 (partial-p (/= image 0))
                 (skip-upload-p 0))
            (declare (type (unsigned-byte 32) image) (type (unsigned-byte 64) dlo dhi)
                     (type (unsigned-byte 8) skip-upload-p))
            ;; If invalidated only by a texcache bucket collision (no mx-wrote overlap), check if CPU bytes changed
            (when (and (/= image 0) (>= dlo dhi))
              (if check-hash-p
                  (progn
                    (setq tex-hash (mx-bytes-hash (gs texture u address) (wrap 32 total-bytes)))
                    (if (/= (present:texcache-hash i) tex-hash)
                        (setq dlo 0 dhi #xFFFFFFFFFFFFFFFF)
                        (setq skip-upload-p 1)))
                  (setq skip-upload-p 1)))
            (when (= image 0)
              (setq dlo 0 dhi #xFFFFFFFFFFFFFFFF partial-p nil))
            (if (= skip-upload-p 1)
                (progn
                  (present::texcache-uploaded i)
                  (present:texcache-set-check-serial i gen))
                (progn
                  ;; the uploads and the image's moves are outside a rendering
                  (present:present-end-pass p)
                  (when (and check-hash-p (= tex-hash 0))
                    (setq tex-hash (mx-bytes-hash (gs texture u address) (wrap 32 total-bytes))))
                  (let* ((res 0)
                         (st-off (mx-tex-stencil-offset comps))
                         (has-ds-stencil (if (and (/= st-off -1)
                                                  (or (= host-vkf (isa.vk:vk-value VK_FORMAT_D24_UNORM_S8_UINT))
                                                      (= host-vkf (isa.vk:vk-value VK_FORMAT_D32_SFLOAT_S8_UINT))))
                                             1 0))
                         (base-gva (gs texture u address))
                         (multi-flush (if (or (> layers 1) (> eff-levels 1) (not full-fits0)) 1 0))
                         (pslot (if (and pitch-banded-p (= image 0))
                                    (let ((step (logand band-plan0 #x7FFFFFFF)))
                                      (present:texcache-pitch-alloc i (floor (+ rows step -1) step)))
                                    4)))
                    (declare (type (unsigned-byte 32) res pslot) (type (signed-byte 32) st-off)
                             (type (unsigned-byte 8) has-ds-stencil multi-flush)
                             (type (unsigned-byte 64) base-gva))
                    (dotimes (layer layers)
                      (let* ((l64 layer)
                             (face-gva (wrap 64 (+ base-gva (* l64 layer-stride))))
                             (face-end (wrap 64 (+ face-gva layer-stride)))
                             (level-off 0))
                        (declare (type (unsigned-byte 64) l64 face-gva face-end level-off))
                        (when (or (not partial-p) (and (< dlo face-end) (< face-gva dhi)))
                          (dotimes (level eff-levels)
                            (let* ((lw (max 1 (ash w (- level))))
                                   (lh (max 1 (ash h (- level))))
                                   (ld (if is-3d (max 1 (ash d (- level))) 1))
                                   (lwb (mx-tex-row-bytes comps lw))
                                   (lrows (mx-tex-block-rows comps lh))
                                   (lbh (if bl (isel:mxgfx-mip-bh bh lrows level) 0))
                                   (lbd (if (and bl is-3d) (isel:mxgfx-mip-bd bd ld level) 0))
                                   (lpitch (if bl lwb pitch))
                                   (lw64 lw) (lh64 lh) (ld64 ld) (lwb64 lwb) (lrows64 lrows) (lpitch64 lpitch)
                                   (lsize (if bl (mx-bl-size lwb lrows ld lbh lbd) (* lpitch64 lrows64 ld64)))
                                   (llin (* lwb64 lrows64 ld64))
                                   (ldec (* lw64 lh64 ld64 out-bpp64))
                                   (lrepack (* lw64 lh64 ld64 host-bpp64))
                                   (lfull (gfx-detile-region-full-fits-p present::+detile-window+ bl (/= vkf 0) dec-kind tx-mode ld lsize llin ldec lrepack))
                                   (l-gva (wrap 64 (+ face-gva level-off)))
                                   (l-end (wrap 64 (+ l-gva lsize))))
                              (declare (type (unsigned-byte 32) lw lh ld lwb lrows lbh lbd lpitch)
                                       (type (unsigned-byte 64) lw64 lh64 ld64 lwb64 lrows64 lpitch64
                                             lsize llin ldec lrepack l-gva l-end))
                              (when (or (not partial-p) (and (< dlo l-end) (< l-gva dhi)))
                                (cond
                                  (lfull
                                   (setq res (mx-vk-upload-region p image l-gva code host-vkf dec-kind out-bpp
                                                                  tx-mode host-bpp bpp lw lh w h d layers eff-levels tex-flags
                                                                  level layer ld 0 0 lsize llin ldec lrepack
                                                                  lwb lrows lrows bl-flag lbh lbd lpitch srgb-astc st-off
                                                                  has-ds-stencil multi-flush 0 0 0 0))
                                   (when (= res 0) (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 3)))
                                   (when (= res #xFFFFFFFE) (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 2)))
                                   (when (/= res image) (setq image res) (present::texcache-set-image i image)))
                                  ((> ld 1)
                                   (let ((ls-size (if bl (mx-bl-size lwb lrows 1 lbh 0) (* lpitch64 lrows64)))
                                         (ls-lin (* lwb64 lrows64))
                                         (ls-dec (* lw64 lh64 out-bpp64))
                                         (ls-repack (* lw64 lh64 host-bpp64)))
                                     (declare (type (unsigned-byte 64) ls-size ls-lin ls-dec ls-repack))
                                     (dotimes (z ld)
                                       (setq res (mx-vk-upload-region p image l-gva code host-vkf dec-kind out-bpp
                                                                      tx-mode host-bpp bpp lw lh w h d layers eff-levels tex-flags
                                                                      level layer 1 0 z ls-size ls-lin ls-dec ls-repack
                                                                      lwb lrows lrows bl-flag lbh lbd lpitch srgb-astc st-off
                                                                      has-ds-stencil 1 1 0 0 0))
                                       (when (= res 0) (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 3)))
                                       (when (= res #xFFFFFFFE) (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 2)))
                                       (when (/= res image) (setq image res) (present::texcache-set-image i image)))))
                                  (t
                                   ;; 2D level exceeding detile window: upload horizontal Y-bands via copy-box
                                   (let* ((plan (mx-band-step present::+detile-window+ bl (/= vkf 0) dec-kind tx-mode lw lh lwb lrows lbh fmt-bh out-bpp host-bpp))
                                          (step (logand plan #x7FFFFFFF))
                                          (gband (if (logbitp 31 plan) 1 0))
                                          (gobs-x (if bl (mx-bl-gobs-x lwb) 0))
                                          (blk-bytes (if bl (ash 512 lbh) 0))
                                          (gx64 gobs-x) (bb64 blk-bytes)
                                          (row-blk-bytes (* gx64 bb64))
                                          (row0 0) (bidx 0))
                                     (declare (type (unsigned-byte 32) plan step gobs-x blk-bytes row0 bidx)
                                              (type (unsigned-byte 8) gband)
                                              (type (unsigned-byte 64) gx64 bb64 row-blk-bytes))
                                     (when (= step 0)
                                       (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 2)))
                                     (loop while (< row0 lrows)
                                           do (let* ((brows (min step (- lrows row0)))
                                                     (y0 (* row0 fmt-bh))
                                                     (bh-tex (min (- lh y0) (* brows fmt-bh)))
                                                     (br64 brows) (bh64 bh-tex) (r064 row0)
                                                     (gy0 (ash row0 -3))
                                                     (ngobs (floor (+ brows 7) 8))
                                                     (by0 (if bl (ash row0 (- (+ 3 lbh))) 0))
                                                     (by1 (if bl (ash (+ row0 brows -1) (- (+ 3 lbh))) 0))
                                                     (by064 by0) (by164 (+ by1 1))
                                                     (ov-lo (if bl
                                                                (wrap 64 (+ l-gva (* by064 row-blk-bytes)))
                                                                (wrap 64 (+ l-gva (* r064 lpitch64)))))
                                                     (ov-hi (if bl
                                                                (wrap 64 (+ l-gva (* by164 row-blk-bytes)))
                                                                (wrap 64 (+ ov-lo (* br64 lpitch64)))))
                                                     (bgva (cond ((= gband 1) l-gva)
                                                                 (bl ov-lo)
                                                                 (t ov-lo)))
                                                     (bsz (cond ((not bl) (* lpitch64 br64))
                                                                ((= gband 1) (mx-bl-size lwb brows 1 0 0))
                                                                (t (mx-bl-size lwb brows 1 lbh 0))))
                                                     (blin (* lwb64 br64))
                                                     (bdec (* lw64 bh64 out-bpp64))
                                                     (brep (* lw64 bh64 host-bpp64)))
                                                (declare (type (unsigned-byte 32) brows y0 bh-tex gy0 ngobs by0 by1)
                                                         (type (unsigned-byte 64) br64 bh64 r064 by064 by164
                                                               ov-lo ov-hi bgva bsz blin bdec brep))
                                                (when (or (not partial-p) (and (< dlo ov-hi) (< ov-lo dhi)))
                                                  (setq res (mx-vk-upload-region p image bgva code host-vkf dec-kind out-bpp
                                                                                 tx-mode host-bpp bpp lw bh-tex w h d layers eff-levels tex-flags
                                                                                 level layer 1 y0 0 bsz blin bdec brep
                                                                                 lwb brows lrows bl-flag lbh 0 lpitch srgb-astc st-off
                                                                                 has-ds-stencil 1 0 gband gy0 ngobs))
                                                  (when (= res 0) (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 3)))
                                                  (when (= res #xFFFFFFFE) (return-from mx-vk-texture-at (mx-vk-tex-refuse gfx u 2)))
                                                  (when (/= res image) (setq image res) (present::texcache-set-image i image))
                                                  (when (and (< pslot 4) (< bidx 64))
                                                    (present:texcache-set-pitch-hash pslot bidx
                                                                                     (mx-pitch-band-hash bgva lwb lpitch brows))))
                                                (setq row0 (+ row0 brows) bidx (+ bidx 1))))))))
                              (setq level-off (+ level-off lsize)))))))
                    (present:host-vkp-image-use image 1)
                    (present::texcache-uploaded i)
                    (present:texcache-set-hash i tex-hash)
                    (present:texcache-set-check-serial i gen)
                    (present:texcache-clear-dirty i)
                    (setq *mx-vk-tex-made* (+ *mx-vk-tex-made* 1)))))))
        (present::texcache-image i)))))

(defun mx-vk-texture (p ch u handle)
  "texture and sampler unit U of *MX-GFX* from HANDLE through channel CH's pools -> image, or 0"
  (declare (type present:present p) (type (unsigned-byte 32) ch u handle))
  (mx-vk-texture-at p ch u handle 0))

;;; ---- the draw's texture units (step 9g) ----------------------------------------------------------------------
;;; A module names its units by the handle words it reads (the translator's TEX-WORD, kept by the program cache:
;;; PROGS-UNIT, the word | the sample's flags << 16 | its dimension << 24). At the draw a unit's handle is word W
;;; of the stage's constant bank SET_BINDLESS_TEXTURE selects ([SCARLETNX] the handle at c[bank][4 offset];
;;; the bank of the 3D engine's method 0x982), the texture and sampler derived from it (MX-DERIVE-TEXTURE through
;;; the TIC and TSC pools), and the image made or found (MX-VK-TEXTURE). The views and samplers are kept here,
;;; by image and by the sampler's eight TSC words. A unit that cannot be made refuses the draw (reason 7): the
;;; module reads it. So does a texture of an integer format (reason 8: the modules sample floats), a depth
;;; compare of a texture that is not a depth format, a 3D sample of a 2D texture (or the reverse), and an array
;;; (the TIC's array types are not derived yet).

(declaim (type (simple-array (unsigned-byte 32) (4)) *mx-rt-wb-px*))
(defparameter *mx-rt-wb-px* (make-array 4 :element-type '(unsigned-byte 32) :initial-element 0))

(defun mx-vk-view (p image format view-type swizzle aspect &optional (levels 1) (layers 1))
  "a view of IMAGE (LEVELS mip levels, LAYERS layers), kept or made -> its handle, 0 on failure"
  (declare (type present:present p) (type (unsigned-byte 32) image format view-type swizzle aspect levels layers))
  (present:present-vkcache-view p image format view-type swizzle aspect levels layers))

(defun mx-vk-sampler (p u &optional (int-p 0))
  "the sampler of unit U of *MX-GFX* (derived from *MX-TSC*), kept by its TSC words or made -> its handle;
   when INT-P is 1, forces nearest filtering, no anisotropy/compare, and non-float-border addressing for integer views"
  (declare (type present:present p) (type (unsigned-byte 32) u) (type (unsigned-byte 8) int-p))
  (let* ((gfx *mx-gfx*)
         (key (isel:mxgfx-tsc-sampler-key (gs texture u unnormalized) int-p *mx-tsc*))
         (found (present:present-vkcache-sampler-find key)))
    (declare (type (unsigned-byte 64) key found))
    (unless (= found 0) (return-from mx-vk-sampler found))
    (let ((s 0))
      (declare (type (unsigned-byte 64) s))
      (isel:mxgfx-with-clamped-sampler gfx u 1 int-p
        (setq s (isa.vk:vk-emit-sampler present::*present-arena* (present:pr-device p) gfx u)))
      (isa.vk:vka-reset present::*present-arena*)
      (present:present-vkcache-sampler-store p key s))))

(defun mx-vk-swizzle (code u)
  "the view's component mapping of unit U of *MX-GFX*: the header's sources over format CODE's channels"
  (declare (type (unsigned-byte 32) code u))
  (let ((gfx *mx-gfx*))
    (isel:mxgfx-map-swizzle gfx u s gfx-pack4
      (if (< s (gfx-code component-swizzle r))
          s
          (isa.vk:vk-texture-channel code (- s (gfx-code component-swizzle r)))))))

(defun mx-vk-target-at (p address)
  "the render target image slot + 1 at guest ADDRESS, 0 for none"
  (declare (type present:present p) (type (unsigned-byte 64) address))
  (present:present-target-at p address))

(defun mx-vk-target-attached-p (p image)
  "true when IMAGE is an active colour or depth attachment of the current state in *MX-GFX*"
  (declare (type present:present p) (type (unsigned-byte 32) image) (ignorable p))
  (present:rtcache-attached-p *mx-gfx* image nil))

(defun mx-vk-corner-refusal (p u target)
  "why a corner of target TARGET (1-based) on unit U cannot be read in place -> +mx-corner-*+"
  (declare (type present:present p) (type (unsigned-byte 32) u target))
  (let* ((gfx *mx-gfx*)
         (rw (aref (present:pr-target-width p) (- target 1)))
         (rh (aref (present:pr-target-height p) (- target 1)))
         (tvkf (present:present-surface-vk-format (aref (present:pr-target-format p) (- target 1))))
         (vkf (isa.vk:vk-format-of (gs texture u format) :texture)))
    (declare (type (unsigned-byte 32) rw rh tvkf vkf))
    (mx-corner-refusal gfx u rw rh
                       (and (/= tvkf 0) (= tvkf vkf) (= (isa.vk:vk-format-numeric-kind vkf) 0))
                       *mx-tsc*)))

(defmacro mx-wb-hget (bits base off)
  (case bits
    (8 `(present:host-vkp-get (+ ,base ,off) 1))
    (16 `(present:host-vkp-get (+ ,base ,off) 2))
    (32 `(present:host-vkp-get (+ ,base ,off) 4))
    (64 `(logior (present:host-vkp-get (+ ,base ,off) 4)
                 (ash (present:host-vkp-get (+ ,base ,off 4) 4) 32)))))

(defmacro mx-wb-gput (bits base off val)
  (case bits
    (8 `(isel:mxgfx-write8 (wrap 64 (+ ,base ,off)) ,val))
    (16 `(isel:mxgfx-write16 (wrap 64 (+ ,base ,off)) ,val))
    (32 `(isel:mxgfx-write32 (wrap 64 (+ ,base ,off)) ,val))
    (64 `(let ((v64 ,val))
           (isel:mxgfx-write32 (wrap 64 (+ ,base ,off)) (ldb (byte 32 0) v64))
           (isel:mxgfx-write32 (wrap 64 (+ ,base ,off 4)) (ldb (byte 32 32) v64))))))

(defun mx-vk-writeback-pixel (fmt src dst bpp host-bpp transform)
  "write one pixel from host write-back buffer offset SRC to guest VA DST"
  (declare (type (unsigned-byte 32) fmt src bpp host-bpp transform) (type (unsigned-byte 64) dst))
  (if (and (= host-bpp bpp) (/= transform 1))
      (isel:mxgfx-wb-color-texel host-bpp transform present:host-vkp-get dst src)
      (let ((px *mx-rt-wb-px*))
        (declare (ignorable px))
        (macrolet ((rd (bits off) `(mx-wb-hget ,bits src ,off))
                   (wr (bits off val) `(mx-wb-gput ,bits dst ,off ,val))
                   (put (k val) `(setf (aref px ,k) ,val))
                   (get (k) `(aref px ,k)))
          (isa.vk:vk-unpack fmt :color rd wr put get))))
  nil)

(defun mx-vk-writeback-depth-slot (p rc slot)
  "write back dirty depth/stencil render target SLOT from Vulkan back into guest RAM in tiles"
  (declare (type present:present p) (type present:rtcache rc) (type (unsigned-byte 32) slot))
  (present:with-rtcache-slot (rc slot img gva w h fmt vkf layout pitch tile bh bd linear-p)
    (multiple-value-bind (zcode d-hbpp s-hbpp) (isel:mxgfx-depth-wb-info fmt)
      (let* ((bpp (isel:mxgfx-texfmt-bytes fmt))
             (wb (isel:mxgfx-surface-row-bytes w pitch linear-p bpp))
             (px-bytes (+ d-hbpp s-hbpp))
             (d32f (= vkf (isa.vk:vk-value VK_FORMAT_D32_SFLOAT_S8_UINT))))
        (declare (type (unsigned-byte 32) zcode d-hbpp s-hbpp bpp wb px-bytes))
        (when (and (mx-vk-valid-va-p gva) (/= vkf 0) (/= bpp 0) (/= px-bytes 0))
          (let ((tile-w (present:present-read-tile-w w h px-bytes))
                (tile-h (present:present-read-tile-h w h px-bytes))
                (cs-off 0))
            (declare (type (unsigned-byte 32) tile-w tile-h cs-off))
            (macrolet ((noop () nil)
                       (read-ds (im x y cw ch off pb asp)
                         (declare (ignore off pb asp))
                         `(progn
                            (setq cs-off (if (> d-hbpp 0) (logand (+ (* ,cw ,ch d-hbpp) 15) (lognot 15)) 0))
                            (present:present-read-depth-stencil-rect p ,im ,x ,y ,cw ,ch d-hbpp cs-off s-hbpp))))
              (isel:mxgfx-do-wb-pixels (tile-w tile-h img w h px-bytes 0 gva bpp wb bh bd linear-p dst idx
                                        noop read-ds noop noop)
                (when (> d-hbpp 0)
                  (isel:mxgfx-wb-depth-texel zcode dst (present:host-vkp-get (* d-hbpp idx) d-hbpp) d32f))
                (when (> s-hbpp 0)
                  (isel:mxgfx-wb-stencil-texel zcode dst (present:host-vkp-get (+ cs-off idx) 1))))))
          (present:texcache-mark-dirty-range gva (aref (present:rtc-span-bytes rc) slot) gmmu-translate))))
    (present:rtcache-finish-writeback slot gva))
  nil)

(defun mx-vk-writeback-slot (p slot)
  "copy dirty render target SLOT back into guest RAM (linear or block linear), tiling through PRESENT-READ-RECT"
  (declare (type present:present p) (type (unsigned-byte 32) slot))
  (let ((rc present:*rtcache*))
    (when (/= (aref (present:rtc-depth-p rc) slot) 0)
      (return-from mx-vk-writeback-slot (mx-vk-writeback-depth-slot p rc slot)))
    (present:with-rtcache-slot (rc slot img gva w h fmt vkf layout pitch tile bh bd linear-p)
      (let* ((bpp (isel:mxgfx-texfmt-bytes fmt))
             (host-bpp (isa.vk:vk-format-host-bytes fmt :color))
             (transform (isa.vk:vk-format-transform fmt :color))
             (wb (isel:mxgfx-surface-row-bytes w pitch linear-p bpp)))
        (declare (type (unsigned-byte 32) bpp host-bpp transform wb))
        (when (and (mx-vk-valid-va-p gva) (/= bpp 0) (/= host-bpp 0))
          (let ((tile-w (present:present-read-tile-w w h host-bpp))
                (tile-h (present:present-read-tile-h w h host-bpp)))
            (declare (type (unsigned-byte 32) tile-w tile-h))
            (macrolet ((noop () nil)
                       (read-c (im x y cw ch off pb asp)
                         (declare (ignore off pb asp))
                         `(present:present-read-rect p ,im ,x ,y ,cw ,ch 0 host-bpp 0)))
              (isel:mxgfx-do-wb-pixels (tile-w tile-h img w h host-bpp 0 gva bpp wb bh bd linear-p dst idx
                                        noop read-c noop noop)
                (mx-vk-writeback-pixel fmt (* host-bpp idx) dst bpp host-bpp transform))))
          (present:texcache-mark-dirty-range gva (aref (present:rtc-span-bytes rc) slot) gmmu-translate)))
      (present:rtcache-finish-writeback slot gva)))
  nil)

(defun mx-vk-sync-targets (p gva bytes)
  "write back dirty render targets overlapping [GVA, GVA + BYTES) (all if BYTES = 0)"
  (declare (type present:present p) (type (unsigned-byte 64) gva bytes))
  (when (= (present:pr-open p) 0) (return-from mx-vk-sync-targets nil))
  (present:do-rtcache-overlapping (i gva bytes :dirty-only t)
    (mx-vk-writeback-slot p i))
  nil)

(defun mx-vk-note-target-writes (p)
  "bump write generation and record layout/span of every active attachment image in present:*rtcache*"
  (declare (type present:present p))
  (present:present-note-target-writes p *mx-gfx* mx-vk-valid-va-p isel:mxgfx-texfmt-bytes isel:mxgfx-target-span)
  nil)

(defun mx-vk-target-crop (p rt-image w h vkf comps)
  "a W x H crop image of render target RT-IMAGE (refreshed if RT-IMAGE was written since) -> crop image, or 0"
  (declare (type present:present p) (type (unsigned-byte 32) rt-image w h vkf comps))
  (present:present-vkcache-target-crop p rt-image w h vkf (mx-tex-bytes comps)))

(defun mx-vk-prepare-draw (p ch e0 capable)
  "before mx-vk-data: determine eligible FS corner slots -> mask, and refresh any needed target crop copies"
  (declare (type present:present p) (type (unsigned-byte 32) ch e0 capable))
  (let ((mask 0) (gfx *mx-gfx*))
    (declare (type (unsigned-byte 32) mask))
    (dotimes (u 16)
      (let ((word (present::progs-unit e0 u)))
        (declare (type (unsigned-byte 32) word))
        (when (and (/= word #xFFFFFFFF)
                   (= (isel:mxgfx-sync-texture ch gfx u (mx-unit-handle ch (gfx-code shade-stage fragment) e0 u word)) 1))
          (let ((target (mx-vk-target-at p (gs texture u address))))
            (declare (type (unsigned-byte 32) target))
            (unless (= target 0)
              (let* ((rt-image (aref (present:pr-target-image p) (- target 1)))
                     (rw (aref (present:pr-target-width p) (- target 1)))
                     (rh (aref (present:pr-target-height p) (- target 1)))
                     (w (gs texture u width)) (h (gs texture u height))
                     (code (gs texture u format))
                     (comps (logand (mx-texfmt-gpu code) #x7F))
                     (vkf (isa.vk:vk-format-of code :texture))
                     (tvkf (present:present-surface-vk-format (aref (present:pr-target-format p) (- target 1))))
                     (alias-vkf (if (and (or (= comps #x0D) (= comps #x0E))
                                         (= tvkf (isa.vk:vk-value VK_FORMAT_D24_UNORM_S8_UINT)))
                                    tvkf vkf))
                     (tok (and (= (gs texture u kind) (gfx-code texture-kind d2)) (= (gs texture u depth) 1)
                               (= (gs texture u levels) 1) (/= tvkf 0) (= tvkf alias-vkf) (<= w rw) (<= h rh)))
                     (sub (and tok (or (/= w rw) (/= h rh))))
                     (fb (mx-vk-target-attached-p p rt-image)))
                (declare (type (unsigned-byte 32) rt-image rw rh w h code comps vkf tvkf alias-vkf))
                (when tok
                  (if (and (logbitp u capable) sub (not fb) (= (mx-vk-corner-refusal p u target) (+mx-corner-ok+)))
                      (setq mask (logior mask (ash 1 u)))
                      (when (or sub fb)
                        (mx-vk-target-crop p rt-image w h alias-vkf comps))))))))))
    mask))

(defun mx-vk-resolve-tex-format (p code comps taddr image srgb-flag)
  "Resolve Vulkan format for guest texture CODE / COMPS at TADDR / IMAGE with SRGB-FLAG -> (values vkf depth has-stencil)."
  (declare (type present:present p) (type (unsigned-byte 32) code comps image)
           (type (unsigned-byte 64) taddr) (type (unsigned-byte 8) srgb-flag))
  (let* ((vkf0 (isa.vk:vk-format-of code :texture))
         (vkf1 (if (/= vkf0 0) vkf0 (isa.vk:vk-decode-format-of code)))
         (target (mx-vk-target-at p taddr))
         (rt-img (if (= target 0) 0 (aref (present:pr-target-image p) (- target 1))))
         (tvkf (if (= target 0) 0 (present:present-surface-vk-format (aref (present:pr-target-format p) (- target 1)))))
         (srgb-cand (if (/= srgb-flag 0) (isa.vk:vk-srgb-format vkf1) 0))
         (srgb (if (and (/= srgb-cand 0) (or (= target 0) (/= image rt-img) (= tvkf srgb-cand))) srgb-cand 0))
         (vkf2 (if (/= srgb 0) srgb vkf1))
         (vkf (if (and (or (= comps #x0D) (= comps #x0E))
                       (= tvkf (isa.vk:vk-value VK_FORMAT_D24_UNORM_S8_UINT)))
                  tvkf vkf2))
         (depth (isa.vk:vk-depth-format-p vkf))
         (has-stencil (or (= vkf (isa.vk:vk-value VK_FORMAT_D24_UNORM_S8_UINT))
                          (= vkf (isa.vk:vk-value VK_FORMAT_D32_SFLOAT_S8_UINT)))))
    (declare (type (unsigned-byte 32) vkf0 vkf1 target rt-img tvkf srgb-cand srgb vkf2 vkf))
    (values vkf depth has-stencil)))

(defun mx-vk-unit-bind (p u image)
  "create and store Vulkan view, sampler, and layout of unit U in present:*present-vkcache* -> T on success"
  (declare (type present:present p) (type (unsigned-byte 32) u image))
  (let* ((gfx *mx-gfx*)
         (code (gs texture u format))
         (comps (logand (mx-texfmt-gpu code) #x7F)))
    (multiple-value-bind (vkf depth has-stencil)
        (mx-vk-resolve-tex-format p code comps (gs texture u address) image (gs texture u srgb))
      (let* ((reads-stencil (and depth has-stencil (isel:mxgfx-reads-stencil-p gfx u comps)))
             (int-p (if (or reads-stencil (/= (isa.vk:vk-format-numeric-kind vkf) 0)) 1 0))
             (aspect (cond (reads-stencil (isa.vk:vk-value VK_IMAGE_ASPECT_STENCIL_BIT))
                           (depth (isa.vk:vk-value VK_IMAGE_ASPECT_DEPTH_BIT))
                           (t (isa.vk:vk-value VK_IMAGE_ASPECT_COLOR_BIT))))
             (swizzle (if depth
                          (isel:mxgfx-map-swizzle gfx u s gfx-pack4
                            (isel:mxgfx-depth-swizzle-component s (isel:mxgfx-stencil-component comps) reads-stencil
                                                                (gfx-code component-swizzle r)))
                          (mx-vk-swizzle code u)))
             (kind (gs texture u kind))
             (is-cube (gfx-texture-cube-p kind))
             (is-cube-arr (gfx-texture-cube-array-p kind))
             (is-d2-arr (gfx-texture-d2-array-p kind))
             (d3 (gfx-texture-3d-p kind))
             (bl (= (gs texture u layout) (gfx-code texture-layout block-linear)))
             (eff-levels (if bl
                             (gfx-tex-levels (gs texture u width) (gs texture u height)
                                             (if d3 (gs texture u depth) 1) nil (gs texture u levels))
                             1))
             (layers (isel:mxgfx-tex-layers d3 is-cube (gs texture u layers)))
             (view-type (cond (is-cube (isa.vk:vk-value VK_IMAGE_VIEW_TYPE_CUBE))
                              (is-cube-arr (isa.vk:vk-value VK_IMAGE_VIEW_TYPE_CUBE_ARRAY))
                              (is-d2-arr (isa.vk:vk-value VK_IMAGE_VIEW_TYPE_2D_ARRAY))
                              (d3 (isa.vk:vk-value VK_IMAGE_VIEW_TYPE_3D))
                              (t (isa.vk:vk-value VK_IMAGE_VIEW_TYPE_2D))))
             (view (mx-vk-view p image vkf view-type swizzle aspect eff-levels layers))
             (sampler (mx-vk-sampler p u int-p)))
        (declare (type (unsigned-byte 8) int-p kind)
                 (type (unsigned-byte 32) code comps vkf aspect swizzle eff-levels layers view-type)
                 (type (unsigned-byte 64) view sampler))
        (if (or (= view 0) (= sampler 0))
            nil
            (progn
              (present:present-vkcache-set-unit u view sampler (isa.vk:vk-value VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL))
              t))))))

(defun mx-vk-unit-numeric-kind (p ch stage entry u word)
  "numeric kind of unit U's texture view without modifying *MX-GFX*: 0 float/norm/depth, 1 UINT/stencil, 2 SINT"
  (declare (type present:present p) (type (unsigned-byte 32) ch entry u word) (type (unsigned-byte 8) stage))
  (let ((tic (logand (mx-unit-handle ch stage entry u word) #xFFFFF)))
    (declare (type (unsigned-byte 32) tic))
    (multiple-value-bind (ok code comps taddr swz-r) (mx-tic-peek ch tic *mx-tic*)
      (declare (type (unsigned-byte 32) code comps swz-r) (type (unsigned-byte 64) taddr))
      (if (or (not ok) (= code 0))
          0
          (multiple-value-bind (vkf depth has-stencil) (mx-vk-resolve-tex-format p code comps taddr 0 0)
            (declare (type (unsigned-byte 32) vkf))
            (let ((sc (isel:mxgfx-stencil-component comps)))
              (declare (type (unsigned-byte 32) sc))
              (if (and depth has-stencil (/= sc 0) (= swz-r sc))
                  1
                  (isa.vk:vk-format-numeric-kind vkf))))))))

(defun mx-vk-stage-tex-key (p ch stage entry)
  "bitmask of texture numeric kinds for STAGE's active units in ENTRY (2 bits each at bits 32..63)"
  (declare (type present:present p) (type (unsigned-byte 32) ch entry) (type (unsigned-byte 8) stage))
  (mx-pack-stage-tex-key (stage u word (present::progs-unit entry u) 32)
    (mx-vk-unit-numeric-kind p ch stage entry u word)))

(defun mx-vk-unit (p ch stage entry u word)
  "unit U for the module's WORD (PROGS-UNIT's) of program ENTRY (STAGE): its view, sampler and layout in
   *MX-VK-UNITS* -> 0, or the draw's reason (7)"
  (declare (type present:present p) (type (unsigned-byte 32) ch entry u word) (type (unsigned-byte 8) stage))
  (let* ((gfx *mx-gfx*) (flags (ldb (byte 8 16) word)) (dim (ldb (byte 8 24) word))
         (shadow (logtest flags +shade-sample-shadow+))
         (arrayed (logtest flags +shade-sample-array+))
         (corner (if (and (= stage (gfx-code shade-stage fragment)) (< u 16) (logbitp u *mx-vk-fs-corner*)) 1 0))
         (image (mx-vk-texture-at p ch u (mx-unit-handle ch stage entry u word) corner)))
    (declare (type (unsigned-byte 32) flags dim corner image))
    (when (= image 0) (return-from mx-vk-unit 7))
    (let* ((code (gs texture u format))
           (comps (logand (mx-texfmt-gpu code) #x7F))
           (target (mx-vk-target-at p (gs texture u address))))
      (multiple-value-bind (vkf depth has-stencil)
          (mx-vk-resolve-tex-format p code comps (gs texture u address) image (gs texture u srgb))
        (declare (ignore has-stencil) (type (unsigned-byte 32) code comps target vkf))
        (let* ((kind (gs texture u kind))
               (d3 (gfx-texture-3d-p kind))
               (is-cube (or (gfx-texture-cube-p kind) (gfx-texture-cube-array-p kind)))
               (is-array (or (gfx-texture-d2-array-p kind) (gfx-texture-cube-array-p kind))))
          (declare (type (unsigned-byte 8) kind))
          (cond ((or (and shadow (not depth))
                     (not (isel:mxgfx-unit-dim-ok-p d3 is-cube is-array dim arrayed)))
                 7)
                (t
                 (unless (= target 0)
                   (let ((rt-image (aref (present:pr-target-image p) (- target 1)))
                         (rw (aref (present:pr-target-width p) (- target 1)))
                         (rh (aref (present:pr-target-height p) (- target 1)))
                         (w (gs texture u width)) (h (gs texture u height)))
                     (declare (type (unsigned-byte 32) rt-image rw rh w h))
                     (cond
                       ((= image rt-image)
                        (present:present-sample-image p rt-image)
                        (when (= corner 1)
                          (let ((base (+ *mx-vk-data-at* (* 4 (+ 180 (* 8 u))))))
                            (declare (type (unsigned-byte 32) base))
                            (present:host-vkp-put32 base (gfx-corner-share w rw))
                            (present:host-vkp-put32 (+ base 4) (gfx-corner-share h rh))
                            (present:host-vkp-put32 (+ base 8) (gfx-corner-edge w rw))
                            (present:host-vkp-put32 (+ base 12) (gfx-corner-edge h rh))
                            (present:host-vkp-put32 (+ base 16) w)
                            (present:host-vkp-put32 (+ base 20) h))
                          (setq *mx-vk-corner-in-place* (+ *mx-vk-corner-in-place* 1))))
                       ((and (<= w rw) (<= h rh) (or (/= w rw) (/= h rh)))
                        (setq *mx-vk-corner-copy* (+ *mx-vk-corner-copy* 1))
                        (let ((capable (present::progs-corner (aref *mx-vk-entry* 1))))
                          (when (and (= stage (gfx-code shade-stage fragment)) (< u 16) (logbitp u capable)
                                     (not (mx-vk-target-attached-p p rt-image)))
                            (let ((why (mx-vk-corner-refusal p u target)))
                              (setf (aref *mx-vk-corner-why* why) (+ (aref *mx-vk-corner-why* why) 1)))))))))
                 (if (mx-vk-unit-bind p u image) 0 7))))))))

(declaim (type (unsigned-byte 64) *mx-vk-tex-part-hits* *mx-vk-tex-part-misses*
               *mx-vk-cont-vtex-kept* *mx-vk-cont-vtex-miss*)
         (type (simple-array (unsigned-byte 64) (5)) *mx-vk-tex-part-why*))
(defparameter *mx-vk-tex-part-hits* 0)
(defparameter *mx-vk-tex-part-misses* 0)
(defparameter *mx-vk-tex-part-why* (make-array 5 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mx-vk-cont-vtex-kept* 0)
(defparameter *mx-vk-cont-vtex-miss* 0)

(defun mx-vk-stage-unit-key (p ch stage entry)
  "key of STAGE's active texture units for program cache ENTRY ([SCARLETNX] PR #3173 TexPart / cont_vtex):
   0 when uncacheable, 1 when STAGE reads no unit, else >= 2"
  (declare (type present:present p) (type (unsigned-byte 32) ch entry) (type (unsigned-byte 8) stage))
  (flet ((target-p (taddr)
           (declare (type (unsigned-byte 64) taddr))
           (/= (mx-vk-target-at p taddr) 0)))
    (mx-stage-unit-key *mx-gfx* ch stage entry *mx-vk-fs-corner*
                       present::progs-unit present::progs-unit-bindless
                       isel:mxgfx-unit-handle target-p *mx-tic* *mx-tsc*)))

(defun mx-vk-units (p ch)
  "the units the draw's two modules sample (*MX-VK-ENTRY*'s), made and bound at set 0 -> 0, or the draw's reason"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (let* ((tp present:*present-texpart*)
         (e0 (aref *mx-vk-entry* 0)) (e1 (aref *mx-vk-entry* 1))
         (k0 (mx-vk-stage-unit-key p ch (gfx-code shade-stage vertex) e0))
         (k1 (mx-vk-stage-unit-key p ch (gfx-code shade-stage fragment) e1))
         (cb (present:pr-cb p))
         (dev (present:pr-device p))
         (pk (gfx-pass-targets-key *mx-gfx* (present:pr-target-count p) (present::pr-target-next p)))
         (tnow (present::tcx-now present::*texcache*))
         (tev (present::tcx-evicted present::*texcache*))
         (pgen (present::progs-gen))
         (sgen (present:texcache-sync-gen (present:pr-uploads p) *mx-jobs* *mx-now*))
         (env-ok (present:present-texpart-env-ok-p dev cb sgen pk tnow tev pgen))
         (s0-held (if (and (= env-ok 1) (/= k0 0) (= (aref (present:ptp-stage-entry tp) 0) e0)
                           (= (aref (present:ptp-stage-key tp) 0) k0))
                      1 0))
         (s1-held (if (and (= env-ok 1) (/= k1 0) (= (aref (present:ptp-stage-entry tp) 1) e1)
                           (= (aref (present:ptp-stage-key tp) 1) k1))
                      1 0))
         (mask0 0) (mask1 0))
    (declare (type (unsigned-byte 32) e0 e1 tev env-ok s0-held s1-held mask0 mask1)
             (type (unsigned-byte 64) k0 k1 cb dev pk tnow pgen sgen))
    (when (> k0 1)
      (if (= s0-held 1)
          (setq *mx-vk-cont-vtex-kept* (+ *mx-vk-cont-vtex-kept* 1))
          (setq *mx-vk-cont-vtex-miss* (+ *mx-vk-cont-vtex-miss* 1))))
    (when (and (= s0-held 1) (= s1-held 1))
      (when (or (> k0 1) (> k1 1))
        (setq *mx-vk-tex-part-hits* (+ *mx-vk-tex-part-hits* 1)))
      (return-from mx-vk-units 0))
    (when (or (> k0 1) (> k1 1))
      (setq *mx-vk-tex-part-misses* (+ *mx-vk-tex-part-misses* 1))
      (let ((why (present:present-texpart-miss-why dev cb pk tnow tev pgen e0 e1)))
        (declare (type (unsigned-byte 32) why))
        (setf (aref *mx-vk-tex-part-why* why) (+ (aref *mx-vk-tex-part-why* why) 1))))
    (flet ((resolve-stage (stage entry)
             (declare (type (unsigned-byte 8) stage) (type (unsigned-byte 32) entry))
             (let ((m 0))
               (declare (type (unsigned-byte 32) m))
               (dotimes (u 20 (values 0 m))
                 (let ((word (present::progs-unit entry u)))
                   (declare (type (unsigned-byte 32) word))
                   (unless (= word #xFFFFFFFF)
                     (let ((why (mx-vk-unit p ch stage entry u word)))
                       (declare (type (unsigned-byte 32) why))
                       (unless (= why 0)
                         (present:present-texpart-invalidate)
                         (return (values why 0)))
                       (setq m (logior m (ash 1 u))))))))))
      (if (= s0-held 1)
          (setq mask0 (aref (present:ptp-stage-mask tp) 0))
          (multiple-value-bind (why m) (resolve-stage (gfx-code shade-stage vertex) e0)
            (declare (type (unsigned-byte 32) why m))
            (unless (= why 0) (return-from mx-vk-units why))
            (setq mask0 m)))
      (if (= s1-held 1)
          (setq mask1 (aref (present:ptp-stage-mask tp) 1))
          (multiple-value-bind (why m) (resolve-stage (gfx-code shade-stage fragment) e1)
            (declare (type (unsigned-byte 32) why m))
            (unless (= why 0) (return-from mx-vk-units why))
            (setq mask1 m)))
      ;; if stage 1 triggered a texcache eviction or wrapped view/sampler rings while stage 0 was kept, re-resolve stage 0
      (when (and (= s0-held 1)
                 (or (/= (present::tcx-evicted present::*texcache*) tev)
                     (not (present:present-vkcache-stage-alive-p mask0))))
        (multiple-value-bind (why m) (resolve-stage (gfx-code shade-stage vertex) e0)
          (declare (type (unsigned-byte 32) why m))
          (unless (= why 0) (return-from mx-vk-units why))
          (setq mask0 m))))
    (present:present-vkcache-bind p (logior mask0 mask1))
    (present:present-texpart-commit p sgen pk e0 e1 k0 k1 mask0 mask1)
    0))

(defun mx-vk-data (p)
  "the draw's data block: the table of the constant banks of *MX-GFX* (90 entries) and the banks the programs read
   (*MX-VK-MASK*: the vertex stage's group 0, the fragment stage's group 4), staged and bound -> 1, 0 when there is
   no room"
  (declare (type present:present p))
  (let ((gfx *mx-gfx*) (bytes (* 16 1024 1024)))
    (declare (type (unsigned-byte 32) bytes))
    ;; the binding's range (present.c's GCN_DATA_BYTES, 16 MiB) lies in the chunk
    (present::present-upload-room p (+ 256 bytes))
    (let ((at (gfx-align-up-u32 (present:pr-upload p) 256))
          (next (cond ((/= *mx-vk-fixed-data* 0) 310)
                      ((/= *mx-vk-fs-corner* 0) 308)
                      (t 180))))
      (declare (type (unsigned-byte 32) at next))
      (when (> (+ at bytes) (present:pr-upload-size p)) (return-from mx-vk-data 0))
      (setq *mx-vk-data-at* at)
      (when (/= *mx-vk-fixed-data* 0)
        (let ((ps (gs raster point-size)))
          (declare (type single-float ps))
          (present:host-vkp-put32 (+ at (* 4 308)) (f32-bits (if (> ps 0.0) ps 1.0))))
        (present:host-vkp-put32 (+ at (* 4 309)) (f32-bits (gs alpha-test reference))))
      (dotimes (e 90)
        (let* ((group (floor e 18)) (bank (mod e 18))
               (mask (case group (0 (aref *mx-vk-mask* 0)) (4 (aref *mx-vk-mask* 1)) (otherwise 0)))
               (address (gs constant-buffer e address))
               (size (isel:mxgfx-clamp-span address (min (gs constant-buffer e size) #x10000))))
          (declare (type (unsigned-byte 32) group bank) (type (unsigned-byte 64) mask address size))
          (if (or (= (logand (ash mask (- bank)) 1) 0) (= size 0)
                  (> (* 4 (+ next (ash size -2))) bytes))
              (progn (present:host-vkp-put32 (+ at (* 8 e)) 0) (present:host-vkp-put32 (+ at (* 8 e) 4) 0))
              (progn
                (present::present-guest-put (+ at (* 4 next)) address (wrap 32 size))
                (present:host-vkp-put32 (+ at (* 8 e)) next)
                (present:host-vkp-put32 (+ at (* 8 e) 4) (ash size -2))
                (setq next (+ next (ash (+ (wrap 32 size) 3) -2)))))))
      (setf (present:pr-upload p) (+ at (* 4 next)))
      (present:host-vkp-bind-gcn at)
      1)))

;;; ---- multisample coverage, TIR, modulation, alpha-to-coverage, mixed depth ----------------------------------

(defun mx-vk-cov-draw (p ch vs fs)
  "extract Maxwell MSAA/TIR/coverage registers into present:*present-cov* and run present:present-cov-draw"
  (declare (type present:present p) (type (unsigned-byte 32) ch) (type (unsigned-byte 64) vs fs))
  (let* ((gfx *mx-gfx*)
         (ns (mx-raster-samples ch))
         (zt-ms (mx-depth-samples ch gfx))
         (tir (= (mxf :3d set-tir mode (reg-3d ch set-tir)) 1))
         (c2c (if (= (mxf :3d set-coverage-to-color enable (reg-3d ch set-coverage-to-color)) 1) 1 0))
         (cov-ct (mxf :3d set-coverage-to-color ct-select (reg-3d ch set-coverage-to-color)))
         (mod-mode (if tir (mxf :3d set-tir-modulation component-select (reg-3d ch set-tir-modulation)) 0))
         (mod-tab (if (and (/= mod-mode 0) (= (mxf :3d set-tir-modulation-function select (reg-3d ch set-tir-modulation-function)) 1)) 1 0))
         (aac (reg-3d ch set-anti-alias-alpha-control))
         (a2c (if (= (mxf :3d set-anti-alias-alpha-control alpha-to-coverage aac) 1) 1 0))
         (a2o (if (= (mxf :3d set-anti-alias-alpha-control alpha-to-one aac) 1) 1 0))
         (dith (if (/= (mxf :3d set-alpha-to-coverage-dither-control dither-footprint (reg-3d ch set-alpha-to-coverage-dither-control)) 0) 1 0))
         (all-mask (- (ash 1 ns) 1))
         (sm00 (logand (reg-3d ch set-sample-mask-x0-y0) all-mask))
         (sm10 (logand (reg-3d ch set-sample-mask-x1-y0) all-mask))
         (sm01 (logand (reg-3d ch set-sample-mask-x0-y1) all-mask))
         (sm11 (logand (reg-3d ch set-sample-mask-x1-y1) all-mask))
         (ru32-fmt (mx-color-texfmt (mxv :3d set-color-target-format v ru32)))
         (any-cw 0))
    (declare (type (unsigned-byte 32) ns zt-ms c2c cov-ct mod-mode mod-tab aac a2c a2o dith
                   all-mask sm00 sm10 sm01 sm11 ru32-fmt any-cw))
    (dotimes (i (min 4 (gs color-target count)))
      (when (and (/= (gs attachment i address) 0) (/= (gs color-target i format) 0)
                 (/= (gs blend i write-mask) 0))
        (setq any-cw 1)))
    (let ((pos-n (if (= any-cw 0) (max ns zt-ms) ns)))
      (declare (type (unsigned-byte 32) pos-n))
      (dotimes (s pos-n)
        (dotimes (q 4)
          (present:present-cov-set-sample-pos s q (mx-sample-pos-byte ch pos-n q s)))))
    (dotimes (w 4)
      (let ((tw (reg-3d ch set-tir-modulation-coefficient-table w)))
        (declare (type (unsigned-byte 32) tw))
        (dotimes (b 4)
          (let ((bv (min 128 (logand (ash tw (- (* 8 b))) #xFF))))
            (declare (type (unsigned-byte 32) bv))
            (present:present-cov-set-mod-coeff (+ (* 4 w) b) (/ (float bv 1.0) 128.0))))))
    (present:present-cov-draw p gfx vs fs ns zt-ms c2c cov-ct mod-mode mod-tab a2c a2o dith
                              sm00 sm10 sm01 sm11 ru32-fmt)))

(defun mx-vk-clear (p ch)
  "clear *MX-GFX*'s targets, replicating depth/stencil clears across per-sample depth images when MS depth is bound"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (let* ((gfx *mx-gfx*) (zt-ms (mx-depth-samples ch gfx)))
    (declare (type (unsigned-byte 32) zt-ms))
    (present:present-clear p gfx)
    (mx-vk-note-target-writes p)
    (present:present-cov-clear-ms-depth p gfx zt-ms))
  nil)

(defun mx-vk-draw (p ch)
  "the draw of *MX-GFX*: its two programs, its data block, then the presenter's draw (src/present/pdraw.lisp)"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (let* ((gfx *mx-gfx*)
         (top (gs primitive topology)))
    (declare (type (unsigned-byte 8) top))
    ;; Vulkan forbids PATCH_LIST without tessellation stages and adjacency topologies without a geometry stage
    (when (= (gfx-topology-direct-p top) 0)
      (return-from mx-vk-draw (mx-vk-unshaded p 2))))
  (gfx-sync-draw-inputs *mx-gfx* +gmmu-va-limit+ (/= (present:rtcache-dirty-p) 0) mx-before-read)
  (present:present-frame p)
  (let ((zpass (mxf :3d set-zpass-pixel-count enable (reg-3d ch set-zpass-pixel-count))))
    (declare (type (unsigned-byte 32) zpass))
    (when (and (= zpass 1) (= (present:host-vkp-query-room) 0))
      (present:present-flush p)
      (present:host-vkp-wait)
      (present:present-frame p))
    (setf (aref *mx-vk-mask* 0) 0 (aref *mx-vk-mask* 1) 0)
    (let* ((vs-base (mx-vk-vs-base-key ch))
           (fs-base (mx-vk-fs-base-key))
           (vs (mx-vk-program p ch (gfx-code shade-stage vertex) vs-base)))
      (declare (type (unsigned-byte 64) vs-base fs-base vs))
      (when (= vs 0) (return-from mx-vk-draw nil))
      (let ((fs (mx-vk-program p ch (gfx-code shade-stage fragment) fs-base)))
        (declare (type (unsigned-byte 64) fs))
        (when (= fs 0) (return-from mx-vk-draw nil))
        (let* ((ev (aref *mx-vk-entry* 0))
               (ef (aref *mx-vk-entry* 1))
               (vs-tex (mx-vk-stage-tex-key p ch (gfx-code shade-stage vertex) ev))
               (fs-tex (mx-vk-stage-tex-key p ch (gfx-code shade-stage fragment) ef))
               (corner (mx-vk-prepare-draw p ch ef (present::progs-corner ef))))
          (declare (type (unsigned-byte 32) ev ef corner)
                   (type (unsigned-byte 64) vs-tex fs-tex))
          (unless (= vs-tex 0)
            (setq vs (mx-vk-program p ch (gfx-code shade-stage vertex) (logior vs-base vs-tex)))
            (when (= vs 0) (return-from mx-vk-draw nil)))
          (unless (and (= corner 0) (= fs-tex 0))
            (setq fs (mx-vk-program p ch (gfx-code shade-stage fragment)
                                    (logior fs-base (logand corner #xFFFF) fs-tex)))
            (when (= fs 0) (return-from mx-vk-draw nil)))
          (setq *mx-vk-fs-corner* corner
                *mx-vk-fixed-data* (if (or (/= (ldb (byte 2 40) vs-base) 0)
                                           (/= (ldb (byte 3 24) fs-base) 0))
                                       1 0))
          ;; the data block first: its window takes 16 MiB of a chunk, the textures' uploads less
          (when (= (mx-vk-data p) 0) (return-from mx-vk-draw (mx-vk-unshaded p 5)))
          (let ((up-gen (present:pr-uploads p))
                (why (mx-vk-units p ch)))
            (declare (type (unsigned-byte 32) up-gen why))
            (unless (= why 0) (return-from mx-vk-draw (mx-vk-unshaded p why)))
            ;; if a multi-level/cube texture upload flushed the frame, re-stage the data block and re-bind descriptors
            (when (/= (present:pr-uploads p) up-gen)
              (when (= (mx-vk-data p) 0) (return-from mx-vk-draw (mx-vk-unshaded p 5)))
              (present:present-texpart-invalidate)
              (setq why (mx-vk-units p ch))
              (unless (= why 0) (return-from mx-vk-draw (mx-vk-unshaded p why)))))
          (if (mx-ms-special-p ch *mx-gfx*)
              (when (= (mx-vk-cov-draw p ch vs fs) 1)
                (setq *mx-vk-drawn* (+ *mx-vk-drawn* 1))
                (mx-vk-note-target-writes p))
              (progn
                (setf (present:pr-zpass-count p) (if (= zpass 1) 1 0))
                (let ((ok (present::present-draw p *mx-gfx* vs fs)))
                  (declare (type (unsigned-byte 8) ok))
                  (setf (present:pr-zpass-count p) 0)
                  (when (= ok 1)
                    (setq *mx-vk-drawn* (+ *mx-vk-drawn* 1))
                    (mx-vk-note-target-writes p)))))))))
  nil)

(defun present::present-gpu-open (p)
  "the program cache starts empty"
  (declare (type present:present p) (ignorable p))
  (present::progs-reset)
  (present:host-vkp-query-clear)
  (setq *mx-vk-corner-in-place* 0 *mx-vk-corner-copy* 0 *mx-vk-fs-corner* 0 *mx-vk-fixed-data* 0 *mx-vk-data-at* 0)
  (dotimes (i 8) (setf (aref *mx-vk-corner-why* i) 0))
  (present:rtcache-reset)
  (dotimes (i (present:+texcache-entries+))
    (present:texcache-clear-dirty i)
    (present:texcache-pitch-drop i))
  (present:present-cov-open)
  nil)

(defun present::present-gpu-close (p)
  "the program cache's modules destroyed, and the units' views and samplers"
  (declare (type present:present p))
  (present:present-vkcache-close p)
  (present:present-cov-close p)
  (mx-bl-detile-close p)
  (present:texdec-close p)
  (present:rtcache-reset)
  (dotimes (i (present::+progs-entries+))
    (unless (= (present::progs-handle i) 0)
      (isa.vk:host-vk-destroy-shader-module (present:pr-device p) (present::progs-handle i) 0)))
  (present::progs-reset)
  nil)

(defun mx-vk-draw-texture (p ch)
  "execute a 3D engine DRAW_TEXTURE (0x420..0x42B) on target 0 via a textured quad preserving draw state"
  (declare (type present:present p) (type (unsigned-byte 32) ch))
  (present:present-frame p)
  (let ((gfx *mx-gfx*) (vkc present:*present-vkcache*))
    (isel:mxgfx-sync-draw-texture ch gfx)
    (multiple-value-bind (handle x0 y0 w h du dv sx0 sy0) (mx-draw-texture-params ch)
      (let ((lower-left (/= (gs coordinates origin-bottom) 0)))
        (declare (type (unsigned-byte 32) handle) (type double-float x0 y0 w h du dv sx0 sy0))
        (when (or (= w 0.0d0) (= h 0.0d0))
          (return-from mx-vk-draw-texture nil))
        (when lower-left
          (setq y0 (- y0 h) sy0 (+ sy0 (* dv h)) dv (- dv)))
        (let ((image (mx-vk-texture-at p ch 0 handle 0)))
          (declare (type (unsigned-byte 32) image))
          (when (or (= image 0) (/= (gs texture 0 kind) (gfx-code texture-kind d2)))
            (return-from mx-vk-draw-texture (mx-vk-unshaded p 7)))
          (when (/= (isel:mxgfx-texfmt-num-kind (gs texture 0 format)) 0)
            (return-from mx-vk-draw-texture (mx-vk-unshaded p 8)))
          (let ((target (mx-vk-target-at p (gs texture 0 address))))
            (declare (type (unsigned-byte 32) target))
            (when (and (/= target 0) (= image (aref (present:pr-target-image p) (- target 1))))
              (present:present-sample-image p image)))
          (unless (mx-vk-unit-bind p 0 image)
            (return-from mx-vk-draw-texture (mx-vk-unshaded p 7)))
          (when (= (present:present-draw-texture-quad
                    p gfx x0 y0 w h sx0 sy0 du dv
                    (max 1 (gs texture 0 width)) (max 1 (gs texture 0 height))
                    (if (= (gs texture 0 unnormalized) 1) 1 0) (if lower-left 1 0)
                    (present:vkc-views vkc) (present:vkc-samplers vkc) (present:vkc-layouts vkc)
                    (if (= (mxf :3d set-zpass-pixel-count enable (reg-3d ch set-zpass-pixel-count)) 1) 1 0))
                   1)
            (present:present-texpart-invalidate)
            (setq *mx-vk-drawn* (+ *mx-vk-drawn* 1))
            (mx-vk-note-target-writes p))))))
  nil)

(defun mx-event (ch kind)
  "the 3D and compute engines' events: clears, draws, texture draws and compute launches"
  (declare (type (unsigned-byte 32) ch) (type (unsigned-byte 8) kind))
  (let ((p present:*present*))
    (cond ((= kind +mx-event-launch+) (mx-comp-launch p ch))
          ((= (present:pr-open p) 1)
           (cond ((= kind +mx-event-clear+) (mx-vk-clear p ch))
                 ((= kind +mx-event-draw+) (mx-vk-draw p ch))
                 ((= kind +mx-event-draw-texture+) (mx-vk-draw-texture p ch))))))
  nil)

(defun mx-show (gva width height)
  "the display shows the presenter's image of the colour target the GPU drew at GVA, WIDTH x HEIGHT (vi's
   VI-SHOW-GPU, for NVN's QueuePresentTexture), the frame ended there -> 1; black when there is no such target
   (GVA 0, or one the GPU did not draw: a copy or the CPU wrote it) -> 0"
  (declare (type (unsigned-byte 64) gva) (type (unsigned-byte 32) width height))
  (present:present-show-target present:*present* gva width height))

(defun mx-vk-target-for-cpu (p cpu-addr width height)
  "a colour target of P whose GMMU address maps to CPU-ADDR, preferring WIDTH x HEIGHT and the highest
   write generation -> its presenter image, or 0 (ported from ScarletNX's vk_rt_for_cpu, [SCARLETNX])"
  (declare (type present:present p) (type (unsigned-byte 64) cpu-addr)
           (type (unsigned-byte 32) width height) (ignorable p))
  (present:rtcache-find-for-cpu cpu-addr width height mx-vk-valid-va-p gmmu-translate))

(defun mx-show-buffer (cpu-addr width height pitch layout block-height-log2 format
                       crop-l crop-t crop-r crop-b transform cpu-bytes)
  "the display shows the frame buffer at CPU-ADDR (vi's VI-SHOW-SLOT): a colour target this GPU drew whose
   GMMU address translates to CPU-ADDR (preferring WIDTH x HEIGHT and the latest write generation), else the
   CPU guest surface at CPU-ADDR -> 1 when shown, 0 when black or unavailable (ported from ScarletNX's
   vkr_present_buffer, vk_rt_for_cpu and cpu_frame, [SCARLETNX])"
  (declare (type (unsigned-byte 64) cpu-addr)
           (type (unsigned-byte 32) width height pitch layout block-height-log2 format
                 crop-l crop-t crop-r crop-b transform cpu-bytes))
  (let ((p present:*present*))
    (when (or (= (present:pr-open p) 0) (= cpu-addr 0))
      (return-from mx-show-buffer 0))
    (let ((image (mx-vk-target-for-cpu p cpu-addr width height)))
      (declare (type (unsigned-byte 32) image))
      (when (/= image 0)
        (present:present-frame-end p image)
        (return-from mx-show-buffer 1)))
    (mx-show-cpu-buffer cpu-addr width height pitch layout block-height-log2 format
                        crop-l crop-t crop-r crop-b transform cpu-bytes)))
