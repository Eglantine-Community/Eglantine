;;;; d8raster.lisp - a rasterizer's primitives drawn by Direct3D 8: its calls planned, its blends matched.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The dx8 build's PRESENT-RASTER-* (sgraster.lisp's on the SGX): a GPU that keeps its frame buffer in a
;;;; memory of its own (the PS1's VRAM) says each primitive in the abstract state and calls PRESENT-RASTER-DRAW.
;;;; The memory is a Direct3D 8 render target, 1024 x 512, one to one. Nothing below is a Direct3D 8 argument
;;;; written by hand:
;;;;
;;;;   format    the target's D3DFORMAT is the one whose fields lie where the guest's a1b5g5r5's do, of the
;;;;             same widths (src/hostisa/d3d8/format.lisp): A1R5G5B5, its R the guest's B. The memory's
;;;;             bits are the guest's; the draw colour's bytes go to the fields that hold the guest's channels
;;;;             (DP-COLOUR-SHIFTS, from the D3DCOLOR format)
;;;;   state     the calls whose meaning gives the wanted gfx places (DEFINE-D3D8-CALLS: the shared planner
;;;;             inverts src/hostisa/d3d8/cmd.lisp): the target, the fixed function of pretransformed vertices
;;;;             with a colour, the shade as the colour, no cull and no blend once (DP-SETUP); for each primitive
;;;;             the scissor (D3D8's viewport) and the draw, their arguments affine in the run-time values
;;;;             (DP-DRAW); a configuration for each declared combine equation and forced mask bit (DP-BLEND-K)
;;;;   colour    what the draw colour must be for the stored field to be the guest's, with the blend off
;;;;             (D3D8-WRITE-MATCH) and with each configuration (D3D8-BLEND-MATCH, src/isel/d3d8.lisp): one of
;;;;             the encodings and the alpha 0 or 255, as measured (src/hostisa/d3d8/blend.lisp)
;;;;   textures  a textured draw's texels decoded from the memory itself (read back: what the GPU drew there
;;;;             is in it) through the page's format (4- or 8-bit indices into the CLUT, or 15-bit texels)
;;;;             and the texture window, into a 256 x 256 A8R8G8B8 texture: kept per page, CLUT and window
;;;;             (+DP-TEX-ENTRIES+) and decoded again when a write (an upload, a draw) reached the rows and
;;;;             64-pixel columns it read. A texel's alpha says what the guest does with it: 0 the transparent
;;;;             texel (0000h, dropped by the alpha test), 1 drawn with the mask bit 0, 255 with it 1 (the
;;;;             write stores alpha 128 and up as 1: src/hostisa/d3d8/blend.lisp); its channels the 5-bit
;;;;             fields replicated, which the write stores as they are. The draw colour is the texel
;;;;             (SELECTARG1): the guest's raw texture, or its modulation by 128 on every channel, T * 128 >> 7
;;;;             = T. Another modulation multiplies, and D3D8's texture multiply is not measured: the CPU side
;;;;   cost      the device's price against the CPU side's, in thousandths of a nanosecond, from the build's
;;;;             models when the presenter is built: the device's (*COST-GPU*, d3d8-baseline: a draw, its
;;;;             rectangle's pixels, and a texture's texels when its entry must be decoded) against the
;;;;             reference's raster of the rectangle on the CPU's (*COST-CPU*: +DP-CPU-OPS+ a pixel, at its
;;;;             :clock-mhz or 1000 MHz) and the rectangle's upload. The reference draws every primitive
;;;;             still, so the CPU side's raster is priced as it will be once it does not. The baseline
;;;;             gives the device nearly every draw; a cheaper CPU side is counted (+DP-CHEAPER+)
;;;;   geometry  the vertices given to the resolute (HOST-D3D8-VERTEX), pixel corners at integers: D3D8 draws a
;;;;             pixel whose centre, at integer coordinates, is covered (src/hostisa/d3d8/derive.lisp,
;;;;             measured), the guest one whose top-left corner is; a quad two triangles, a rectangle two, a
;;;;             line a parallelogram of two (as sgraster.lisp)
;;;;
;;;; What the Direct3D 8 path does not draw is named (*DP-REASONS*), counted and said once, and is the CPU
;;;; side: PRESENT-RASTER-DRAW answers 2 and PRESENT-RASTER-WANT-X/Y/W/H give the rectangle the caller uploads
;;;; from its reference. The display area is read back and shown on the platform's screen (scframe.lisp):
;;;; D3D8's own present of a picture costs more than the screen's on the D600 (src/hostisa/gpu/dx8.lisp).

(in-package :present)

;;; ---- the reasons --------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *dp-reasons*
    '((+dp-d3d8+ :mapped "drawn by Direct3D 8")
      (+dp-empty+ :mapped "nothing in the scissor")
      (+dp-cheaper+ :cpu "the CPU side is cheaper: the reference's raster of the rectangle and its upload against the device's draw, pixels and texture (src/hostisa/d3d8/cost.lisp)")
      (+dp-tex-modulate+ :cpu "textured and modulated by a colour other than 128: D3D8's texture multiply is not measured (src/hostisa/d3d8/blend.lisp)")
      (+dp-tex-semi+ :cpu "textured semi-transparency: the guest blends only the texels with bit 15 set, one D3D8 blend draws them all")
      (+dp-tex-mask+ :cpu "textured with the mask bit forced: the texture's alpha keeps the texel's bit and its transparency")
      (+dp-tex-page+ :cpu "a texture page or CLUT past the memory's right or bottom edge (the guest wraps)")
      (+dp-tex-made+ :cpu "no Direct3D 8 texture could be made or filled for the page (CreateTexture or LockRect failed)")
      (+dp-tex-self+ :cpu "textured from the rectangle it draws: the guest reads its texels as it writes them, the device a copy made before the draw")
      (+dp-tex-dither+ :cpu "textured and dithered: the guest dithers the modulated texel ((8T + d) >> 3 is T - 1 where d < 0), the device's dither is off")
      (+dp-mask+ :cpu "the mask test: a draw that reads the memory's mask bit (no stencil of it on the Direct3D 8 path)")
      (+dp-blend+ :cpu "semi-transparency: no described Direct3D 8 blend equals the guest's combine equation with this mask bit (the build's search: *DP-BLEND-PLANS*; the multiplying factors are not described, src/hostisa/d3d8/blend.lisp)")
      (+dp-rules+ :cpu "rasterization rules other than psx-spans")
      (+dp-target+ :cpu "a target other than the a1b5g5r5 memory at 0, pitch 2048")
      (+dp-size+ :cpu "a primitive 1024 pixels wide or 512 high, or more")
      (+dp-topology+ :refused "a topology the presenter does not draw on Direct3D 8")
      (+dp-a-dither+ :approx "the guest's dither not drawn: the Direct3D 8 path writes the colour undithered")
      (+dp-a-shade+ :approx "Gouraud colours: Direct3D 8 interpolates the vertex colours, not the guest's steps")
      (+dp-a-line+ :approx "a line drawn as a parallelogram of two triangles, not the guest's line steps")
      (+dp-a-uv+ :approx "a textured polygon's texel coordinates interpolated by D3D8, not the guest's steps"))))

(defmacro define-dp-reasons ()
  `(progn ,@(loop for (name) in *dp-reasons* for i from 0 collect `(defconstant ,name ,i))))
(define-dp-reasons)

(declaim (type (simple-array u32 (32)) *dp-count*) (type (simple-array u8 (32)) *dp-said*))
(defvar *dp-count* (make-array 32 :element-type 'u32 :initial-element 0))
(defvar *dp-said* (make-array 32 :element-type 'u8 :initial-element 0))

(defmacro dp-reason-text (i)
  `(case ,i
     ,@(loop for (nil kind text) in *dp-reasons* for k from 0
             collect `(,k (host-write-string ,(format nil "~(~A~): ~A" kind text))))
     (t nil)))

(defmacro dp-reason-quiet-p (i)
  `(case ,i
     ,@(loop for (nil kind) in *dp-reasons* for k from 0 when (eq kind :mapped) collect `(,k t))
     (t nil)))

(defun dp-count (why)
  "count reason WHY; say it the first time (unless it is a mapped one)"
  (declare (type u8 why))
  (setf (aref *dp-count* why) (wrap 32 (+ (aref *dp-count* why) 1)))
  (when (and (= (aref *dp-said* why) 0) (not (dp-reason-quiet-p why)))
    (setf (aref *dp-said* why) 1)
    (host-write-string "present: Direct3D 8: ")
    (dp-reason-text why)
    (host-write-string " (counted; said once)")
    (host-newline))
  nil)

(defun present-raster-said ()
  (host-write-string "present: on Direct3D 8: its calls planned, its blends matched to the measured device")
  (host-newline)
  nil)

(declaim (type u32 *dp-shown-reads*))
(defparameter *dp-shown-reads* 0 "the shows that read the display area back (PRESENT-RASTER-SHOW)")

(defun present-raster-closed (frames)
  (declare (type u64 frames))
  (host-write-string "present: Direct3D 8: ") (host-write-udec frames) (host-write-string " frames shown, ")
  (host-write-udec *dp-shown-reads*) (host-write-string " read back from the device (the rest unchanged since)")
  (host-newline)
  (dotimes (i 32)
    (unless (= (aref *dp-count* i) 0)
      (host-write-string "present: raster ")
      (dp-reason-text i)
      (host-write-string ": ")
      (host-write-udec (aref *dp-count* i))
      (host-newline)))
  (host-d3d8-close)
  nil)

;;; ---- the memory's format and the draw colour, found when the presenter is built ---------------------

(defconstant +dp-vram+ #x100000)          ; the render target's address: the resolute's name for it
(defconstant +dp-max-vertices+ 6)
;; the costs, when the presenter is built (thousandths of a nanosecond)
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dp-units (class)
    "the device model's price of one CLASS item"
    (or (cost-units (cost-class-entry (or *cost-gpu* 'hostisa.d3d8:d3d8-baseline) class))
        (error "d8raster: the GPU cost model ~A has no ~S" *cost-gpu* class)))

  (defparameter *dp-cpu-ops* '((:alu . 12) (:load . 3) (:store . 1))
    "the reference's work for one pixel of a primitive (src/isa/psxgpu/raster.lisp): its span step,
     texel fetch and CLUT read, the blend, the store")

  (defun dp-cpu-pixel-units ()
    "one pixel of the reference's raster on the CPU's model, in thousandths of a nanosecond"
    (let* ((m (find-cost-model (or *cost-cpu* 'generic-cpu)))
           (mhz (or (getf (costm-props m) :clock-mhz) 1000))
           (cycles (loop for (class . n) in *dp-cpu-ops*
                         for e = (cost-class-entry m class)
                         sum (* n (if e (cost-rtp e) 1)))))
      (round (* 1000000 cycles) mhz))))

(defconstant +dp-draw-units+ (dp-units :draw))
(defconstant +dp-pixel-units+ (dp-units :pixel))
(defconstant +dp-texel-units+ (dp-units :texel))
(defconstant +dp-upload-units+ (dp-units :upload-pixel))
(defconstant +dp-cpu-pixel-units+ (dp-cpu-pixel-units))

(declaim (type u64 *dp-price-device* *dp-price-cpu*))
(defparameter *dp-price-device* 0)  ; the draw's price on the device, without a texture's decode
(defparameter *dp-price-cpu* 0)     ; the CPU side's

(defun dp-price (kind)
  "the draw's two prices (the rectangle in *DP-WANT-*; KIND 1 a triangle covers half of it) -> 1 when the
   CPU side is cheaper"
  (declare (type u8 kind))
  (let* ((area (* *dp-want-w* *dp-want-h*)) (pixels (if (= kind 1) (ash area -1) area)))
    (declare (type u64 area pixels))
    (setq *dp-price-device* (+ +dp-draw-units+ (* pixels +dp-pixel-units+))
          *dp-price-cpu* (* area (+ +dp-cpu-pixel-units+ +dp-upload-units+)))
    (if (< *dp-price-cpu* *dp-price-device*) 1 0)))

(defconstant +dp-tex-base+ #x200000)      ; the textures' addresses: +DP-TEX-BASE+ + entry
(defconstant +dp-tex-entries+ 32)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dp-fields (f)
    "((name lsb bits kind) ...) of format F's one word, names as strings"
    (let ((w (tf-words f)))
      (unless (= (length w) 1) (error "present (Direct3D 8): ~S is not one word" (tf-name f)))
      (let ((at (first (first w))))
        (mapcar (lambda (fl) (decf at (second fl)) (list (symbol-name (first fl)) at (second fl) (third fl)))
                (rest (first w))))))

  (defun dp-surface-plan ()
    "(code . rename): the Direct3D 8 colour format whose fields lie where a1b5g5r5's do, of the same widths
     and kinds, and the guest's field names -> its"
    (let* ((guest (dp-fields (texfmt-find 'a1b5g5r5)))
           (key (lambda (fs) (sort (mapcar (lambda (x) (list (second x) (third x) (symbol-name (fourth x)))) fs)
                                   #'< :key #'first))))
      (dolist (f (reverse *texfmts*) (error "present (Direct3D 8): no colour format lies as a1b5g5r5 does"))
        (when (and (<= #x1D000 (tf-code f) #x1D0FF) (member :color (tf-usage f))
                   (equal (funcall key (dp-fields f)) (funcall key guest)))
          (return (cons (tf-code f)
                        (mapcar (lambda (g) (cons (first g) (first (find (second g) (dp-fields f) :key #'second))))
                                guest)))))))

  (defun dp-colour-shifts (&optional (format 'hostisa.d3d8::d3d8-vtx-color))
    "the shifts of the guest's R G B (#xBBGGRR's bytes 0, 8, 16) in FORMAT's word (the vertex colour's, or a
     texture's): where it holds the channel the memory keeps the guest's in"
    (let ((rename (cdr (dp-surface-plan))) (vc (dp-fields (texfmt-find format))))
      (mapcar (lambda (n) (second (find (cdr (assoc n rename :test #'string=)) vc :key #'first :test #'string=)))
              '("R" "G" "B"))))

  (defun dp-alpha-shift ()
    (second (find "A" (dp-fields (texfmt-find 'hostisa.d3d8::d3d8-vtx-color)) :key #'first :test #'string=)))

  (defun dp-write (force)
    "(encoding alpha) of the write with the blend off and the mask bit FORCE"
    (let ((r (isel:d3d8-write-match '(ash isel::s8 -3) force)))
      (unless (eq (first r) :exact) (error "present (Direct3D 8): no draw colour writes the guest's: ~S" r))
      (list (getf (second r) :encoding) (getf (second r) :alpha))))

  (defun dp-texture-wants (address)
    "a textured draw's state: the vertices DP-VERTEX-UV writes (the position, the colour, the texel
     coordinate at 20), the texture at ADDRESS sampled at texel centres, its colour and alpha the draw's,
     the transparent texel (alpha 0) dropped"
    `(((vertex-attribute 1 enable) 1) ((vertex-attribute 2 enable) 1) ((vertex-attribute 2 format) #x1D102)
      ((vertex-attribute 2 offset) 20)
      ((texture 0 enable) 1) ((texture 0 address) ,address) ((texture 0 format) #x1D015)
      ((texture 0 width) 256) ((texture 0 height) 256) ((texture 0 pitch) 1024)
      ((sampler 0 min-filter) ,(gfx-code filter nearest)) ((sampler 0 mag-filter) ,(gfx-code filter nearest))
      ((sampler 0 address-u) ,(gfx-code address-mode clamp-to-edge))
      ((sampler 0 address-v) ,(gfx-code address-mode clamp-to-edge))
      ((env-stage 0 color-op) ,(gfx-code env-op replace)) ((env-stage 0 color-source0) ,(gfx-code env-source texture0))
      ((env-stage 0 color-operand0) ,(gfx-code env-operand color))
      ((env-stage 0 alpha-op) ,(gfx-code env-op replace)) ((env-stage 0 alpha-source0) ,(gfx-code env-source texture0))
      ((alpha-test enable) 1) ((alpha-test compare) ,(gfx-code compare-op greater)) ((alpha-test reference) 0.0)))

  (defun dp-setup-wants ()
    `(((attachment 0 address) ,+dp-vram+) ((color-target 0 format) ,(car (dp-surface-plan)))
      ((attachment 0 pitch) 2048) ((pass width) 1024) ((pass height) 512)
      ((attachment 0 layout) ,(gfx-code texture-layout linear))
      ((raster cull-mode) ,(gfx-code cull-mode none)) ((raster shade-model) ,(gfx-code shade-model smooth))
      ((vertex-attribute 0 enable) 1) ((vertex-attribute 0 format) #x1D100)
      ((vertex-attribute 1 enable) 1) ((vertex-attribute 1 format) #x1D101)
      ((vertex-attribute 2 enable) 0)
      ((env-stage count) 1)
      ((env-stage 0 color-op) ,(gfx-code env-op replace)) ((env-stage 0 color-source0) ,(gfx-code env-source shade))
      ((env-stage 0 color-operand0) ,(gfx-code env-operand color))
      ((env-stage 0 alpha-op) ,(gfx-code env-op replace)) ((env-stage 0 alpha-source0) ,(gfx-code env-source shade))
      ((blend 0 enable) 0) ((blend 0 write-mask) 15) ((alpha-test enable) 0))))

;;; ---- the blend, searched when the presenter is built ------------------------------------------------
;;; For each declared combine equation with a fixed factor (*GFX-COMBINES*) and each forced mask bit,
;;; D3D8-BLEND-MATCH's configuration: the operation, the factors, the draw colour's encoding and alpha. What
;;; has none stays the CPU side, by name (+DP-BLEND+).

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *dp-blend-plans* nil)
  (defun dp-blend-plans ()
    "((equation force config) ...): config (:op :sf :df :encoding :alpha), or nil"
    (or *dp-blend-plans*
        (setq *dp-blend-plans*
              (loop for e in *gfx-combines*
                    when (= (third e) (gfx-code combine-alpha fixed))
                      append (loop for force in '(0 1)
                                   collect (list e force
                                                 (destructuring-bind (a b c d fixed) e
                                                   (declare (ignore c))
                                                   (let ((r (isel:d3d8-blend-match
                                                             (gfx-combine-channel-form a b d fixed 'isel::s8 'isel::d5)
                                                             force)))
                                                     (and (eq (first r) :exact) (second r))))))))))

  (defun dp-blend-configs ()
    "the distinct blends of the configurations found (op sf df), in order: slot 1 up"
    (remove-duplicates (loop for (nil nil c) in (dp-blend-plans)
                             when c collect (list (getf c :op) (getf c :sf) (getf c :df)))
                       :test #'equal :from-end t))

  (defun dp-blend-wants (config)
    (if config
        (destructuring-bind (op sf df) config
          `(((blend 0 enable) 1) ((blend 0 color-op) ,op) ((blend 0 src-color) ,sf) ((blend 0 dst-color) ,df)
            ((blend 0 write-mask) 15)))
        '(((blend 0 enable) 0) ((blend 0 write-mask) 15)))))

(defmacro dp-d3dfmt ()
  "the memory's D3DFORMAT"
  (- (car (dp-surface-plan)) #x1D000))

(defmacro define-dp-calls ()
  `(progn
     (define-d3d8-calls dp-setup () nil ,(dp-setup-wants) ())
     (define-d3d8-calls dp-draw (dp-setup) nil ()
       ((sx (scissor 0 x) 64 65 300) (sy (scissor 0 y) 64 65 100)
        (sw (scissor 0 width) 128 129 500) (sh (scissor 0 height) 128 129 200)
        (n (draw count) 3 6 12 :op))
       draw (((primitive topology) ,(gfx-code topology triangle-list)) ((vertex-buffer 0 address) 0)
             ((vertex-binding 0 stride) 20)))
     ;; the textured mode (DP-MODE-1), its texture (DP-BIND), its draw; the untextured mode again (DP-MODE-0)
     (define-d3d8-calls dp-mode-1 (dp-setup) nil ,(dp-texture-wants +dp-tex-base+) ())
     (define-d3d8-calls dp-bind (dp-setup dp-mode-1) nil ()
       ((ta (texture 0 address) ,(+ +dp-tex-base+ 1) ,(+ +dp-tex-base+ 2) ,(+ +dp-tex-base+ 31))))
     (define-d3d8-calls dp-draw-tex (dp-setup dp-mode-1) nil ()
       ((sx (scissor 0 x) 64 65 300) (sy (scissor 0 y) 64 65 100)
        (sw (scissor 0 width) 128 129 500) (sh (scissor 0 height) 128 129 200)
        (n (draw count) 3 6 12 :op))
       draw (((primitive topology) ,(gfx-code topology triangle-list)) ((vertex-buffer 0 address) 0)
             ((vertex-binding 0 stride) 28)))
     (define-d3d8-calls dp-mode-0 (dp-setup dp-mode-1) nil ,(dp-setup-wants) ())
     ,@(loop for c in (dp-blend-configs) for k from 1
             collect `(define-d3d8-calls ,(intern (format nil "DP-BLEND-~D" k) :present) (dp-setup) nil
                        ,(dp-blend-wants c) ()))
     ,@(when (dp-blend-configs)
         `((define-d3d8-calls dp-blend-0 (dp-setup dp-blend-1) nil ,(dp-blend-wants nil) ())))
     (defun dp-blend-set (slot)
       "the calls of blend slot SLOT (0 the blend off)"
       (declare (type u32 slot))
       (case slot
         ,@(loop for k from 0 to (if (dp-blend-configs) (length (dp-blend-configs)) -1)
                 collect `(,k (,(intern (format nil "DP-BLEND-~D" k) :present))))
         (otherwise nil))
       nil)))
(define-dp-calls)

(defmacro define-dp-colour ()
  "(DP-PLAN g) -> the draw's plan: the low byte its blend slot (0 the blend off), byte 1 the colour's encoding,
   byte 2 its alpha; #xFE none equals it (an equation without a configuration), #xFF an equation not
   declared. (DP-COLOUR c plan): the D3DCOLOR of the guest's #xBBGGRR C under PLAN"
  (let ((configs (dp-blend-configs)) (shifts (dp-colour-shifts)) (ash-a (dp-alpha-shift)))
    (flet ((plan (slot enc alpha) (logior slot (ash enc 8) (ash alpha 16))))
      `(progn
         (defun dp-plan (g)
           (declare (type gfx g))
           (let ((force (gfx-ref g mask-bit force)))
             (declare (type u32 force))
             (if (= (gfx-ref g combine enable) 0)
                 (if (= force 0) ,(apply #'plan 0 (dp-write 0)) ,(apply #'plan 0 (dp-write 1)))
                 (let ((a (gfx-ref g combine a)) (b (gfx-ref g combine b)) (c (gfx-ref g combine c))
                       (d (gfx-ref g combine d)) (fixed (gfx-ref g combine fixed)))
                   (declare (type u32 a b c d fixed))
                   (cond
                     ,@(loop for (e pforce config) in (dp-blend-plans)
                             collect (destructuring-bind (pa pb pc pd pfixed) e
                                       `((and (= a ,pa) (= b ,pb) (= c ,pc) (= d ,pd) (= fixed ,pfixed) (= force ,pforce))
                                         ,(if config
                                              (plan (+ 1 (position (list (getf config :op) (getf config :sf) (getf config :df))
                                                                   configs :test #'equal))
                                                    (getf config :encoding) (getf config :alpha))
                                              #xFE))))
                     (t #xFF))))))
         (defun dp-colour (c plan)
           (declare (type u32 c plan))
           (let ((e (ldb (byte 8 8) plan)))
             (declare (type u32 e))
             (logior (ash (ldb (byte 8 16) plan) ,ash-a)
                     ,@(loop for s in shifts for k from 0
                             collect `(ash (let ((isel::s8 (ldb (byte 8 ,(* 8 k)) c)))
                                             (declare (type u32 isel::s8))
                                             (case e ,@(loop for f in isel:*d3d8-blend-encodings* for i from 0
                                                             collect `(,i ,f))
                                                   (otherwise 0)))
                                           ,s)))))))))
(define-dp-colour)

;;; ---- the memory -------------------------------------------------------------------------------

(declaim (type u8 *dp-raster*) (type s32 *dp-want-x* *dp-want-y*) (type u32 *dp-want-w* *dp-want-h*))
(defparameter *dp-raster* 0)
(defparameter *dp-want-x* 0)
(defparameter *dp-want-y* 0)
(defparameter *dp-want-w* 0)
(defparameter *dp-want-h* 0)

(defun present-raster-want-x () *dp-want-x*)
(defun present-raster-want-y () *dp-want-y*)
(defun present-raster-want-w () *dp-want-w*)
(defun present-raster-want-h () *dp-want-h*)

(defun present-raster-open (width height)
  "the rasterizer's memory, WIDTH x HEIGHT 16-bit pixels, a Direct3D 8 render target -> 0, or negative: -1 no
   presenter or no device, -2 more than 1024 x 512"
  (declare (type u32 width height))
  (cond ((= *sp-open* 0) -1)
        ((= *dp-raster* 1) 0)
        ((or (> width 1024) (> height 512)) -2)
        ((/= (host-d3d8-open) 0) -1)
        ((/= (host-d3d8-target +dp-vram+ 1024 512 (dp-d3dfmt)) 0) -1)
        (t
         (dp-setup)
         (setq *dp-raster* 1)
         0)))

(defun present-raster-upload-begin (w h)
  "room for W x H pixels -> the byte offset to PUT16 them at (rows packed)"
  (declare (type u32 w h) (ignorable w h))
  0)

;; the pixels of an upload or a read back, rows packed: the description's own array, given to the
;; resolute whole (one call a rectangle, one copy)
(declaim (type (simple-array u16 (524288)) *dp-stage*) (type (simple-array u32 (65536)) *dp-texels*))
(defvar *dp-stage* (make-array 524288 :element-type 'u16 :initial-element 0))
(defvar *dp-texels* (make-array 65536 :element-type 'u32 :initial-element 0))

(defmacro present-raster-put16 (at v)
  "the pixel at byte offset AT of the room PRESENT-RASTER-UPLOAD-BEGIN gave"
  `(setf (aref *dp-stage* (ash ,at -1)) (logand ,v #xFFFF)))

(defun present-raster-upload (x y w h at)
  "the pixels put at AT into the memory's rectangle (X, Y, W, H)"
  (declare (type u32 x y w h at) (ignorable at))
  (when (= *dp-raster* 1)
    (host-d3d8-upload +dp-vram+ x y w h *dp-stage*)
    (dp-wrote x y w h))
  nil)

(defun present-raster-read (x y w h)
  "the memory's rectangle read back -> 0, or -1; then (present-raster-get (* 2 i) 2) is pixel i, rows packed"
  (declare (type u32 x y w h))
  (if (or (= *dp-raster* 0) (> (* w h) 524288)) -1 (host-d3d8-read +dp-vram+ x y w h *dp-stage*)))

(defmacro present-raster-get (at bytes)
  "the 16-bit pixel at byte offset AT of the last PRESENT-RASTER-READ (BYTES 2)"
  (declare (ignore bytes))
  `(aref *dp-stage* (ash ,at -1)))

(defmacro dp-rgba (p)
  "a memory pixel (the guest's a1b5g5r5 bits) as R G B A bytes, each 5-bit value widened by its top bits"
  `(let ((r (ldb (byte 5 0) ,p)) (g (ldb (byte 5 5) ,p)) (b (ldb (byte 5 10) ,p)))
     (logior (logior (ash r 3) (ash r -2)) (ash (logior (ash g 3) (ash g -2)) 8)
             (ash (logior (ash b 3) (ash b -2)) 16) #xFF000000)))

;;; ---- the textures ------------------------------------------------------------------------------
;;; The memory's writes by rows and 64-pixel columns (a page's step across): each cell the serial of the
;;; last write over it; a texture entry is good while no cell it read is newer than its decode.

(declaim (type (simple-array u32 (8192)) *dp-cells*) (type u32 *dp-now* *dp-tex-next*)
         (type (simple-array u32 (32)) *dp-tex-page* *dp-tex-format* *dp-tex-clut* *dp-tex-window* *dp-tex-serial*)
         (type (simple-array u8 (32)) *dp-tex-made*) (type (simple-array u32 (256)) *dp-clut*))
(defvar *dp-cells* (make-array 8192 :element-type 'u32 :initial-element 0))
(defparameter *dp-now* 1)
(defparameter *dp-tex-next* 0)
(defvar *dp-tex-page* (make-array 32 :element-type 'u32 :initial-element #xFFFFFFFF))
(defvar *dp-tex-format* (make-array 32 :element-type 'u32 :initial-element 0))
(defvar *dp-tex-clut* (make-array 32 :element-type 'u32 :initial-element 0))
(defvar *dp-tex-window* (make-array 32 :element-type 'u32 :initial-element 0))
(defvar *dp-tex-serial* (make-array 32 :element-type 'u32 :initial-element 0))
(defvar *dp-tex-made* (make-array 32 :element-type 'u8 :initial-element 0))
(defvar *dp-clut* (make-array 256 :element-type 'u32 :initial-element 0))

(defun dp-wrote (x y w h)
  "the memory's rectangle (X, Y, W, H) written"
  (declare (type u32 x y w h))
  (setq *dp-now* (wrap 32 (+ *dp-now* 1)))
  (let ((c0 (ash (min x 1023) -6)) (c1 (ash (min (+ x (max w 1) -1) 1023) -6))
        (r0 (min y 511)) (r1 (min (+ y (max h 1) -1) 511)))
    (declare (type u32 c0 c1 r0 r1))
    (loop for r from r0 to r1
          do (loop for c from c0 to c1
                   do (setf (aref *dp-cells* (+ (* r 16) c)) *dp-now*))))
  nil)

(defun dp-read-since (x y w h serial)
  "1 when a write over the rectangle (X, Y, W, H) came after SERIAL"
  (declare (type u32 x y w h serial))
  (let ((c0 (ash x -6)) (c1 (ash (+ x w -1) -6)) (r1 (+ y h -1)))
    (declare (type u32 c0 c1 r1))
    (loop for r from y to r1
          do (loop for c from c0 to c1
                   do (when (> (aref *dp-cells* (+ (* r 16) c)) serial)
                        (return-from dp-read-since 1))))
    0))

;; The display area as last read back: the device keeps the memory, and a read back from it is a copy across the
;; bus (measured on the Dell Latitude D600's Intel 855GM, Vib-Ribbon's 600 frames: 3.8 s of 29.6). A show reads it
;; again only when a write came over it since (DP-WROTE's cells, the device's every write: its draws and uploads),
;; or another area is shown; else the copy is the device's pixels as they are.
(declaim (type (simple-array u16 (524288)) *dp-shown*)
         (type u32 *dp-shown-at* *dp-shown-x* *dp-shown-y* *dp-shown-w* *dp-shown-h*))
(defvar *dp-shown* (make-array 524288 :element-type 'u16 :initial-element 0))
(defparameter *dp-shown-at* 0 "the write serial (*DP-NOW*) the copy was read at, 0 none")
(defparameter *dp-shown-x* 0)
(defparameter *dp-shown-y* 0)
(defparameter *dp-shown-w* 0)
(defparameter *dp-shown-h* 0)

(defun present-raster-show (x y w h wide)
  "the memory's display area (X, Y, W x H; WIDE 1 24-bit) shown -> 0, or 1 when the memory cannot show it
   (24-bit: its pixels are 16-bit colours, not the guest's bytes)"
  (declare (type u32 x y w h wide))
  (cond ((or (= *dp-raster* 0) (= wide 1) (> w 1024) (> h 512)) 1)
        ((and (/= *dp-shown-at* 0) (= x *dp-shown-x*) (= y *dp-shown-y*) (= w *dp-shown-w*) (= h *dp-shown-h*)
              (= (dp-read-since x y w h *dp-shown-at*) 0))
         (dp-show-copy w h))
        ((/= (host-d3d8-read +dp-vram+ x y w h *dp-shown*) 0)
         (setq *dp-shown-at* 0)
         1)
        (t
         (setq *dp-shown-at* *dp-now* *dp-shown-x* x *dp-shown-y* y *dp-shown-w* w *dp-shown-h* h
               *dp-shown-reads* (+ *dp-shown-reads* 1))
         (dp-show-copy w h))))

(defun dp-show-copy (w h)
  "the copy of the display area (W x H) to the screen -> 0"
  (declare (type u32 w h))
  (host-scr-begin w h)
  (dotimes (i (* w h))
    (host-scr-put i (dp-rgba (aref *dp-shown* i))))
  (sp-screen-show w h)
  0)

(defun dp-overlap (x y w h)
  "is the rectangle (X, Y, W, H) inside the draw's (*DP-WANT-*) in part?"
  (declare (type u32 x y w h))
  (and (< x (+ *dp-want-x* *dp-want-w*)) (< *dp-want-x* (+ x w))
       (< y (+ *dp-want-y* *dp-want-h*)) (< *dp-want-y* (+ y h))))

(defmacro dp-page-width (format)
  "the halfwords across a page of FORMAT: 4-bit indices 64, 8-bit 128, 15-bit texels 256"
  `(cond ((= ,format (texfmt-code index4)) 64) ((= ,format (texfmt-code index8)) 128) (t 256)))

(defmacro define-dp-texel ()
  "(DP-TEXEL t) -> the A8R8G8B8 texel of the guest's 16-bit texel T: 0 the transparent 0000h, else its
   fields replicated where the memory keeps them, alpha 255 with bit 15 set, 1 without"
  (let ((shifts (dp-colour-shifts 'hostisa.d3d8::d3d8-a8r8g8b8))
        (ash-a (second (find "A" (dp-fields (texfmt-find 'hostisa.d3d8::d3d8-a8r8g8b8)) :key #'first :test #'string=))))
    `(defun dp-texel (tx)
       (declare (type u32 tx))
       (if (= tx 0)
           0
           (logior (ash (if (logbitp 15 tx) 255 1) ,ash-a)
                   ,@(loop for sh in shifts for k from 0
                           collect `(ash (let ((f (ldb (byte 5 ,(* 5 k)) tx))) (logior (ash f 3) (ash f -2))) ,sh)))))))
(define-dp-texel)

(defun dp-texture (g)
  "the entry of the texture G's draw reads, decoded if it is not good -> its index, or #xF0 + a reason"
  (declare (type gfx g))
  (let* ((page (gfx-ref g texture 0 address)) (format (gfx-ref g texture 0 format))
         (clut (if (= format (texfmt-code a1b5g5r5)) 0 (gfx-ref g texture 0 clut-address)))
         ;; the window: region-repeat's (c AND U0) OR U1; none before the guest set one
         (win (if (= (gfx-ref g sampler 0 address-u) (gfx-code address-mode region-repeat)) 1 0))
         (u0 (if (= win 1) (gfx-ref g sampler 0 region-u0) #xFF)) (u1 (if (= win 1) (gfx-ref g sampler 0 region-u1) 0))
         (v0 (if (= win 1) (gfx-ref g sampler 0 region-v0) #xFF)) (v1 (if (= win 1) (gfx-ref g sampler 0 region-v1) 0))
         (window (logior (logand u0 #xFF) (ash (logand u1 #xFF) 8) (ash (logand v0 #xFF) 16) (ash (logand v1 #xFF) 24)))
         (px (logand (ash page -1) 1023)) (py (ash page -11)) (pw (dp-page-width format))
         (cx (logand (ash clut -1) 1023)) (cy (ash clut -11))
         (cn (cond ((= format (texfmt-code index4)) 16) ((= format (texfmt-code index8)) 256) (t 0)))
         (e #xFF))
    (declare (type u32 page format clut win u0 u1 v0 v1 window px py pw cx cy cn e))
    (when (or (> (+ px pw) 1024) (> (+ py 256) 512) (> (+ cx cn) 1024) (> cy 511))
      (return-from dp-texture (+ #xF0 +dp-tex-page+)))
    ;; the page or the CLUT inside the draw's own rectangle
    (when (or (dp-overlap px py pw 256) (and (> cn 0) (dp-overlap cx cy cn 1)))
      (return-from dp-texture (+ #xF0 +dp-tex-self+)))
    ;; an entry of this key, good
    (dotimes (i +dp-tex-entries+)
      (when (and (= (aref *dp-tex-page* i) page) (= (aref *dp-tex-format* i) format)
                 (= (aref *dp-tex-clut* i) clut) (= (aref *dp-tex-window* i) window))
        (setq e i)))
    (when (and (/= e #xFF)
               (= (dp-read-since px py pw 256 (aref *dp-tex-serial* e)) 0)
               (or (= cn 0) (= (dp-read-since cx cy cn 1 (aref *dp-tex-serial* e)) 0)))
      (return-from dp-texture e))
    ;; a decode: its texels priced with the draw
    (when (< *dp-price-cpu* (+ *dp-price-device* (* 65536 +dp-texel-units+)))
      (return-from dp-texture (+ #xF0 +dp-cheaper+)))
    (when (= e #xFF)
      (setq e *dp-tex-next* *dp-tex-next* (mod (+ *dp-tex-next* 1) +dp-tex-entries+)))
    (when (= (aref *dp-tex-made* e) 0)
      (unless (= (host-d3d8-texture (+ +dp-tex-base+ e) 256 256 21) 0)
        (return-from dp-texture (+ #xF0 +dp-tex-made+)))
      (setf (aref *dp-tex-made* e) 1))
    ;; the CLUT, then the page, read back and decoded through the window
    (when (> cn 0)
      (unless (= (host-d3d8-read +dp-vram+ cx cy cn 1 *dp-stage*) 0)
        (return-from dp-texture (+ #xF0 +dp-tex-page+)))
      (dotimes (i cn) (setf (aref *dp-clut* i) (aref *dp-stage* i))))
    (unless (= (host-d3d8-read +dp-vram+ px py pw 256 *dp-stage*) 0)
      (return-from dp-texture (+ #xF0 +dp-tex-page+)))
    (dotimes (v 256)
      (let ((wv (logior (logand v v0) v1)))
        (declare (type u32 wv))
        (dotimes (u 256)
          (let* ((wu (logior (logand u u0) u1))
                 (tx (cond ((= cn 16)
                            (aref *dp-clut* (ldb (byte 4 (* 4 (logand wu 3))) (aref *dp-stage* (+ (* wv pw) (ash wu -2))))))
                           ((= cn 256)
                            (aref *dp-clut* (ldb (byte 8 (* 8 (logand wu 1))) (aref *dp-stage* (+ (* wv pw) (ash wu -1))))))
                           (t (aref *dp-stage* (+ (* wv pw) wu))))))
            (declare (type u32 wu tx))
            (setf (aref *dp-texels* (+ (* v 256) u)) (dp-texel tx))))))
    (unless (= (host-d3d8-tex-upload (+ +dp-tex-base+ e) 256 256 *dp-texels*) 0)
      ;; the entry holds no good copy: decoded again when next asked for
      (setf (aref *dp-tex-page* e) #xFFFFFFFF)
      (return-from dp-texture (+ #xF0 +dp-tex-made+)))
    (setq *dp-now* (wrap 32 (+ *dp-now* 1)))
    (setf (aref *dp-tex-page* e) page (aref *dp-tex-format* e) format (aref *dp-tex-clut* e) clut
          (aref *dp-tex-window* e) window (aref *dp-tex-serial* e) *dp-now*)
    e))

;;; ---- the primitives ----------------------------------------------------------------------------

(defmacro dx-v (g i field) `(gfx-ref ,g immediate ,i ,field))

(declaim (type u32 *dp-plan* *dp-set-slot* *dp-mode* *dp-bound*))
(defparameter *dp-plan* 0)          ; the draw's plan (DP-PLAN)
(defparameter *dp-set-slot* 0)      ; the blend slot whose calls were made last
(defparameter *dp-mode* 0)          ; 1: the textured mode's calls were made last
(defparameter *dp-bound* 0)         ; the texture entry DP-BIND gave last

(defun dp-vertex (k x y c)
  "vertex K: the pixel corner X Y, the guest's colour #xBBGGRR under the draw's plan"
  (declare (type u32 k c) (type s32 x y))
  (host-d3d8-vertex k (f32-bits (float x 1.0)) (f32-bits (float y 1.0)) (dp-colour c *dp-plan*))
  nil)

(defun dp-vertex-uv (k x y u v)
  "vertex K of a textured draw: the pixel corner X Y, the texel U V at its centre (D3D8 samples a pixel at
   its integer coordinates, the corner: the texel's centre is half a texel in)"
  (declare (type u32 k) (type s32 x y u v))
  (host-d3d8-vertex-uv k (f32-bits (float x 1.0)) (f32-bits (float y 1.0)) #xFFFFFFFF
                       (f32-bits (/ (+ (float u 1.0) 0.5) 256.0)) (f32-bits (/ (+ (float v 1.0) 0.5) 256.0)))
  nil)

(defun dp-geometry-uv (g kind)
  "a textured primitive's triangles: KIND 1 a triangle, 2 two, 4 a rectangle -> the vertices"
  (declare (type gfx g) (type u8 kind))
  (case kind
    ((1 2)
     (dotimes (i 3)
       (dp-vertex-uv i (dx-v g i x) (dx-v g i y) (dx-v g i u) (dx-v g i v)))
     (if (= kind 2)
         (progn (dotimes (i 3)
                  (dp-vertex-uv (+ 3 i) (dx-v g (+ i 1) x) (dx-v g (+ i 1) y) (dx-v g (+ i 1) u) (dx-v g (+ i 1) v)))
                6)
         3))
    (t
     (let ((x0 (dx-v g 0 x)) (y0 (dx-v g 0 y)) (x1 (dx-v g 1 x)) (y1 (dx-v g 1 y))
           (u0 (dx-v g 0 u)) (v0 (dx-v g 0 v)) (u1 (dx-v g 1 u)) (v1 (dx-v g 1 v)))
       (declare (type s32 x0 y0 x1 y1 u0 v0 u1 v1))
       (dp-vertex-uv 0 x0 y0 u0 v0) (dp-vertex-uv 1 x1 y0 u1 v0) (dp-vertex-uv 2 x0 y1 u0 v1)
       (dp-vertex-uv 3 x1 y0 u1 v0) (dp-vertex-uv 4 x1 y1 u1 v1) (dp-vertex-uv 5 x0 y1 u0 v1))
     6)))

(defmacro dp-colour-of (g i)
  "vertex I's colour: vertex 0's when flat"
  `(if (= (gfx-ref ,g raster shade-model) (gfx-code shade-model flat)) (dx-v ,g 0 color) (dx-v ,g ,i color)))

(defun dp-geometry (g kind)
  "the primitive's triangles: KIND 1 a triangle, 2 two (a quad's strip), 3 a line, 4 a rectangle -> the
   vertices"
  (declare (type gfx g) (type u8 kind))
  (case kind
    ((1 2)
     (dotimes (i 3)
       (dp-vertex i (dx-v g i x) (dx-v g i y) (dp-colour-of g i)))
     (if (= kind 2)
         (progn (dotimes (i 3)
                  (dp-vertex (+ 3 i) (dx-v g (+ i 1) x) (dx-v g (+ i 1) y) (dp-colour-of g (+ i 1))))
                6)
         3))
    (3
     ;; a parallelogram one pixel across its minor axis, its last pixel included
     (let* ((x0 (dx-v g 0 x)) (y0 (dx-v g 0 y)) (x1 (dx-v g 1 x)) (y1 (dx-v g 1 y))
            (c0 (dp-colour-of g 0)) (c1 (dp-colour-of g 1)))
       (declare (type s32 x0 y0 x1 y1) (type u32 c0 c1))
       (if (>= (abs (- x1 x0)) (abs (- y1 y0)))
           (let ((e (if (>= x1 x0) 1 -1)))
             (declare (type s32 e))
             (dp-vertex 0 x0 y0 c0) (dp-vertex 1 (+ x1 e) y1 c1) (dp-vertex 2 (+ x1 e) (+ y1 1) c1)
             (dp-vertex 3 x0 y0 c0) (dp-vertex 4 (+ x1 e) (+ y1 1) c1) (dp-vertex 5 x0 (+ y0 1) c0))
           (let ((e (if (>= y1 y0) 1 -1)))
             (declare (type s32 e))
             (dp-vertex 0 x0 y0 c0) (dp-vertex 1 x1 (+ y1 e) c1) (dp-vertex 2 (+ x1 1) (+ y1 e) c1)
             (dp-vertex 3 x0 y0 c0) (dp-vertex 4 (+ x1 1) (+ y1 e) c1) (dp-vertex 5 (+ x0 1) y0 c0))))
     6)
    (t
     (let ((x0 (dx-v g 0 x)) (y0 (dx-v g 0 y)) (x1 (dx-v g 1 x)) (y1 (dx-v g 1 y)) (c (dp-colour-of g 0)))
       (declare (type s32 x0 y0 x1 y1) (type u32 c))
       (dp-vertex 0 x0 y0 c) (dp-vertex 1 x1 y0 c) (dp-vertex 2 x0 y1 c)
       (dp-vertex 3 x1 y0 c) (dp-vertex 4 x1 y1 c) (dp-vertex 5 x0 y1 c))
     6)))

(defun dp-cpu (why)
  "what the Direct3D 8 path does not draw: the CPU side (2)"
  (declare (type u8 why))
  (dp-count why)
  2)

(defun dp-draw-textured (g kind used)
  "a textured draw (its rectangle in *DP-WANT-*) on Direct3D 8 -> 1, or the CPU side"
  (declare (type gfx g) (type u8 kind used))
  (cond ((= kind 3) (dp-count +dp-topology+) (return-from dp-draw-textured 0))
        ((= (gfx-ref g combine enable) 1) (return-from dp-draw-textured (dp-cpu +dp-tex-semi+)))
        ((= (gfx-ref g mask-bit force) 1) (return-from dp-draw-textured (dp-cpu +dp-tex-mask+)))
        ((= (gfx-ref g raster dither) 1) (return-from dp-draw-textured (dp-cpu +dp-tex-dither+)))
        ((= (gfx-ref g texture 0 function) (gfx-code texture-function modulate))
         ;; T * C >> 7 is T only where C is 128 on every channel
         (dotimes (i used)
           (unless (= (logand (dp-colour-of g i) #xFFFFFF) #x808080)
             (return-from dp-draw-textured (dp-cpu +dp-tex-modulate+))))))
  (let ((e (dp-texture g)))
    (declare (type u32 e))
    (when (>= e #xF0)
      (return-from dp-draw-textured (dp-cpu (- e #xF0))))
    (unless (= *dp-set-slot* 0)
      (dp-blend-set 0)
      (setq *dp-set-slot* 0))
    (unless (= *dp-mode* 1)
      (dp-mode-1)
      (setq *dp-mode* 1 *dp-bound* #xFFFFFFFF))
    (unless (= *dp-bound* e)
      (dp-bind (+ +dp-tex-base+ e))
      (setq *dp-bound* e))
    (let ((count (dp-geometry-uv g kind)))
      (declare (type u32 count))
      (dp-draw-tex (gfx-ref g scissor 0 x) (gfx-ref g scissor 0 y) (gfx-ref g scissor 0 width)
                   (gfx-ref g scissor 0 height) count)))
  (dp-wrote *dp-want-x* *dp-want-y* *dp-want-w* *dp-want-h*)
  (dp-count +dp-d3d8+)
  (unless (= kind 4) (dp-count +dp-a-uv+))
  1)

(defun present-raster-draw (g)
  "the draw the state G holds (its immediate vertices, PRIMITIVE TOPOLOGY) on Direct3D 8 -> 1 drawn (or
   nothing to draw), 0 not drawn, 2 the CPU side: upload PRESENT-RASTER-WANT-*"
  (declare (type gfx g))
  (when (= *dp-raster* 0)
    (return-from present-raster-draw 0))
  (let* ((topology (gfx-ref g primitive topology)) (n (gfx-ref g immediate count))
         (kind (cond ((and (= topology (gfx-code topology triangle-list)) (>= n 3)) 1)
                     ((and (= topology (gfx-code topology triangle-strip)) (>= n 3)) (if (>= n 4) 2 1))
                     ((and (= topology (gfx-code topology line-list)) (>= n 2)) 3)
                     ((and (= topology (gfx-code topology rectangle-list)) (>= n 2)) 4)
                     (t 0)))
         (used (case kind (1 3) (2 4) (t 2)))
         (xmin 0) (xmax 0) (ymin 0) (ymax 0) (plan 0))
    (declare (type u8 kind used) (type s32 xmin xmax ymin ymax) (type u32 plan))
    (when (= kind 0)
      (dp-count +dp-topology+)
      (return-from present-raster-draw 0))
    ;; the rectangle the primitive may reach, in the scissor
    (setq xmin (dx-v g 0 x) xmax (dx-v g 0 x) ymin (dx-v g 0 y) ymax (dx-v g 0 y))
    (dotimes (i used)
      (setq xmin (min xmin (dx-v g i x)) xmax (max xmax (dx-v g i x))
            ymin (min ymin (dx-v g i y)) ymax (max ymax (dx-v g i y))))
    (when (or (>= (- xmax xmin) 1024) (>= (- ymax ymin) 512))
      (setq *dp-want-w* 0 *dp-want-h* 0)
      (return-from present-raster-draw (dp-cpu +dp-size+)))
    (let ((x0 (max xmin (gfx-ref g scissor 0 x))) (y0 (max ymin (gfx-ref g scissor 0 y)))
          (x1 (min xmax (- (+ (gfx-ref g scissor 0 x) (gfx-ref g scissor 0 width)) 1)))
          (y1 (min ymax (- (+ (gfx-ref g scissor 0 y) (gfx-ref g scissor 0 height)) 1))))
      (declare (type s32 x0 y0 x1 y1))
      (when (or (> x0 x1) (> y0 y1))
        (dp-count +dp-empty+)
        (return-from present-raster-draw 1))
      (setq *dp-want-x* x0 *dp-want-y* y0 *dp-want-w* (+ (- x1 x0) 1) *dp-want-h* (+ (- y1 y0) 1)))
    ;; what the Direct3D 8 path does not draw
    (cond ((/= (gfx-ref g raster rules) (gfx-code raster-rules psx-spans))
           (return-from present-raster-draw (dp-cpu +dp-rules+)))
          ((or (/= (gfx-ref g color-target 0 format) (texfmt-code a1b5g5r5))
               (/= (gfx-ref g attachment 0 address) 0) (/= (gfx-ref g attachment 0 pitch) 2048))
           (return-from present-raster-draw (dp-cpu +dp-target+)))
          ((= (gfx-ref g mask-bit test) 1)
           (return-from present-raster-draw (dp-cpu +dp-mask+))))
    (when (= (dp-price kind) 1)
      (return-from present-raster-draw (dp-cpu +dp-cheaper+)))
    (when (= (gfx-ref g texture 0 enable) 1)
      (return-from present-raster-draw (dp-draw-textured g kind used)))
    (setq plan (dp-plan g))
    (when (>= (ldb (byte 8 0) plan) #xFE)
      (return-from present-raster-draw (dp-cpu +dp-blend+)))
    (when (= *dp-mode* 1)
      (dp-mode-0)
      (setq *dp-mode* 0))
    ;; the blend slot's calls when it changes
    (setq *dp-plan* plan)
    (unless (= (ldb (byte 8 0) plan) *dp-set-slot*)
      (dp-blend-set (ldb (byte 8 0) plan))
      (setq *dp-set-slot* (ldb (byte 8 0) plan)))
    ;; the vertices, the scissor and the draw (DP-DRAW's calls)
    (let ((count (dp-geometry g kind)))
      (declare (type u32 count))
      (dp-draw (gfx-ref g scissor 0 x) (gfx-ref g scissor 0 y) (gfx-ref g scissor 0 width)
               (gfx-ref g scissor 0 height) count))
    (dp-wrote *dp-want-x* *dp-want-y* *dp-want-w* *dp-want-h*)
    (dp-count +dp-d3d8+)
    (when (= (gfx-ref g raster dither) 1) (dp-count +dp-a-dither+))
    (when (= kind 3) (dp-count +dp-a-line+))
    (when (and (/= kind 4) (= (gfx-ref g raster shade-model) (gfx-code shade-model smooth))) (dp-count +dp-a-shade+))
    1))
