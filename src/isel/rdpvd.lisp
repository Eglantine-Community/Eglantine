;;;; rdpvd.lisp - the N64 RDP's pair with the Voodoo2: its drawing commands as Voodoo writes.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The RDP (src/isa/rdp) runs every command. In a build with the voodoo switch, an RDP whose
;;;; PAIR slot is on sends its three drawing commands (triangles, texture rectangles, fill
;;;; rectangles) here instead of to its rasteriser (src/isa/rdp/cmd.lisp, WITH-PAIR), with the
;;;; primitive's context (PX-INIT) set; the edges are decoded by the RDP's own TRIANGLE-SETUP
;;;; and TEX-RECT-SETUP. For each:
;;;;
;;;;   image    the colour image (16-bit RGBA) in the Voodoo's back buffer, the Z image in its
;;;;            auxiliary buffer: loaded from RDRAM by LFB writes over the box the primitive
;;;;            may reach, written back by LFB reads (RV-FLUSH) before a TMEM load, at a new
;;;;            image and at Sync Full. The copy is kept: at the start of each list the rows
;;;;            of it whose RDRAM the CPU or a DMA wrote since they were loaded are loaded
;;;;            again (RV-RDRAM-WRITTEN marks 256-byte lines, as the recompiler's code lines)
;;;;   geometry the edges (H, M, L) as up to four Voodoo triangles: the two trapezoids
;;;;            YH..YM and YM..YL, each cut along a diagonal; every vertex moved by half a
;;;;            pixel, so that the Voodoo's centre test is the RDP's test of a pixel's top-left
;;;;            sample ([AETHER64]'s coverage with antialiasing off)
;;;;   planes   each attribute a plane over the pixel's corner, from the value at the major
;;;;            edge's first row and d/dx, d/de: start at vertex A's pixel and d/dx, d/dy as
;;;;            the Voodoo iterates them ([SST1] 5.4 - 5.14); S and T with the tile's shift
;;;;            and its SL, TL in them, over W when perspective
;;;;   colour   the combiner's two cycles on the samples of the colour and alpha units'
;;;;            inputs (TX TA SH SA K0 K0A K1 K1A), matched to the units' configurations: an
;;;;            exact one by the table of their outputs' hashes (RV-KEYS), else the least
;;;;            error; the primitive and environment colours placed in color0 and color1;
;;;;            failing an exact one, the shade-free part baked on the CPU (into the texture or
;;;;            a constant), as [OPTN64] core/dos/vd_kernel.s does
;;;;   blend    the blender's equation searched over alphaMode's factors and the fog unit
;;;;            (RV-BLEND-PLAN): the least error on samples
;;;;   texture  the tile's texels read by the RDP's own FETCH-POINT for one wrap period (two
;;;;            for a mirror) or the clamp range, in a power-of-two Voodoo texture, its format
;;;;            the one whose decode (VD-TEXEL-DECODE) gives every texel back; cached
;;;;
;;;; What the Voodoo cannot draw goes to the RDP's own rasteriser (in RDRAM, the Voodoo's copy
;;;; written back first), each time counted with its reason (RV-COUNT, *RV-REASONS*). Each
;;;; approximation is counted with its name too. All of it is in the static subset
;;;; (docs/lisp.md): the plans are searched when a primitive needs one and kept in small
;;;; caches. The units' table is made when the file is compiled (RV-MAKE-KEYS, 31104 colour
;;;; and 5184 alpha configurations) or loaded from the build's generated copy
;;;; (cmake/rdpvdkeys.lisp). Its tests compare it with the RDP's rasteriser through the
;;;; reference Voodoo (tests/isel/rdpvd.lisp).

(in-package :isa.voodoo)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (unless (with-model (voodoo) (feature-case (:setup t) (t nil)))
    (error "rdpvd: the pair needs the Voodoo2's clamp and texel factor (XSPE_VOODOO_MODEL=voodoo2)")))

;;; ---- counts --------------------------------------------------------------------------------------
;;; Each reason a constant; its kind :mapped, :approx or :refused; a text with ~D takes the
;;; largest value counted with it.

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *rv-reasons*
    '((+rv-fill-none+ :mapped "fill rectangle: nothing in the scissor")
      (+rv-fill-z+ :mapped "fill rectangle (Z image)")
      (+rv-fill+ :mapped "fill rectangle")
      (+rv-none+ :mapped "primitive: nothing in the scissor")
      (+rv-triangle+ :mapped "triangle (direct)") (+rv-triangle-bake+ :mapped "triangle (bake)")
      (+rv-triangle-bake0+ :mapped "triangle (bake0)")
      (+rv-tex-rect+ :mapped "tex-rect (direct)") (+rv-tex-rect-bake+ :mapped "tex-rect (bake)")
      (+rv-tex-rect-bake0+ :mapped "tex-rect (bake0)")
      (+rv-rect+ :mapped "rect (direct)") (+rv-rect-bake+ :mapped "rect (bake)") (+rv-rect-bake0+ :mapped "rect (bake0)")
      (+rv-copy+ :mapped "copy rectangle (copy)")
      (+rv-r-image+ :refused "a colour image other than 16-bit RGBA")
      (+rv-r-fill-triangle+ :refused "a fill-mode triangle")
      (+rv-r-key+ :refused "chroma key")
      (+rv-r-compare-noise+ :refused "an alpha compare against noise")
      (+rv-r-fill-size+ :refused "fill mode into an image of 8 or 32 bits")
      (+rv-r-fill-colour+ :refused "a fill colour of two different pixels")
      (+rv-r-screen+ :refused "pixels past the Voodoo's 640 x 480")
      (+rv-r-noise+ :refused "the combiner's noise")
      (+rv-r-cc-key+ :refused "the combiner's key centre or scale")
      (+rv-r-cc-input+ :refused "a combiner input")
      (+rv-r-yuv+ :refused "a YUV texture (the convert unit)")
      (+rv-r-wide+ :refused "a texture of more than 256 texels across")
      (+rv-r-copy-8+ :refused "copy mode's 8-bit texels without a palette")
      (+rv-a-noise-dither+ :approx "noise dither drawn with the ordered one")
      (+rv-a-copy-dsdx+ :approx "copy mode with DsDx other than 4: S stepped each pixel")
      (+rv-a-cc+ :approx "combiner within ~D (direct)") (+rv-a-cc-bake+ :approx "combiner within ~D (bake)")
      (+rv-a-cc-bake0+ :approx "combiner within ~D (bake0)")
      (+rv-a-blend+ :approx "blender within ~D five-bit steps")
      (+rv-a-texel1+ :approx "+texel1+: two-cycle texel 1 taken as texel 0")
      (+rv-a-aa+ :approx "antialiasing drawn without")
      (+rv-a-bilinear+ :approx "+bilinear+: the RDP's three-point filter as the card's bilinear")
      (+rv-a-decal+ :approx "+decal+: decal depth as less-or-equal with a bias of -64")
      (+rv-a-compare-2+ :approx "a two-cycle alpha compare on the last cycle's alpha")
      (+rv-a-cvg-alpha+ :approx "coverage times alpha as an alpha test at 32")
      (+rv-a-texel-precision+ :approx "+texel-precision+: no Voodoo format holds the texels")
      (+rv-a-tex-full+ :approx "texture memory full: the cache emptied")
      (+rv-a-cvg-bit+ :approx "+cvg-bit+: a fill colour's coverage bit 0 comes back 1"))))

(defmacro define-rv-reasons ()
  `(progn ,@(loop for (name) in *rv-reasons* for i from 0 collect `(defconstant ,name ,i))
          (defconstant +rv-reasons+ ,(length *rv-reasons*))))
(define-rv-reasons)

(declaim (type (simple-array u32 (64)) *rv-count* *rv-count-max* *rv-count-seq*)
         (type u32 *rv-seq*) (type u64 *rv-writes* *rv-lfb-up* *rv-lfb-down* *rv-texels*))
(defvar *rv-count* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-count-max* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-count-seq* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0)
  "the order in which the reasons were first counted (1 the first; 0 not yet)")
(defvar *rv-seq* 0)
(defvar *rv-writes* 0 "register writes")
(defvar *rv-lfb-up* 0 "pixels written through the LFB (images loaded)")
(defvar *rv-lfb-down* 0 "pixels read through the LFB (images written back)")
(defvar *rv-texels* 0 "texels downloaded")

(defun rv-count-value (why v)
  (declare (type u8 why) (type u32 v))
  (when (= (aref *rv-count-seq* why) 0)
    (setq *rv-seq* (+ *rv-seq* 1))
    (setf (aref *rv-count-seq* why) *rv-seq*))
  (setf (aref *rv-count* why) (wrap 32 (+ (aref *rv-count* why) 1))
        (aref *rv-count-max* why) (max (aref *rv-count-max* why) v))
  nil)

(defun rv-count (why)
  (declare (type u8 why))
  (rv-count-value why 0))

(defun rv-counts-reset ()
  "the reasons' counts to 0 (not the totals)"
  (dotimes (i 64) (setf (aref *rv-count* i) 0 (aref *rv-count-max* i) 0 (aref *rv-count-seq* i) 0))
  (setq *rv-seq* 0)
  nil)

(defun rv-totals-reset ()
  (setq *rv-writes* 0 *rv-lfb-up* 0 *rv-lfb-down* 0 *rv-texels* 0)
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
(defun rv-counts ()
  "the evaluator's view (tests): (((kind . text) . n) ...) in the order first counted"
  (let ((out nil))
    (loop for (name kind text) in *rv-reasons* for i from 0
          when (> (aref *rv-count* i) 0)
            do (push (list (aref *rv-count-seq* i)
                           (cons kind (if (search "~D" text) (format nil text (aref *rv-count-max* i)) text))
                           (aref *rv-count* i))
                     out))
    (mapcar (lambda (e) (cons (second e) (third e))) (sort out #'< :key #'first)))))

;;; ---- register writes (isa.voodoo shadow & LFB) ---------------------------------------------------

(defmacro rv-w (name v &optional (chip 0))
  `(progn (setq *rv-writes* (wrap 64 (+ *rv-writes* (vd-shadow-write (vd-reg-address ,name) (logand ,v #xFFFFFFFF) ,chip))))
          nil))

(defmacro rv-ws (name v &optional (chip 0))
  `(progn (setq *rv-writes* (wrap 64 (+ *rv-writes* (vd-shadow-write-state (vd-reg-address ,name) (logand ,v #xFFFFFFFF) ,chip))))
          nil))

;;; ---- images: core:rtcache dirty-box + write-epoch sync -------------------------------------------
;;; Slots 0 (colour) and 1 (Z) in *RV-RTC*; *RV-EPOCH* tracks 256-byte RDRAM line write epochs;
;;; *RV-BOX* holds scratch boxes +BOX-DRAW+ (0), +BOX-CLIP+ (4), +BOX-T+ (8), +BOX-B+ (12).

(defconstant +box-draw+ 0) (defconstant +box-clip+ 4) (defconstant +box-t+ 8) (defconstant +box-b+ 12)

(declaim (type rtcache *rv-rtc*) (type rtepoch *rv-epoch*)
         (type (simple-array s32 (16)) *rv-box*) (type u8 *rv-own*))
(defvar *rv-rtc* (make-rtcache))
(defvar *rv-epoch* (make-rtepoch))
(defvar *rv-box* (make-array 16 :element-type '(signed-byte 32) :initial-element 0))
(defvar *rv-own* 0 "1 while the pair writes RDRAM itself (its copies stay current)")

(defmacro rv-rdram-written (p)
  "RDRAM at physical P was written by the CPU or a DMA"
  `(rtepoch-mark-addr *rv-epoch* ,p 8))

(defun rv-rdram-written-all ()
  "all RDRAM may have been written (a writer that does not say where)"
  (rtepoch-mark-all *rv-epoch*))

(defun rv-lfb-mode (format read-buffer)
  (declare (type u8 format read-buffer))
  (rv-ws "lfbMode" (vd-lfb-mode-val format 1 0 read-buffer)))

(defun rv-pixel-address (z x y)
  (declare (type u8 z) (type s32 x y))
  (logand (+ (aref (rtc-address *rv-rtc*) z) (* 2 (+ (* y (aref (rtc-width *rv-rtc*) z)) x))) #xFFFFFF))

(defun rv-on-screen (r b)
  "is box B inside the display's buffers (+VD-SCREEN-W+ x +VD-SCREEN-H+), the image's rows too?"
  (declare (type isa.rdp::rdp r) (type u8 b))
  (and (<= (rtbox-x1 *rv-box* b) +vd-screen-w+) (<= (rtbox-y1 *rv-box* b) +vd-screen-h+)
       (<= (isa.rdp::rdp-ci-width r) +vd-screen-w+)))

(defun rv-load-pixel (r z x y)
  (declare (type isa.rdp::rdp r) (type u8 z) (type s32 x y))
  (let ((a (rv-pixel-address z x y)))
    (cond ((>= (+ a 1) (isa.rdp::rdp-rdram-size r)) 0)
          ((= z 1) (isa.rdp::z14-to-z16 (mem-read 16 a)))
          (t (isa.rdp::rdp-rgba5551-to-rgb565 (mem-read 16 a))))))

(defun rv-load-row (r z y x0 x1)
  (declare (type isa.rdp::rdp r) (type u8 z) (type s32 y x0 x1))
  (loop for x from (logand x0 (lognot 1)) below x1 by 2 do
    (setq *rv-lfb-up* (wrap 64 (+ *rv-lfb-up* 2)))
    (vd-lfb-out x y (rv-load-pixel r z x y) (rv-load-pixel r z (+ x 1) y)))
  (when (and (>= y 0) (< y +vd-screen-h+))
    (rtepoch-stamp-row *rv-epoch* (+ (* z +vd-screen-h+) y)))
  nil)

(defun rv-write-back (r z)
  "dirty box of target Z in *RV-RTC* written back into RDRAM (pixels whose word differs)"
  (declare (type isa.rdp::rdp r) (type u8 z))
  (when (= (rtcache-dirty-box-empty-p *rv-rtc* z) 0)
    (setq *rv-own* 1)
    (rv-lfb-mode 0 (if (= z 1) 2 1))
    (do-vd-lfb-read-box (x y v (rtcache-dirty-x0 *rv-rtc* z) (rtcache-dirty-y0 *rv-rtc* z)
                           (rtcache-dirty-x1 *rv-rtc* z) (rtcache-dirty-y1 *rv-rtc* z) *rv-lfb-down*)
      (let ((a (rv-pixel-address z x y)))
        (when (< (+ a 1) (isa.rdp::rdp-rdram-size r))
          (let ((old (mem-read 16 a)))
            (if (= z 1)
                (unless (= v (isa.rdp::z14-to-z16 old))
                  (isa.rdp::store16 r a (isa.rdp::z16-to-z14 v) 0))
                (unless (= v (isa.rdp::rdp-rgba5551-to-rgb565 old))
                  (isa.rdp::store16 r a (isa.rdp::rdp-rgb565-to-rgba5551 v 1) 3)))))))
    (setq *rv-own* 0)
    (rtcache-clear-dirty-box *rv-rtc* z))
  nil)

(defun rv-flush (r)
  (declare (type isa.rdp::rdp r))
  (rv-write-back r 0) (rv-write-back r 1))

(defun rv-flush-read (r a0 a1)
  (declare (type isa.rdp::rdp r) (type u64 a0 a1))
  (when (/= (rtcache-dirty-rows-overlap-p *rv-rtc* 0 a0 a1 2 #x1000000) 0) (rv-write-back r 0))
  (when (/= (rtcache-dirty-rows-overlap-p *rv-rtc* 1 a0 a1 2 #x1000000) 0) (rv-write-back r 1))
  nil)

(defun rv-refresh (r z)
  (declare (type isa.rdp::rdp r) (type u8 z))
  (when (> (rtcache-count-stale-rows *rv-rtc* z *rv-epoch* (* z +vd-screen-h+) 2 #x1000000 8) 0)
    (rv-flush r)
    (rv-lfb-mode (if (= z 1) 15 0) 1)
    (do-rtcache-stale-rows (y x0 x1 *rv-rtc* z *rv-epoch* (* z +vd-screen-h+) 2 #x1000000 8)
      (rv-load-row r z y x0 x1))
    (rtepoch-advance *rv-epoch*))
  nil)

(defun rv-drop (r)
  (declare (type isa.rdp::rdp r))
  (rv-flush r)
  (rtcache-clear-load-box *rv-rtc* 0) (rtcache-clear-load-box *rv-rtc* 1))

(defun rv-bind (r b0 z)
  (declare (type isa.rdp::rdp r) (type u8 b0 z))
  (macrolet ((load-row (y x0 x1) `(rv-load-row r z ,y ,x0 ,x1)))
    (rtcache-bind-box *rv-rtc* z *rv-epoch* *rv-box* b0 +box-t+ +box-b+ 2
                      (if (= z 1) (isa.rdp::rdp-z-image r) (isa.rdp::rdp-ci-addr r))
                      (isa.rdp::rdp-ci-width r) z
                      (rv-flush r)
                      (rv-lfb-mode (if (= z 1) 15 0) 1)
                      load-row))
  nil)

(defun rv-sync-full (r)
  "Sync Full: everything drawn is in RDRAM; the copies kept"
  (declare (type isa.rdp::rdp r))
  (rv-flush r))

(defun rv-scissor-box (r b)
  (declare (type isa.rdp::rdp r) (type u8 b))
  (rtbox-set *rv-box* b (ash (+ (isa.rdp::rdp-scissor-xh r) 3) -2) (ash (+ (isa.rdp::rdp-scissor-yh r) 3) -2)
             (min (ash (+ (isa.rdp::rdp-scissor-xl r) 3) -2) (isa.rdp::rdp-ci-width r))
             (ash (+ (isa.rdp::rdp-scissor-yl r) 3) -2)))

(defun rv-clip (b)
  (declare (type u8 b))
  (setq *rv-writes*
        (wrap 64 (+ *rv-writes*
                     (vd-shadow-clip (rtbox-x0 *rv-box* b) (rtbox-y0 *rv-box* b)
                                     (rtbox-x1 *rv-box* b) (rtbox-y1 *rv-box* b)))))
  nil)

;;; ---- the software path ----------------------------------------------------------------------------

(defconstant +rv-fill-kind+ 0) (defconstant +rv-triangle-kind+ 1) (defconstant +rv-tex-rect-kind+ 2)
(defconstant +rv-rect-kind+ 3)

(defmacro rv-say-refused-case (why)
  `(case ,why
     ,@(loop for (nil kind text) in *rv-reasons* for i from 0
             when (eq kind :refused)
               collect `(,i (host-write-string ,text)))
     (t nil)))

(defun rv-say-refused (why)
  "a FULL build's refusal, said the first time"
  (declare (type u8 why))
  (host-write-string "rdpvd: Voodoo full: refused, not drawn: ")
  (rv-say-refused-case why)
  (host-write-string " (counted; said once)")
  (host-newline)
  nil)

(defun rv-software (r kind why arg)
  "the RDP's own rasteriser draws it, into RDRAM (the Voodoo's copies written back first): the
   CPU side of the hybrid. In a FULL build (XSPE_GPU=voodoo with the vd-hybrid switch off) only
   the card draws: it is counted with its reason and not drawn"
  (declare (type isa.rdp::rdp r) (type u8 kind why) (type u64 arg) (ignorable kind arg))
  (rv-count why)
  (build-case
    (:gpu-voodoo
     (build-case
       (:vd-hybrid (rv-software-draw r kind arg))
       (t (when (= (aref *rv-count* why) 1) (rv-say-refused why)))))
    (t (rv-software-draw r kind arg)))
  nil)

(defun rv-software-draw (r kind arg)
  (declare (type isa.rdp::rdp r) (type u8 kind) (type u64 arg))
  (rv-flush r)
  (case kind
    (1 (isa.rdp::draw-triangle r arg))
    (2 (isa.rdp::draw-tex-rect r arg))
    (t (isa.rdp::draw-fill-rect r arg -1 0)))
  ;; what it drew (PAIR-WRITTEN marked it) loaded again
  (rv-refresh r 0)
  (rv-refresh r 1)
  nil)

;;; ---- the samples and the units --------------------------------------------------------------------
;;; The units' inputs (in this order): TX TA the texel's colour channel and alpha, SH SA the
;;; iterated colour channel and alpha, K0 K0A K1 K1A color0's and color1's channel and alpha.
;;; 42 samples: all 0, all 255, and 40 from the LCG of src/isel/vd.lisp's VD2-SAMPLES (seed
;;; 12345). A configuration of the colour unit: shade (0 iterated, 1 times color0, 2 times
;;; color1: the shade scaled when the planes are written), aselect, cca_localselect,
;;; rgbselect, cc_localselect, then the six controls (*VD-COMBINE-CONTROLS*, 288 settings);
;;; numbered in that order, the controls fastest: 31104. The alpha unit's: shade, aselect,
;;; cca_localselect, controls: 5184. The two share shade, aselect, cca_localselect (a group).

(defconstant +rv-samples+ 42)
(defconstant +rv-controls+ 288)
(defconstant +rv-colour-configs+ (* 108 +rv-controls+))
(defconstant +rv-alpha-configs+ (* 18 +rv-controls+))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun rv-make-samples ()
    (let ((a (make-array (* 8 42) :element-type '(unsigned-byte 8) :initial-element 0)) (x 12345))
      (dotimes (i 8) (setf (aref a (+ 8 i)) 255))
      (loop for s from 2 below 42 do
        (dotimes (i 8)
          (setq x (logand (+ (* x 1103515245) 12345) #xFFFFFFFF))
          (setf (aref a (+ (* 8 s) i)) (ldb (byte 8 16) x))))
      a)))

(declaim (type (simple-array u8 (336)) *rv-sample*))
(defvar *rv-sample* (rv-make-samples) "the samples, 8 inputs each")

(defmacro rv-shade-product (x k) `(ash (* ,x (+ ,k 1)) -8))

;; a configuration's fields are read once for all the samples it is run on, and a scan of them all
;; loops over the fields: a search runs tens of thousands of configurations, and taking each apart
;; again took most of its time
(defmacro with-rv-config ((ci alpha) (lsel rgbsel alsel asel shade iv ad rv ms sl zo) &body body)
  "BODY with configuration CI's fields bound to the names given: the colour unit's (ALPHA 0) LSEL
   (cc_localselect) and RGBSEL, 0 for the alpha unit's; the group's ALSEL (cca_localselect), ASEL
   and SHADE; the six controls IV AD RV MS SL ZO"
  (let ((k (gensym "K")) (g (gensym "G")))
    `(let* ((,k (mod ,ci +rv-controls+)) (,g (floor ,ci +rv-controls+)) (,lsel 0) (,rgbsel 0))
       (when (= ,alpha 0)
         (setq ,lsel (mod ,g 2) ,rgbsel (mod (floor ,g 2) 3) ,g (floor ,g 6)))
       (let* ((,alsel (mod ,g 2)) (,asel (mod (floor ,g 2) 3)) (,shade (floor ,g 6))
              (,iv (mod ,k 2)) (,ad (mod (floor ,k 2) 3)) (,rv (mod (floor ,k 6) 2)) (,ms (mod (floor ,k 12) 6))
              (,sl (mod (floor ,k 72) 2)) (,zo (floor ,k 144)))
         ,@body))))

(defmacro do-rv-colour-configs ((ci down) (lsel rgbsel alsel asel shade iv ad rv ms sl zo) &body body)
  "BODY for each configuration CI of the colour unit, in their numbers' order (DOWN t: from the last), with
   the fields WITH-RV-CONFIG gives bound: a loop over each field, none taken apart from CI"
  (let ((inner `(progn ,@(and down `((setq ,ci (- ,ci 1)))) ,@body ,@(and (not down) `((setq ,ci (+ ,ci 1)))))))
    ;; the fields from the fastest: CI = ((((shade * 3 + asel) * 2 + alsel) * 3 + rgbsel) * 2 + lsel) * 288 + the
    ;; controls, zo * 144 + sl * 72 + ms * 12 + rv * 6 + ad * 2 + iv
    (dolist (f `((,iv 2) (,ad 3) (,rv 2) (,ms 6) (,sl 2) (,zo 2) (,lsel 2) (,rgbsel 3) (,alsel 2) (,asel 3) (,shade 3)))
      (setq inner (if down
                      `(loop for ,(first f) from ,(- (second f) 1) downto 0 do ,inner)
                      `(dotimes (,(first f) ,(second f)) ,inner))))
    `(let ((,ci ,(if down '+rv-colour-configs+ 0)))
       (declare (type u32 ,ci))
       ,inner)))

(defun rv-unit-at (alpha s lsel rgbsel alsel asel shade iv ad rv ms sl zo)
  "the colour unit (ALPHA 0) or the alpha unit (ALPHA 1) on sample S, under the configuration whose
   fields WITH-RV-CONFIG gives"
  (declare (type u8 alpha s lsel rgbsel alsel asel shade iv ad rv ms sl zo))
  (let* ((o (* 8 s)) (tx (aref *rv-sample* o)) (ta (aref *rv-sample* (+ o 1)))
         (sh0 (aref *rv-sample* (+ o 2))) (sa0 (aref *rv-sample* (+ o 3)))
         (k0 (aref *rv-sample* (+ o 4))) (k0a (aref *rv-sample* (+ o 5)))
         (k1 (aref *rv-sample* (+ o 6))) (k1a (aref *rv-sample* (+ o 7)))
         (sh (case shade (0 sh0) (1 (rv-shade-product sh0 k0)) (t (rv-shade-product sh0 k1))))
         (sa (case shade (0 sa0) (1 (rv-shade-product sa0 k0a)) (t (rv-shade-product sa0 k1a))))
         (aother (case asel (0 sa) (1 ta) (t k1a))) (alocal (if (= alsel 0) sa k0a)))
    (if (= alpha 1)
        (vd-combine aother alocal aother alocal ta ta zo sl ms rv ad iv)
        (vd-combine (case rgbsel (0 sh) (1 tx) (t k1)) (if (= lsel 0) sh k0) aother alocal ta tx
                    zo sl ms rv ad iv))))

(defun rv-config-group (ci alpha)
  "the shared group (shade * 6 + aselect * 2 + cca_localselect) of CI"
  (declare (type u32 ci) (type u8 alpha))
  (if (= alpha 1) (floor ci +rv-controls+) (floor ci (* 6 +rv-controls+))))

(defun rv-hash-step (h v)
  "FNV-1a, a byte"
  (declare (type u32 h v))
  (wrap 32 (* (logxor h (logand v #xFF)) 16777619)))

(defun rv-config-hash (ci alpha)
  "the hash of CI's outputs on the samples (the alpha unit's: its group first)"
  (declare (type u32 ci) (type u8 alpha))
  (let ((h 2166136261))
    (declare (type u32 h))
    (when (= alpha 1) (setq h (rv-hash-step h (rv-config-group ci 1))))
    (with-rv-config (ci alpha) (lsel rgbsel alsel asel shade iv ad rv ms sl zo)
      (dotimes (s +rv-samples+)
        (setq h (rv-hash-step h (rv-unit-at alpha s lsel rgbsel alsel asel shade iv ad rv ms sl zo)))))
    h))

;;; The table: each configuration's key, hash << 16 | number, sorted. Made here when no
;;; generated copy was loaded before (cmake/rdpvdkeys.lisp writes one for the build).

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun rv-make-keys (alpha)
    (let* ((n (if (= alpha 1) +rv-alpha-configs+ +rv-colour-configs+))
           (keys (make-array n :element-type '(unsigned-byte 64) :initial-element 0)))
      (dotimes (ci n) (setf (aref keys ci) (logior (ash (rv-config-hash ci alpha) 16) ci)))
      (sort keys #'<))))

(declaim (type (simple-array u64 (31104)) *rv-colour-keys*) (type (simple-array u64 (5184)) *rv-alpha-keys*))
(defvar *rv-colour-keys* (rv-make-keys 0))
(defvar *rv-alpha-keys* (rv-make-keys 1))

;;; ---- the guest's combiner ----------------------------------------------------------------------
;;; One channel of the RDP's combiner ([AETHER64] rdp_raster.c, src/isa/rdp/pixel.lisp COMBINE)
;;; on the inputs above: a cycle's colour ((A - B) * C + D * 256 + 128) masked to 17 bits, its
;;; bits 16:8; its alpha the same, shifted before the mask; the next cycle sees them as
;;; COMBINED (with EXT9 for A, B, D, SIGN9 for C). The output clamped (CLAMP9: 100h - 17Fh to
;;; 255, 180h - 1FFh to 0). The constants:
;;;
;;;   prim, env (RGB)          K0 and K1, in the order the placement gives
;;;   prim alpha, env alpha,   K0A and K1A, as the placement gives, else their value
;;;   the prim LOD fraction
;;;   K4, K5, one, zero        their value; the LOD fraction 0 (the RDP's gap +gap-lod+)
;;;   noise, the keys          refused
;;;
;;; A placement (0 - 3): bit 1 prim in K1 and env in K0 (else the other way), bit 0 the alpha
;;; constants the other way round: the first two the combine word reads (RV-ALPHA-NAMES, in
;;; the order first read) in K0A and K1A, or K1A and K0A. Each evaluation also gives what the
;;; channels read of TX TA SH SA (and, for the second cycle on the texel, the texels: bits).

(defconstant +in-tx+ 0) (defconstant +in-ta+ 1) (defconstant +in-sh+ 2) (defconstant +in-sa+ 3)
(defconstant +in-k0+ 4) (defconstant +in-k0a+ 5) (defconstant +in-k1+ 6) (defconstant +in-k1a+ 7)
(defconstant +reads-tx+ 1) (defconstant +reads-ta+ 2) (defconstant +reads-sh+ 4) (defconstant +reads-sa+ 8)
(defconstant +reads-texel+ 16)

;; the modes: both cycles, the second alone (one-cycle), the first alone, the second on the
;; texel (COMBINED the texel, the texels unknown)
(defconstant +cc-both+ 0) (defconstant +cc-one+ 1) (defconstant +cc-first+ 2) (defconstant +cc-second+ 3)

(declaim (type (simple-array s32 (8)) *rv-in*) (type (simple-array u8 (3)) *rv-alpha-names*)
         (type u8 *rv-alpha-count* *rv-why* *rv-reads* *rv-comb-res* *rv-placement* *rv-cc-mode*)
         (type s32 *rv-comb* *rv-comb-a* *rv-cc-c* *rv-cc-a*)
         (type u8 *rv-comb-r* *rv-comb-ar* *rv-cc-rc* *rv-cc-ra*))
(defvar *rv-in* (make-array 8 :element-type '(signed-byte 32) :initial-element 0) "the inputs")
(defvar *rv-alpha-names* (make-array 3 :element-type '(unsigned-byte 8) :initial-element 0)
  "the alpha constants the combine word reads: 0 prim alpha, 1 env alpha, 2 the prim LOD fraction")
(defvar *rv-alpha-count* 0)
(defvar *rv-placement* 0)
(defvar *rv-cc-mode* 0)
(defvar *rv-why* 0 "a reason the guest cannot be described, or 0")
(defvar *rv-reads* 0 "what one input read")
(defvar *rv-comb* 0) (defvar *rv-comb-a* 0) (defvar *rv-comb-r* 0) (defvar *rv-comb-ar* 0)
(defvar *rv-comb-res* 0 "is COMBINED a cycle's result (1) or an input (0)?")
(defvar *rv-cc-c* 0 "the result: colour") (defvar *rv-cc-a* 0 "alpha")
(defvar *rv-cc-rc* 0 "what the colour read") (defvar *rv-cc-ra* 0 "what the alpha read")

(defun rv-cc-select (cm cycle i)
  "the bank place of input I (0 - 3 A B C D of the colour, 4 - 7 of the alpha) of combine word
   CM's cycle CYCLE"
  (declare (type u64 cm) (type u8 cycle i))
  (if (= cycle 0)
      (case i
        (0 (isa.rdp::rgb-in 0 (ldb (byte 4 52) cm))) (1 (isa.rdp::rgb-in 1 (ldb (byte 4 28) cm)))
        (2 (isa.rdp::rgb-in 2 (ldb (byte 5 47) cm))) (3 (isa.rdp::rgb-in 3 (ldb (byte 3 15) cm)))
        (4 (isa.rdp::alpha-in 0 (ldb (byte 3 44) cm))) (5 (isa.rdp::alpha-in 1 (ldb (byte 3 12) cm)))
        (6 (isa.rdp::alpha-in 2 (ldb (byte 3 41) cm))) (t (isa.rdp::alpha-in 3 (ldb (byte 3 9) cm))))
      (case i
        (0 (isa.rdp::rgb-in 0 (ldb (byte 4 37) cm))) (1 (isa.rdp::rgb-in 1 (ldb (byte 4 24) cm)))
        (2 (isa.rdp::rgb-in 2 (ldb (byte 5 32) cm))) (3 (isa.rdp::rgb-in 3 (ldb (byte 3 6) cm)))
        (4 (isa.rdp::alpha-in 0 (ldb (byte 3 21) cm))) (5 (isa.rdp::alpha-in 1 (ldb (byte 3 3) cm)))
        (6 (isa.rdp::alpha-in 2 (ldb (byte 3 18) cm))) (t (isa.rdp::alpha-in 3 (ldb (byte 3 0) cm))))))

(defun rv-alpha-names (cm two)
  "*RV-ALPHA-NAMES*: the alpha constants combine word CM reads, in the order first read"
  (declare (type u64 cm) (type u8 two))
  (setq *rv-alpha-count* 0)
  (loop for cycle from (if (= two 1) 0 1) to 1 do
    (dotimes (i 8)
      (let* ((k (rv-cc-select cm cycle i))
             (name (cond ((= k isa.rdp::+cc-prim-a+) 0) ((= k isa.rdp::+cc-env-a+) 1)
                         ((= k isa.rdp::+cc-prim-lod-frac+) 2)
                         ((and (>= i 4) (= k isa.rdp::+cc-prim+)) 0)
                         ((and (>= i 4) (= k isa.rdp::+cc-env+)) 1)
                         (t 3)))
             (seen 0))
        (dotimes (j *rv-alpha-count*) (when (= (aref *rv-alpha-names* j) name) (setq seen 1)))
        (when (and (< name 3) (= seen 0))
          (setf (aref *rv-alpha-names* *rv-alpha-count*) name)
          (setq *rv-alpha-count* (+ *rv-alpha-count* 1))))))
  *rv-alpha-count*)

(defun rv-const (name value)
  "alpha constant NAME: its input when the placement places it, else VALUE"
  (declare (type u8 name) (type s32 value))
  (let ((at 3) (swap (logand *rv-placement* 1)))
    (dotimes (j (min *rv-alpha-count* 2)) (when (= (aref *rv-alpha-names* j) name) (setq at j)))
    (cond ((= at 3) value)
          ((= (logxor at swap) 0) (aref *rv-in* +in-k0a+))
          (t (aref *rv-in* +in-k1a+)))))

(defun rv-cc-in (r k alpha)
  "the value of bank place K in the colour (ALPHA 0) or alpha channel; *RV-READS* what it read;
   *RV-WHY* set when it cannot be described"
  (declare (type isa.rdp::rdp r) (type u8 k alpha))
  (let ((prim (ldb (byte 8 0) (isa.rdp::rdp-prim r))) (env (ldb (byte 8 0) (isa.rdp::rdp-env r)))
        (lod (isa.rdp::rdp-prim-lod-frac r)) (second (= *rv-cc-mode* +cc-second+))
        (pk1 (logbitp 1 *rv-placement*)))
    (setq *rv-reads* 0)
    (cond ((= k isa.rdp::+cc-combined+)
           (if (= alpha 1)
               (progn (setq *rv-reads* *rv-comb-ar*) *rv-comb-a*)
               (progn (setq *rv-reads* *rv-comb-r*) *rv-comb*)))
          ((or (= k isa.rdp::+cc-tex0+) (= k isa.rdp::+cc-tex1+))
           (cond (second (setq *rv-reads* +reads-texel+) 0)
                 ((= alpha 1) (setq *rv-reads* +reads-ta+) (aref *rv-in* +in-ta+))
                 (t (setq *rv-reads* +reads-tx+) (aref *rv-in* +in-tx+))))
          ((= k isa.rdp::+cc-prim+)
           (if (= alpha 1) (rv-const 0 prim) (aref *rv-in* (if pk1 +in-k1+ +in-k0+))))
          ((= k isa.rdp::+cc-env+)
           (if (= alpha 1) (rv-const 1 env) (aref *rv-in* (if pk1 +in-k0+ +in-k1+))))
          ((= k isa.rdp::+cc-shade+)
           (if (= alpha 1)
               (progn (setq *rv-reads* +reads-sa+) (aref *rv-in* +in-sa+))
               (progn (setq *rv-reads* +reads-sh+) (aref *rv-in* +in-sh+))))
          ((= k isa.rdp::+cc-one+) 256)
          ((= k isa.rdp::+cc-zero+) 0)
          ((= k isa.rdp::+cc-noise+) (setq *rv-why* +rv-r-noise+) 0)
          ((or (= k isa.rdp::+cc-key-center+) (= k isa.rdp::+cc-key-scale+))
           (when (= alpha 0) (setq *rv-why* +rv-r-cc-key+))
           0)
          ((= k isa.rdp::+cc-k4+) (isa.rdp::sign9 (aref (isa.rdp::rdp-convert r) 4)))
          ((= k isa.rdp::+cc-k5+) (isa.rdp::sign9 (aref (isa.rdp::rdp-convert r) 5)))
          ((= k isa.rdp::+cc-combined-a+) (setq *rv-reads* *rv-comb-ar*) *rv-comb-a*)
          ((or (= k isa.rdp::+cc-tex0-a+) (= k isa.rdp::+cc-tex1-a+))
           (if second
               (progn (setq *rv-reads* +reads-texel+) 0)
               (progn (setq *rv-reads* +reads-ta+) (aref *rv-in* +in-ta+))))
          ((= k isa.rdp::+cc-prim-a+) (rv-const 0 prim))
          ((= k isa.rdp::+cc-env-a+) (rv-const 1 env))
          ((= k isa.rdp::+cc-shade-a+) (setq *rv-reads* +reads-sa+) (aref *rv-in* +in-sa+))
          ((= k isa.rdp::+cc-lod-frac+) 0)
          ((= k isa.rdp::+cc-prim-lod-frac+) (rv-const 2 lod))
          (t (setq *rv-why* +rv-r-cc-input+) 0))))

(defmacro rv-ext9 (v) `(let ((x ,v)) (- x (* 512 (ash (+ x 128) -9)))))
(defmacro rv-sign9 (v) `(let ((x ,v)) (- x (* 512 (ash x -8)))))
(defun rv-clamp9 (v) (declare (type s32 v)) (min 255 (max 0 (rv-ext9 v))))

(defun rv-cc-term (r k alpha s9)
  "input K, a cycle's result extended (EXT9, or SIGN9 when S9 is 1, the C input); its reads
   added to *RV-CC-RC* (ALPHA 0) or *RV-CC-RA*"
  (declare (type isa.rdp::rdp r) (type u8 k alpha s9))
  (let* ((v (rv-cc-in r k alpha))
         (res (and (= *rv-comb-res* 1)
                   (or (= k isa.rdp::+cc-combined+) (= k isa.rdp::+cc-combined-a+)))))
    (declare (type s32 v))
    (if (= alpha 1)
        (setq *rv-cc-ra* (logior *rv-cc-ra* *rv-reads*))
        (setq *rv-cc-rc* (logior *rv-cc-rc* *rv-reads*)))
    (cond ((not res) v) ((= s9 1) (rv-sign9 v)) (t (rv-ext9 v)))))

(defun rv-cc-cycle (r cm cycle)
  "one cycle of CM into *RV-CC-C*, *RV-CC-A* and their reads"
  (declare (type isa.rdp::rdp r) (type u64 cm) (type u8 cycle))
  (setq *rv-cc-rc* 0 *rv-cc-ra* 0)
  (let* ((a (rv-cc-term r (rv-cc-select cm cycle 0) 0 0)) (b (rv-cc-term r (rv-cc-select cm cycle 1) 0 0))
         (c (rv-cc-term r (rv-cc-select cm cycle 2) 0 1)) (d (rv-cc-term r (rv-cc-select cm cycle 3) 0 0))
         (aa (rv-cc-term r (rv-cc-select cm cycle 4) 1 0)) (ab (rv-cc-term r (rv-cc-select cm cycle 5) 1 0))
         (ac (rv-cc-term r (rv-cc-select cm cycle 6) 1 1)) (ad (rv-cc-term r (rv-cc-select cm cycle 7) 1 0)))
    (declare (type s32 a b c d aa ab ac ad))
    (setq *rv-cc-c* (ash (logand (+ (* (- a b) c) (* 256 d) 128) #x1FFFF) -8)
          *rv-cc-a* (logand (ash (+ (* (- aa ab) ac) (* 256 ad) 128) -8) #x1FF)))
  nil)

(defun rv-cc-run (r cm mode)
  "the combiner on *RV-IN* in MODE (+CC-BOTH+ ...): *RV-CC-C*, *RV-CC-A*, 9 bits, not clamped;
   *RV-CC-RC*, *RV-CC-RA* what they read"
  (declare (type isa.rdp::rdp r) (type u64 cm) (type u8 mode))
  (setq *rv-cc-mode* mode)
  (if (= mode +cc-second+)
      (setq *rv-comb* (aref *rv-in* +in-tx+) *rv-comb-a* (aref *rv-in* +in-ta+)
            *rv-comb-r* +reads-tx+ *rv-comb-ar* +reads-ta+ *rv-comb-res* 0)
      (setq *rv-comb* 0 *rv-comb-a* 0 *rv-comb-r* 0 *rv-comb-ar* 0 *rv-comb-res* 0))
  (when (or (= mode +cc-both+) (= mode +cc-first+))
    (rv-cc-cycle r cm 0)
    (setq *rv-comb* *rv-cc-c* *rv-comb-a* *rv-cc-a* *rv-comb-r* *rv-cc-rc* *rv-comb-ar* *rv-cc-ra* *rv-comb-res* 1))
  (unless (= mode +cc-first+)
    (rv-cc-cycle r cm 1))
  nil)

(defun rv-sample-in (s)
  "*RV-IN* sample S"
  (declare (type u8 s))
  (dotimes (i 8) (setf (aref *rv-in* i) (aref *rv-sample* (+ (* 8 s) i))))
  nil)

;;; ---- the units matched -------------------------------------------------------------------------
;;; The guest's channels on the samples in *RV-WANT-C* and *RV-WANT-A* (0..255); RV-MATCH
;;; finds the units' configurations: the first colour one (in their order) equal on every
;;; sample whose shade the pair allows, with an alpha one of its group equal on every sample
;;; (the first); else the colour ones of the least largest error, and of those the alpha one
;;; of the least largest error: *RV-M-COLOUR*, *RV-M-ALPHA*, *RV-M-EC*, *RV-M-EA*.

(declaim (type (simple-array u8 (42)) *rv-want-c* *rv-want-a*)
         (type u32 *rv-m-colour* *rv-m-alpha* *rv-m-ec* *rv-m-ea*)
         (type (simple-array u32 (18)) *rv-group-e* *rv-group-k*))
(defvar *rv-want-c* (make-array 42 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *rv-want-a* (make-array 42 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *rv-m-colour* 0) (defvar *rv-m-alpha* 0) (defvar *rv-m-ec* 0) (defvar *rv-m-ea* 0)
(defvar *rv-group-e* (make-array 18 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-group-k* (make-array 18 :element-type '(unsigned-byte 32) :initial-element 0))

(defun rv-want-hash (alpha group)
  (declare (type u8 alpha group))
  (let ((h 2166136261))
    (declare (type u32 h))
    (when (= alpha 1) (setq h (rv-hash-step h group)))
    (dotimes (s +rv-samples+)
      (setq h (rv-hash-step h (if (= alpha 1) (aref *rv-want-a* s) (aref *rv-want-c* s)))))
    h))

(defun rv-fields-error (alpha limit lsel rgbsel alsel asel shade iv ad rv ms sl zo)
  "the largest |unit - wanted| on the samples of the configuration with these fields (WITH-RV-CONFIG),
   stopping above LIMIT"
  (declare (type u8 alpha lsel rgbsel alsel asel shade iv ad rv ms sl zo) (type u32 limit))
  (let ((e 0))
    (declare (type u32 e))
    (dotimes (s +rv-samples+)
      (when (> e limit) (return))
      (setq e (max e (abs (- (rv-unit-at alpha s lsel rgbsel alsel asel shade iv ad rv ms sl zo)
                             (if (= alpha 1) (aref *rv-want-a* s) (aref *rv-want-c* s)))))))
    e))

(defun rv-config-error (ci alpha limit)
  "the largest |unit - wanted| of CI on the samples, stopping above LIMIT"
  (declare (type u32 ci limit) (type u8 alpha))
  (with-rv-config (ci alpha) (lsel rgbsel alsel asel shade iv ad rv ms sl zo)
    (rv-fields-error alpha limit lsel rgbsel alsel asel shade iv ad rv ms sl zo)))

(defun rv-keys-first (alpha h)
  "the first place of hash H in the keys, or their length"
  (declare (type u8 alpha) (type u32 h))
  (let ((lo 0) (hi (if (= alpha 1) +rv-alpha-configs+ +rv-colour-configs+)))
    (declare (type u32 lo hi))
    (loop while (< lo hi) do
      (let ((mid (ash (+ lo hi) -1)))
        (if (< (ash (if (= alpha 1) (aref *rv-alpha-keys* mid) (aref *rv-colour-keys* mid)) -16) h)
            (setq lo (+ mid 1))
            (setq hi mid))))
    lo))

(defmacro rv-key (alpha i) `(if (= ,alpha 1) (aref *rv-alpha-keys* ,i) (aref *rv-colour-keys* ,i)))

(defun rv-exact-alpha (group)
  "the first alpha configuration of GROUP equal to *RV-WANT-A*, or #xFFFFFFFF"
  (declare (type u8 group))
  (let* ((h (rv-want-hash 1 group)) (i (rv-keys-first 1 h)) (out #xFFFFFFFF))
    (declare (type u32 h i out))
    (loop while (and (= out #xFFFFFFFF) (< i +rv-alpha-configs+) (= (ash (rv-key 1 i) -16) h)) do
      (let ((ai (logand (rv-key 1 i) #xFFFF)))
        (when (and (= (rv-config-group ai 1) group) (= (rv-config-error ai 1 0) 0))
          (setq out ai)))
      (setq i (+ i 1)))
    out))

(defun rv-match (shades)
  "the units for *RV-WANT-C* and *RV-WANT-A*; SHADES the shade's forms allowed (bit 0 - 2)"
  (declare (type u8 shades))
  (let* ((h (rv-want-hash 0 0)) (i (rv-keys-first 0 h)) (found 0))
    (declare (type u32 h i))
    ;; exact: the keys of the same hash are in the configurations' order
    (loop while (and (= found 0) (< i +rv-colour-configs+) (= (ash (rv-key 0 i) -16) h)) do
      (let ((ci (logand (rv-key 0 i) #xFFFF)))
        (when (and (logbitp (floor ci (* 36 +rv-controls+)) shades) (= (rv-config-error ci 0 0) 0))
          (let ((ai (rv-exact-alpha (rv-config-group ci 0))))
            (unless (= ai #xFFFFFFFF)
              (setq found 1 *rv-m-colour* ci *rv-m-alpha* ai *rv-m-ec* 0 *rv-m-ea* 0)))))
      (setq i (+ i 1)))
    (when (= found 0)
      ;; the least error: the colour unit's least, then of those of that error (the last in
      ;; their order first) the alpha unit's least in their group (the first)
      (let ((best 1000))
        (declare (type u32 best))
        (do-rv-colour-configs (ci nil) (lsel rgbsel alsel asel shade iv ad rv ms sl zo)
          (when (logbitp shade shades)
            (setq best (min best (rv-fields-error 0 best lsel rgbsel alsel asel shade iv ad rv ms sl zo)))))
        (dotimes (g 18) (setf (aref *rv-group-e* g) #xFFFFFFFF))
        (let ((pick-e #xFFFFFFFF))
          (declare (type u32 pick-e))
          (do-rv-colour-configs (ci t) (lsel rgbsel alsel asel shade iv ad rv ms sl zo)
            (when (and (logbitp shade shades)
                       (= (rv-fields-error 0 best lsel rgbsel alsel asel shade iv ad rv ms sl zo) best))
              (let ((g (rv-config-group ci 0)))
                (when (= (aref *rv-group-e* g) #xFFFFFFFF)
                  ;; the group's best alpha configuration, the first of the least error
                  (let ((ge #xFFFFFFFF) (gk 0))
                    (declare (type u32 ge gk))
                    (dotimes (k +rv-controls+)
                      (let ((e (rv-config-error (+ (* g +rv-controls+) k) 1 ge)))
                        (when (< e ge) (setq ge e gk (+ (* g +rv-controls+) k)))))
                    (setf (aref *rv-group-e* g) ge (aref *rv-group-k* g) gk)))
                (when (< (aref *rv-group-e* g) pick-e)
                  (setq pick-e (aref *rv-group-e* g) *rv-m-colour* ci *rv-m-alpha* (aref *rv-group-k* g))))))
          (setq *rv-m-ec* best *rv-m-ea* pick-e)))))
  nil)

;;; ---- the combiner's plan ---------------------------------------------------------------------------
;;; Tried in order, the first exact one taken, else the least error:
;;;   direct   the guest's channels on the units, the constants in color0 / color1
;;;   bake     no shade in either channel: the whole combiner run on each texel (the texture
;;;            becomes its result) or, without texels, a constant in color1
;;;   bake0    two cycles, the first without shade, the second without texels: the first
;;;            run on each texel, the second on the units with COMBINED the texel
;;;   shaded   (a bake) the rest at shade 255 baked, the units multiplying it by the shade
;;; The alpha target: the alpha unit computes the combiner's alpha, or (+TARGET-SHADE+) the
;;; shade alpha, which the blender reads as its A. Kept in a cache of 64 plans, by the combine
;;; word, the cycle type, the target, the shades allowed and the values held as numbers.

(defconstant +plan-direct+ 0) (defconstant +plan-bake+ 1) (defconstant +plan-bake0+ 2) (defconstant +plan-refused+ 3)
(defconstant +plan-copy+ 4)
;; what a bake runs on each texel: the combiner (clamped), its first cycle (held to 0..255),
;; the combiner at shade 255
(defconstant +bake-none+ 0) (defconstant +bake-all+ 1) (defconstant +bake-first+ 2) (defconstant +bake-shaded+ 3)
(defconstant +target-combined+ 0) (defconstant +target-shade+ 1)

;; a plan: kind, why, colour config, alpha config, placement, error colour, error alpha, bake,
;; flags (bit 0 the units read the texel, bit 1 the bake reads it)
(defconstant +p-kind+ 0) (defconstant +p-why+ 1) (defconstant +p-colour+ 2) (defconstant +p-alpha+ 3)
(defconstant +p-placement+ 4) (defconstant +p-ec+ 5) (defconstant +p-ea+ 6) (defconstant +p-bake+ 7)
(defconstant +p-flags+ 8) (defconstant +p-words+ 9)

(declaim (type (simple-array u32 (9)) *rv-plan* *rv-try*)
         (type (simple-array u64 (128)) *rv-plan-keys*) (type (simple-array u32 (576)) *rv-plans*)
         (type (simple-array u8 (64)) *rv-plan-set*) (type u8 *rv-shades*))
(defvar *rv-plan* (make-array 9 :element-type '(unsigned-byte 32) :initial-element 0) "the plan")
(defvar *rv-try* (make-array 9 :element-type '(unsigned-byte 32) :initial-element 0) "a candidate")
(defvar *rv-plan-keys* (make-array 128 :element-type '(unsigned-byte 64) :initial-element 0))
(defvar *rv-plans* (make-array 576 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-plan-set* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *rv-shades* 7 "the shade's forms allowed (bit 0 only when the fog unit reads the shade alpha)")
(declaim (type u8 *rv-bake-target* *rv-want-rc* *rv-want-ra*))
(defvar *rv-bake-target* 0 "the alpha target of the plan being drawn")
(defvar *rv-want-rc* 0 "what the guest's colour read (RV-WANT)") (defvar *rv-want-ra* 0)

(defun rv-plan-error (p) (declare (type (simple-array u32 (9)) p)) (max (aref p +p-ec+) (aref p +p-ea+)))

(defun rv-try-to-plan (new-wins)
  "the candidate taken when its error is less (NEW-WINS 1: or equal)"
  (declare (type u8 new-wins))
  (when (or (= (aref *rv-plan* +p-kind+) +plan-refused+)
            (< (rv-plan-error *rv-try*) (rv-plan-error *rv-plan*))
            (and (= new-wins 1) (= (rv-plan-error *rv-try*) (rv-plan-error *rv-plan*))))
    (dotimes (i +p-words+) (setf (aref *rv-plan* i) (aref *rv-try* i))))
  nil)

(defun rv-try (kind placement bake flags)
  "*RV-TRY* from RV-MATCH's answer"
  (declare (type u8 kind placement bake flags))
  (rv-match *rv-shades*)
  (setf (aref *rv-try* +p-kind+) kind (aref *rv-try* +p-why+) 0 (aref *rv-try* +p-colour+) *rv-m-colour*
        (aref *rv-try* +p-alpha+) *rv-m-alpha* (aref *rv-try* +p-placement+) placement
        (aref *rv-try* +p-ec+) *rv-m-ec* (aref *rv-try* +p-ea+) *rv-m-ea* (aref *rv-try* +p-bake+) bake
        (aref *rv-try* +p-flags+) flags)
  nil)

(defun rv-want (r cm two target)
  "the guest's clamped channels on the samples (the alpha the shade's with TARGET shade) ->
   what they read"
  (declare (type isa.rdp::rdp r) (type u64 cm) (type u8 two target))
  (let ((reads 0))
    (declare (type u8 reads))
    (dotimes (s +rv-samples+)
      (rv-sample-in s)
      (rv-cc-run r cm (if (= two 1) +cc-both+ +cc-one+))
      (setf (aref *rv-want-c* s) (rv-clamp9 *rv-cc-c*)
            (aref *rv-want-a* s) (if (= target +target-shade+) (aref *rv-in* +in-sa+) (rv-clamp9 *rv-cc-a*)))
      (setq *rv-want-rc* *rv-cc-rc* *rv-want-ra* (if (= target +target-shade+) +reads-sa+ *rv-cc-ra*)
            reads (logior *rv-want-rc* *rv-want-ra*)))
    reads))

(defun rv-want-inputs (colour alpha)
  "the samples' inputs COLOUR and ALPHA (+IN-...) as the wanted channels"
  (declare (type u8 colour alpha))
  (dotimes (s +rv-samples+)
    (setf (aref *rv-want-c* s) (aref *rv-sample* (+ (* 8 s) colour))
          (aref *rv-want-a* s) (aref *rv-sample* (+ (* 8 s) alpha))))
  nil)

(defun rv-shaded (r cm two target)
  "the shaded bake: the guest's channels as (the rest at shade 255) times the shade; its error
   measured against the guest (*RV-TRY*)"
  (declare (type isa.rdp::rdp r) (type u64 cm) (type u8 two target))
  (let* ((reads (rv-want r cm two target))
         (sh (logbitp 2 *rv-want-rc*)) (sa (and (= target +target-combined+) (logbitp 3 *rv-want-ra*))) (ec 0) (ea 0))
    (declare (type u32 ec ea))
    ;; the units: the texel times the shade (or the texel), the alpha the same, or the shade's
    (dotimes (s +rv-samples+)
      (let* ((o (* 8 s)) (tx (aref *rv-sample* o)) (ta (aref *rv-sample* (+ o 1)))
             (shv (aref *rv-sample* (+ o 2))) (sav (aref *rv-sample* (+ o 3))))
        (setf (aref *rv-want-c* s) (if sh (ash (* tx (+ shv 1)) -8) tx)
              (aref *rv-want-a* s) (cond ((= target +target-shade+) sav) (sa (ash (* ta (+ sav 1)) -8)) (t ta)))))
    (rv-try +plan-bake+ 0 +bake-shaded+ (if (= (logand reads 3) 0) 1 3))
    (when (= (aref *rv-try* +p-ec+) 1000) (return-from rv-shaded nil))
    ;; the whole: the guest against the baked rest (at shade 255) times the shade
    (dotimes (s +rv-samples+)
      (rv-sample-in s)
      (rv-cc-run r cm (if (= two 1) +cc-both+ +cc-one+))
      (let ((gc (rv-clamp9 *rv-cc-c*)) (ga (rv-clamp9 *rv-cc-a*)) (shv (aref *rv-in* +in-sh+)) (sav (aref *rv-in* +in-sa+)))
        (setf (aref *rv-in* +in-sh+) 255 (aref *rv-in* +in-sa+) 255)
        (rv-cc-run r cm (if (= two 1) +cc-both+ +cc-one+))
        (let ((tc (rv-clamp9 *rv-cc-c*)) (tA (rv-clamp9 *rv-cc-a*)))
          (setq ec (max ec (abs (- gc (if sh (ash (* tc (+ shv 1)) -8) tc)))))
          (when (= target +target-combined+)
            (setq ea (max ea (abs (- ga (if sa (ash (* tA (+ sav 1)) -8) tA)))))))))
    (setf (aref *rv-try* +p-ec+) ec (aref *rv-try* +p-ea+) ea)
    (rv-try-to-plan 0)
    nil))

(defun rv-cc-search (r cm two target)
  "*RV-PLAN* searched"
  (declare (type isa.rdp::rdp r) (type u64 cm) (type u8 two target))
  (setf (aref *rv-plan* +p-kind+) +plan-refused+ (aref *rv-plan* +p-why+) 0)
  (let ((n (if (= (rv-alpha-names cm two) 0) 2 4)))
    (block search
      (loop for p from 0 below 4 do
        (when (or (= n 4) (= (logand p 1) 0))
          (setq *rv-placement* p *rv-why* 0)
          (let ((reads (rv-want r cm two target)))
            (unless (= *rv-why* 0)
              (setf (aref *rv-plan* +p-kind+) +plan-refused+ (aref *rv-plan* +p-why+) *rv-why*)
              (return-from search))
            (rv-try +plan-direct+ p +bake-none+ (if (= (logand reads 3) 0) 0 1))
            (rv-try-to-plan 0)
            (when (= (rv-plan-error *rv-plan*) 0) (return-from search)))))
      ;; no shade at all: baked
      (setq *rv-placement* 0)
      (let ((reads (rv-want r cm two target)) (shade-alpha (= target +target-shade+)))
        (when (= (logand reads 12) 0)
          (if (/= (logand reads 3) 0)
              (progn (rv-want-inputs +in-tx+ (if shade-alpha +in-sa+ +in-ta+))
                     (rv-try +plan-bake+ 0 +bake-all+ 3))
              (progn (rv-want-inputs +in-k1+ (if shade-alpha +in-sa+ +in-k1a+))
                     (rv-try +plan-bake+ 0 +bake-all+ 0)))
          (rv-try-to-plan 1)
          (return-from search))
        ;; two cycles: the first without shade, the second without texels
        (when (= two 1)
          (let ((first-reads 0) (second-reads 0))
            (declare (type u8 first-reads second-reads))
            (dotimes (s +rv-samples+)
              (rv-sample-in s)
              (rv-cc-run r cm +cc-first+)
              (setq first-reads (logior *rv-cc-rc* *rv-cc-ra*))
              (rv-cc-run r cm +cc-second+)
              (setq second-reads (logior *rv-cc-rc* *rv-cc-ra*))
              (setf (aref *rv-want-c* s) (rv-clamp9 *rv-cc-c*)
                    (aref *rv-want-a* s) (if shade-alpha (aref *rv-in* +in-sa+) (rv-clamp9 *rv-cc-a*))))
            (when (and (= (logand first-reads 12) 0) (= (logand second-reads +reads-texel+) 0))
              (rv-try +plan-bake0+ 0 +bake-first+ (logior 2 (if (/= (logand second-reads 3) 0) 1 0)))
              (rv-try-to-plan 1)))))
      ;; the shade a factor of the rest
      (when (and (/= (aref *rv-plan* +p-kind+) +plan-refused+) (> (rv-plan-error *rv-plan*) 2))
        (rv-shaded r cm two target))))
  nil)

(defun rv-cc-plan (r target)
  "*RV-PLAN*: the combiner's plan for the primitive in R's context, from the cache or searched"
  (declare (type isa.rdp::rdp r) (type u8 target))
  (let* ((cm (isa.rdp::rdp-combine r)) (two (if (= (isa.rdp::other-bits r 53 52) isa.rdp::+cycle-2+) 1 0))
         (alphas (rv-alpha-names cm two)) (kv (isa.rdp::rdp-convert r))
         (key (logior two (ash target 1) (ash *rv-shades* 2) (ash (logand (aref kv 4) #x1FF) 8)
                      (ash (logand (aref kv 5) #x1FF) 17)
                      (if (> alphas 2)
                          (logior (ash 1 26) (ash (ldb (byte 8 0) (isa.rdp::rdp-prim r)) 27)
                                  (ash (ldb (byte 8 0) (isa.rdp::rdp-env r)) 35) (ash (isa.rdp::rdp-prim-lod-frac r) 43))
                          0)))
         (slot (logand (logxor cm (ash cm -23) (ash cm -47) (* key 31)) 63)))
    (declare (type u64 key))
    (if (and (= (aref *rv-plan-set* slot) 1) (= (aref *rv-plan-keys* (* 2 slot)) cm)
             (= (aref *rv-plan-keys* (+ (* 2 slot) 1)) key))
        (dotimes (i +p-words+) (setf (aref *rv-plan* i) (aref *rv-plans* (+ (* +p-words+ slot) i))))
        (progn
          (rv-cc-search r cm two target)
          (setf (aref *rv-plan-set* slot) 1 (aref *rv-plan-keys* (* 2 slot)) cm (aref *rv-plan-keys* (+ (* 2 slot) 1)) key)
          (dotimes (i +p-words+) (setf (aref *rv-plans* (+ (* +p-words+ slot) i)) (aref *rv-plan* i)))))
    nil))

;;; ---- the blender -------------------------------------------------------------------------------------
;;; The RDP's blender ([AETHER64], src/isa/rdp/pixel.lisp SHADE-PIXEL's tail: BLEND-CYCLE on a
;;; scratch RDP with the primitive's modes) on one channel of a non-antialiased pixel of full
;;; coverage: P the combiner's colour, PA its alpha, SA the shade alpha, M the stored pixel's
;;; five bits. The Voodoo's side is the reference's own VD-FOG and VD-BLEND ([SST1] 5.17,
;;; 5.18), on *VD-REF*'s registers for the search (put back after). The search: the fog unit
;;; off, or on with the iterated alpha as its factor and the fog colour; alphaMode's blend
;;; off, or on with every source and destination factor that does not read the auxiliary
;;; buffer (it holds depth); the source alpha the combiner's or the shade's. Each on the
;;; samples, in five-bit steps as stored; the first exact one, else the least largest error.
;;; Kept in a cache of 32, by the modes it reads.

(declaim (type isa.rdp::rdp *rv-brdp*) (type (simple-array u8 (5)) *rv-blend-p* *rv-blend-a*)
         (type (simple-array u8 (4)) *rv-blend-m*) (type (simple-array u8 (7)) *rv-blend-sf* *rv-blend-df*)
         (type (simple-array u64 (64)) *rv-blend-keys*) (type (simple-array u8 (32)) *rv-blend-set*)
         (type (simple-array u32 (160)) *rv-blends*) (type (simple-array u8 (500)) *rv-blend-want*)
         (type u8 *rv-b-fog* *rv-b-sf* *rv-b-df* *rv-b-alpha*) (type u32 *rv-b-error*))
(defvar *rv-brdp* (isa.rdp::make-rdp))
(defvar *rv-blend-p* (make-array 5 :element-type '(unsigned-byte 8) :initial-contents '(0 40 100 170 255)))
(defvar *rv-blend-a* (make-array 5 :element-type '(unsigned-byte 8) :initial-contents '(0 50 128 200 255)))
(defvar *rv-blend-m* (make-array 4 :element-type '(unsigned-byte 8) :initial-contents '(0 9 20 31)))
(defvar *rv-blend-sf* (make-array 7 :element-type '(unsigned-byte 8) :initial-contents '(1 5 4 0 2 6 15)))
(defvar *rv-blend-df* (make-array 7 :element-type '(unsigned-byte 8) :initial-contents '(5 1 4 0 2 6 15)))
(defvar *rv-blend-keys* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defvar *rv-blend-set* (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *rv-blends* (make-array 160 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-blend-want* (make-array 500 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *rv-b-fog* 0 "the plan: the fog unit on") (defvar *rv-b-sf* 0) (defvar *rv-b-df* 0)
(defvar *rv-b-alpha* 0 "the source alpha: +target-combined+ or +target-shade+")
(defvar *rv-b-error* 0)
(defconstant +no-blend+ 255)

(defun rv-guest-blend (p pa sa m5)
  "the RDP's blender on the scratch RDP: one channel, five bits as stored without dither"
  (declare (type u8 p pa sa m5))
  (let* ((s *rv-brdp*) (px (isa.rdp::rdp-px s)) (bl (isa.rdp::px-bl px)) (bm (isa.rdp::px-blm px))
         (two (= (isa.rdp::px-cycle px) isa.rdp::+cycle-2+)) (last (if two 1 0)) (k (* 4 last)) (out 0))
    (declare (type s32 out))
    (isa.rdp::set-colour bl 0 p p p pa)
    (isa.rdp::set-colour bl (* 4 isa.rdp::+bl-mem+) (ash m5 3) (ash m5 3) (ash m5 3) #xE0)
    (setf (isa.rdp::px-shade-a px) sa (isa.rdp::px-zsa px) 0 (isa.rdp::px-zsb px) 0)
    (when two
      (isa.rdp::blend-cycle s 0 0 (* 4 isa.rdp::+bl-blended+))
      (setf (aref bl (+ (* 4 isa.rdp::+bl-blended+) 3)) (aref bl 3)))
    (if (or (= (isa.rdp::px-force-blend px) 0) (and (= (isa.rdp::px-partial-reject px) 1) (>= (aref bl 3) #xFF)))
        (setq out (aref bl (isa.rdp::blend-source bm k 0 last)))
        (progn (isa.rdp::blend-cycle s last 0 (* 4 isa.rdp::+bl-out+))
               (setq out (aref bl (* 4 isa.rdp::+bl-out+)))))
    (ash (logand out #xFF) -3)))

(defun rv-host-blend (fog blend alpha p pa sa m5)
  "the Voodoo's fog and blend on *VD-REF*'s registers: one channel, five bits"
  (declare (type u8 fog blend alpha p pa sa m5))
  (let* ((v *vd-ref*) (a (if (= alpha +target-shade+) sa pa))
         (colour (vd-argb a p p p))
         (fogged (if (= fog 1) (vd-fog v colour 0 0 sa) colour))
         (dst (vd-expand565 (logior (ash m5 11) (ash (logior (ash m5 1) (ash m5 -4)) 5) m5)))
         (out (if (= blend 1) (vd-blend v fogged colour dst #xFF) fogged)))
    (ash (vd-ch out 2) -3)))

(defun rv-blend-search (r)
  (let ((s *rv-brdp*) (v *vd-ref*) (fogc (isa.rdp::rdp-fog r)) (best-e #xFFFFFFFF) (n 0))
    (declare (type u32 best-e n))
    (setf (isa.rdp::rdp-other-modes s) (isa.rdp::rdp-other-modes r) (isa.rdp::rdp-blend s) (isa.rdp::rdp-blend r)
          (isa.rdp::rdp-fog s) fogc (isa.rdp::rdp-combine s) #xFFFFFFFFFFFFFF (isa.rdp::rdp-ci-size s) isa.rdp::+siz-16+)
    (isa.rdp::px-init s 0 0)
    (dotimes (i 500)
      (setf (aref *rv-blend-want* i)
            (rv-guest-blend (aref *rv-blend-p* (floor i 100)) (aref *rv-blend-a* (mod (floor i 20) 5))
                            (aref *rv-blend-a* (mod (floor i 4) 5)) (aref *rv-blend-m* (mod i 4)))))
    (let ((fog-mode (vd-r v "fogMode")) (fog-colour (vd-r v "fogColor")) (fbz (vd-r v "fbzMode"))
          (am (vd-r v "alphaMode")))
      (setf (vd-r v "fogColor") (logior (ash (ldb (byte 8 24) fogc) 16) (ash (ldb (byte 8 16) fogc) 8) (ldb (byte 8 8) fogc))
            (vd-r v "fbzMode") 0)
      (block search
        (dotimes (alpha 2)
          (dotimes (fog 2)
            (setf (vd-r v "fogMode") (if (= fog 1) (logior (vd-set-field fogMode enable 0 1) (vd-set-field fogMode fogalpha 0 1)) 0))
            (dotimes (b 50)
              (when (> b 0)
                (setf (vd-r v "alphaMode") (logior (vd-set-field alphaMode alpha-blend 0 1)
                                                   (vd-set-field alphaMode src-rgb 0 (aref *rv-blend-sf* (floor (- b 1) 7)))
                                                   (vd-set-field alphaMode dst-rgb 0 (aref *rv-blend-df* (mod (- b 1) 7))))))
              (let ((e 0))
                (declare (type u32 e))
                (setq n 0)
                (loop while (and (< n 500) (<= e best-e)) do
                  (setq e (max e (abs (- (aref *rv-blend-want* n)
                                         (rv-host-blend fog (if (> b 0) 1 0) alpha (aref *rv-blend-p* (floor n 100))
                                                        (aref *rv-blend-a* (mod (floor n 20) 5))
                                                        (aref *rv-blend-a* (mod (floor n 4) 5)) (aref *rv-blend-m* (mod n 4))))))
                        n (+ n 1)))
                (when (< e best-e)
                  (setq best-e e *rv-b-fog* fog *rv-b-alpha* alpha
                        *rv-b-sf* (if (> b 0) (aref *rv-blend-sf* (floor (- b 1) 7)) +no-blend+)
                        *rv-b-df* (if (> b 0) (aref *rv-blend-df* (mod (- b 1) 7)) +no-blend+))
                  (when (= e 0) (return-from search))))))))
      (setf (vd-r v "fogMode") fog-mode (vd-r v "fogColor") fog-colour (vd-r v "fbzMode") fbz (vd-r v "alphaMode") am))
    (setq *rv-b-error* best-e)
    nil))

(defun rv-blend-plan (r)
  "the blender's plan for the primitive in R's context: *RV-B-...*"
  (declare (type isa.rdp::rdp r))
  (let* ((om (isa.rdp::rdp-other-modes r))
         (k0 (logior (ldb (byte 16 16) om) (ash (ldb (byte 1 14) om) 16) (ash (ldb (byte 2 52) om) 17) (ash (ldb (byte 1 0) om) 19)))
         (k1 (logior (isa.rdp::rdp-blend r) (ash (isa.rdp::rdp-fog r) 32)))
         (slot (logand (logxor k0 (ash k0 -5) (ash k0 -11) k1 (ash k1 -7) (ash k1 -33) (ash k1 -45)) 31)))
    (declare (type u64 k0 k1))
    (if (and (= (aref *rv-blend-set* slot) 1) (= (aref *rv-blend-keys* (* 2 slot)) k0)
             (= (aref *rv-blend-keys* (+ (* 2 slot) 1)) k1))
        (let ((o (* 5 slot)))
          (setq *rv-b-fog* (aref *rv-blends* o) *rv-b-sf* (aref *rv-blends* (+ o 1)) *rv-b-df* (aref *rv-blends* (+ o 2))
                *rv-b-alpha* (aref *rv-blends* (+ o 3)) *rv-b-error* (aref *rv-blends* (+ o 4))))
        (let ((o (* 5 slot)))
          (rv-blend-search r)
          (setf (aref *rv-blend-set* slot) 1 (aref *rv-blend-keys* (* 2 slot)) k0 (aref *rv-blend-keys* (+ (* 2 slot) 1)) k1
                (aref *rv-blends* o) *rv-b-fog* (aref *rv-blends* (+ o 1)) *rv-b-sf* (aref *rv-blends* (+ o 2)) *rv-b-df*
                (aref *rv-blends* (+ o 3)) *rv-b-alpha* (aref *rv-blends* (+ o 4)) *rv-b-error*)))
    nil))

;;; ---- textures --------------------------------------------------------------------------------------
;;; A tile as a Voodoo texture of W x H texels (powers of two, up to 256, aspect up to 8:1:
;;; [SST1] 5.51), texel (u, v) the RDP's texel of the coordinates u, v (relative to SL, TL) as
;;; its texture unit (src/isa/rdp/tmem.lisp TEX-PIPELINE, point sampled) addresses them:
;;;
;;;   clamped   (the tile's clamp bit, or mask 0): u held to 0..(SH - SL); W the power of two
;;;             at or above that, the texels past it the last one's, the Voodoo clamping at
;;;             W - 1: the RDP's clamp, exact for whole-texel SL, SH
;;;   wrapped   u masked (mirrored) to the tile's mask: W the period, 2^mask (2^(mask + 1)
;;;             mirrored), the Voodoo wrapping at W: exact
;;;   copy      copy mode masks without clamping: W the period, or with mask 0 the power of two
;;;             that holds the rectangle's coordinates
;;;
;;; A dimension below an eighth of the other is repeated up to it (its texels are periodic or
;;; clamped, so nothing changes). The texels come from FETCH-POINT (through the palette when
;;; there is one), then, when the combiner is baked, from the bake on each. The format is the
;;; first of A8, I8, AI44, RGB565, ARGB1555, AI88, ARGB4444 whose decode (VD-TEXEL-DECODE,
;;; [SST1] 5.50's table) gives every texel back; failing all, the 16-bit one of the least
;;; largest error (counted: +texel-precision+). Cached: by the TMEM generation (loads bump it),
;;; the tile's parameters and the bake (*RV-TEX-KEY*, compared word by word), then by the
;;; texels themselves (a 64-bit FNV-1a hash of the encoded words, their size and format).

(defconstant +tex-entries+ 64)
(defconstant +tex-key-words+ 32)
;; an entry: base w h format lod aspect wider clamp-s clamp-t off-s off-t (and, in the cache
;; of uploads, the hash's two halves)
(defconstant +e-base+ 0) (defconstant +e-w+ 1) (defconstant +e-h+ 2) (defconstant +e-format+ 3) (defconstant +e-lod+ 4)
(defconstant +e-aspect+ 5) (defconstant +e-wider+ 6) (defconstant +e-clamp-s+ 7) (defconstant +e-clamp-t+ 8)
(defconstant +e-off-s+ 9) (defconstant +e-off-t+ 10) (defconstant +e-words+ 11)

(declaim (type (simple-array u32 (2048)) *rv-tex-keys*) (type (simple-array u32 (32)) *rv-tex-key*)
         (type (simple-array u32 (704)) *rv-tex-entry* *rv-up-entry*) (type (simple-array u64 (64)) *rv-up-hash*)
         (type (simple-array u8 (64)) *rv-tex-set* *rv-up-set*) (type (simple-array u32 (11)) *rv-tex*)
         (type u32 *rv-tex-gen* *rv-tex-next* *rv-tex-round* *rv-up-round*)
         (type (simple-array u32 (65536)) *rv-texel-buf*) (type (simple-array u16 (65536)) *rv-texel-words*)
         (type (simple-array s32 (12)) *rv-axis*))
(defvar *rv-tex-keys* (make-array 2048 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-tex-key* (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-tex-entry* (make-array 704 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-tex-set* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *rv-up-entry* (make-array 704 :element-type '(unsigned-byte 32) :initial-element 0))
(defvar *rv-up-hash* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defvar *rv-up-set* (make-array 64 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *rv-tex* (make-array 11 :element-type '(unsigned-byte 32) :initial-element 0) "the texture drawn with")
(defvar *rv-tex-gen* 0 "bumped by every TMEM load")
(defvar *rv-tex-next* 0 "the next free byte of TMU0's memory")
(defvar *rv-tex-round* 0 "the next entry of the cache to replace")
(defvar *rv-up-round* 0)
(defvar *rv-texel-buf* (make-array 65536 :element-type '(unsigned-byte 32) :initial-element 0)
  "the texels, R G B A from the low byte")
(defvar *rv-texel-words* (make-array 65536 :element-type '(unsigned-byte 16) :initial-element 0))
(defvar *rv-axis* (make-array 12 :element-type '(signed-byte 32) :initial-element 0)
  "per axis (S, T): size clamp mask mirror ext off")

(defun rv-tex-reset ()
  (dotimes (i 64) (setf (aref *rv-tex-set* i) 0 (aref *rv-up-set* i) 0))
  (setq *rv-tex-next* 0 *rv-tex-round* 0 *rv-up-round* 0)
  nil)

(defun rv-pow2 (n) (declare (type s32 n)) (let ((w 1)) (declare (type s32 w)) (loop while (< w n) do (setq w (* w 2))) w))
(defun rv-log2 (n) (declare (type s32 n)) (- (integer-length n) 1))

(defun rv-axis (r tile ta copy wfirst wcount)
  "*RV-AXIS* of the S (TA 0) or T axis of TILE -> 0, or a reason: the Voodoo's texel U is the
   RDP's U + OFF (relative to SL). WCOUNT > 0: the texels the primitive reaches are WFIRST and
   the WCOUNT after it (no perspective): a clamped axis wider than 256 texels, or copy mode's
   unmasked one, holds those only"
  (declare (type isa.rdp::rdp r) (type u8 tile ta copy) (type s32 wfirst wcount))
  (let* ((mask (if (= ta 1) (aref (isa.rdp::rdp-t-mask-t r) tile) (aref (isa.rdp::rdp-t-mask-s r) tile)))
         (mirror (if (= ta 1) (aref (isa.rdp::rdp-t-mirror-t r) tile) (aref (isa.rdp::rdp-t-mirror-s r) tile)))
         (clamp (and (= copy 0) (or (= 1 (if (= ta 1) (aref (isa.rdp::rdp-t-clamp-t r) tile) (aref (isa.rdp::rdp-t-clamp-s r) tile)))
                                    (= mask 0))))
         (lo (if (= ta 1) (aref (isa.rdp::rdp-t-tl r) tile) (aref (isa.rdp::rdp-t-sl r) tile)))
         (hi (if (= ta 1) (aref (isa.rdp::rdp-t-th r) tile) (aref (isa.rdp::rdp-t-sh r) tile)))
         (ext (max 0 (- (ash hi -2) (ash lo -2))))
         (off 0) (size 0) (o (* 6 ta)))
    (declare (type s32 ext off size))
    (cond ((and clamp (or (<= ext 255) (= wcount 0))) (setq size (rv-pow2 (+ ext 1))))
          (clamp
           ;; the part of 0..EXT the primitive reaches
           (let ((a (min (max wfirst 0) ext)) (b (min (max (+ wfirst wcount -1) 0) ext)))
             (setq off a size (rv-pow2 (+ (- b a) 1)))))
          ((> mask 0) (setq size (ash 1 (+ (min mask 10) (if (= mirror 1) 1 0)))))
          ((> wcount 0) (setq off wfirst size (rv-pow2 wcount)))
          (t (setq size 512)))
    (setf (aref *rv-axis* o) size (aref *rv-axis* (+ o 1)) (if clamp 1 0) (aref *rv-axis* (+ o 2)) mask
          (aref *rv-axis* (+ o 3)) mirror (aref *rv-axis* (+ o 4)) ext (aref *rv-axis* (+ o 5)) off)
    (if (> size 256) +rv-r-wide+ 0)))

(defun rv-coord (ta u)
  "the RDP's texel coordinate for the Voodoo's U on the S (TA 0) or T axis"
  (declare (type u8 ta) (type s32 u))
  (let* ((o (* 6 ta)) (u (+ u (aref *rv-axis* (+ o 5))))
         (x (if (= (aref *rv-axis* (+ o 1)) 1) (min (max u 0) (aref *rv-axis* (+ o 4))) u)) (d 0))
    (declare (type s32 x d))
    (isa.rdp::mask-coord x d (aref *rv-axis* (+ o 2)) (aref *rv-axis* (+ o 3)) nil)))

(defun rv-texel (r tile u v)
  "the RDP's texel at its coordinates U, V of TILE: R G B A from the low byte"
  (declare (type isa.rdp::rdp r) (type u8 tile) (type s32 u v))
  (isa.rdp::fetch-point r tile u v (isa.rdp::other-bit r 47) 0)
  (let ((tp (isa.rdp::px-tp (isa.rdp::rdp-px r))))
    (logior (logand (aref tp 0) #xFF) (ash (logand (aref tp 1) #xFF) 8) (ash (logand (aref tp 2) #xFF) 16)
            (ash (logand (aref tp 3) #xFF) 24))))

(defun rv-encode (format c)
  "texel C in a Voodoo FORMAT ([SST1] 5.50)"
  (declare (type u8 format) (type u32 c))
  (let ((r (ldb (byte 8 0) c)) (g (ldb (byte 8 8) c)) (b (ldb (byte 8 16) c)) (a (ldb (byte 8 24) c)))
    (case format
      (2 a) (3 r) (4 (logior (ash (ash a -4) 4) (ash r -4)))
      (10 (logior (ash (ash r -3) 11) (ash (ash g -2) 5) (ash b -3)))
      (11 (logior (if (>= a 128) #x8000 0) (ash (ash r -3) 10) (ash (ash g -3) 5) (ash b -3)))
      (12 (logior (ash (ash a -4) 12) (ash (ash r -4) 8) (ash (ash g -4) 4) (ash b -4)))
      (t (logior (ash a 8) r)))))

(defun rv-decode-error (format c)
  (declare (type u8 format) (type u32 c))
  (let ((d (vd-texel-decode *vd-ref* format (rv-encode format c))))
    (max (abs (- (vd-ch d 2) (ldb (byte 8 0) c))) (abs (- (vd-ch d 1) (ldb (byte 8 8) c)))
         (abs (- (vd-ch d 0) (ldb (byte 8 16) c))) (abs (- (vd-ch d 3) (ldb (byte 8 24) c))))))

(declaim (type (simple-array u8 (7)) *rv-formats*))
(defvar *rv-formats* (make-array 7 :element-type '(unsigned-byte 8) :initial-contents '(2 3 4 10 11 13 12)))

(defun rv-choose-format (n)
  "the format for the N texels of *RV-TEXEL-BUF*; +texel-precision+ counted when none is exact"
  (declare (type u32 n))
  (let ((best 0) (best-e #xFFFFFFFF))
    (declare (type u32 best-e))
    (dotimes (j 7)
      (let ((f (aref *rv-formats* j)) (e 0) (i 0))
        (declare (type u32 e i))
        (loop while (and (< i n) (< e best-e)) do
          (setq e (max e (rv-decode-error f (aref *rv-texel-buf* i))) i (+ i 1)))
        (when (= e 0) (return-from rv-choose-format f))
        (when (and (>= f 10) (< e best-e)) (setq best f best-e e))))
    (rv-count +rv-a-texel-precision+)
    best))

(defun rv-slot-in (r i)
  "*RV-IN*'s K0 K0A K1 K1A for channel I (0 red ... 3 alpha) under *RV-PLACEMENT*"
  (declare (type isa.rdp::rdp r) (type u8 i))
  (let ((sh (- 24 (* 8 (min i 2)))) (k1 (logbitp 1 *rv-placement*)))
    (setf (aref *rv-in* +in-k0+) (ldb (byte 8 sh) (if k1 (isa.rdp::rdp-env r) (isa.rdp::rdp-prim r)))
          (aref *rv-in* +in-k1+) (ldb (byte 8 sh) (if k1 (isa.rdp::rdp-prim r) (isa.rdp::rdp-env r)))
          (aref *rv-in* +in-k0a+) 0 (aref *rv-in* +in-k1a+) 0)
    ;; the placed alpha constants
    (dotimes (j (min *rv-alpha-count* 2))
      (let ((name (aref *rv-alpha-names* j))
            (to (if (= (logxor j (logand *rv-placement* 1)) 0) +in-k0a+ +in-k1a+)))
        (setf (aref *rv-in* to) (case name
                                  (0 (ldb (byte 8 0) (isa.rdp::rdp-prim r)))
                                  (1 (ldb (byte 8 0) (isa.rdp::rdp-env r)))
                                  (t (isa.rdp::rdp-prim-lod-frac r))))))
    nil))

(defun rv-bake-texel (r c)
  "*RV-PLAN*'s bake on texel C, channel by channel, the constants as its placement places them"
  (declare (type isa.rdp::rdp r) (type u32 c))
  (let* ((cm (isa.rdp::rdp-combine r)) (two (= (isa.rdp::other-bits r 53 52) isa.rdp::+cycle-2+))
         (bake (aref *rv-plan* +p-bake+)) (out 0))
    (declare (type u32 out))
    (setq *rv-placement* (aref *rv-plan* +p-placement+))
    (rv-alpha-names cm (if two 1 0))
    (dotimes (i 4)
      (rv-slot-in r i)
      (setf (aref *rv-in* +in-tx+) (ldb (byte 8 (* 8 i)) c) (aref *rv-in* +in-ta+) (ldb (byte 8 24) c)
            (aref *rv-in* +in-sh+) (if (= bake +bake-shaded+) 255 0) (aref *rv-in* +in-sa+) (if (= bake +bake-shaded+) 255 0))
      (rv-cc-run r cm (cond ((= bake +bake-first+) +cc-first+) (two +cc-both+) (t +cc-one+)))
      (let ((v (if (= i 3) *rv-cc-a* *rv-cc-c*)))
        (declare (type s32 v))
        (setq v (if (= bake +bake-first+) (min 255 (max 0 v)) (rv-clamp9 v)))
        ;; the alpha the shade's (target shade): the shade input, 0 when baked
        (when (and (= i 3) (/= bake +bake-first+) (= *rv-bake-target* +target-shade+)) (setq v 0))
        (setq out (logior out (ash v (* 8 i))))))
    out))

(defun rv-tex-key (r tile copy ws wc ts tc)
  "*RV-TEX-KEY*: the texture's parameters and its bake"
  (declare (type isa.rdp::rdp r) (type u8 tile copy) (type s32 ws wc ts tc))
  (let ((k *rv-tex-key*) (bake (if (or (= (aref *rv-plan* +p-kind+) +plan-bake+) (= (aref *rv-plan* +p-kind+) +plan-bake0+))
                                           (aref *rv-plan* +p-bake+)
                                           0)))
    (setf (aref k 0) *rv-tex-gen* (aref k 1) (isa.rdp::other-bits r 47 46)
          (aref k 2) (aref (isa.rdp::rdp-t-format r) tile) (aref k 3) (aref (isa.rdp::rdp-t-size r) tile)
          (aref k 4) (aref (isa.rdp::rdp-t-line r) tile) (aref k 5) (aref (isa.rdp::rdp-t-tmem r) tile)
          (aref k 6) (aref (isa.rdp::rdp-t-palette r) tile) (aref k 7) (aref (isa.rdp::rdp-t-clamp-t r) tile)
          (aref k 8) (aref (isa.rdp::rdp-t-mirror-t r) tile) (aref k 9) (aref (isa.rdp::rdp-t-mask-t r) tile)
          (aref k 10) (aref (isa.rdp::rdp-t-clamp-s r) tile) (aref k 11) (aref (isa.rdp::rdp-t-mirror-s r) tile)
          (aref k 12) (aref (isa.rdp::rdp-t-mask-s r) tile) (aref k 13) (aref (isa.rdp::rdp-t-sl r) tile)
          (aref k 14) (aref (isa.rdp::rdp-t-tl r) tile) (aref k 15) (aref (isa.rdp::rdp-t-sh r) tile)
          (aref k 16) (aref (isa.rdp::rdp-t-th r) tile) (aref k 17) copy
          (aref k 18) (wrap 32 ws) (aref k 19) (wrap 32 wc) (aref k 20) (wrap 32 ts) (aref k 21) (wrap 32 tc)
          (aref k 22) bake)
    (dotimes (i 9) (setf (aref k (+ 23 i)) 0))
    (unless (= bake 0)
      (let ((cm (isa.rdp::rdp-combine r)))
        (setf (aref k 23) (aref *rv-plan* +p-placement+) (aref k 24) (ldb (byte 32 0) cm) (aref k 25) (ldb (byte 32 32) cm)
              (aref k 26) (isa.rdp::other-bits r 53 52) (aref k 27) *rv-bake-target* (aref k 28) (isa.rdp::rdp-prim r)
              (aref k 29) (isa.rdp::rdp-env r) (aref k 30) (isa.rdp::rdp-prim-lod-frac r)
              (aref k 31) (logior (logand (aref (isa.rdp::rdp-convert r) 4) #xFFFF) (ash (logand (aref (isa.rdp::rdp-convert r) 5) #xFFFF) 16)))))
    nil))

(defun rv-tex-find ()
  "the cache entry of *RV-TEX-KEY*, or 64"
  (let ((out 64))
    (dotimes (e +tex-entries+)
      (when (and (= out 64) (= (aref *rv-tex-set* e) 1))
        (let ((same 1))
          (dotimes (i +tex-key-words+)
            (unless (= (aref *rv-tex-keys* (+ (* e +tex-key-words+) i)) (aref *rv-tex-key* i)) (setq same 0)))
          (when (= same 1) (setq out e)))))
    out))

(defun rv-texture (r tile copy ws wc ts tc)
  "TILE (with *RV-PLAN*'s bake) in TMU0's memory: *RV-TEX* -> 0, or a reason. WC, TC: the
   windows' counts (0: none)"
  (declare (type isa.rdp::rdp r) (type u8 tile copy) (type s32 ws wc ts tc))
  (when (= (isa.rdp::tile-format r tile) isa.rdp::+fmt-yuv+)
    (return-from rv-texture +rv-r-yuv+))
  (rv-tex-key r tile copy ws wc ts tc)
  (let ((e (rv-tex-find)))
    (if (< e 64)
        (dotimes (i +e-words+) (setf (aref *rv-tex* i) (aref *rv-tex-entry* (+ (* e +e-words+) i))))
        (let ((why (rv-axis r tile 0 copy ws wc)))
          (when (= why 0) (setq why (rv-axis r tile 1 copy ts tc)))
          (unless (= why 0) (return-from rv-texture why))
          (let* ((w0 (aref *rv-axis* 0)) (h0 (aref *rv-axis* 6))
                 (w (max w0 (ash h0 -3))) (h (max h0 (ash w0 -3))) (n (* w h))
                 (bake (or (= (aref *rv-plan* +p-kind+) +plan-bake+) (= (aref *rv-plan* +p-kind+) +plan-bake0+))))
            (dotimes (v h)
              (dotimes (u w)
                (let ((c (rv-texel r tile (rv-coord 0 u) (rv-coord 1 v))))
                  (setf (aref *rv-texel-buf* (+ (* v w) u)) (if bake (rv-bake-texel r c) c)))))
            (let* ((format (rv-choose-format n)) (hash 14695981039346656037))
              (declare (type u64 hash))
              (dotimes (i n)
                (let ((x (rv-encode format (aref *rv-texel-buf* i))))
                  (setf (aref *rv-texel-words* i) x)
                  (setq hash (wrap 64 (* (logxor hash x) 1099511628211)))))
              (setq hash (wrap 64 (* (logxor hash (logior w (ash h 9) (ash format 18))) 1099511628211)))
              (rv-upload w h format hash (aref *rv-axis* 1) (aref *rv-axis* 7))
              (setf (aref *rv-tex* +e-off-s+) (aref *rv-axis* 5) (aref *rv-tex* +e-off-t+) (aref *rv-axis* 11))
              ;; into the cache
              (let ((slot *rv-tex-round*))
                (setq *rv-tex-round* (logand (+ slot 1) 63))
                (setf (aref *rv-tex-set* slot) 1)
                (dotimes (i +tex-key-words+) (setf (aref *rv-tex-keys* (+ (* slot +tex-key-words+) i)) (aref *rv-tex-key* i)))
                (dotimes (i +e-words+) (setf (aref *rv-tex-entry* (+ (* slot +e-words+) i)) (aref *rv-tex* i))))))))
    0))

(defun rv-tmu-regs (persp bilinear)
  "TMU0's textureMode, tLOD, texBaseAddr for *RV-TEX*"
  (declare (type u8 persp bilinear))
  (let ((e *rv-tex*))
    (rv-ws "textureMode"
           (logior (vd-set-field textureMode tpersp-st 0 persp)
                   (vd-set-field textureMode tclamps 0 (aref e +e-clamp-s+)) (vd-set-field textureMode tclampt 0 (aref e +e-clamp-t+))
                   (vd-set-field textureMode tformat 0 (aref e +e-format+))
                   (vd-set-field textureMode tminfilter 0 bilinear)
                   (vd-set-field textureMode tmagfilter 0 bilinear)
                   ;; the texture combine units pass the texel: (0 - local) ... + local
                   (vd-set-field textureMode tc-zero-other 0 1) (vd-set-field textureMode tc-add-clocal 0 1)
                   (vd-set-field textureMode tca-zero-other 0 1) (vd-set-field textureMode tca-add-alocal 0 1)
                   (vd-set-field textureMode seq-8-downld 0 1))
           2)
    (rv-ws "tLOD" (logior (vd-set-field tLOD lodmin 0 (* 4 (aref e +e-lod+))) (vd-set-field tLOD lodmax 0 (* 4 (aref e +e-lod+)))
                          (vd-set-field tLOD lod-aspect 0 (aref e +e-aspect+)) (vd-set-field tLOD lod-s-is-wider 0 (aref e +e-wider+)))
           2)
    (rv-ws "texBaseAddr" (aref e +e-base+) 2)))

(defun rv-lod-offset (lod)
  "the byte offset of level LOD from level 0 for *RV-TEX*'s format and shape: VD-LOD-OFFSET on
   the reference's TMU0 registers at base 0 (put back after)"
  (declare (type u8 lod))
  (let* ((v *vd-ref*) (e *rv-tex*) (tl (vd-t v 0 "tLOD")) (tm (vd-t v 0 "textureMode")) (tb (vd-t v 0 "texBaseAddr")))
    (setf (vd-t v 0 "tLOD") (logior (vd-set-field tLOD lod-aspect 0 (aref e +e-aspect+)) (vd-set-field tLOD lod-s-is-wider 0 (aref e +e-wider+)))
          (vd-t v 0 "textureMode") (vd-set-field textureMode tformat 0 (aref e +e-format+))
          (vd-t v 0 "texBaseAddr") 0)
    (let ((o (vd-lod-offset v 0 lod)))
      (setf (vd-t v 0 "tLOD") tl (vd-t v 0 "textureMode") tm (vd-t v 0 "texBaseAddr") tb)
      o)))

(defun rv-upload (w h format hash clamp-s clamp-t)
  "the texels of *RV-TEXEL-WORDS* (row by row) into TMU0's memory, unless the same texels are
   there: *RV-TEX*"
  (declare (type s32 w h) (type u8 format clamp-s clamp-t) (type u64 hash))
  (let* ((lw (rv-log2 w)) (lh (rv-log2 h)) (lod (- 8 (max lw lh))) (e *rv-tex*) (found 64))
    (setf (aref e +e-w+) w (aref e +e-h+) h (aref e +e-format+) format (aref e +e-lod+) lod
          (aref e +e-aspect+) (abs (- lw lh)) (aref e +e-wider+) (if (>= w h) 1 0)
          (aref e +e-clamp-s+) clamp-s (aref e +e-clamp-t+) clamp-t)
    (dotimes (i 64) (when (and (= found 64) (= (aref *rv-up-set* i) 1) (= (aref *rv-up-hash* i) hash)) (setq found i)))
    (if (< found 64)
        (setf (aref e +e-base+) (aref *rv-up-entry* (+ (* found +e-words+) +e-base+)))
        (let* ((bpp (vd-tex-bpp format)) (size (+ (* w h bpp) 8)))
          (when (> (+ *rv-tex-next* size 8) +vd-tex-bytes+)
            ;; the ring wraps: what was there is gone
            (rv-tex-reset)
            (rv-count +rv-a-tex-full+))
          ;; texBaseAddr is level 0's address: the levels before LOD subtracted ([SST1] 8);
          ;; level 0's address (BEFORE below the data) may fall on older textures: it is never read
          (let* ((before (rv-lod-offset lod))
                 (at (+ (max *rv-tex-next* before) (mod (- before (max *rv-tex-next* before)) 8)))
                 (base (ldb (byte 19 0) (ash (- at before) -3))))
            (setf (aref e +e-base+) base)
            (rv-tmu-regs 0 0)
            (setq *rv-tex-next* (+ at size))
            (let ((per (if (= bpp 1) 4 2)))
              (dotimes (v h)
                (loop for u from 0 below w by per
                      do (let ((data 0))
                           (declare (type u32 data))
                           (dotimes (i per)
                             (when (< (+ u i) w)
                               (setq data (logior data (ash (aref *rv-texel-words* (+ (* v w) u i)) (* i 8 bpp))))))
                           (setq *rv-writes* (wrap 64 (+ *rv-writes* 1)))
                           (vd-out (logior +vd-tex-base+ (ash lod 17) (ash v 9) (ash (floor u per) 2)) data)))))
            (setq *rv-texels* (wrap 64 (+ *rv-texels* (* w h))))
            (let ((slot *rv-up-round*))
              (setq *rv-up-round* (logand (+ slot 1) 63))
              (setf (aref *rv-up-set* slot) 1 (aref *rv-up-hash* slot) hash)
              (dotimes (i +e-words+) (setf (aref *rv-up-entry* (+ (* slot +e-words+) i)) (aref e i)))))))
    nil))

;;; ---- geometry ----------------------------------------------------------------------------------------
;;; The edges as the RDP's walker steps them (src/isa/rdp/raster.lisp WALK-EDGES): X in 16
;;; fraction bits at quarter row K, from XH and XM at the row of YH, XL at YM, each moved by its
;;; slope's quarter (the low bit cleared) a quarter row. Up to four triangles in *RV-TRI*: per
;;; corner X (16 fraction bits) and K (64ths of a quarter row).

(declaim (type (simple-array s64 (24)) *rv-tri*) (type u8 *rv-tris*))
(defvar *rv-tri* (make-array 24 :element-type '(signed-byte 64) :initial-element 0))
(defvar *rv-tris* 0)

(defun rv-edge-x (x0 k0 dxdy k)
  "an edge's X (16 fraction bits) at K, in 64ths of a quarter row: X0 at quarter row K0,
   DXDY a row"
  (declare (type s64 x0 k0 dxdy k))
  (+ (logand x0 (lognot 1)) (ash (* (- k (* 64 k0)) (logand (ash dxdy -2) (lognot 1))) -6)))

(defun rv-minor-x (px m k)
  "the minor edge's X at K: M 0 the edge XM (from YH), 1 XL (from YM)"
  (declare (type isa.rdp::rpx px) (type u8 m) (type s64 k))
  (if (= m 0)
      (rv-edge-x (isa.rdp::px-e-xm px) (isa.rdp::px-e-ystart px) (isa.rdp::px-e-dxmdy px) k)
      (rv-edge-x (isa.rdp::px-e-xl px) (min (max (isa.rdp::px-e-ym px) (isa.rdp::px-e-yh px)) (isa.rdp::px-e-yl px))
                 (isa.rdp::px-e-dxldy px) k)))

(defun rv-major-x (px k)
  (declare (type isa.rdp::rpx px) (type s64 k))
  (rv-edge-x (isa.rdp::px-e-xh px) (isa.rdp::px-e-ystart px) (isa.rdp::px-e-dxhdy px) k))

(defun rv-push-tri (x0 k0 x1 k1 x2 k2)
  (declare (type s64 x0 k0 x1 k1 x2 k2))
  (let ((o (* 6 *rv-tris*)))
    (setf (aref *rv-tri* o) x0 (aref *rv-tri* (+ o 1)) k0 (aref *rv-tri* (+ o 2)) x1 (aref *rv-tri* (+ o 3)) k1
          (aref *rv-tri* (+ o 4)) x2 (aref *rv-tri* (+ o 5)) k2)
    (setq *rv-tris* (+ *rv-tris* 1))
    nil))

(defun rv-quad (px m k0 k1)
  (declare (type isa.rdp::rpx px) (type u8 m) (type s64 k0 k1))
  (rv-push-tri (rv-major-x px k0) k0 (rv-minor-x px m k0) k0 (rv-minor-x px m k1) k1)
  (rv-push-tri (rv-major-x px k0) k0 (rv-minor-x px m k1) k1 (rv-major-x px k1) k1))

(defun rv-segment (px m k0 k1 sign)
  (declare (type isa.rdp::rpx px) (type u8 m) (type s64 k0 k1 sign))
  (let ((d0 (* sign (- (rv-minor-x px m k0) (rv-major-x px k0))))
        (d1 (* sign (- (rv-minor-x px m k1) (rv-major-x px k1)))))
    (declare (type s64 d0 d1))
    (cond ((and (< d0 0) (< d1 0)) nil)
          ((and (>= d0 0) (>= d1 0)) (rv-quad px m k0 k1))
          (t
           ;; the edges cross: the rows whose quarter row 0 has them apart, the quad ending
           ;; (starting) a sixteenth of a row past the last (before the first) such row's
           ;; sample, where the Voodoo samples nothing
           (let ((kc (+ k0 (floor (* d0 (- k1 k0)) (- d0 d1)))))
             (declare (type s64 kc))
             (if (>= d0 0)
                 (let ((ke (min k1 (+ (* 256 (floor kc 256)) 16))))
                   (when (> ke k0) (rv-quad px m k0 ke)))
                 (let ((ks (max k0 (- (* 256 (- (floor (- -1 kc) 256))) 16))))
                   (when (< ks k1) (rv-quad px m ks k1)))))))))

(defun rv-polygon-triangles (px)
  "the primitive's edges as triangles in *RV-TRI*. Where the minor edge is on the wrong side of
   the major one the RDP draws nothing (WALK-EDGES' crossed quarter rows): those rows are cut
   off"
  (declare (type isa.rdp::rpx px))
  (let* ((yh (isa.rdp::px-e-yh px)) (yl (isa.rdp::px-e-yl px))
         (ym (min (max (isa.rdp::px-e-ym px) yh) yl))
         (sign (if (= (isa.rdp::px-flip px) 1) 1 -1)))
    (setq *rv-tris* 0)
    (when (> ym yh) (rv-segment px 0 (* 64 yh) (* 64 ym) sign))
    (when (> yl ym) (rv-segment px 1 (* 64 ym) (* 64 yl) sign))
    nil))

(defun rv-round (a d)
  "A / D rounded to the nearest, a half to the even one (CL's ROUND)"
  (declare (type s64 a d))
  (let* ((q (floor a d)) (m (- a (* q d))))
    (declare (type s64 q m))
    (if (or (> (* 2 m) d) (and (= (* 2 m) d) (logbitp 0 q))) (+ q 1) q)))

;;; ---- attribute planes ----------------------------------------------------------------------------------
;;; Attribute I's value at pixel corner (x, y), times 65536: V * 65536 + DvDx * (x * 65536 - XH)
;;; + (DvDe * 65536 - DvDx * DxHDy) * (y - Y0), Y0 the row of YH: the value at the major edge
;;; on the first row, along the edge a row, across a pixel.

(defun rv-plane-at (px i x y)
  "attribute I's (0-3 R G B A, 4-6 S T W, 7 Z) value times 65536 at pixel (X, Y)"
  (declare (type isa.rdp::rpx px) (type u8 i) (type s64 x y))
  (let ((dx (aref (isa.rdp::px-e-dx px) i)))
    (+ (* (aref (isa.rdp::px-e-v px) i) 65536) (* dx (- (* x 65536) (isa.rdp::px-e-xh px)))
       (* (rv-plane-dy px i) (- y (ash (isa.rdp::px-e-ystart px) -2))))))

(defun rv-plane-dy (px i)
  "attribute I's step a row, times 65536"
  (declare (type isa.rdp::rpx px) (type u8 i))
  (- (* (aref (isa.rdp::px-e-de px) i) 65536) (* (aref (isa.rdp::px-e-dx px) i) (isa.rdp::px-e-dxhdy px))))

(declaim (type s64 *rv-start* *rv-ddx* *rv-ddy*))
(defvar *rv-start* 0) (defvar *rv-ddx* 0) (defvar *rv-ddy* 0)

(defun rv-scale (px i x y shift mul)
  "*RV-START*, *RV-DDX*, *RV-DDY* of attribute I at pixel (X, Y), each times MUL / 2^SHIFT"
  (declare (type isa.rdp::rpx px) (type u8 i shift) (type s64 x y mul))
  (setq *rv-start* (ash (* mul (rv-plane-at px i x y)) (- (+ shift 16)))
        *rv-ddx* (ash (* mul (aref (isa.rdp::px-e-dx px) i)) (- shift))
        *rv-ddy* (ash (* mul (rv-plane-dy px i)) (- (+ shift 16))))
  nil)

(defun rv-mul-shr (a b s)
  "floor (A * B / 2^S), A small, B up to 62 bits: B split so that no product passes 64 bits"
  (declare (type s64 a b) (type u8 s))
  (let ((bh (ash b -16)) (bl (logand b #xFFFF)))
    (ash (+ (* a bh) (ash (* a bl) -16)) (- 16 s))))

(defun rv-shr (v n)
  "V * 2^-N, N of either sign"
  (declare (type s64 v) (type s32 n))
  (ash v (- n)))

(defun rv-tex-scale (px i x y persp shift sl lod)
  "the Voodoo's S (I 4) or T (5) register plane at pixel (X, Y), 14.18 in level 0's texels
   ([SST1] 5.7: the texture at level LOD has 2^LOD of them a texel): from the RDP's S (21
   fraction bits of a texel in 10.5, shifted by the tile's SHIFT) less SL (10.2); with
   perspective over W (the W plane at a quarter): S * M / 16 - SL * W / 65536. The shifts of
   the tile, the level and the plane in one (each exact as a floor)"
  (declare (type isa.rdp::rpx px) (type u8 i persp shift lod) (type s64 x y sl))
  (let* ((sh (if (< shift 11) shift (- shift 16)))   ; M: S >> SHIFT, or << (16 - SHIFT)
         (sl (ash sl lod))
         (sv (rv-plane-at px i x y)) (sdx (aref (isa.rdp::px-e-dx px) i)) (sdy (rv-plane-dy px i)))
    (declare (type s32 sh) (type s64 sv sdx sdy))
    (if (= persp 1)
        (let ((wv (rv-plane-at px 6 x y)) (wdx (aref (isa.rdp::px-e-dx px) 6)) (wdy (rv-plane-dy px 6)))
          (declare (type s64 wv wdx wdy))
          (setq *rv-start* (- (rv-shr (rv-m-shift sv sh) (- 20 lod)) (rv-mul-shr sl wv 32))
                *rv-ddx* (- (rv-shr (rv-m-shift sdx sh) (- 4 lod)) (rv-mul-shr sl wdx 16))
                *rv-ddy* (- (rv-shr (rv-m-shift sdy sh) (- 20 lod)) (rv-mul-shr sl wdy 32))))
        (setq *rv-start* (- (rv-shr (rv-m-shift sv sh) (- 19 lod)) (ash sl 16))
              *rv-ddx* (rv-shr (rv-m-shift sdx sh) (- 3 lod))
              *rv-ddy* (rv-shr (rv-m-shift sdy sh) (- 19 lod))))
    nil))

(defun rv-m-shift (v sh)
  "V >> SH (SH > 0) or V << -SH: the tile's shift, as the RDP applies it first"
  (declare (type s64 v) (type s32 sh))
  (ash v (- sh)))

;;; ---- a primitive -----------------------------------------------------------------------------------------

(declaim (type u32 *rv-color0* *rv-color1*))
(defvar *rv-color0* 0) (defvar *rv-color1* 0)

(defun rv-constants (r textured-bake)
  "*RV-COLOR0* and *RV-COLOR1* (#xAARRGGBB) for *RV-PLAN*"
  (declare (type isa.rdp::rdp r) (type u8 textured-bake))
  (setq *rv-placement* (aref *rv-plan* +p-placement+))
  (rv-alpha-names (isa.rdp::rdp-combine r) (if (= (isa.rdp::other-bits r 53 52) isa.rdp::+cycle-2+) 1 0))
  (if (and (= (aref *rv-plan* +p-kind+) +plan-bake+) (= textured-bake 0))
      ;; a constant: the combiner run once, in color1
      (let ((c (rv-bake-texel r 0)))
        (setq *rv-color0* 0
              *rv-color1* (logior (ash (ldb (byte 8 24) c) 24) (ash (ldb (byte 8 0) c) 16) (ash (ldb (byte 8 8) c) 8)
                                  (ldb (byte 8 16) c))))
      (let ((k0 0) (k0a 0) (k1 0) (k1a 0))
        (declare (type u32 k0 k1 k0a k1a))
        (dotimes (i 3)
          (rv-slot-in r i)
          (setq k0 (logior (ash k0 8) (aref *rv-in* +in-k0+)) k1 (logior (ash k1 8) (aref *rv-in* +in-k1+)))
          (when (= i 0) (setq k0a (aref *rv-in* +in-k0a+) k1a (aref *rv-in* +in-k1a+))))
        (setq *rv-color0* (logior (ash k0a 24) k0) *rv-color1* (logior (ash k1a 24) k1))))
  nil)

(defun rv-colour-path (textured)
  "fbzColorPath for *RV-PLAN*'s configurations"
  (declare (type u8 textured))
  (let* ((ci (aref *rv-plan* +p-colour+)) (ai (aref *rv-plan* +p-alpha+))
         (k (mod ci +rv-controls+)) (g (floor ci +rv-controls+)) (ka (mod ai +rv-controls+)) (v 0))
    (declare (type u32 v))
    (macrolet ((f (field x) `(setq v (vd-set-field fbzColorPath ,field v ,x)))
               (ctl (k n d) `(mod (floor ,k ,d) ,n)))
      (f rgbselect (mod (floor g 2) 3)) (f aselect (mod (floor g 12) 3)) (f cc-localselect (mod g 2))
      (f cca-localselect (mod (floor g 6) 2))
      (f cc-zero-other (floor k 144)) (f cc-sub-clocal (ctl k 2 72)) (f cc-mselect (ctl k 6 12)) (f cc-reverse-blend (ctl k 2 6))
      (f cc-add-clocal (logand (ctl k 3 2) 1)) (f cc-add-alocal (ash (ctl k 3 2) -1)) (f cc-invert-output (ctl k 2 1))
      (f cca-zero-other (floor ka 144)) (f cca-sub-clocal (ctl ka 2 72)) (f cca-mselect (ctl ka 6 12))
      (f cca-reverse-blend (ctl ka 2 6))
      (f cca-add-clocal 0) (f cca-add-alocal (if (> (ctl ka 3 2) 0) 1 0)) (f cca-invert-output (ctl ka 2 1))
      (f texture-enable textured) (f clamp 1))
    v))

(defun rv-fill-rect (r w)
  "Fill Rectangle W in fill mode: fastfillCMD over its pixels via vd-shadow-fastfill."
  (declare (type isa.rdp::rdp r) (type u64 w))
  (let* ((fill (isa.rdp::rdp-fill-color r)) (hi (ldb (byte 16 16) fill))
         (z (if (= (isa.rdp::rdp-ci-addr r) (isa.rdp::rdp-z-image r)) 1 0)))
    (rtbox-set *rv-box* +box-draw+ (ash (ldb (byte 12 12) w) -2) (ash (ldb (byte 12 0) w) -2)
               (+ (ash (ldb (byte 12 44) w) -2) 1) (+ (ash (ldb (byte 12 32) w) -2) 1))
    (rv-scissor-box r +box-clip+)
    (rtbox-and *rv-box* +box-draw+ +box-clip+)
    (cond
      ((/= (isa.rdp::rdp-ci-size r) isa.rdp::+siz-16+) (rv-software r +rv-fill-kind+ +rv-r-fill-size+ w))
      ((/= hi (ldb (byte 16 0) fill)) (rv-software r +rv-fill-kind+ +rv-r-fill-colour+ w))
      ((/= (rtbox-empty-p *rv-box* +box-draw+) 0) (rv-count +rv-fill-none+))
      ((not (rv-on-screen r +box-draw+)) (rv-software r +rv-fill-kind+ +rv-r-screen+ w))
      (t
       (rv-bind r +box-draw+ z)
       (rv-clip +box-draw+)
       (when (and (= z 0) (not (logbitp 0 hi))) (rv-count +rv-a-cvg-bit+))
       (setq *rv-writes*
             (wrap 64 (+ *rv-writes*
                          (vd-shadow-fastfill z (if (= z 1) (isa.rdp::z14-to-z16 hi) (isa.rdp::rdp-rgba5551-to-rgb24 hi)) 1))))
       (rv-count (if (= z 1) +rv-fill-z+ +rv-fill+))))
    nil))

(declaim (type s32 *rv-wfirst* *rv-wcount*))
(defvar *rv-wfirst* 0) (defvar *rv-wcount* 0)

(defun rv-window (r px i bbox bilinear)
  "the texels (relative to SL or TL) a primitive without perspective reaches over box BBOX on
   its S (I 4) or T (5) axis, one more with BILINEAR: *RV-WFIRST*, *RV-WCOUNT*"
  (declare (type isa.rdp::rdp r) (type isa.rdp::rpx px) (type u8 i bbox bilinear))
  (let* ((tile (isa.rdp::px-tile px))
         (shift (if (= i 5) (aref (isa.rdp::rdp-t-shift-t r) tile) (aref (isa.rdp::rdp-t-shift-s r) tile)))
         (sl (if (= i 5) (aref (isa.rdp::rdp-t-tl r) tile) (aref (isa.rdp::rdp-t-sl r) tile)))
         (lo0 #x7FFFFFFFFFFF) (lo1 #x7FFFFFFFFFFF) (hi0 (- #x7FFFFFFFFFFF)) (hi1 (- #x7FFFFFFFFFFF)))
    (declare (type s64 lo0 lo1 hi0 hi1))
    (dotimes (c 4)
      (rv-tex-scale px i
                    (if (logbitp 0 c) (- (rtbox-x1 *rv-box* bbox) 1) (rtbox-x0 *rv-box* bbox))
                    (if (logbitp 1 c) (- (rtbox-y1 *rv-box* bbox) 1) (rtbox-y0 *rv-box* bbox))
                    0 shift sl 0)
      ;; the pixel's values up to a step across and down
      (let ((a (ash *rv-start* -18)) (b (ash (+ *rv-start* *rv-ddx* *rv-ddy*) -18)))
        (setq lo0 (min lo0 a) hi0 (max hi0 a) lo1 (min lo1 b) hi1 (max hi1 b))))
    (let* ((lo (min lo0 hi1)) (hi (max hi0 hi1)))
      (setq *rv-wfirst* lo *rv-wcount* (+ (- hi lo) (if (= bilinear 1) 2 1)))
      nil)))


(defun rv-depth-func (px)
  "the Voodoo's depth test for the RDP's Z mode: opaque and interpenetrating pass at or in
   front of the stored depth (the depth range not modelled), transparent in front, decal at
   or in front with a bias"
  (declare (type isa.rdp::rpx px))
  (case (isa.rdp::px-z-mode px) (2 1) (t 3)))

(defun rv-alpha-mode (r px copy two)
  "alphaMode: the alpha compare as the alpha test (copy mode: alpha above 0; else at or
   above the blend colour's alpha), the blend's factors"
  (declare (type isa.rdp::rdp r) (type isa.rdp::rpx px) (type u8 copy two))
  (let ((v 0))
    (declare (type u32 v))
    (cond ((= copy 1)
           (when (= (isa.rdp::px-alpha-cmp px) 1)
             (setq v (logior (vd-set-field alphaMode alpha-test 0 1) (vd-set-field alphaMode alpha-func 0 4)))))
          ((= (isa.rdp::px-alpha-cmp px) 1)
           (when (= two 1) (rv-count +rv-a-compare-2+))
           (setq v (logior (vd-set-field alphaMode alpha-test 0 1) (vd-set-field alphaMode alpha-func 0 6)
                           (vd-set-field alphaMode alpha-ref 0 (ldb (byte 8 0) (isa.rdp::rdp-blend r))))))
          ((and (= (isa.rdp::px-antialias px) 1) (= (isa.rdp::px-alpha-cvg px) 1) (= (isa.rdp::px-cvg-x-alpha px) 1))
           (rv-count +rv-a-cvg-alpha+)
           (setq v (logior (vd-set-field alphaMode alpha-test 0 1) (vd-set-field alphaMode alpha-func 0 6)
                           (vd-set-field alphaMode alpha-ref 0 32)))))
    (when (and (= copy 0) (/= *rv-b-sf* +no-blend+))
      (setq v (logior v (vd-set-field alphaMode alpha-blend 0 1) (vd-set-field alphaMode src-rgb 0 *rv-b-sf*)
                      (vd-set-field alphaMode dst-rgb 0 *rv-b-df*))))
    v))

(defun rv-tile-differs (r tile)
  "does tile TILE + 1 differ from TILE (two-cycle texel 1)?"
  (declare (type isa.rdp::rdp r) (type u8 tile))
  (let ((n (logand (+ tile 1) 7)))
    (macrolet ((d (acc) `(/= (aref (,acc r) tile) (aref (,acc r) n))))
      (or (d isa.rdp::rdp-t-format) (d isa.rdp::rdp-t-size) (d isa.rdp::rdp-t-line) (d isa.rdp::rdp-t-tmem)
          (d isa.rdp::rdp-t-palette) (d isa.rdp::rdp-t-mask-t) (d isa.rdp::rdp-t-mask-s) (d isa.rdp::rdp-t-shift-s)
          (d isa.rdp::rdp-t-shift-t) (d isa.rdp::rdp-t-sl) (d isa.rdp::rdp-t-tl)))))

(defmacro rv-swap (a b) `(let ((tmp ,a)) (setq ,a ,b ,b tmp)))

(defmacro rv-plane-regs (start ddx ddy)
  `(progn (rv-w ,start *rv-start*) (rv-w ,ddx *rv-ddx*) (rv-w ,ddy *rv-ddy*)))

(defun rv-params (r px ax ay textured persp half shade)
  "the Voodoo's start values (at vertex A's pixel) and gradients"
  (declare (type isa.rdp::rdp r) (type isa.rdp::rpx px) (type s64 ax ay) (type u8 textured persp half shade))
  (let ((x (ash ax -4)) (y (ash ay -4)) (k (case shade (1 *rv-color0*) (2 *rv-color1*) (t 0))) (tile (isa.rdp::px-tile px)))
    (declare (type s64 x y) (type u32 k))
    (macrolet ((mul (i) `(if (= shade 0) 256 (+ (ldb (byte 8 ,(if (= i 3) 24 (- 16 (* 8 i)))) k) 1))))
      (rv-scale px 0 x y 12 (mul 0)) (rv-plane-regs "startR" "dRdX" "dRdY")
      (rv-scale px 1 x y 12 (mul 1)) (rv-plane-regs "startG" "dGdX" "dGdY")
      (rv-scale px 2 x y 12 (mul 2)) (rv-plane-regs "startB" "dBdX" "dBdY")
      (rv-scale px 3 x y 12 (mul 3)) (rv-plane-regs "startA" "dAdX" "dAdY"))
    (if (= (isa.rdp::px-z-prim px) 1)
        (setq *rv-start* (ash (ash (logand (isa.rdp::rdp-prim-z r) #x7FFF) 3) 10) *rv-ddx* 0 *rv-ddy* 0)
        (rv-scale px 7 x y 3 1))
    (rv-plane-regs "startZ" "dZdX" "dZdY")
    (when (= textured 1)
      (rv-tex-scale px 4 x y persp (aref (isa.rdp::rdp-t-shift-s r) tile)
                    (- (+ (aref (isa.rdp::rdp-t-sl r) tile) (* 4 (aref *rv-tex* +e-off-s+))) half) (aref *rv-tex* +e-lod+))
      (rv-plane-regs "startS" "dSdX" "dSdY")
      (rv-tex-scale px 5 x y persp (aref (isa.rdp::rdp-t-shift-t r) tile)
                    (- (+ (aref (isa.rdp::rdp-t-tl r) tile) (* 4 (aref *rv-tex* +e-off-t+))) half) (aref *rv-tex* +e-lod+))
      (rv-plane-regs "startT" "dTdX" "dTdY")
      (rv-scale px 6 x y 2 1)
      (rv-plane-regs "startW" "dWdX" "dWdY"))
    nil))

(defun rv-draw (r kind arg)
  "a triangle (KIND +rv-triangle-kind+, ARG its op) or texture rectangle (ARG flip) or fill
   rectangle in 1- or 2-cycle mode (+rv-rect-kind+, ARG the word) on the Voodoo, or refused"
  (declare (type isa.rdp::rdp r) (type u8 kind) (type u64 arg))
  (let* ((px (isa.rdp::rdp-px r)) (cycle (isa.rdp::px-cycle px))
         (copy (if (= cycle isa.rdp::+cycle-copy+) 1 0))
         (software (if (= kind +rv-rect-kind+) +rv-fill-kind+ kind)))
    (macrolet ((refuse (why) `(return-from rv-draw (rv-software r software ,why arg))))
      (when (or (/= (isa.rdp::rdp-ci-size r) isa.rdp::+siz-16+) (/= (isa.rdp::rdp-ci-format r) isa.rdp::+fmt-rgba+))
        (refuse +rv-r-image+))
      (when (= cycle isa.rdp::+cycle-fill+) (refuse +rv-r-fill-triangle+))
      (when (= (isa.rdp::px-key px) 1) (refuse +rv-r-key+))
      (when (and (= (isa.rdp::px-alpha-cmp px) 1) (= (isa.rdp::px-dither-alpha px) 1))
        (refuse +rv-r-compare-noise+))
      (when (and (= copy 0) (or (= (isa.rdp::px-rgb-dither px) 2) (= (isa.rdp::px-alpha-dither px) 2)))
        (rv-count +rv-a-noise-dither+))
      (case kind
        (1 (isa.rdp::triangle-setup r arg))
        (2 (isa.rdp::tex-rect-setup r arg))
        (t (isa.rdp::rect-edges r arg)))
      (when (and (= copy 1) (= kind +rv-tex-rect-kind+))
        ;; copy and fill mode draw the last column and row too: the edges one pixel out
        (setf (isa.rdp::px-e-xm px) (+ (logand (isa.rdp::px-e-xm px) (lognot #xFFFF)) #x10000)
              (isa.rdp::px-e-xl px) (isa.rdp::px-e-xm px)
              (isa.rdp::px-e-yl px) (+ (logand (isa.rdp::px-e-yl px) (lognot 3)) 4)
              (isa.rdp::px-e-ym px) (isa.rdp::px-e-yl px)))
      (when (and (= copy 1) (/= (aref (isa.rdp::px-e-dx px) 4) (ash 4 21)) (/= (aref (isa.rdp::px-e-dx px) 4) 0))
        (rv-count +rv-a-copy-dsdx+))
      (when (= copy 1)
        ;; S moves once a step of four pixels: a texel a pixel at DsDx 4
        (setf (aref (isa.rdp::px-e-dx px) 4) (ash (aref (isa.rdp::px-e-dx px) 4) -2)))
      (if (= copy 1)
          (setq *rv-b-fog* 0 *rv-b-sf* +no-blend+ *rv-b-df* +no-blend+ *rv-b-alpha* +target-combined+ *rv-b-error* 0)
          (rv-blend-plan r))
      (setq *rv-shades* (if (= *rv-b-fog* 1) 1 7))
      (if (= copy 1)
          ;; the texel through: rgbselect and aselect the texture, no shade, no controls
          (setf (aref *rv-plan* +p-kind+) +plan-copy+ (aref *rv-plan* +p-colour+) (* 14 +rv-controls+)
                (aref *rv-plan* +p-alpha+) (* 2 +rv-controls+) (aref *rv-plan* +p-placement+) 0
                (aref *rv-plan* +p-ec+) 0 (aref *rv-plan* +p-ea+) 0 (aref *rv-plan* +p-bake+) +bake-none+
                (aref *rv-plan* +p-flags+) 1)
          (rv-cc-plan r *rv-b-alpha*))
      (setq *rv-bake-target* *rv-b-alpha*)
      (let* ((pk (aref *rv-plan* +p-kind+))
             (textured (if (or (= copy 1) (/= (logand (aref *rv-plan* +p-flags+) 1) 0)
                               (= pk +plan-bake0+)
                               (and (= pk +plan-bake+) (/= (logand (aref *rv-plan* +p-flags+) 2) 0)))
                           1 0))
             (persp (if (and (= copy 0) (= (isa.rdp::px-persp px) 1)) 1 0))
             ;; the RDP filters from the texel at floor (S) (mid-texel: S - 1/2), the card
             ;; between the texels around S - 1/2: S moved half a texel
             (bilinear (if (and (= copy 0) (= (isa.rdp::other-bit r 45) 1)) 1 0))
             (half (if (and (= bilinear 1) (= (isa.rdp::other-bit r 44) 0)) 2 0))
             (tile (isa.rdp::px-tile px))
             (two (if (= cycle isa.rdp::+cycle-2+) 1 0))
             (zc (if (and (= copy 0) (= (isa.rdp::px-z-cmp px) 1)) 1 0))
             (zu (if (and (= copy 0) (= (isa.rdp::px-z-upd px) 1)) 1 0)))
        (when (= pk +plan-refused+) (refuse (aref *rv-plan* +p-why+)))
        (when (> (rv-plan-error *rv-plan*) 0)
          (rv-count-value (case pk (1 +rv-a-cc-bake+) (2 +rv-a-cc-bake0+) (t +rv-a-cc+)) (rv-plan-error *rv-plan*)))
        (when (> *rv-b-error* 0) (rv-count-value +rv-a-blend+ *rv-b-error*))
        (when (and (= two 1) (= textured 1) (rv-tile-differs r tile)) (rv-count +rv-a-texel1+))
        (when (= (isa.rdp::px-antialias px) 1) (rv-count +rv-a-aa+))
        (when (and (= bilinear 1) (= textured 1)) (rv-count +rv-a-bilinear+))
        (rv-scissor-box r +box-clip+)
        (rv-polygon-triangles px)
        ;; the pixels the triangles may reach
        (rtbox-clear *rv-box* +box-draw+)
        (dotimes (c (* 3 *rv-tris*))
          (let ((x (ash (aref *rv-tri* (* 2 c)) -16)) (y (ash (aref *rv-tri* (+ (* 2 c) 1)) -8)))
            (rtbox-set *rv-box* +box-t+ x y (+ x 2) (+ y 2))
            (rtbox-union *rv-box* +box-draw+ +box-t+)))
        (when (= (rtbox-empty-p *rv-box* +box-draw+) 0) (rtbox-and *rv-box* +box-draw+ +box-clip+))
        (when (and (= (rtbox-empty-p *rv-box* +box-draw+) 0) (not (rv-on-screen r +box-draw+))) (refuse +rv-r-screen+))
        (when (/= (rtbox-empty-p *rv-box* +box-draw+) 0)
          (rv-count +rv-none+)
          (return-from rv-draw nil))
        ;; the texture
        (when (= textured 1)
          (let ((ws 0) (wc 0) (ts 0) (tc 0))
            (declare (type s32 ws wc ts tc))
            (when (= persp 0)
              (rv-window r px 4 +box-draw+ bilinear) (setq ws *rv-wfirst* wc *rv-wcount*)
              (rv-window r px 5 +box-draw+ bilinear) (setq ts *rv-wfirst* tc *rv-wcount*))
            (let ((why (rv-texture r tile copy ws wc ts tc)))
              (unless (= why 0) (refuse why)))
            (when (and (= copy 1) (= (aref (isa.rdp::rdp-t-size r) tile) isa.rdp::+siz-8+) (= (isa.rdp::other-bit r 47) 0))
              (refuse +rv-r-copy-8+))))
        ;; the images
        (rv-bind r +box-draw+ 0)
        (when (or (= zc 1) (= zu 1)) (rv-bind r +box-draw+ 1))
        (rv-clip +box-clip+)
        ;; the state
        (if (= copy 1)
            (setq *rv-color0* 0 *rv-color1* 0)
            (rv-constants r (if (/= (logand (aref *rv-plan* +p-flags+) 2) 0) 1 0)))
        (rv-ws "color0" *rv-color0*) (rv-ws "color1" *rv-color1*)
        (rv-ws "fbzColorPath" (rv-colour-path textured))
        (when (= textured 1) (rv-tmu-regs persp bilinear))
        (rv-ws "fbzMode"
               (logior (vd-set-field fbzMode clip 0 1) (vd-set-field fbzMode rgb-write 0 1)
                       (vd-set-field fbzMode draw-buffer 0 1)
                       (vd-set-field fbzMode dither 0 (if (or (= copy 1) (= (isa.rdp::px-rgb-dither px) 3)) 0 1))
                       (vd-set-field fbzMode depth 0 zc)
                       (vd-set-field fbzMode depth-func 0 (if (= zc 1) (rv-depth-func px) 7))
                       (vd-set-field fbzMode aux-write 0 zu)
                       (vd-set-field fbzMode depth-bias 0 (if (and (= zc 1) (= (isa.rdp::px-z-mode px) 3)) 1 0))))
        (when (and (= zc 1) (= (isa.rdp::px-z-mode px) 3))
          (rv-count +rv-a-decal+)
          (rv-ws "zaColor" (logand (- 64) #xFFFF)))
        (rv-ws "alphaMode" (rv-alpha-mode r px copy two))
        (rv-ws "fogMode" (if (= *rv-b-fog* 1) (logior (vd-set-field fogMode enable 0 1) (vd-set-field fogMode fogalpha 0 1)) 0))
        (when (= *rv-b-fog* 1) (rv-ws "fogColor" (ldb (byte 24 8) (isa.rdp::rdp-fog r))))
        ;; the triangles, each with its vertices in 12.4 (half a pixel right and down), by Y
        (let ((shade (floor (aref *rv-plan* +p-colour+) (* 36 +rv-controls+))))
          (dotimes (ti *rv-tris*)
            (let* ((o (* 6 ti))
                   (x0 (+ (rv-round (aref *rv-tri* o) 4096) 8)) (y0 (+ (rv-round (aref *rv-tri* (+ o 1)) 16) 8))
                   (x1 (+ (rv-round (aref *rv-tri* (+ o 2)) 4096) 8)) (y1 (+ (rv-round (aref *rv-tri* (+ o 3)) 16) 8))
                   (x2 (+ (rv-round (aref *rv-tri* (+ o 4)) 4096) 8)) (y2 (+ (rv-round (aref *rv-tri* (+ o 5)) 16) 8)))
              (declare (type s64 x0 y0 x1 y1 x2 y2))
              ;; sorted by Y, the order kept among equal ones
              (when (< y1 y0) (rv-swap x0 x1) (rv-swap y0 y1))
              (when (< y2 y1)
                (rv-swap x1 x2) (rv-swap y1 y2)
                (when (< y1 y0) (rv-swap x0 x1) (rv-swap y0 y1)))
              (unless (= 0 (- (* (- x1 x0) (- y2 y0)) (* (- x2 x0) (- y1 y0))))
                (rv-w "vertexAx" x0) (rv-w "vertexAy" y0)
                (rv-w "vertexBx" x1) (rv-w "vertexBy" y1)
                (rv-w "vertexCx" x2) (rv-w "vertexCy" y2)
                (rv-params r px x0 y0 textured persp half shade)
                (rv-w "triangleCMD" 0)))))
        (rv-count (if (= copy 1)
                      +rv-copy+
                      (+ (case kind (1 +rv-triangle+) (2 +rv-tex-rect+) (t +rv-rect+)) (min pk 2))))))
    nil))

;;; ---- the hooks (src/isa/rdp/cmd.lisp, exec.lisp: WITH-PAIR) -------------------------------------------

(defun isa.rdp::pair-triangle (r op)
  (declare (type isa.rdp::rdp r) (type u64 op))
  (rv-draw r +rv-triangle-kind+ op))

(defun isa.rdp::pair-tex-rect (r flip)
  (declare (type isa.rdp::rdp r) (type u64 flip))
  (rv-draw r +rv-tex-rect-kind+ flip))

(defun isa.rdp::pair-fill-rect (r w)
  (declare (type isa.rdp::rdp r) (type u64 w))
  (if (= (isa.rdp::px-cycle (isa.rdp::rdp-px r)) isa.rdp::+cycle-fill+)
      (rv-fill-rect r w)
      (rv-draw r +rv-rect-kind+ w)))

(defun isa.rdp::pair-tmem-load (r w kind)
  "before a TMEM load (command word W; KIND 0 Load TLUT, 1 Load Block, 2 Load Tile): an image
   the Voodoo drew into written back first if the load can read it"
  (declare (type isa.rdp::rdp r) (type u64 w) (type u8 kind))
  (let* ((sl (ldb (byte 12 44) w)) (tl (ldb (byte 12 32) w)) (sh (ldb (byte 12 12) w))
         (th (ldb (byte 12 0) w))
         (stride (ash (* (isa.rdp::rdp-ti-width r) (ash 4 (isa.rdp::rdp-ti-size r))) -3))
         (base (isa.rdp::rdp-ti-addr r)) (a0 0) (a1 0))
    (declare (type u64 sl tl sh th stride base a0 a1))
    ;; the bytes it can read, a little more than less: whole rows, and a Load Block's run at
    ;; up to 8 bytes a texel
    (if (= kind 1)
        (setq a0 (+ base (* tl stride)) a1 (+ a0 (* (+ (- sh (min sh sl)) 1) 8) 8))
        (setq a0 (+ base (* (ash tl -2) stride)) a1 (+ base (* (+ (ash th -2) 1) stride) 8)))
    (rv-flush-read r a0 a1))
  (setq *rv-tex-gen* (wrap 32 (+ *rv-tex-gen* 1)))
  nil)

(defun isa.rdp::pair-written (a)
  "the RDP's own rasteriser (a refused primitive) wrote RDRAM at A; not the pair's write-back"
  (declare (type u32 a))
  (when (= *rv-own* 0) (rv-rdram-written a))
  nil)

(defun isa.rdp::pair-list-begin (r)
  "a list starts: the copies' rows the CPU or a DMA wrote since loaded again"
  (declare (type isa.rdp::rdp r))
  (rv-refresh r 0)
  (rv-refresh r 1))

(defun isa.rdp::pair-sync-full (r)
  (declare (type isa.rdp::rdp r))
  (rv-sync-full r))

(defun rv-init ()
  "the pair, on the display VD-DISPLAY-OPEN set up (the card or *VD-REF*: rows of 640 pixels,
   480 of them); drawing into the back buffer"
  (vd-shadow-reset)
  (dotimes (i 64) (setf (aref *rv-plan-set* i) 0))
  (dotimes (i 32) (setf (aref *rv-blend-set* i) 0))
  (setq *rv-tex-gen* 0)
  (rtcache-reset-of *rv-rtc*)
  (rtepoch-reset *rv-epoch*)
  (rv-tex-reset)
  (rv-counts-reset)
  (rv-totals-reset)
  nil)

(defun rv-install (r)
  "R's drawing to the Voodoo (its PAIR slot on)"
  (declare (type isa.rdp::rdp r))
  (rv-init)
  (setf (isa.rdp::rdp-pair r) 1)
  nil)
