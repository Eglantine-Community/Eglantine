;;;; sgraster.lisp - a rasterizer's primitives drawn by the SGX: SceGxm calls planned, USSE programs covered.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The SGX build's PRESENT-RASTER-* (raster.lisp's on Vulkan, vdraster.lisp's on the Voodoo): a GPU
;;;; that keeps its frame buffer in a memory of its own (the PS1's VRAM) says each primitive in the
;;;; abstract state and calls PRESENT-RASTER-DRAW. The memory is a colour surface in the SGX's device
;;;; memory, 1024 x 512, one to one. Nothing below is a SceGxm argument or a USSE word written by hand:
;;;;
;;;;   format    the surface's SceGxmColorFormat is the one whose fields hold the guest's a1b5g5r5 as
;;;;             they are (TEXFMT-SELECT over format.lisp's colour formats: a copy, the same channels)
;;;;   programs  the vertex program moves the position and the colour to the outputs, the fragment
;;;;             program writes the shade (the untextured colour: the interpolated vertex colour);
;;;;             each is a lane body covered by the USSE's own tiles (USSE-COVER) and made words by its
;;;;             decode inverted (USSE-PLAN-WORDS), in a GXP written when the presenter is built
;;;;   state     the calls whose meaning gives the wanted gfx places (DEFINE-GXM-CALLS: the planner
;;;;             inverts SceGxm's commands, cmd.lisp): the scene on the surface, the programs, the
;;;;             vertex layout, the viewport, no cull and no blend once (SP-SETUP); for each primitive
;;;;             the scissor and the draw, their arguments affine in the run-time values (SP-DRAW); a
;;;;             blend configuration searched for each declared combine equation (SP-BLEND-K)
;;;;   geometry  the vertices in a vertex buffer of device memory: each moved by half a pixel, so that
;;;;             the SGX's centre test is the guest's corner test; a quad two triangles, a rectangle
;;;;             two, a line a parallelogram of two (as vdraster.lisp); the colour (c - 4) / 248 a
;;;;             channel, so that the surface's rounding to 5 bits is the guest's truncation
;;;;
;;;; The platform's SceGxm runs the calls (src/isa/gxm/host.lisp): here the reference SGX
;;;; (src/isa/gxm/ref.lisp). What the SGX path does not draw is named (*SP-REASONS*), counted and said
;;;; once, and is the CPU side: PRESENT-RASTER-DRAW answers 2 and PRESENT-RASTER-WANT-X/Y/W/H give the
;;;; rectangle the caller uploads from its reference (as the Voodoo's hybrid). No cost model chooses
;;;; between the two yet: the SGX draws all it can (the named gap). Answers: 1 drawn (or nothing to
;;;; draw), 0 not drawn, 2 the CPU side.

(in-package :present)

;;; ---- the reasons --------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *sp-reasons*
    '((+sp-sgx+ :mapped "drawn by the SGX")
      (+sp-empty+ :mapped "nothing in the scissor")
      (+sp-textured+ :cpu "textured, 15-bit texels: the SGX texture format that holds them is found (SP-TEXTURE-PLAN); the fragment program's texture read (SMP), the texture window, the modulation and the transparent texel are not described on the SGX path yet")
      (+sp-clut+ :cpu "textured, 4- or 8-bit CLUT: no SGX texture equals it (its palettes hold U8U8U8U8 entries, src/isa/gxm/format.lisp; the PS1's CLUT is a1b5g5r5 in VRAM, SP-TEXTURE-PLAN)")
      (+sp-mask+ :cpu "the mask test: a draw that reads the surface's mask bit (no stencil of it on the SGX path)")
      (+sp-blend+ :cpu "semi-transparency: no SceGxm blend equals the guest's combine equation with this mask bit (the build's search: *SP-BLEND-PLANS*)")
      (+sp-rules+ :cpu "rasterization rules other than psx-spans")
      (+sp-target+ :cpu "a target other than the a1b5g5r5 memory at 0, pitch 2048")
      (+sp-size+ :cpu "a primitive 1024 pixels wide or 512 high, or more")
      (+sp-topology+ :refused "a topology the presenter does not draw on the SGX")
      (+sp-a-dither+ :approx "the guest's dither not drawn: the SGX path writes the colour undithered")
      (+sp-a-shade+ :approx "Gouraud colours: the SGX interpolates the vertex colours, not the guest's steps")
      (+sp-a-line+ :approx "a line drawn as a parallelogram of two triangles, not the guest's line steps"))))

(defmacro define-sp-reasons ()
  `(progn ,@(loop for (name) in *sp-reasons* for i from 0 collect `(defconstant ,name ,i))))
(define-sp-reasons)

(declaim (type (simple-array u32 (16)) *sp-count*) (type (simple-array u8 (16)) *sp-said*))
(defvar *sp-count* (make-array 16 :element-type 'u32 :initial-element 0))
(defvar *sp-said* (make-array 16 :element-type 'u8 :initial-element 0))

(defmacro sp-reason-text (i)
  `(case ,i
     ,@(loop for (nil kind text) in *sp-reasons* for k from 0
             collect `(,k (host-write-string ,(format nil "~(~A~): ~A" kind text))))
     (t nil)))

(defmacro sp-reason-quiet-p (i)
  `(case ,i
     ,@(loop for (nil kind) in *sp-reasons* for k from 0 when (eq kind :mapped) collect `(,k t))
     (t nil)))

(defun sp-count (why)
  "count reason WHY; say it the first time (unless it is a mapped one)"
  (declare (type u8 why))
  (setf (aref *sp-count* why) (wrap 32 (+ (aref *sp-count* why) 1)))
  (when (and (= (aref *sp-said* why) 0) (not (sp-reason-quiet-p why)))
    (setf (aref *sp-said* why) 1)
    (host-write-string "present: SGX: ")
    (sp-reason-text why)
    (host-write-string " (counted; said once)")
    (host-newline))
  nil)

(defun sp-raster-summary ()
  "the counts by reason"
  (dotimes (i 16)
    (unless (= (aref *sp-count* i) 0)
      (host-write-string "present: raster ")
      (sp-reason-text i)
      (host-write-string ": ")
      (host-write-udec (aref *sp-count* i))
      (host-newline)))
  nil)

;; what scframe.lisp says when the presenter opens and closes
(defun present-raster-said ()
  (host-write-string "present: on the SGX: SceGxm calls planned, USSE programs covered; no Vita: the reference SGX draws in its device memory")
  (host-newline)
  nil)

(defun present-raster-closed (frames)
  (declare (type u64 frames))
  (host-write-string "present: SGX: ") (host-write-udec frames) (host-write-string " frames shown")
  (host-newline)
  (sp-raster-summary)
  (isa.gxm::ref-summary)
  nil)

;;; ---- the device memory's layout ---------------------------------------------------------------

(defconstant +sp-surface+ #x10000)       ; the rasterizer's memory, 1024 x 512 x 2 bytes
(defconstant +sp-vgxp+ #x110000)         ; the vertex program
(defconstant +sp-fgxp+ #x111000)         ; the fragment program
(defconstant +sp-ib+ #x112000)           ; the indices 0 .. 11 (U16)
(defconstant +sp-vb+ #x113000)           ; the vertices: 12 of 8 F32 (x y z w, r g b a)
(defconstant +sp-max-vertices+ 12)

;;; ---- the programs and the state, made when the presenter is built ------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun sp-move-words (from to)
    "the USSE words that give TO (bank num) the four F32 lanes of FROM: the cover of the lane body a,
     the value itself"
    (multiple-value-bind (cost plan) (isel::usse-cover 'a '(a) :f32)
      (declare (ignore cost))
      (multiple-value-bind (words why) (isel::usse-plan-words plan (list (cons 'a from)) to)
        (or words (error "present (SGX): no USSE words for a move: ~A" why)))))

  (defun sp-vertex-gxp ()
    "the vertex program: PA0..3 the position to O0..3, PA4..7 the colour to O4..7 (colour 0, vo1 bit 11)"
    (isa.usse:gxp-image (append (sp-move-words (list isa.usse:+b-pa+ 0) (list isa.usse:+b-out+ 0))
                                (sp-move-words (list isa.usse:+b-pa+ 4) (list isa.usse:+b-out+ 4)))
                        :vo1 (ash 1 11)))

  (defun sp-fragment-gxp ()
    "the fragment program: the shade, colour 0 as four F32 in PA0..3 (input #xA000, F32 #x100000, four
     components, four registers), to the colour in PA0..3"
    (isa.usse:gxp-image (sp-move-words (list isa.usse:+b-pa+ 0) (list isa.usse:+b-pa+ 0))
                        :fragment 1 :inputs (list (list (logior #xA000 #x100000 (ash 3 22) #xF) (ash 3 4)))))

  (defun sp-surface-format ()
    "the SceGxm colour format whose fields hold a1b5g5r5 as they are -> its core code: a copy, or the
     one word swapped (a1b5g5r5's words are big-endian, the surface's little-endian: the presenter
     moves pixels as 16-bit values, which HOST-SGX-WRITE16 writes in the surface's order)"
    (let* ((guest (texfmt-find 'a1b5g5r5))
           (hosts (remove-if-not (lambda (f) (<= #x15400 (tf-code f) #x154FF)) *texfmts*))
           (p (texfmt-select guest hosts :swizzle nil)))
      (unless (and p (or (eq (getf p :transform) :copy)
                         (equal (getf p :transform) (list :swap (texfmt-block-bytes guest)))))
        (error "present (SGX): no colour surface format holds a1b5g5r5 as it is: ~S" p))
      (tf-code (getf p :host))))

  (defun sp-attribute-format ()
    "the core code of four F32 components (SceGxmAttributeFormat F32, format.lisp)"
    (let ((f (find-if (lambda (f) (and (<= #x15300 (tf-code f) #x153FF) (= (length (tf-words f)) 4)
                                       (every (lambda (w) (and (= (first w) 32) (string= (symbol-name (third (second w))) "SFLOAT")))
                                              (tf-words f))))
                      *texfmts*)))
      (or (and f (tf-code f)) (error "present (SGX): no attribute format of four F32"))))

  (defun sp-setup-wants ()
    `(((attachment 0 address) ,+sp-surface+) ((color-target 0 format) ,(sp-surface-format))
      ((attachment 0 pitch) 2048) ((pass width) 1024) ((pass height) 512)
      ((attachment 0 layout) ,(gfx-code texture-layout linear))
      ((viewport 0 x) 0.0) ((viewport 0 y) 0.0) ((viewport 0 width) 1024.0) ((viewport 0 height) 512.0)
      ((raster cull-mode) ,(gfx-code cull-mode none))
      ((program ,(gfx-code shade-stage vertex) identity) ,+sp-vgxp+) ((program ,(gfx-code shade-stage fragment) identity) ,+sp-fgxp+)
      ((vertex-attribute 0 enable) 1) ((vertex-attribute 0 format) ,(sp-attribute-format))
      ((vertex-attribute 0 offset) 0) ((vertex-attribute 0 binding) 0)
      ((vertex-attribute 1 enable) 1) ((vertex-attribute 1 format) ,(sp-attribute-format))
      ((vertex-attribute 1 offset) 16) ((vertex-attribute 1 binding) 0)
      ((vertex-binding 0 stride) 32) ((vertex-buffer 0 address) ,+sp-vb+)
      ((blend 0 enable) 0) ((blend 0 write-mask) 15))))

;;; ---- the blend, searched when the presenter is built ------------------------------------------------
;;; The guest's semi-transparency is a declared combine equation (*GFX-COMBINES*: the PS1's four modes,
;;; GFX-COMBINE-CHANNEL-FORM). The SGX's blend is blend.lisp's (the reference draws the same
;;; description). For each equation with a fixed factor and each mask bit forced (0, 1), CONFIG-MATCH
;;; (src/isel/prove.lisp, the PICA's mechanism) searches a configuration whose stored channel is the
;;; guest's on every source channel S8, stored channel D5 and stored mask bit DM (2^14 inputs: the proof by
;;; exhaustion; the prover takes no float conversion):
;;;
;;;   colour   the function and the two factors (SceGxm's), the source's offset O (the vertex colour is
;;;            (S8 >> 3 - O) / 31: O in eighths, 0 to 15/8) and the vertex alpha A (k / 16, 0 to 1)
;;;   alpha    the alpha function and factors, the source alpha A: the stored mask bit the forced one
;;;
;;; A has a candidate only where an alpha configuration gives the mask bit with it. An equation with no
;;; configuration stays the CPU side, by name (+SP-BLEND+; the build's plans: *SP-BLEND-PLANS*). The
;;; source offset is exact for a flat primitive; a Gouraud one is the SGX's interpolation of the
;;; vertices' (+SP-A-SHADE+).

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *sp-blend-fields* '((isel::s8 . 8) (isel::d5 . 5) (isel::dm . 1)))

  (defun sp-blend-domain ()
    (let ((out nil))
      (dotimes (dm 2 (nreverse out))
        (dotimes (d5 32)
          (dotimes (s8 256)
            (push (list s8 d5 dm) out))))))

  (defun sp-blend-source-form (o)
    "the vertex colour channel of a blended primitive, F32 bits: (S8 >> 3 - O) / 31"
    `(f32-bits (/ (- (float (ash isel::s8 -3) 1.0) ,o) 31.0)))

  (defun sp-blend-alphas () (loop for k from 0 to 16 collect (f32-bits (/ (float k 1.0) 16.0))))
  (defun sp-blend-offsets () (loop for k from 0 below 16 collect (/ (float k 1.0) 8.0)))

  (defun sp-blend-alpha-config (a force)
    "the alpha function and factors (canonical codes) whose stored mask bit is FORCE with the source alpha
     A, on either stored bit -> (op sf df), or nil"
    (let ((r (isel:config-match
              force (lambda (op sf df) (isa.gxm::sgx-blend-channel-form op sf df a 'isel::dm 1 a 'isel::dm 1 t))
              '(op sf df)
              (lambda (ok try)
                (declare (ignore ok))
                (dolist (op isa.gxm::*sgx-blend-ops*)
                  (dolist (sf isa.gxm::*sgx-blend-factors*)
                    (dolist (df isa.gxm::*sgx-blend-factors*)
                      (funcall try (list op sf df))))))
              :fields '((isel::dm . 1)) :domain '((0) (1)) :exhaustive t :prove nil)))
      (and (eq (first r) :exact) (second r))))

  (defun sp-blend-match (guest force)
    "the configuration (op sf df a o (aop asf adf)) whose stored channel is GUEST's (an expression of S8 D5)
     and stored mask bit FORCE, or nil"
    (let* ((alphas (remove nil (mapcar (lambda (a) (let ((c (sp-blend-alpha-config a force))) (and c (cons a c))))
                                       (sp-blend-alphas))))
           (reads-a (list (gfx-code blend-factor src-alpha) (gfx-code blend-factor one-minus-src-alpha)
                          (gfx-code blend-factor src-alpha-saturate)))
           (r (and alphas
                   (isel:config-match
                    guest (lambda (op sf df a o)
                            (isa.gxm::sgx-blend-channel-form op sf df (sp-blend-source-form o) 'isel::d5 5 a 'isel::dm 1))
                    '(op sf df a o)
                    (lambda (ok try)
                      (declare (ignore ok))
                      (dolist (op isa.gxm::*sgx-blend-ops*)
                        (dolist (sf isa.gxm::*sgx-blend-factors*)
                          (dolist (df isa.gxm::*sgx-blend-factors*)
                            (dolist (a (if (or (member sf reads-a) (member df reads-a))
                                           (mapcar #'car alphas)
                                           (list (car (first alphas)))))
                              (dolist (o (sp-blend-offsets))
                                (funcall try (list op sf df a o))))))))
                    :fields *sp-blend-fields* :domain (sp-blend-domain) :exhaustive t :prove nil))))
      (and r (eq (first r) :exact)
           (append (second r) (list (cdr (assoc (fourth (second r)) alphas)))))))

  (defvar *sp-blend-plans* nil)
  (defun sp-blend-plans ()
    "((equation force config) ...): each declared combine equation with a fixed factor, each forced mask bit,
     the configuration found (nil: none)"
    (or *sp-blend-plans*
        (setq *sp-blend-plans*
              (loop for e in *gfx-combines*
                    when (= (third e) (gfx-code combine-alpha fixed))
                      append (loop for force in '(0 1)
                                   collect (list e force
                                                 (destructuring-bind (a b c d fixed) e
                                                   (declare (ignore c))
                                                   (sp-blend-match (gfx-combine-channel-form a b d fixed 'isel::s8 'isel::d5)
                                                                   force))))))))

  (defun sp-blend-configs ()
    "the distinct configurations found, in order: slot 1 up"
    (remove-duplicates (remove nil (mapcar #'third (sp-blend-plans))) :test #'equal :from-end t))

  (defun sp-blend-wants (config)
    "the gfx places of a configuration (nil: the blend off)"
    (if config
        (destructuring-bind (op sf df a o (aop asf adf)) config
          (declare (ignore a o))
          ;; the function, then the destination factor: SceGxm's function "none" gives source one, destination zero
          `(((blend 0 enable) 1) ((blend 0 color-op) ,op) ((blend 0 dst-color) ,df) ((blend 0 src-color) ,sf)
            ((blend 0 alpha-op) ,aop) ((blend 0 dst-alpha) ,adf) ((blend 0 src-alpha) ,asf)
            ((blend 0 write-mask) 15)))
        '(((blend 0 enable) 0) ((blend 0 write-mask) 15)))))

;;; ---- the textures, matched when the presenter is built ----------------------------------------------
;;; A PS1 texture is 15-bit texels (a1b5g5r5) or 4- or 8-bit indices into a CLUT of a1b5g5r5 entries, all
;;; in VRAM, the surface (src/isa/psxgpu/gp0.lisp). TEXFMT-SELECT finds the SGX texture format (format.lisp,
;;; codes #x15000 up) that holds the texels as they are; a palette format reads its entries as U8U8U8U8
;;; (#x1500C), so the CLUT's entries must be that format as they are (SP-TEXTURE-PLAN).

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun sp-texture-select (guest hosts)
    "the plan of GUEST's texels in one of HOSTS (format codes) as they are: (host transform), or nil"
    (let ((p (texfmt-select (find guest *texfmts* :key #'tf-code)
                            (remove-if-not (lambda (f) (member (tf-code f) hosts)) *texfmts*) :swizzle nil)))
      (and p (or (eq (getf p :transform) :copy) (and (consp (getf p :transform)) (eq (first (getf p :transform)) :swap)))
           (list (tf-code (getf p :host)) (getf p :transform)))))

  (defun sp-texture-plan ()
    "the PS1's 15-bit texels and CLUT entries in the SGX's texture formats as they are (nil: no format)"
    (list (cons 'a1b5g5r5 (sp-texture-select (texfmt-code a1b5g5r5)
                                             (loop for f in *texfmts* when (<= #x15000 (tf-code f) #x1503F)
                                                   collect (tf-code f))))
          (cons 'clut (sp-texture-select (texfmt-code a1b5g5r5) (list #x1500C))))))

;; the reasons +SP-TEXTURED+ and +SP-CLUT+ say what the plan is: checked when the presenter is built
(defmacro check-sp-texture-plan ()
  (let ((p (sp-texture-plan)))
    (unless (cdr (assoc 'a1b5g5r5 p)) (error "present (SGX): no SGX texture format holds a1b5g5r5: ~S" p))
    (when (cdr (assoc 'clut p)) (error "present (SGX): an SGX palette holds the PS1's CLUT: ~S (+SP-CLUT+ is wrong)" p))
    nil))
(check-sp-texture-plan)

;; the program's fact the shader patcher reads from a GXP's parameters: attribute 1 (the colour) is read
;; from PA4 (sp-vertex-gxp); attribute 0 from PA0
(defmacro define-sp-calls ()
  (let ((prep '(lambda (g) (setf (aref (sgx-attr-register g) 1) 4))))
    `(progn
       (define-gxm-calls sp-setup () ,prep ,(sp-setup-wants) ())
       (define-gxm-calls sp-draw (sp-setup) ,prep ()
         ((sx (scissor 0 x) 64 65 300) (sy (scissor 0 y) 64 65 100)
          (sw (scissor 0 width) 128 129 500) (sh (scissor 0 height) 128 129 200)
          (n (draw count) 3 4 12 :op))
         draw (((primitive topology) ,(gfx-code topology triangle-list)) ((index type) ,(gfx-code index-type uint16))
               ((index address) ,+sp-ib+)))
       ;; each blend configuration found (SP-BLEND-K), and the blend off again (SP-BLEND-0)
       ,@(loop for c in (sp-blend-configs) for k from 1
               collect `(define-gxm-calls ,(intern (format nil "SP-BLEND-~D" k) :present) (sp-setup) ,prep
                          ,(sp-blend-wants c) ()))
       ,@(when (sp-blend-configs)
           `((define-gxm-calls sp-blend-0 (sp-setup sp-blend-1) ,prep ,(sp-blend-wants nil) ())))
       (defun sp-blend-set (slot)
         "the calls of blend slot SLOT (0 the blend off)"
         (declare (type u32 slot))
         (case slot
           ,@(loop for k from 0 to (if (sp-blend-configs) (length (sp-blend-configs)) -1)
                   collect `(,k (,(intern (format nil "SP-BLEND-~D" k) :present))))
           (otherwise nil))
         nil))))
(define-sp-calls)

(defmacro define-sp-blend-slot ()
  "(SP-BLEND-SLOT g) -> the slot of G's combine equation and forced mask bit: 1 up a configuration found,
   254 none equals it, 255 an equation not declared; (SP-BLEND-ALPHA slot), (SP-BLEND-OFFSET slot): its
   vertex alpha (F32 bits) and source offset"
  (let ((configs (sp-blend-configs)))
    `(progn
       (defun sp-blend-slot (g)
         (declare (type gfx g))
         (let ((a (gfx-ref g combine a)) (b (gfx-ref g combine b)) (c (gfx-ref g combine c))
               (d (gfx-ref g combine d)) (fixed (gfx-ref g combine fixed)) (force (gfx-ref g mask-bit force)))
           (declare (type u32 a b c d fixed force))
           (cond
             ,@(loop for (e pforce config) in (sp-blend-plans)
                     collect (destructuring-bind (pa pb pc pd pfixed) e
                               `((and (= a ,pa) (= b ,pb) (= c ,pc) (= d ,pd) (= fixed ,pfixed) (= force ,pforce))
                                 ,(if config (+ 1 (position config configs :test #'equal)) 254))))
             (t 255))))
       (defun sp-blend-alpha (slot)
         (declare (type u32 slot))
         (case slot ,@(loop for c in configs for k from 1 collect `(,k ,(fourth c))) (otherwise 0)))
       (defun sp-blend-offset (slot)
         (declare (type u32 slot))
         (case slot ,@(loop for c in configs for k from 1 collect `(,k ,(fifth c))) (otherwise 0.0))))))
(define-sp-blend-slot)

;; the GXPs' words, uploaded when the memory is opened
(defmacro define-sp-programs ()
  `(progn
     (defun sp-upload-programs ()
       ,@(loop for w in (sp-vertex-gxp) for i from 0
               collect `(isa.usse:sgx-dev-write32 ,(+ +sp-vgxp+ (* 4 i)) ,w))
       ,@(loop for w in (sp-fragment-gxp) for i from 0
               collect `(isa.usse:sgx-dev-write32 ,(+ +sp-fgxp+ (* 4 i)) ,w))
       (dotimes (i +sp-max-vertices+)
         (isa.usse:sgx-dev-write16 (+ +sp-ib+ (* 2 i)) i))
       nil)))
(define-sp-programs)

;;; ---- the memory -------------------------------------------------------------------------------

(declaim (type u8 *sp-raster*) (type s32 *sp-want-x* *sp-want-y*) (type u32 *sp-want-w* *sp-want-h* *sp-stage-w*))
(defparameter *sp-raster* 0)
(declaim (type (simple-array u16 (524288)) *sp-stage*))
(defvar *sp-stage* (make-array 524288 :element-type 'u16 :initial-element 0))
(defparameter *sp-stage-w* 0)
(defparameter *sp-want-x* 0)
(defparameter *sp-want-y* 0)
(defparameter *sp-want-w* 0)
(defparameter *sp-want-h* 0)

(defun present-raster-want-x () *sp-want-x*)
(defun present-raster-want-y () *sp-want-y*)
(defun present-raster-want-w () *sp-want-w*)
(defun present-raster-want-h () *sp-want-h*)

(defmacro sp-at (x y) `(+ +sp-surface+ (ash (logand ,y 511) 11) (ash (logand ,x 1023) 1)))

(defun present-raster-open (width height)
  "the rasterizer's memory, WIDTH x HEIGHT 16-bit pixels, a colour surface of the SGX -> 0, or
   negative: -1 no presenter, -2 more than 1024 x 512"
  (declare (type u32 width height))
  (cond ((= *sp-open* 0) -1)
        ((= *sp-raster* 1) 0)
        ((or (> width 1024) (> height 512)) -2)
        (t
         (sp-upload-programs)
         (sp-setup)
         (setq *sp-raster* 1)
         0)))

(defun present-raster-upload-begin (w h)
  "room for W x H pixels -> the byte offset to PUT16 them at (rows packed)"
  (declare (type u32 w h) (ignorable h))
  (setq *sp-stage-w* w)
  0)

(defmacro present-raster-put16 (at v)
  "the pixel at byte offset AT of the room PRESENT-RASTER-UPLOAD-BEGIN gave"
  `(setf (aref *sp-stage* (logand (ash ,at -1) 524287)) (logand ,v #xFFFF)))

(defun present-raster-upload (x y w h at)
  "the pixels put at AT into the surface's rectangle (X, Y, W, H): the CPU's writes to device memory"
  (declare (type u32 x y w h at))
  (when (= *sp-raster* 1)
    (gxm-finish)
    (let ((base (ash at -1)))
      (declare (type u32 base))
      (dotimes (j h)
        (dotimes (i w)
          (isa.usse:sgx-dev-write16 (sp-at (+ x i) (+ y j)) (aref *sp-stage* (logand (+ base (* j w) i) 524287)))))))
  nil)

(defun present-raster-read (x y w h)
  "the surface's rectangle read back -> 0, or -1; then (present-raster-get (* 2 i) 2) is pixel i,
   rows packed"
  (declare (type u32 x y w h))
  (if (or (= *sp-raster* 0) (> (* w h) 524288))
      -1
      (progn
        (gxm-finish)
        (dotimes (j h)
          (dotimes (i w)
            (setf (aref *sp-stage* (+ (* j w) i)) (isa.usse:sgx-dev-read16 (sp-at (+ x i) (+ y j))))))
        0)))

(defun present-raster-get (at bytes)
  "the 16-bit pixel at byte offset AT of the last PRESENT-RASTER-READ (BYTES 2)"
  (declare (type u32 at bytes) (ignorable bytes))
  (aref *sp-stage* (logand (ash at -1) 524287)))

(defmacro sp-rgba (p)
  "an a1b5g5r5 pixel as R G B A bytes, each 5-bit value widened by its top bits"
  `(let ((r (ldb (byte 5 0) ,p)) (g (ldb (byte 5 5) ,p)) (b (ldb (byte 5 10) ,p)))
     (logior (logior (ash r 3) (ash r -2)) (ash (logior (ash g 3) (ash g -2)) 8)
             (ash (logior (ash b 3) (ash b -2)) 16) #xFF000000)))

(defun present-raster-show (x y w h wide)
  "the surface's display area (X, Y, W x H; WIDE 1 24-bit) shown -> 0, or 1 when the surface cannot
   show it (24-bit: the surface's pixels are 16-bit colours, not the guest's bytes)"
  (declare (type u32 x y w h wide))
  (cond ((or (= *sp-raster* 0) (= wide 1) (> w 1024) (> h 512)) 1)
        (t
         (gxm-finish)
         (dotimes (j h)
           (dotimes (i w)
             (let ((p (isa.usse:sgx-dev-read16 (sp-at (+ x i) (+ y j)))))
               (declare (type u32 p))
               (host-scr-put (+ (* j w) i) (sp-rgba p)))))
         (sp-screen-show w h)
         0)))

;;; ---- the primitives ----------------------------------------------------------------------------

(defmacro sx-v (g i field) `(gfx-ref ,g immediate ,i ,field))

(defmacro sp-channel (c)
  "an 8-bit channel C as the F32 whose rounding to 5 bits is C's truncation: (C - 3.999) / 248"
  `(f32-bits (max 0.0 (/ (- (float ,c 1.0) 3.999) 248.0))))

(declaim (type u32 *sp-slot* *sp-set-slot*))
(defparameter *sp-slot* 0)          ; the draw's blend slot (0 none)
(defparameter *sp-set-slot* 0)      ; the slot whose calls were made last

(defmacro sp-blend-channel (c)
  "a blended primitive's 8-bit channel C: (C >> 3 - O) / 31, O the slot's source offset"
  `(f32-bits (/ (- (float (ash ,c -3) 1.0) (sp-blend-offset *sp-slot*)) 31.0)))

(defun sp-vertex (k x y c alpha)
  "vertex K of the buffer: the pixel X Y moved by half a pixel, the colour #xBBGGRR, ALPHA 0 or 1 (with a
   blend slot: the slot's alpha and source offset)"
  (declare (type u32 k c alpha) (type s32 x y))
  (let ((at (+ +sp-vb+ (* 32 k))))
    (declare (type u32 at))
    (isa.usse:sgx-dev-write32 at (f32-bits (+ (float x 1.0) 0.5)))
    (isa.usse:sgx-dev-write32 (+ at 4) (f32-bits (+ (float y 1.0) 0.5)))
    (isa.usse:sgx-dev-write32 (+ at 8) 0)
    (isa.usse:sgx-dev-write32 (+ at 12) #x3F800000)
    (if (= *sp-slot* 0)
        (progn
          (isa.usse:sgx-dev-write32 (+ at 16) (sp-channel (ldb (byte 8 0) c)))
          (isa.usse:sgx-dev-write32 (+ at 20) (sp-channel (ldb (byte 8 8) c)))
          (isa.usse:sgx-dev-write32 (+ at 24) (sp-channel (ldb (byte 8 16) c)))
          (isa.usse:sgx-dev-write32 (+ at 28) (if (= alpha 1) #x3F800000 0)))
        (progn
          (isa.usse:sgx-dev-write32 (+ at 16) (sp-blend-channel (ldb (byte 8 0) c)))
          (isa.usse:sgx-dev-write32 (+ at 20) (sp-blend-channel (ldb (byte 8 8) c)))
          (isa.usse:sgx-dev-write32 (+ at 24) (sp-blend-channel (ldb (byte 8 16) c)))
          (isa.usse:sgx-dev-write32 (+ at 28) (sp-blend-alpha *sp-slot*)))))
  nil)

(defmacro sp-colour (g i)
  "vertex I's colour: vertex 0's when flat"
  `(if (= (gfx-ref ,g raster shade-model) (gfx-code shade-model flat)) (sx-v ,g 0 color) (sx-v ,g ,i color)))

(defun sp-geometry (g kind alpha)
  "the primitive's triangles into the vertex buffer: KIND 1 a triangle, 2 two (a quad's strip), 3 a
   line, 4 a rectangle -> the vertices"
  (declare (type gfx g) (type u8 kind) (type u32 alpha))
  (case kind
    ((1 2)
     (dotimes (i 3)
       (sp-vertex i (sx-v g i x) (sx-v g i y) (sp-colour g i) alpha))
     (if (= kind 2)
         (progn (dotimes (i 3)
                  (sp-vertex (+ 3 i) (sx-v g (+ i 1) x) (sx-v g (+ i 1) y) (sp-colour g (+ i 1)) alpha))
                6)
         3))
    (3
     ;; a parallelogram one pixel across its minor axis, its last pixel included
     (let* ((x0 (sx-v g 0 x)) (y0 (sx-v g 0 y)) (x1 (sx-v g 1 x)) (y1 (sx-v g 1 y))
            (c0 (sp-colour g 0)) (c1 (sp-colour g 1)))
       (declare (type s32 x0 y0 x1 y1) (type u32 c0 c1))
       (if (>= (abs (- x1 x0)) (abs (- y1 y0)))
           (let ((e (if (>= x1 x0) 1 -1)))
             (declare (type s32 e))
             (sp-vertex 0 x0 y0 c0 alpha) (sp-vertex 1 (+ x1 e) y1 c1 alpha) (sp-vertex 2 (+ x1 e) (+ y1 1) c1 alpha)
             (sp-vertex 3 x0 y0 c0 alpha) (sp-vertex 4 (+ x1 e) (+ y1 1) c1 alpha) (sp-vertex 5 x0 (+ y0 1) c0 alpha))
           (let ((e (if (>= y1 y0) 1 -1)))
             (declare (type s32 e))
             (sp-vertex 0 x0 y0 c0 alpha) (sp-vertex 1 x1 (+ y1 e) c1 alpha) (sp-vertex 2 (+ x1 1) (+ y1 e) c1 alpha)
             (sp-vertex 3 x0 y0 c0 alpha) (sp-vertex 4 (+ x1 1) (+ y1 e) c1 alpha) (sp-vertex 5 (+ x0 1) y0 c0 alpha))))
     6)
    (t
     (let ((x0 (sx-v g 0 x)) (y0 (sx-v g 0 y)) (x1 (sx-v g 1 x)) (y1 (sx-v g 1 y)) (c (sp-colour g 0)))
       (declare (type s32 x0 y0 x1 y1) (type u32 c))
       (sp-vertex 0 x0 y0 c alpha) (sp-vertex 1 x1 y0 c alpha) (sp-vertex 2 x0 y1 c alpha)
       (sp-vertex 3 x1 y0 c alpha) (sp-vertex 4 x1 y1 c alpha) (sp-vertex 5 x0 y1 c alpha))
     6)))

(defun sp-cpu (why)
  "what the SGX path does not draw: the CPU side (2)"
  (declare (type u8 why))
  (sp-count why)
  2)

(defun present-raster-draw (g)
  "the draw the state G holds (its immediate vertices, PRIMITIVE TOPOLOGY) on the SGX -> 1 drawn (or
   nothing to draw), 0 not drawn, 2 the CPU side: upload PRESENT-RASTER-WANT-*"
  (declare (type gfx g))
  (when (= *sp-raster* 0)
    (return-from present-raster-draw 0))
  (let* ((topology (gfx-ref g primitive topology)) (n (gfx-ref g immediate count))
         (kind (cond ((and (= topology (gfx-code topology triangle-list)) (>= n 3)) 1)
                     ((and (= topology (gfx-code topology triangle-strip)) (>= n 3)) (if (>= n 4) 2 1))
                     ((and (= topology (gfx-code topology line-list)) (>= n 2)) 3)
                     ((and (= topology (gfx-code topology rectangle-list)) (>= n 2)) 4)
                     (t 0)))
         (used (case kind (1 3) (2 4) (t 2)))
         (xmin 0) (xmax 0) (ymin 0) (ymax 0))
    (declare (type u8 kind used) (type s32 xmin xmax ymin ymax))
    (when (= kind 0)
      (sp-count +sp-topology+)
      (return-from present-raster-draw 0))
    ;; the rectangle the primitive may reach, in the scissor
    (setq xmin (sx-v g 0 x) xmax (sx-v g 0 x) ymin (sx-v g 0 y) ymax (sx-v g 0 y))
    (dotimes (i used)
      (setq xmin (min xmin (sx-v g i x)) xmax (max xmax (sx-v g i x))
            ymin (min ymin (sx-v g i y)) ymax (max ymax (sx-v g i y))))
    (when (or (>= (- xmax xmin) 1024) (>= (- ymax ymin) 512))
      (setq *sp-want-w* 0 *sp-want-h* 0)
      (return-from present-raster-draw (sp-cpu +sp-size+)))
    (let ((x0 (max xmin (gfx-ref g scissor 0 x))) (y0 (max ymin (gfx-ref g scissor 0 y)))
          (x1 (min xmax (- (+ (gfx-ref g scissor 0 x) (gfx-ref g scissor 0 width)) 1)))
          (y1 (min ymax (- (+ (gfx-ref g scissor 0 y) (gfx-ref g scissor 0 height)) 1))))
      (declare (type s32 x0 y0 x1 y1))
      (when (or (> x0 x1) (> y0 y1))
        (sp-count +sp-empty+)
        (return-from present-raster-draw 1))
      (setq *sp-want-x* x0 *sp-want-y* y0 *sp-want-w* (+ (- x1 x0) 1) *sp-want-h* (+ (- y1 y0) 1)))
    ;; what the SGX path does not draw
    (cond ((/= (gfx-ref g raster rules) (gfx-code raster-rules psx-spans))
           (return-from present-raster-draw (sp-cpu +sp-rules+)))
          ((or (/= (gfx-ref g color-target 0 format) (texfmt-code a1b5g5r5))
               (/= (gfx-ref g attachment 0 address) 0) (/= (gfx-ref g attachment 0 pitch) 2048))
           (return-from present-raster-draw (sp-cpu +sp-target+)))
          ((and (= (gfx-ref g texture 0 enable) 1) (/= (gfx-ref g texture 0 format) (texfmt-code a1b5g5r5)))
           (return-from present-raster-draw (sp-cpu +sp-clut+)))
          ((= (gfx-ref g texture 0 enable) 1)
           (return-from present-raster-draw (sp-cpu +sp-textured+)))
          ((= (gfx-ref g mask-bit test) 1)
           (return-from present-raster-draw (sp-cpu +sp-mask+)))
          ((and (= (gfx-ref g combine enable) 1) (>= (sp-blend-slot g) 254))
           (return-from present-raster-draw (sp-cpu +sp-blend+))))
    ;; the blend slot's calls when it changes
    (setq *sp-slot* (if (= (gfx-ref g combine enable) 1) (sp-blend-slot g) 0))
    (unless (= *sp-slot* *sp-set-slot*)
      (sp-blend-set *sp-slot*)
      (setq *sp-set-slot* *sp-slot*))
    ;; the SGX: the vertices, the scissor and the draw (SP-DRAW's calls)
    (let ((count (sp-geometry g kind (gfx-ref g mask-bit force))))
      (declare (type u32 count))
      (sp-draw (gfx-ref g scissor 0 x) (gfx-ref g scissor 0 y) (gfx-ref g scissor 0 width) (gfx-ref g scissor 0 height)
               count))
    (sp-count +sp-sgx+)
    (when (= (gfx-ref g raster dither) 1) (sp-count +sp-a-dither+))
    (when (= kind 3) (sp-count +sp-a-line+))
    (when (and (/= kind 4) (= (gfx-ref g raster shade-model) (gfx-code shade-model smooth))) (sp-count +sp-a-shade+))
    1))
