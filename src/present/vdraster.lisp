;;;; vdraster.lisp - a rasterizer's primitives planned onto the Voodoo or the CPU host, by cost.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The Voodoo build's PRESENT-RASTER-* (raster.lisp's on Vulkan): a GPU that keeps its frame
;;;; buffer in a memory of its own (the PS1's VRAM) says each primitive in the abstract state
;;;; (immediate vertices, the rules, the combine equation, the mask bit, dithering, scissor 0,
;;;; colour target 0) and calls PRESENT-RASTER-DRAW. The memory is the card's back buffer, one to
;;;; one: rows of 1024 pixels, the buffers 256 pages apart (VD-DISPLAY-LAYOUT); the front buffer
;;;; stays the display (vdframe.lisp). Each primitive is planned (docs/gfx.md, "A GPU with a CPU
;;;; assist"):
;;;;
;;;;   state    the Voodoo's registers for the gfx fields the primitive needs (no depth, RGB
;;;;            writes, dither, scissor 0, the blend), found by the state planner when the
;;;;            presenter is built: VD-STATE-PLAN (src/isa/voodoo/splan.lisp) inverts the DEFVDs
;;;;            for a few values of each field, and DEFINE-VP-STATE bakes the answers as each
;;;;            register's value, affine in the fields that vary (checked against the planner on
;;;;            other values, else the build stops)
;;;;   colour   fbzColorPath of the configuration VD-COMBINE-MATCH (src/isel/vd.lisp) proves equal
;;;;            to the shade, the untextured colour, found when the presenter is built
;;;;   blend    the combine equation ((A - B) * C >> 7) + D searched over alphaMode's factors and
;;;;            a constant alpha, exact on all 65536 (source, destination) pairs; else sequences
;;;;            of up to 3 passes (a white or the primitive's source, factors that read no alpha),
;;;;            VP-BLEND-SEARCH; searched when a mode is first met,
;;;;            8 kept
;;;;   geometry the CPU's triangle setup (the start values and gradients of R, G, B, A in 12.12;
;;;;            the Voodoo2's setup unit has no DEFVD yet), each vertex moved by half a pixel so
;;;;            that the card's centre test is the rules' corner test; quads two triangles,
;;;;            rectangles two triangles, lines a parallelogram of two
;;;;   cost     HYBRID (the vd-hybrid switch, the default): the card's price (the CPU's setup on
;;;;            the CPU host's cost model, converted to graphics clocks; 19 PCI words a triangle;
;;;;            a clock a pixel: src/isa/voodoo/cost.lisp) against the CPU side's: the machine's
;;;;            reference rasterizer draws every primitive anyway (its memory is the one the CPU
;;;;            reads), so the CPU side costs only the LFB upload of the primitive's rectangle, a
;;;;            PCI word for two pixels. The cheaper is taken.
;;;;
;;;; What the card cannot draw is named (*VP-REASONS*), counted and said once: in HYBRID it goes to
;;;; the CPU side; in FULL (the switch off) it is refused and not drawn. The CPU side is the
;;;; caller's: PRESENT-RASTER-DRAW answers 2 and PRESENT-RASTER-WANT-X/Y/W/H give the rectangle
;;;; to upload from its reference (PRESENT-RASTER-UPLOAD-BEGIN, -PUT16, -UPLOAD), as it uploads
;;;; what VRAM gets otherwise. Answers: 1 drawn (or nothing to draw), 0 not drawn, 2 the CPU side.

(in-package :present)

;;; ---- the reasons --------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *vp-reasons*
    '((+vp-card+ :mapped "drawn by the card")
      (+vp-empty+ :mapped "nothing in the scissor")
      (+vp-cheaper+ :cpu "the CPU side is cheaper: the LFB upload of the reference's pixels against the card's setup, PCI words and pixels")
      (+vp-textured+ :refused "textured: the texture download (CLUT expansion, the a1b5g5r5 texel repacked) is not described on the Voodoo")
      (+vp-mask+ :refused "the mask bit: the card's 16-bit buffer is RGB 565 and has no mask bit")
      (+vp-blend+ :refused "a combine equation that no blend of up to 3 alphaMode passes makes exactly")
      (+vp-rules+ :refused "rasterization rules other than psx-spans")
      (+vp-target+ :refused "a target other than the a1b5g5r5 memory at 0, pitch 2048")
      (+vp-size+ :refused "a primitive 1024 pixels wide or 512 high, or more")
      (+vp-topology+ :refused "a topology the presenter does not draw on the Voodoo")
      (+vp-a-dither+ :approx "the card's 4x4 ordered dither drawn for the guest's added matrix")
      (+vp-a-edge+ :approx "an edge pixel may differ: the guest's span steps (PS1: 16.16 from the top vertex) against the card's exact edge test at pixel centres")
      (+vp-a-shade+ :approx "Gouraud colours within one 5-bit step: the card's 12.12 gradients against the guest's own steps")
      (+vp-a-line+ :approx "a line drawn as a parallelogram of two triangles, not the guest's line steps")
      (+vp-a-565+ :approx "a pixel stored as RGB 565: 6 bits of green, no mask bit"))))

(defmacro define-vp-reasons ()
  `(progn ,@(loop for (name) in *vp-reasons* for i from 0 collect `(defconstant ,name ,i))))
(define-vp-reasons)

(declaim (type (simple-array u32 (16)) *vp-count*) (type (simple-array u8 (16)) *vp-said*))
(defvar *vp-count* (make-array 16 :element-type 'u32 :initial-element 0))
(defvar *vp-said* (make-array 16 :element-type 'u8 :initial-element 0))

(defmacro vp-reason-text (i)
  "say reason I's kind and text"
  `(case ,i
     ,@(loop for (nil kind text) in *vp-reasons* for k from 0
             collect `(,k (host-write-string ,(format nil "~(~A~): ~A" kind text))))
     (t nil)))

(defmacro vp-reason-quiet-p (i)
  "is reason I one that is not said when first met (the mapped ones)?"
  `(case ,i
     ,@(loop for (nil kind) in *vp-reasons* for k from 0 when (eq kind :mapped) collect `(,k t))
     (t nil)))

(defun vp-count (why)
  "count reason WHY; say it the first time (unless it is a mapped one)"
  (declare (type u8 why))
  (setf (aref *vp-count* why) (wrap 32 (+ (aref *vp-count* why) 1)))
  (when (and (= (aref *vp-said* why) 0) (not (vp-reason-quiet-p why)))
    (setf (aref *vp-said* why) 1)
    (build-case (:vd-hybrid (host-write-string "present: Voodoo hybrid: "))
                (t (host-write-string "present: Voodoo full: ")))
    (vp-reason-text why)
    (host-write-string " (counted; said once)")
    (host-newline))
  nil)

(defun vp-raster-summary ()
  "the counts by reason"
  (dotimes (i 16)
    (unless (= (aref *vp-count* i) 0)
      (host-write-string "present: raster ")
      (vp-reason-text i)
      (host-write-string ": ")
      (host-write-udec (aref *vp-count* i))
      (host-newline)))
  nil)

;;; ---- the state, planned when the presenter is built ---------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vp-plan (wants)
    "VD-STATE-PLAN's writes for WANTS on a reset Voodoo: ((REGISTER . value) ...); the build
     stops on a refusal"
    (multiple-value-bind (writes refused) (vd-state-plan (make-vd) wants)
      (when refused
        (error "present (Voodoo): the state planner refuses ~S" refused))
      (mapcar (lambda (w) (cons (string-upcase (string (car w))) (cdr w))) writes))))

(defmacro define-vp-state (name fixed vars &rest post)
  "(NAME var ...): the registers giving FIXED ((place value) ...) and VARS ((var place :enum
   (value ...)) or (var place :linear (p0 ... pn))), planned now; an :enum var is an index into
   its values at run time, a :linear one the value. POST ((register field value) ...): fields
   the presenter's frame layout fixes (not gfx fields), set after. Each register written when
   it differs from what was last written to it"
  ;; a domain (:eval form) is FORM's value now
  (setq vars (mapcar (lambda (v) (if (and (consp (fourth v)) (eq (first (fourth v)) :eval))
                                     (list (first v) (second v) (third v) (eval (second (fourth v))))
                                     v))
                     vars))
  (destructuring-bind (regs base deltas) (present-bake #'vp-plan fixed vars :what name)
    `(defun ,name ,(mapcar #'first vars)
       (declare (type s32 ,@(mapcar #'first vars)))
       ,@(loop for r in regs for b in base for j from 0
               collect (let ((form `(wrap 32 (+ ,b ,@(loop for v in vars for d in deltas
                                                           collect (present-bake-form v d j))))))
                         (dolist (p post)
                           (when (string-equal (string (first p)) r)
                             (setq form `(vd-set-field ,(first p) ,(second p) ,form ,(third p)))))
                         `(vp-set ,r ,form)))
       nil)))

(declaim (type u8 *vp-force*) (type u64 *vp-words*))
(defparameter *vp-force* 1)        ; 1: every register written (after the layout changed)
(defparameter *vp-words* 0)        ; register writes of the raster's draws

(defmacro vp-set (register value)
  "REGISTER (a constant) written with VALUE when it differs from its last write (*VD-SHADOW*)"
  (let ((a (second (vd-find-register* register))))
    `(let ((v ,value))
       (declare (type u32 v))
       (when (or (= *vp-force* 1) (/= v (aref *vd-shadow* ,(ash a -2))))
         (vd-out ,a v)
         (setq *vp-words* (+ *vp-words* 1))))))

;; fbzMode, clipLeftRight, clipLowYHighY: no depth, RGB writes, the scissor on; DITHER 0 or 1;
;; the scissor; the draw buffer the back one (the raster's memory: not a gfx field, the layout's)
(define-vp-state vp-state-mode
    (((depth test) 0) ((blend 0 write-mask) 7) ((coordinates origin-bottom) 0) ((scissor count) 1))
  ((dither (raster dither) :enum (0 1))
   (sx (scissor 0 x) :linear (64 300 0))
   (sy (scissor 0 y) :linear (64 100 0))
   (sw (scissor 0 width) :linear (128 500 1024))
   (sh (scissor 0 height) :linear (128 200 512)))
  (fbzMode draw-buffer 1))

;; alphaMode: the blend on or off, its source and destination factors (alphaMode's codes 0..7)
(define-vp-state vp-state-blend ()
  ((on (blend 0 enable) :enum (0 1))
   (sf (blend 0 src-color) :enum (:eval (loop for k below 8 collect (isa.voodoo::vd-blend-code k t))))
   (df (blend 0 dst-color) :enum (:eval (loop for k below 8 collect (isa.voodoo::vd-blend-code k nil))))))

;; the colour unit's configuration that computes the untextured colour, the shade: proved by
;; VD-COMBINE-MATCH once, when the presenter is built
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *vp-shade-path* nil))
(defmacro vp-shade-path ()
  (or *vp-shade-path*
      (let ((m (isel::vd-combine-match 'isel::sh)))
        (unless (and (eq (first m) :exact) (= (getf (second m) :shade-scale 1) 1))
          (error "present (Voodoo): the combine unit has no exact configuration for the shade: ~S" m))
        (setq *vp-shade-path* (vd-config-register (second m))))))

;;; ---- the blend: searched when a mode is first met ---------------------------------------------

(defun vp-guest-blend (a b c d s dd)
  "the combine equation on 8-bit channels: ((A - B) * C >> 7) + D, clamped (docs/gfx.md,
   'Combining'); A B D codes of combine-color (source, destination, else 0)"
  (declare (type u8 a b d) (type s32 c s dd))
  (let ((pa (cond ((= a (gfx-code combine-color source)) s) ((= a (gfx-code combine-color destination)) dd) (t 0)))
        (pb (cond ((= b (gfx-code combine-color source)) s) ((= b (gfx-code combine-color destination)) dd) (t 0)))
        (pd (cond ((= d (gfx-code combine-color source)) s) ((= d (gfx-code combine-color destination)) dd) (t 0))))
    (declare (type s32 pa pb pd))
    (min 255 (max 0 (+ (ash (* (- pa pb) c) -7) pd)))))

;; the plans kept: key (a b c d), passes, each pass's white (1: the source white), sf, df, alpha
(declaim (type (simple-array u32 (8)) *vp-bkey*) (type (simple-array u8 (8)) *vp-bn*)
         (type (simple-array u8 (24)) *vp-bw* *vp-bsf* *vp-bdf* *vp-ba*) (type u8 *vp-bnext*)
         (type (simple-array u8 (3)) *vp-sw* *vp-ssf* *vp-sdf*))
(defvar *vp-bkey* (make-array 8 :element-type 'u32 :initial-element #xFFFFFFFF))
(defvar *vp-bn* (make-array 8 :element-type 'u8 :initial-element 0))
(defvar *vp-bw* (make-array 24 :element-type 'u8 :initial-element 0))
(defvar *vp-bsf* (make-array 24 :element-type 'u8 :initial-element 0))
(defvar *vp-bdf* (make-array 24 :element-type 'u8 :initial-element 0))
(defvar *vp-ba* (make-array 24 :element-type 'u8 :initial-element 0))
(defparameter *vp-bnext* 0)
(defvar *vp-sw* (make-array 3 :element-type 'u8 :initial-element 0))
(defvar *vp-ssf* (make-array 3 :element-type 'u8 :initial-element 0))
(defvar *vp-sdf* (make-array 3 :element-type 'u8 :initial-element 0))

(defmacro vp-pass-factor (i) `(* 2 ,i))  ; the factors that read no alpha: 0 zero, 2 colour, 4 one, 6 1 - colour

(defun vp-seq-value (n s dd)
  "the stored value after the N passes of *VP-SW* ... on source S over DD"
  (declare (type u8 n) (type s32 s dd))
  (let ((v dd))
    (declare (type s32 v))
    (dotimes (i n)
      (setq v (vd-blend-1 (aref *vp-ssf* i) (aref *vp-sdf* i) 255 (if (= (aref *vp-sw* i) 1) 255 s) v)))
    v))

(defun vp-seq-exact (n a b c d)
  "do the N passes make the equation on the 16 x 16 samples, then on every pair?"
  (declare (type u8 n a b d) (type s32 c))
  (dotimes (k 256)
    (let ((s (* 17 (ldb (byte 4 0) k))) (dd (* 17 (ldb (byte 4 4) k))))
      (unless (= (vp-seq-value n s dd) (vp-guest-blend a b c d s dd))
        (return-from vp-seq-exact nil))))
  (dotimes (k 65536)
    (let ((s (ldb (byte 8 0) k)) (dd (ldb (byte 8 8) k)))
      (unless (= (vp-seq-value n s dd) (vp-guest-blend a b c d s dd))
        (return-from vp-seq-exact nil))))
  t)

(defun vp-one-exact (sf df alpha a b c d)
  (declare (type u8 sf df a b d) (type s32 alpha c))
  (dotimes (k 256)
    (let ((s (* 17 (ldb (byte 4 0) k))) (dd (* 17 (ldb (byte 4 4) k))))
      (unless (= (vd-blend-1 sf df alpha s dd) (vp-guest-blend a b c d s dd))
        (return-from vp-one-exact nil))))
  (dotimes (k 65536)
    (let ((s (ldb (byte 8 0) k)) (dd (ldb (byte 8 8) k)))
      (unless (= (vd-blend-1 sf df alpha s dd) (vp-guest-blend a b c d s dd))
        (return-from vp-one-exact nil))))
  t)

(defun vp-blend-search (slot a b c d)
  "the plan of the equation (A B C D) into SLOT: one pass of alphaMode's factors 0..7 and an
   alpha, else the shortest sequence of 2 or 3 passes of the alphabet (white or not, factors
   0 2 4 6), alpha 255 -> the passes, 0 for none"
  (declare (type u8 slot a b d) (type s32 c))
  (let ((at (* 3 slot)))
    (declare (type u32 at))
    (dotimes (ai 4)
      (let ((alpha (case ai (0 (max 0 (- (* 2 c) 1))) (1 (min 255 (* 2 c))) (2 255) (t 0))))
        (declare (type s32 alpha))
        (dotimes (sf 8)
          (dotimes (df 8)
            (when (vp-one-exact sf df alpha a b c d)
              (setf (aref *vp-bw* at) 0 (aref *vp-bsf* at) sf (aref *vp-bdf* at) df (aref *vp-ba* at) alpha)
              (return-from vp-blend-search 1))))))
    ;; sequences: N passes, each of 32 letters (white x sf x df), enumerated as a number
    (loop for n from 2 to 3
          do (dotimes (code (ash 1 (* 5 n)))
               (dotimes (i n)
                 (let ((l (ldb (byte 5 (* 5 i)) code)))
                   (setf (aref *vp-sw* i) (ldb (byte 1 4) l)
                         (aref *vp-ssf* i) (vp-pass-factor (ldb (byte 2 2) l))
                         (aref *vp-sdf* i) (vp-pass-factor (ldb (byte 2 0) l)))))
               (when (vp-seq-exact n a b c d)
                 (dotimes (i n)
                   (setf (aref *vp-bw* (+ at i)) (aref *vp-sw* i) (aref *vp-bsf* (+ at i)) (aref *vp-ssf* i)
                         (aref *vp-bdf* (+ at i)) (aref *vp-sdf* i) (aref *vp-ba* (+ at i)) 255))
                 (return-from vp-blend-search n))))
    0))

(defun vp-blend-slot (a b c d)
  "the slot of the plan of (A B C D), searched when first met"
  (declare (type u8 a b d) (type s32 c))
  (let ((key (logior a (ash b 8) (ash (ldb (byte 8 0) c) 16) (ash d 24))))
    (declare (type u32 key))
    (dotimes (i 8)
      (when (= (aref *vp-bkey* i) key) (return-from vp-blend-slot i)))
    (let ((slot *vp-bnext*))
      (declare (type u8 slot))
      (setq *vp-bnext* (logand (+ slot 1) 7))
      (setf (aref *vp-bkey* slot) key
            (aref *vp-bn* slot) (vp-blend-search slot a b c d))
      slot)))

;;; ---- the costs, from the two models, when the presenter is built ------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vp-units (model class) (or (cost-units (cost-class-entry model class)) 0))

  (defun vp-cpu-setup-units ()
    "the CPU's setup of a triangle (14 multiplies, 6 divides, 40 other operations: VP-TRIANGLE)
     on the CPU host's cost model, as thousandths of a graphics clock. The CPU model gives cycles;
     the clock is its :clock-mhz, or 1000 MHz when it has none (refs.md [VDGAPS])"
    (let* ((m (core::find-cost-model (or core::*cost-cpu* 'generic-cpu)))
           (props (core::costm-props m))
           (mul (or (cost-class-entry m :imul) (cost-class-entry m :mul)))
           (div (or (cost-class-entry m :div32) (cost-class-entry m :div)))
           (alu (cost-class-entry m :alu))
           (cycles (+ (* 14 (if mul (cost-rtp mul) 3)) (* 6 (if div (cost-rtp div) 20)) (* 40 (if alu (cost-rtp alu) 1))))
           (cpu-mhz (or (getf props :clock-mhz) 1000))
           (vd-mhz (getf (core::costm-props (core::find-cost-model (vd-cost-model))) :clock-mhz)))
      (round (* 1000 cycles vd-mhz) cpu-mhz))))

(defconstant +vp-pixel+ (vp-units (vd-cost-model) :pixel))
(defconstant +vp-pci+ (vp-units (vd-cost-model) :pci-write))
(defconstant +vp-setup+ (vp-cpu-setup-units))
;; the PCI words of a triangle: R G B A start and gradients (12), the vertices (6), the command
(defconstant +vp-tri-words+ 19)

;;; ---- the memory, its uploads and reads ----------------------------------------------------------

(declaim (type u8 *vp-raster*) (type (simple-array u16 (524288)) *vp-stage*)
         (type u32 *vp-stage-w* *vp-want-x* *vp-want-y* *vp-want-w* *vp-want-h*))
(defparameter *vp-raster* 0)
(defvar *vp-stage* (make-array 524288 :element-type 'u16 :initial-element 0))
(defparameter *vp-stage-w* 0)
(defparameter *vp-want-x* 0)
(defparameter *vp-want-y* 0)
(defparameter *vp-want-w* 0)
(defparameter *vp-want-h* 0)

(defun present-raster-want-x () *vp-want-x*)
(defun present-raster-want-y () *vp-want-y*)
(defun present-raster-want-w () *vp-want-w*)
(defun present-raster-want-h () *vp-want-h*)

(defun present-raster-open (width height)
  "the rasterizer's memory, WIDTH x HEIGHT 16-bit pixels, in the card's back buffer -> 0, or
   negative: -1 no presenter, -2 more than 1024 x 512 (rows of 1024, 256 pages a buffer), -3 the
   SST-1 (rows of 15 tiles of 64 at most: 960 pixels)"
  (declare (type u32 width height))
  (cond ((= *vp-open* 0) -1)
        ((= *vp-raster* 1) 0)
        ((or (> width 1024) (> height 512)) -2)
        ((with-model (voodoo) (feature-case (:setup nil) (t t))) -3)
        (t
         (vd-display-layout 1024 256)
         (setq *vp-raster* 1 *vp-force* 1)
         (rtcache-reset)
         (rtcache-record-of *rtcache* 0 1 1 0 width height #x1400A #x13002 0 (* 2 width) 0 (* 2 width height) 0)
         (rtcache-set-load-box *rtcache* 0 0 0 width height)
         ;; the memory zero, as a machine's is at power on (the new layout's back buffer holds
         ;; what the old one left there)
         (vp-black 1 width height)
         (vp-out "fbzColorPath" (vp-shade-path))
         (present-show-black)
         0)))

(defun present-clear (p g)
  "Clear colour and/or depth of the active back-buffer raster target using core:gfx clear state."
  (declare (type present p) (type gfx g) (ignore p))
  (when (= *vp-raster* 0)
    (return-from present-clear nil))
  (let* ((aspects (gfx-ref g clear aspects))
         (x0 (max 0 (gfx-ref g clear x)))
         (y0 (max 0 (gfx-ref g clear y)))
         (x1 (min (aref (rtc-width *rtcache*) 0) (+ x0 (gfx-ref g clear width))))
         (y1 (min (aref (rtc-height *rtcache*) 0) (+ y0 (gfx-ref g clear height))))
         (rgb-w (if (logbitp 0 aspects) 1 0))
         (aux-w (if (logbitp 1 aspects) 1 0)))
    (declare (type u32 aspects) (type s32 x0 y0 x1 y1) (type u8 rgb-w aux-w))
    (when (and (< x0 x1) (< y0 y1) (or (/= rgb-w 0) (/= aux-w 0)))
      (when (= *vp-card* 1) (vd-fifo-wait 8))
      (vp-out "clipLeftRight" (logior (ash x0 16) x1))
      (vp-out "clipLowYHighY" (logior (ash y0 16) y1))
      (when (/= rgb-w 0)
        (let ((r (texfmt-f32-unorm (f32-bits (gfx-ref g clear r)) 8))
              (gr (texfmt-f32-unorm (f32-bits (gfx-ref g clear g)) 8))
              (b (texfmt-f32-unorm (f32-bits (gfx-ref g clear b)) 8)))
          (declare (type u32 r gr b))
          (vp-out "color1" (texfmt-pack-rgb888 r gr b))))
      (when (/= aux-w 0)
        (vp-out "zaColor" (texfmt-f32-unorm (f32-bits (gfx-ref g clear depth)) 16)))
      (vp-out "fbzMode"
              (logior (vd-set-field fbzMode clip 0 1)
                      (vd-set-field fbzMode draw-buffer 0 1)
                      (vd-set-field fbzMode rgb-write 0 rgb-w)
                      (vd-set-field fbzMode aux-write 0 aux-w)))
      (vd-out (vp-command clear :aspects 1) 0)
      (vd-restore "fbzMode")
      (when (/= aux-w 0) (vd-restore "zaColor"))
      (when (/= rgb-w 0) (vd-restore "color1"))
      (vd-restore "clipLeftRight")
      (vd-restore "clipLowYHighY")
      (rtcache-mark-dirty-box *rtcache* 0 x0 y0 x1 y1)))
  nil)

(defun present-raster-sync-dirty (slot)
  "Read back SLOT's dirty box from the back buffer into *VP-STAGE* and clear the dirty box."
  (declare (type u32 slot))
  (when (and (= *vp-raster* 1) (= (rtcache-dirty-box-empty-p *rtcache* slot) 0))
    (let* ((x0 (rtcache-dirty-x0 *rtcache* slot))
           (y0 (rtcache-dirty-y0 *rtcache* slot))
           (w (- (rtcache-dirty-x1 *rtcache* slot) x0))
           (h (- (rtcache-dirty-y1 *rtcache* slot) y0)))
      (declare (type s32 x0 y0 w h))
      (when (and (> w 0) (> h 0) (= (present-raster-read x0 y0 w h) 0))
        (rtcache-clear-dirty-box *rtcache* slot)
        (return-from present-raster-sync-dirty 1))))
  0)

(defun present-raster-upload-begin (w h)
  "room for W x H pixels -> the byte offset to PUT16 them at (rows packed)"
  (declare (type u32 w h) (ignorable h))
  (setq *vp-stage-w* w)
  0)

(defmacro present-raster-put16 (at v)
  "the pixel at byte offset AT of the room PRESENT-RASTER-UPLOAD-BEGIN gave"
  `(setf (aref *vp-stage* (logand (ash ,at -1) 524287)) (logand ,v #xFFFF)))

(defun present-raster-upload (x y w h at)
  "the pixels put at AT into the memory's rectangle (X, Y, W, H): LFB writes to the back buffer
   ([SST1] 5.20: format 2, ARGB 1555, lanes ABGR for red in the low bits), two pixels a word,
   one at an odd edge"
  (declare (type u32 x y w h at))
  (when (= *vp-raster* 1)
    (when (= *vp-card* 1) (vd-fifo-wait 1))
    (vp-out "lfbMode" (vd-lfb-mode-val 2 1 1 0))
    (let ((base (ash at -1)))
      (declare (type u32 base))
      (dotimes (j h)
        (let ((i 0) (row (+ base (* j w))))
          (declare (type u32 i row))
          (loop
            (when (>= i w) (return))
            (let ((px (+ x i)) (py (+ y j)))
              (declare (type u32 px py))
              (if (and (= (logand px 1) 0) (< (+ i 1) w))
                  (progn (vd-lfb-out px py
                                     (aref *vp-stage* (logand (+ row i) 524287))
                                     (aref *vp-stage* (logand (+ row i 1) 524287)))
                         (setq i (+ i 2)))
                  (progn (vd-lfb-out16 px py (aref *vp-stage* (logand (+ row i) 524287)))
                         (setq i (+ i 1)))))
            (setq *vp-lfb-words* (+ *vp-lfb-words* 1))))))
    (vd-restore "lfbMode"))
  nil)

(defun present-raster-read (x y w h)
  "the memory's rectangle read back through the LFB (the back buffer, RGB 565, as a1b5g5r5 with
   no mask bit) -> 0, or -1; then (present-raster-get (* 2 i) 2) is pixel i, rows packed"
  (declare (type u32 x y w h))
  (if (or (= *vp-raster* 0) (> (* w h) 524288))
      -1
      (progn
        (when (= *vp-card* 1) (vd-idle))
        (vp-out "lfbMode" (vd-set-field lfbMode read-buffer 0 1))
        (dotimes (j h)
          (dotimes (i w)
            (let ((p (vd-lfb-in16 (+ x i) (+ y j))))
              (declare (type u32 p))
              (setf (aref *vp-stage* (+ (* j w) i))
                    (texfmt-rgb565-to-abgr1555 (logand p #xFFFF) 0)))))
        (vd-restore "lfbMode")
        0)))

(defun present-raster-get (at bytes)
  "the 16-bit pixel at byte offset AT of the last PRESENT-RASTER-READ (BYTES 2)"
  (declare (type u32 at bytes) (ignorable bytes))
  (aref *vp-stage* (logand (ash at -1) 524287)))

(defun present-raster-show (x y w h wide)
  "the memory's display area (X, Y, W x H; WIDE 1 24-bit) to the front buffer and shown -> 0, or
   1 when the card cannot show it (24-bit: the back buffer holds RGB 565, not the guest's bytes)"
  (declare (type u32 x y w h wide))
  (cond ((= *vp-raster* 0) 1)
        ((= wide 1) 1)
        (t
         (let ((s (vp-scale-for w h)))
           (declare (type u32 s))
           (setq *vp-scale* s *vd-scale* s)
           (when (= *vp-card* 1) (vd-idle))
           ;; read the back buffer, write the front one (RGB 565, the pipeline bypassed)
           (vp-out "lfbMode" (vd-set-field lfbMode read-buffer 0 1))
           (dotimes (j (min h 512))
             (let ((i 0))
               (declare (type u32 i))
               (loop
                 (when (>= i w) (return))
                 (let ((c0 (vd-lfb-in16 (logand (+ x i) 1023) (logand (+ y j) 511)))
                       (c1 (if (< (+ i 1) w) (vd-lfb-in16 (logand (+ x i 1) 1023) (logand (+ y j) 511)) 0)))
                   (declare (type u32 c0 c1))
                   (vd-display-put2 i j c0 c1))
                 (setq *vp-lfb-words* (+ *vp-lfb-words* (* s s)) i (+ i 2)))))
           (vd-restore "lfbMode")
           (vp-screen-out (* s w) (* s h))
           0))))

;;; ---- the primitives ----------------------------------------------------------------------------

(defmacro vx (g i field) `(gfx-ref ,g immediate ,i ,field))
(defmacro vp-w (name v)
  `(progn (vd-out (vd-reg-address ,name) (wrap 32 ,v)) (setq *vp-words* (+ *vp-words* 1))))

(defmacro vp-plane (start ddx ddy a b c dx1 dy1 dx2 dy2 det)
  "a colour channel's start (12.12) and gradients from its values A B C at the sorted vertices"
  `(let ((a ,a) (b ,b) (c ,c))
     (declare (type s64 a b c))
     (vp-w ,start (ash a 12))
     (vp-w ,ddx (truncate (* 4096 (- (* (- b a) ,dy2) (* (- c a) ,dy1))) ,det))
     (vp-w ,ddy (truncate (* 4096 (- (* (- c a) ,dx1) (* (- b a) ,dx2))) ,det))))

(defun vp-triangle (x0 y0 c0 x1 y1 c1 x2 y2 c2 alpha)
  "a triangle of whole-pixel vertices (X, Y, colour #xBBGGRR): the CPU's setup, then the draw
   command the planner gives for a direct draw of 3 vertices (triangleCMD)"
  (declare (type s32 x0 y0 x1 y1 x2 y2) (type u32 c0 c1 c2 alpha))
  (let ((ax x0) (ay y0) (ac c0) (bx x1) (by y1) (bc c1) (cx x2) (cy y2) (cc c2) (tx 0) (ty 0) (tc 0))
    (declare (type s32 ax ay bx by cx cy tx ty) (type u32 ac bc cc tc))
    ;; sorted by y: A the top ([SST1] 5.3: vertex A first in y)
    (when (< by ay) (setq tx ax ty ay tc ac ax bx ay by ac bc bx tx by ty bc tc))
    (when (< cy ay) (setq tx ax ty ay tc ac ax cx ay cy ac cc cx tx cy ty cc tc))
    (when (< cy by) (setq tx bx ty by tc bc bx cx by cy bc cc cx tx cy ty cc tc))
    (let* ((dx1 (- bx ax)) (dy1 (- by ay)) (dx2 (- cx ax)) (dy2 (- cy ay))
           (det (- (* dx1 dy2) (* dx2 dy1))))
      (declare (type s64 dx1 dy1 dx2 dy2 det))
      (unless (= det 0)
        (vp-plane "startR" "dRdX" "dRdY" (ldb (byte 8 0) ac) (ldb (byte 8 0) bc) (ldb (byte 8 0) cc) dx1 dy1 dx2 dy2 det)
        (vp-plane "startG" "dGdX" "dGdY" (ldb (byte 8 8) ac) (ldb (byte 8 8) bc) (ldb (byte 8 8) cc) dx1 dy1 dx2 dy2 det)
        (vp-plane "startB" "dBdX" "dBdY" (ldb (byte 8 16) ac) (ldb (byte 8 16) bc) (ldb (byte 8 16) cc) dx1 dy1 dx2 dy2 det)
        (vp-w "startA" (ash alpha 12)) (vp-w "dAdX" 0) (vp-w "dAdY" 0)
        ;; half a pixel: the rules' corner test as the card's centre test
        (vp-w "vertexAx" (+ (* 16 ax) 8)) (vp-w "vertexAy" (+ (* 16 ay) 8))
        (vp-w "vertexBx" (+ (* 16 bx) 8)) (vp-w "vertexBy" (+ (* 16 by) 8))
        (vp-w "vertexCx" (+ (* 16 cx) 8)) (vp-w "vertexCy" (+ (* 16 cy) 8))
        (vd-out (vp-command draw :kind 0 :count 3) 0)
        (setq *vp-words* (+ *vp-words* 1)))))
  nil)

(defmacro vp-colour (g i white)
  "vertex I's colour: vertex 0's when flat, white in a white pass"
  `(if (= ,white 1) #xFFFFFF
       (if (= (gfx-ref ,g raster shade-model) (gfx-code shade-model flat)) (vx ,g 0 color) (vx ,g ,i color))))

(defun vp-geometry (g kind white alpha)
  "the primitive's triangles: KIND 1 a triangle, 2 two (a quad's strip), 3 a line, 4 a rectangle"
  (declare (type gfx g) (type u8 kind white) (type u32 alpha))
  (case kind
    ((1 2)
     (vp-triangle (vx g 0 x) (vx g 0 y) (vp-colour g 0 white) (vx g 1 x) (vx g 1 y) (vp-colour g 1 white)
                  (vx g 2 x) (vx g 2 y) (vp-colour g 2 white) alpha)
     (when (= kind 2)
       (vp-triangle (vx g 1 x) (vx g 1 y) (vp-colour g 1 white) (vx g 2 x) (vx g 2 y) (vp-colour g 2 white)
                    (vx g 3 x) (vx g 3 y) (vp-colour g 3 white) alpha)))
    (3
     ;; two triangles (line.lisp)
     (let ((c0 (vp-colour g 0 white)) (c1 (vp-colour g 1 white)))
       (declare (type u32 c0 c1))
       (present-line-triangles (vx g 0 x) (vx g 0 y) (vx g 1 x) (vx g 1 y))
       (dotimes (t3 2)
         (let ((i (* 3 t3)))
           (declare (type u32 i))
           (vp-triangle (aref *line-x* i) (aref *line-y* i) (if (= (aref *line-end* i) 0) c0 c1)
                        (aref *line-x* (+ i 1)) (aref *line-y* (+ i 1)) (if (= (aref *line-end* (+ i 1)) 0) c0 c1)
                        (aref *line-x* (+ i 2)) (aref *line-y* (+ i 2)) (if (= (aref *line-end* (+ i 2)) 0) c0 c1)
                        alpha)))))
    (t
     (let ((x0 (vx g 0 x)) (y0 (vx g 0 y)) (x1 (vx g 1 x)) (y1 (vx g 1 y)) (c (vp-colour g 0 white)))
       (declare (type s32 x0 y0 x1 y1) (type u32 c))
       (vp-triangle x0 y0 c x1 y0 c x0 y1 c alpha)
       (vp-triangle x1 y0 c x1 y1 c x0 y1 c alpha))))
  nil)

(defun vp-refuse (why)
  "what the card does not draw: in HYBRID the CPU side (2), in FULL not drawn (0)"
  (declare (type u8 why))
  (vp-count why)
  (build-case (:vd-hybrid 2) (t 0)))

(defun present-raster-draw (g)
  "the draw the state G holds (its immediate vertices, PRIMITIVE TOPOLOGY), planned -> 1 drawn by
   the card (or nothing to draw), 0 not drawn, 2 the CPU side: upload PRESENT-RASTER-WANT-*"
  (declare (type gfx g))
  (when (= *vp-raster* 0)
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
      (vp-count +vp-topology+)
      (return-from present-raster-draw 0))
    ;; the rectangle the primitive may reach, in the scissor
    (setq xmin (vx g 0 x) xmax (vx g 0 x) ymin (vx g 0 y) ymax (vx g 0 y))
    (dotimes (i used)
      (setq xmin (min xmin (vx g i x)) xmax (max xmax (vx g i x))
            ymin (min ymin (vx g i y)) ymax (max ymax (vx g i y))))
    (when (or (>= (- xmax xmin) 1024) (>= (- ymax ymin) 512))
      (setq *vp-want-w* 0 *vp-want-h* 0)
      (return-from present-raster-draw (vp-refuse +vp-size+)))
    (let ((x0 (max xmin (gfx-ref g scissor 0 x))) (y0 (max ymin (gfx-ref g scissor 0 y)))
          (x1 (min xmax (- (+ (gfx-ref g scissor 0 x) (gfx-ref g scissor 0 width)) 1)))
          (y1 (min ymax (- (+ (gfx-ref g scissor 0 y) (gfx-ref g scissor 0 height)) 1))))
      (declare (type s32 x0 y0 x1 y1))
      (when (or (> x0 x1) (> y0 y1))
        (vp-count +vp-empty+)
        (return-from present-raster-draw 1))
      (setq *vp-want-x* x0 *vp-want-y* y0 *vp-want-w* (+ (- x1 x0) 1) *vp-want-h* (+ (- y1 y0) 1)))
    ;; what the card cannot draw
    (cond ((/= (gfx-ref g raster rules) (gfx-code raster-rules psx-spans))
           (return-from present-raster-draw (vp-refuse +vp-rules+)))
          ((or (/= (gfx-ref g color-target 0 format) (texfmt-code a1b5g5r5))
               (/= (gfx-ref g attachment 0 address) 0) (/= (gfx-ref g attachment 0 pitch) 2048))
           (return-from present-raster-draw (vp-refuse +vp-target+)))
          ((= (gfx-ref g texture 0 enable) 1)
           (return-from present-raster-draw (vp-refuse +vp-textured+)))
          ((or (= (gfx-ref g mask-bit test) 1) (= (gfx-ref g mask-bit force) 1))
           (return-from present-raster-draw (vp-refuse +vp-mask+)))
          ((and (= (gfx-ref g combine enable) 1) (/= (gfx-ref g combine c) (gfx-code combine-alpha fixed)))
           (return-from present-raster-draw (vp-refuse +vp-blend+))))
    (let* ((blend (gfx-ref g combine enable))
           (slot (if (= blend 1)
                     (vp-blend-slot (gfx-ref g combine a) (gfx-ref g combine b) (gfx-ref g combine fixed)
                                    (gfx-ref g combine d))
                     0))
           (passes (if (= blend 1) (aref *vp-bn* slot) 1)))
      (declare (type u8 blend slot passes))
      (when (= passes 0)
        (return-from present-raster-draw (vp-refuse +vp-blend+)))
      ;; HYBRID: the card's price against the CPU side's, both in thousandths of a graphics clock
      (build-case
        (:vd-hybrid
         (let* ((tris (if (= kind 1) 1 2))
                ;; a line's length; a triangle's half its rectangle; a quad's or rectangle's all of it
                (pixels (if (= kind 3)
                            (+ 1 (max (- xmax xmin) (- ymax ymin)))
                            (ash (* (+ 1 (- xmax xmin)) (+ 1 (- ymax ymin)) (if (= kind 1) 1 2)) -1)))
                (card (* passes (+ (* tris (+ +vp-setup+ (* +vp-tri-words+ +vp-pci+))) (* pixels +vp-pixel+))))
                (cpu (* (ash (+ *vp-want-w* 1) -1) *vp-want-h* +vp-pci+)))
           (declare (type u64 tris pixels card cpu))
           (when (< cpu card)
             (vp-count +vp-cheaper+)
             (return-from present-raster-draw 2))))
        (t nil))
      ;; the card
      (when (= *vp-card* 1) (vd-fifo-wait 32))
      (dotimes (p passes)
        (let ((at (+ (* 3 slot) p)))
          (declare (type u32 at))
          (vp-state-mode (gfx-ref g raster dither) (gfx-ref g scissor 0 x) (gfx-ref g scissor 0 y)
                         (gfx-ref g scissor 0 width) (gfx-ref g scissor 0 height))
          (if (= blend 1)
              (vp-state-blend 1 (aref *vp-bsf* at) (aref *vp-bdf* at))
              (vp-state-blend 0 0 0))
          (vp-set "fbzColorPath" (vp-shade-path))
          (setq *vp-force* 0)
          (vp-geometry g kind (if (= blend 1) (aref *vp-bw* at) 0) (if (= blend 1) (aref *vp-ba* at) 255))))
      (rtcache-mark-dirty-box *rtcache* 0 *vp-want-x* *vp-want-y* (+ *vp-want-x* *vp-want-w*) (+ *vp-want-y* *vp-want-h*))
      (vp-count +vp-card+)
      (vp-count +vp-a-565+)
      (when (= (gfx-ref g raster dither) 1) (vp-count +vp-a-dither+))
      (if (= kind 3) (vp-count +vp-a-line+) (unless (= kind 4) (vp-count +vp-a-edge+)))
      (when (= (gfx-ref g raster shade-model) (gfx-code shade-model smooth)) (vp-count +vp-a-shade+))
      1)))
