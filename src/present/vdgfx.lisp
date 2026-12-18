;;;; vdgfx.lisp - guest-agnostic 3dfx Voodoo2 fixed-function graphics presenter.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared Voodoo2 fixed-function execution layer over isa.voodoo and core:rtcache, parameterized
;;;; by guest pixel/combiner/blender callbacks with zero guest ISA dependencies so any fixed-function
;;;; guest GPU can drive Voodoo2 hardware (or *VD-REF*) without per-pair files in src/isel/:
;;;;   - LFB sync:   core:rtcache dirty-box + write-epoch sync for back colour and auxiliary Z buffers
;;;;   - combiner:   exact FNV-1a hash lookup + least-error matcher over 31,104 colour and 5,184 alpha
;;;;                 Voodoo2 unit configurations (table generated once per build by cmake/vdgfxkeys.lisp)
;;;;   - blender:    exact + least-error search over alphaMode blend factors and fogMode on *VD-REF*
;;;;   - textures:   automatic Voodoo format selection (VD-CHOOSE-TEX-FORMAT), TMU0 upload, 64-entry cache
;;;;   - state/draw: shadow register writes, fbzColorPath/fbzMode/alphaMode/fogMode emission, triangles

(in-package :isa.voodoo)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (unless (with-model (voodoo) (feature-case (:setup t) (t nil)))
    (error "vdgfx: fixed-function presenter needs Voodoo2 clamp and texel factor (XSPE_VOODOO_MODEL=voodoo2)")))

;;; ---- typed array & 2-key cache helpers -----------------------------------------------------------

(defmacro vdgfx-defarrs (&rest specs)
  "Declare and define typed global scratch/cache arrays."
  (flet ((elt-type (ty)
           (case ty
             (u8 '(unsigned-byte 8)) (u16 '(unsigned-byte 16)) (u32 '(unsigned-byte 32)) (u64 '(unsigned-byte 64))
             (s32 '(signed-byte 32)) (s64 '(signed-byte 64)) (t ty))))
    `(progn
       ,@(loop for (name ty len . init) in specs
               for et = (elt-type ty)
               collect `(declaim (type (simple-array ,ty (,len)) ,name))
               collect `(defvar ,name (make-array ,len :element-type ',et
                                                  ,@(if init `(:initial-contents ',(first init)) '(:initial-element 0))))))))

(defmacro vdgfx-cache-2key ((set-arr key-arr slot k0 k1) hit-form miss-form)
  `(if (and (= (aref ,set-arr ,slot) 1) (= (aref ,key-arr (* 2 ,slot)) ,k0)
            (= (aref ,key-arr (+ (* 2 ,slot) 1)) ,k1))
       ,hit-form
       (progn
         ,miss-form
         (setf (aref ,set-arr ,slot) 1 (aref ,key-arr (* 2 ,slot)) ,k0 (aref ,key-arr (+ (* 2 ,slot) 1)) ,k1))))

;;; ---- shadow register writes & totals -------------------------------------------------------------

(declaim (type u64 *vdgfx-writes* *vdgfx-lfb-up* *vdgfx-lfb-down* *vdgfx-texels*))
(defvar *vdgfx-writes* 0 "register writes")
(defvar *vdgfx-lfb-up* 0 "pixels written through the LFB (images loaded)")
(defvar *vdgfx-lfb-down* 0 "pixels read through the LFB (images written back)")
(defvar *vdgfx-texels* 0 "texels downloaded")

(defun vdgfx-totals-reset ()
  (setq *vdgfx-writes* 0 *vdgfx-lfb-up* 0 *vdgfx-lfb-down* 0 *vdgfx-texels* 0)
  nil)

(defmacro vdgfx-w (name v &optional (chip 0))
  `(progn (setq *vdgfx-writes* (wrap 64 (+ *vdgfx-writes* (vd-shadow-write (vd-reg-address ,name) (logand ,v #xFFFFFFFF) ,chip))))
          nil))

(defmacro vdgfx-ws (name v &optional (chip 0))
  `(progn (setq *vdgfx-writes* (wrap 64 (+ *vdgfx-writes* (vd-shadow-write-state (vd-reg-address ,name) (logand ,v #xFFFFFFFF) ,chip))))
          nil))

(defmacro vdgfx-plane-regs (start ddx ddy sv dx dy)
  `(setq *vdgfx-writes* (wrap 64 (+ *vdgfx-writes* (vd-shadow-plane ,start ,ddx ,ddy ,sv ,dx ,dy)))))

;;; ---- LFB render-target cache & write-epoch sync --------------------------------------------------

(defconstant +vdgfx-box-draw+ 0) (defconstant +vdgfx-box-clip+ 4)
(defconstant +vdgfx-box-t+ 8) (defconstant +vdgfx-box-b+ 12)

(declaim (type rtcache *vdgfx-rtc*) (type rtepoch *vdgfx-epoch*) (type u8 *vdgfx-own*))
(vdgfx-defarrs (*vdgfx-box* s32 16))
(defvar *vdgfx-rtc* (make-rtcache))
(defvar *vdgfx-epoch* (make-rtepoch))
(defvar *vdgfx-own* 0 "1 while the presenter writes guest memory itself")

(defmacro vdgfx-mark-addr (p)
  "mark 256-byte guest memory line at physical address P as externally written"
  `(rtepoch-mark-addr *vdgfx-epoch* ,p 8))

(defun vdgfx-mark-all ()
  "mark all guest memory lines as externally written"
  (rtepoch-mark-all *vdgfx-epoch*))

(defun vdgfx-lfb-mode (format read-buffer)
  (declare (type u8 format read-buffer))
  (vdgfx-ws "lfbMode" (vd-lfb-mode-val format 1 0 read-buffer)))

(defun vdgfx-pixel-address (z x y)
  (declare (type u8 z) (type s32 x y))
  (logand (+ (aref (rtc-address *vdgfx-rtc*) z) (* 2 (+ (* y (aref (rtc-width *vdgfx-rtc*) z)) x))) #xFFFFFF))

(defun vdgfx-on-screen (b row-width)
  "is box B inside the Voodoo's +VD-SCREEN-W+ x +VD-SCREEN-H+ buffers, ROW-WIDTH too?"
  (declare (type u8 b) (type s32 row-width))
  (and (<= (rtbox-x1 *vdgfx-box* b) +vd-screen-w+) (<= (rtbox-y1 *vdgfx-box* b) +vd-screen-h+)
       (<= row-width +vd-screen-w+)))

(defun vdgfx-clip (b)
  (declare (type u8 b))
  (setq *vdgfx-writes*
        (wrap 64 (+ *vdgfx-writes*
                     (vd-shadow-clip (rtbox-x0 *vdgfx-box* b) (rtbox-y0 *vdgfx-box* b)
                                     (rtbox-x1 *vdgfx-box* b) (rtbox-y1 *vdgfx-box* b)))))
  nil)

(defun vdgfx-fastfill (z color)
  (declare (type u8 z) (type u32 color))
  (setq *vdgfx-writes* (wrap 64 (+ *vdgfx-writes* (vd-shadow-fastfill z color 1))))
  nil)

(defmacro vdgfx-load-row-with (z y x0 x1 (px-x px-y) load-pixel-form)
  "upload pixel pairs [X0..X1) on row Y of target Z via LFB and stamp its write epoch"
  (let ((lx (gensym "LX")) (ly (gensym "LY")) (p0 (gensym "P0")) (p1 (gensym "P1")))
    `(let ((,ly ,y))
       (loop for ,lx from (logand ,x0 (lognot 1)) below ,x1 by 2 do
         (setq *vdgfx-lfb-up* (wrap 64 (+ *vdgfx-lfb-up* 2)))
         (let ((,p0 (let ((,px-x ,lx) (,px-y ,ly)) ,load-pixel-form))
               (,p1 (let ((,px-x (+ ,lx 1)) (,px-y ,ly)) ,load-pixel-form)))
           (vd-lfb-out ,lx ,ly ,p0 ,p1)))
       (when (and (>= ,ly 0) (< ,ly +vd-screen-h+))
         (rtepoch-stamp-row *vdgfx-epoch* (+ (* ,z +vd-screen-h+) ,ly)))
       nil)))

(defmacro vdgfx-write-back-with (z (px-x px-y px-v) store-pixel-form)
  "read back dirty box of target Z from Voodoo LFB into guest memory via STORE-PIXEL-FORM"
  `(when (= (rtcache-dirty-box-empty-p *vdgfx-rtc* ,z) 0)
     (setq *vdgfx-own* 1)
     (vdgfx-lfb-mode 0 (if (= ,z 1) 2 1))
     (do-vd-lfb-read-box (,px-x ,px-y ,px-v (rtcache-dirty-x0 *vdgfx-rtc* ,z) (rtcache-dirty-y0 *vdgfx-rtc* ,z)
                                (rtcache-dirty-x1 *vdgfx-rtc* ,z) (rtcache-dirty-y1 *vdgfx-rtc* ,z) *vdgfx-lfb-down*)
       ,store-pixel-form)
     (setq *vdgfx-own* 0)
     (rtcache-clear-dirty-box *vdgfx-rtc* ,z)))

(defmacro vdgfx-refresh-with (z flush-form (row-y row-x0 row-x1) load-row-form)
  "reload any rows of target Z whose guest memory lines changed since last upload"
  `(when (> (rtcache-count-stale-rows *vdgfx-rtc* ,z *vdgfx-epoch* (* ,z +vd-screen-h+) 2 #x1000000 8) 0)
     ,flush-form
     (vdgfx-lfb-mode (if (= ,z 1) 15 0) 1)
     (do-rtcache-stale-rows (,row-y ,row-x0 ,row-x1 *vdgfx-rtc* ,z *vdgfx-epoch* (* ,z +vd-screen-h+) 2 #x1000000 8)
       ,load-row-form)
     (rtepoch-advance *vdgfx-epoch*)))

(defmacro vdgfx-bind-with (b0 z addr width flush-form load-row-macro)
  "bind box B0 of target Z (at guest ADDR, WIDTH) into Voodoo LFB cache"
  `(rtcache-bind-box *vdgfx-rtc* ,z *vdgfx-epoch* *vdgfx-box* ,b0 +vdgfx-box-t+ +vdgfx-box-b+ 2
                     ,addr ,width ,z
                     ,flush-form
                     (vdgfx-lfb-mode (if (= ,z 1) 15 0) 1)
                     ,load-row-macro))

;;; ---- Voodoo2 combiner unit model & exact/least-error matcher -------------------------------------
;;; Inputs per sample (8 bytes): TX TA SH SA K0 K0A K1 K1A. 42 canonical samples (all 0, all 255,
;;; and 40 LCG draws, seed 12345). 31,104 colour configs and 5,184 alpha configs sharing 18 groups
;;; (shade * 6 + aselect * 2 + cca_localselect). Sorted FNV-1a key tables generated once per build
;;; by cmake/vdgfxkeys.lisp and loaded before this file.

(defconstant +vdgfx-samples+ 42)
(defconstant +vdgfx-controls+ 288)
(defconstant +vdgfx-colour-configs+ (* 108 +vdgfx-controls+))
(defconstant +vdgfx-alpha-configs+ (* 18 +vdgfx-controls+))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vdgfx-make-samples ()
    (let ((a (make-array (* 8 42) :element-type '(unsigned-byte 8) :initial-element 0)) (x 12345))
      (dotimes (i 8) (setf (aref a (+ 8 i)) 255))
      (loop for s from 2 below 42 do
        (dotimes (i 8)
          (setq x (logand (+ (* x 1103515245) 12345) #xFFFFFFFF))
          (setf (aref a (+ (* 8 s) i)) (ldb (byte 8 16) x))))
      a)))

(declaim (type (simple-array u8 (336)) *vdgfx-sample*))
(defvar *vdgfx-sample* (vdgfx-make-samples) "the 42 canonical samples, 8 inputs each")

(defmacro vdgfx-shade-product (x k) `(ash (* ,x (+ ,k 1)) -8))

(defmacro with-vdgfx-config ((ci alpha) (lsel rgbsel alsel asel shade iv ad rv ms sl zo) &body body)
  (let ((k (gensym "K")) (g (gensym "G")))
    `(let* ((,k (mod ,ci +vdgfx-controls+)) (,g (floor ,ci +vdgfx-controls+)) (,lsel 0) (,rgbsel 0))
       (when (= ,alpha 0)
         (setq ,lsel (mod ,g 2) ,rgbsel (mod (floor ,g 2) 3) ,g (floor ,g 6)))
       (let* ((,alsel (mod ,g 2)) (,asel (mod (floor ,g 2) 3)) (,shade (floor ,g 6))
              (,iv (mod ,k 2)) (,ad (mod (floor ,k 2) 3)) (,rv (mod (floor ,k 6) 2)) (,ms (mod (floor ,k 12) 6))
              (,sl (mod (floor ,k 72) 2)) (,zo (floor ,k 144)))
         ,@body))))

(defmacro do-vdgfx-colour-configs ((ci down) (lsel rgbsel alsel asel shade iv ad rv ms sl zo) &body body)
  (let ((inner `(progn ,@(and down `((setq ,ci (- ,ci 1)))) ,@body ,@(and (not down) `((setq ,ci (+ ,ci 1)))))))
    (dolist (f `((,iv 2) (,ad 3) (,rv 2) (,ms 6) (,sl 2) (,zo 2) (,lsel 2) (,rgbsel 3) (,alsel 2) (,asel 3) (,shade 3)))
      (setq inner (if down
                      `(loop for ,(first f) from ,(- (second f) 1) downto 0 do ,inner)
                      `(dotimes (,(first f) ,(second f)) ,inner))))
    `(let ((,ci ,(if down '+vdgfx-colour-configs+ 0)))
       (declare (type u32 ,ci))
       ,inner)))

(defun vdgfx-unit-at (alpha s lsel rgbsel alsel asel shade iv ad rv ms sl zo)
  (declare (type u8 alpha s lsel rgbsel alsel asel shade iv ad rv ms sl zo))
  (let* ((o (* 8 s)) (tx (aref *vdgfx-sample* o)) (ta (aref *vdgfx-sample* (+ o 1)))
         (sh0 (aref *vdgfx-sample* (+ o 2))) (sa0 (aref *vdgfx-sample* (+ o 3)))
         (k0 (aref *vdgfx-sample* (+ o 4))) (k0a (aref *vdgfx-sample* (+ o 5)))
         (k1 (aref *vdgfx-sample* (+ o 6))) (k1a (aref *vdgfx-sample* (+ o 7)))
         (sh (case shade (0 sh0) (1 (vdgfx-shade-product sh0 k0)) (t (vdgfx-shade-product sh0 k1))))
         (sa (case shade (0 sa0) (1 (vdgfx-shade-product sa0 k0a)) (t (vdgfx-shade-product sa0 k1a))))
         (aother (case asel (0 sa) (1 ta) (t k1a))) (alocal (if (= alsel 0) sa k0a)))
    (if (= alpha 1)
        (vd-combine aother alocal aother alocal ta ta zo sl ms rv ad iv)
        (vd-combine (case rgbsel (0 sh) (1 tx) (t k1)) (if (= lsel 0) sh k0) aother alocal ta tx
                    zo sl ms rv ad iv))))

(defun vdgfx-config-group (ci alpha)
  (declare (type u32 ci) (type u8 alpha))
  (if (= alpha 1) (floor ci +vdgfx-controls+) (floor ci (* 6 +vdgfx-controls+))))

(defun vdgfx-hash-step (h v)
  (declare (type u32 h v))
  (wrap 32 (* (logxor h (logand v #xFF)) 16777619)))

(defun vdgfx-config-hash (ci alpha)
  (declare (type u32 ci) (type u8 alpha))
  (let ((h 2166136261))
    (declare (type u32 h))
    (when (= alpha 1) (setq h (vdgfx-hash-step h (vdgfx-config-group ci 1))))
    (with-vdgfx-config (ci alpha) (lsel rgbsel alsel asel shade iv ad rv ms sl zo)
      (dotimes (s +vdgfx-samples+)
        (setq h (vdgfx-hash-step h (vdgfx-unit-at alpha s lsel rgbsel alsel asel shade iv ad rv ms sl zo)))))
    h))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vdgfx-make-keys (alpha)
    (let* ((n (if (= alpha 1) +vdgfx-alpha-configs+ +vdgfx-colour-configs+))
           (keys (make-array n :element-type '(unsigned-byte 64) :initial-element 0)))
      (dotimes (ci n) (setf (aref keys ci) (logior (ash (vdgfx-config-hash ci alpha) 16) ci)))
      (sort keys #'<))))

(declaim (type (simple-array u64 (31104)) *vdgfx-colour-keys*)
         (type (simple-array u64 (5184)) *vdgfx-alpha-keys*))
(defvar *vdgfx-colour-keys* (vdgfx-make-keys 0))
(defvar *vdgfx-alpha-keys* (vdgfx-make-keys 1))

(vdgfx-defarrs (*vdgfx-want-c* u8 42) (*vdgfx-want-a* u8 42) (*vdgfx-group-e* u32 18) (*vdgfx-group-k* u32 18))
(declaim (type u32 *vdgfx-m-colour* *vdgfx-m-alpha* *vdgfx-m-ec* *vdgfx-m-ea*))
(defvar *vdgfx-m-colour* 0) (defvar *vdgfx-m-alpha* 0) (defvar *vdgfx-m-ec* 0) (defvar *vdgfx-m-ea* 0)

(defun vdgfx-want-inputs (colour alpha)
  "fill *VDGFX-WANT-C* and *VDGFX-WANT-A* with sample input indices COLOUR and ALPHA (0..7)"
  (declare (type u8 colour alpha))
  (dotimes (s +vdgfx-samples+)
    (setf (aref *vdgfx-want-c* s) (aref *vdgfx-sample* (+ (* 8 s) colour))
          (aref *vdgfx-want-a* s) (aref *vdgfx-sample* (+ (* 8 s) alpha))))
  nil)

(defun vdgfx-want-hash (alpha group)
  (declare (type u8 alpha group))
  (let ((h 2166136261))
    (declare (type u32 h))
    (when (= alpha 1) (setq h (vdgfx-hash-step h group)))
    (dotimes (s +vdgfx-samples+)
      (setq h (vdgfx-hash-step h (if (= alpha 1) (aref *vdgfx-want-a* s) (aref *vdgfx-want-c* s)))))
    h))

(defun vdgfx-fields-error (alpha limit lsel rgbsel alsel asel shade iv ad rv ms sl zo)
  (declare (type u8 alpha lsel rgbsel alsel asel shade iv ad rv ms sl zo) (type u32 limit))
  (let ((e 0))
    (declare (type u32 e))
    (dotimes (s +vdgfx-samples+)
      (when (> e limit) (return))
      (setq e (max e (abs (- (vdgfx-unit-at alpha s lsel rgbsel alsel asel shade iv ad rv ms sl zo)
                             (if (= alpha 1) (aref *vdgfx-want-a* s) (aref *vdgfx-want-c* s)))))))
    e))

(defun vdgfx-config-error (ci alpha limit)
  (declare (type u32 ci limit) (type u8 alpha))
  (with-vdgfx-config (ci alpha) (lsel rgbsel alsel asel shade iv ad rv ms sl zo)
    (vdgfx-fields-error alpha limit lsel rgbsel alsel asel shade iv ad rv ms sl zo)))

(defmacro vdgfx-key (alpha i) `(if (= ,alpha 1) (aref *vdgfx-alpha-keys* ,i) (aref *vdgfx-colour-keys* ,i)))

(defun vdgfx-keys-first (alpha h)
  (declare (type u8 alpha) (type u32 h))
  (let ((lo 0) (hi (if (= alpha 1) +vdgfx-alpha-configs+ +vdgfx-colour-configs+)))
    (declare (type u32 lo hi))
    (loop while (< lo hi) do
      (let ((mid (ash (+ lo hi) -1)))
        (if (< (ash (vdgfx-key alpha mid) -16) h) (setq lo (+ mid 1)) (setq hi mid))))
    lo))

(defun vdgfx-exact-alpha (group)
  (declare (type u8 group))
  (let* ((h (vdgfx-want-hash 1 group)) (i (vdgfx-keys-first 1 h)) (out #xFFFFFFFF))
    (declare (type u32 h i out))
    (loop while (and (= out #xFFFFFFFF) (< i +vdgfx-alpha-configs+) (= (ash (vdgfx-key 1 i) -16) h)) do
      (let ((ai (logand (vdgfx-key 1 i) #xFFFF)))
        (when (and (= (vdgfx-config-group ai 1) group) (= (vdgfx-config-error ai 1 0) 0))
          (setq out ai)))
      (setq i (+ i 1)))
    out))

(defun vdgfx-match (shades)
  "match *VDGFX-WANT-C* and *VDGFX-WANT-A* against Voodoo2 units -> *VDGFX-M-COLOUR/ALPHA/EC/EA*"
  (declare (type u8 shades))
  (let* ((h (vdgfx-want-hash 0 0)) (i (vdgfx-keys-first 0 h)) (found 0))
    (declare (type u32 h i))
    (loop while (and (= found 0) (< i +vdgfx-colour-configs+) (= (ash (vdgfx-key 0 i) -16) h)) do
      (let ((ci (logand (vdgfx-key 0 i) #xFFFF)))
        (when (and (logbitp (floor ci (* 36 +vdgfx-controls+)) shades) (= (vdgfx-config-error ci 0 0) 0))
          (let ((ai (vdgfx-exact-alpha (vdgfx-config-group ci 0))))
            (unless (= ai #xFFFFFFFF)
              (setq found 1 *vdgfx-m-colour* ci *vdgfx-m-alpha* ai *vdgfx-m-ec* 0 *vdgfx-m-ea* 0)))))
      (setq i (+ i 1)))
    (when (= found 0)
      (let ((best 1000))
        (declare (type u32 best))
        (do-vdgfx-colour-configs (ci nil) (lsel rgbsel alsel asel shade iv ad rv ms sl zo)
          (when (logbitp shade shades)
            (setq best (min best (vdgfx-fields-error 0 best lsel rgbsel alsel asel shade iv ad rv ms sl zo)))))
        (dotimes (g 18) (setf (aref *vdgfx-group-e* g) #xFFFFFFFF))
        (let ((pick-e #xFFFFFFFF))
          (declare (type u32 pick-e))
          (do-vdgfx-colour-configs (ci t) (lsel rgbsel alsel asel shade iv ad rv ms sl zo)
            (when (and (logbitp shade shades)
                       (= (vdgfx-fields-error 0 best lsel rgbsel alsel asel shade iv ad rv ms sl zo) best))
              (let ((g (vdgfx-config-group ci 0)))
                (when (= (aref *vdgfx-group-e* g) #xFFFFFFFF)
                  (let ((ge #xFFFFFFFF) (gk 0))
                    (declare (type u32 ge gk))
                    (dotimes (k +vdgfx-controls+)
                      (let ((e (vdgfx-config-error (+ (* g +vdgfx-controls+) k) 1 ge)))
                        (when (< e ge) (setq ge e gk (+ (* g +vdgfx-controls+) k)))))
                    (setf (aref *vdgfx-group-e* g) ge (aref *vdgfx-group-k* g) gk)))
                (when (< (aref *vdgfx-group-e* g) pick-e)
                  (setq pick-e (aref *vdgfx-group-e* g) *vdgfx-m-colour* ci *vdgfx-m-alpha* (aref *vdgfx-group-k* g))))))
          (setq *vdgfx-m-ec* best *vdgfx-m-ea* pick-e)))))
  nil)

(defun vdgfx-colour-path (ci ai textured)
  "encode fbzColorPath register word for colour config CI, alpha config AI, and TEXTURED (0/1)"
  (declare (type u32 ci ai) (type u8 textured))
  (let* ((k (mod ci +vdgfx-controls+)) (g (floor ci +vdgfx-controls+)) (ka (mod ai +vdgfx-controls+)) (v 0))
    (declare (type u32 v))
    (macrolet ((f (field x) `(setq v (vd-set-field fbzColorPath ,field v ,x)))
               (ctl (k n d) `(mod (floor ,k ,d) ,n))
               (ctls (src zo sl ms rv iv)
                 `(progn (f ,zo (floor ,src 144)) (f ,sl (ctl ,src 2 72)) (f ,ms (ctl ,src 6 12))
                         (f ,rv (ctl ,src 2 6)) (f ,iv (ctl ,src 2 1)))))
      (f rgbselect (mod (floor g 2) 3)) (f aselect (mod (floor g 12) 3))
      (f cc-localselect (mod g 2)) (f cca-localselect (mod (floor g 6) 2))
      (ctls k cc-zero-other cc-sub-clocal cc-mselect cc-reverse-blend cc-invert-output)
      (f cc-add-clocal (logand (ctl k 3 2) 1)) (f cc-add-alocal (ash (ctl k 3 2) -1))
      (ctls ka cca-zero-other cca-sub-clocal cca-mselect cca-reverse-blend cca-invert-output)
      (f cca-add-clocal 0) (f cca-add-alocal (if (> (ctl ka 3 2) 0) 1 0))
      (f texture-enable textured) (f clamp 1))
    v))

;;; ---- generic 64-entry combiner plan scratch & cache ----------------------------------------------

(defconstant +vdgfx-plan-direct+ 0) (defconstant +vdgfx-plan-bake+ 1) (defconstant +vdgfx-plan-bake0+ 2)
(defconstant +vdgfx-plan-refused+ 3) (defconstant +vdgfx-plan-copy+ 4)
(defconstant +vdgfx-p-kind+ 0) (defconstant +vdgfx-p-why+ 1) (defconstant +vdgfx-p-colour+ 2)
(defconstant +vdgfx-p-alpha+ 3) (defconstant +vdgfx-p-placement+ 4) (defconstant +vdgfx-p-ec+ 5)
(defconstant +vdgfx-p-ea+ 6) (defconstant +vdgfx-p-bake+ 7) (defconstant +vdgfx-p-flags+ 8)
(defconstant +vdgfx-p-words+ 9)

(vdgfx-defarrs (*vdgfx-plan* u32 9) (*vdgfx-try* u32 9)
               (*vdgfx-plan-keys* u64 128) (*vdgfx-plans* u32 576) (*vdgfx-plan-set* u8 64))
(declaim (type u8 *vdgfx-shades*))
(defvar *vdgfx-shades* 7)

(defun vdgfx-plan-error (p)
  (declare (type (simple-array u32 (9)) p))
  (max (aref p +vdgfx-p-ec+) (aref p +vdgfx-p-ea+)))

(defun vdgfx-try-to-plan (new-wins)
  (declare (type u8 new-wins))
  (when (or (= (aref *vdgfx-plan* +vdgfx-p-kind+) +vdgfx-plan-refused+)
            (< (vdgfx-plan-error *vdgfx-try*) (vdgfx-plan-error *vdgfx-plan*))
            (and (= new-wins 1) (= (vdgfx-plan-error *vdgfx-try*) (vdgfx-plan-error *vdgfx-plan*))))
    (dotimes (i +vdgfx-p-words+) (setf (aref *vdgfx-plan* i) (aref *vdgfx-try* i))))
  nil)

(defun vdgfx-try (kind placement bake flags)
  (declare (type u8 kind placement bake flags))
  (vdgfx-match *vdgfx-shades*)
  (setf (aref *vdgfx-try* +vdgfx-p-kind+) kind (aref *vdgfx-try* +vdgfx-p-why+) 0
        (aref *vdgfx-try* +vdgfx-p-colour+) *vdgfx-m-colour* (aref *vdgfx-try* +vdgfx-p-alpha+) *vdgfx-m-alpha*
        (aref *vdgfx-try* +vdgfx-p-placement+) placement (aref *vdgfx-try* +vdgfx-p-ec+) *vdgfx-m-ec*
        (aref *vdgfx-try* +vdgfx-p-ea+) *vdgfx-m-ea* (aref *vdgfx-try* +vdgfx-p-bake+) bake
        (aref *vdgfx-try* +vdgfx-p-flags+) flags)
  nil)

;;; ---- Voodoo2 blender & fog unit matcher ----------------------------------------------------------

(defconstant +vdgfx-no-blend+ 255)
(defconstant +vdgfx-target-combined+ 0) (defconstant +vdgfx-target-shade+ 1)

(vdgfx-defarrs (*vdgfx-blend-p* u8 5 (0 40 100 170 255)) (*vdgfx-blend-a* u8 5 (0 50 128 200 255))
               (*vdgfx-blend-m* u8 4 (0 9 20 31))
               (*vdgfx-blend-sf* u8 7 (1 5 4 0 2 6 15)) (*vdgfx-blend-df* u8 7 (5 1 4 0 2 6 15))
               (*vdgfx-blend-keys* u64 64) (*vdgfx-blend-set* u8 32) (*vdgfx-blends* u32 160)
               (*vdgfx-blend-want* u8 500))
(declaim (type u8 *vdgfx-b-fog* *vdgfx-b-sf* *vdgfx-b-df* *vdgfx-b-alpha*) (type u32 *vdgfx-b-error*))
(defvar *vdgfx-b-fog* 0) (defvar *vdgfx-b-sf* 0) (defvar *vdgfx-b-df* 0)
(defvar *vdgfx-b-alpha* 0) (defvar *vdgfx-b-error* 0)

(defun vdgfx-host-blend (fog blend alpha p pa sa m5)
  "evaluate Voodoo2 fog and blend on *VD-REF*'s registers for one channel -> 5-bit output"
  (declare (type u8 fog blend alpha p pa sa m5))
  (let* ((v *vd-ref*) (a (if (= alpha +vdgfx-target-shade+) sa pa))
         (colour (vd-argb a p p p))
         (fogged (if (= fog 1) (vd-fog v colour 0 0 sa) colour))
         (dst (vd-expand565 (logior (ash m5 11) (ash (logior (ash m5 1) (ash m5 -4)) 5) m5)))
         (out (if (= blend 1) (vd-blend v fogged colour dst #xFF) fogged)))
    (ash (vd-ch out 2) -3)))

(defun vdgfx-blend-search-want (fog-rgb)
  "search Voodoo2 fog+blend settings against caller-filled 500-entry *VDGFX-BLEND-WANT* -> *VDGFX-B-*"
  (declare (type u32 fog-rgb))
  (let* ((v *vd-ref*) (best-e #xFFFFFFFF) (n 0)
         (fog-mode (vd-r v "fogMode")) (fog-colour (vd-r v "fogColor"))
         (fbz (vd-r v "fbzMode")) (am (vd-r v "alphaMode")))
    (declare (type u32 best-e n))
    (setf (vd-r v "fogColor") fog-rgb (vd-r v "fbzMode") 0)
    (block search
      (dotimes (alpha 2)
        (dotimes (fog 2)
          (setf (vd-r v "fogMode")
                (if (= fog 1) (logior (vd-set-field fogMode enable 0 1) (vd-set-field fogMode fogalpha 0 1)) 0))
          (dotimes (b 50)
            (when (> b 0)
              (setf (vd-r v "alphaMode")
                    (logior (vd-set-field alphaMode alpha-blend 0 1)
                            (vd-set-field alphaMode src-rgb 0 (aref *vdgfx-blend-sf* (floor (- b 1) 7)))
                            (vd-set-field alphaMode dst-rgb 0 (aref *vdgfx-blend-df* (mod (- b 1) 7))))))
            (let ((e 0))
              (declare (type u32 e))
              (setq n 0)
              (loop while (and (< n 500) (<= e best-e)) do
                (let ((p (aref *vdgfx-blend-p* (floor n 100)))
                      (pa (aref *vdgfx-blend-a* (mod (floor n 20) 5)))
                      (sa (aref *vdgfx-blend-a* (mod (floor n 4) 5)))
                      (m5 (aref *vdgfx-blend-m* (mod n 4))))
                  (setq e (max e (abs (- (aref *vdgfx-blend-want* n)
                                         (vdgfx-host-blend fog (if (> b 0) 1 0) alpha p pa sa m5))))
                        n (+ n 1))))
              (when (< e best-e)
                (setq best-e e *vdgfx-b-fog* fog *vdgfx-b-alpha* alpha
                      *vdgfx-b-sf* (if (> b 0) (aref *vdgfx-blend-sf* (floor (- b 1) 7)) +vdgfx-no-blend+)
                      *vdgfx-b-df* (if (> b 0) (aref *vdgfx-blend-df* (mod (- b 1) 7)) +vdgfx-no-blend+))
                (when (= e 0) (return-from search))))))))
    (setf (vd-r v "fogMode") fog-mode (vd-r v "fogColor") fog-colour (vd-r v "fbzMode") fbz (vd-r v "alphaMode") am)
    (setq *vdgfx-b-error* best-e)
    nil))

;;; ---- Voodoo2 TMU texture format matcher, upload & 64-entry cache ---------------------------------

(defconstant +vdgfx-tex-entries+ 64)
(defconstant +vdgfx-tex-key-words+ 32)
(defconstant +vdgfx-e-off-s+ 9) (defconstant +vdgfx-e-off-t+ 10) (defconstant +vdgfx-e-words+ 11)

(vdgfx-defarrs (*vdgfx-tex-keys* u32 2048) (*vdgfx-tex-key* u32 32) (*vdgfx-tex-entry* u32 704)
               (*vdgfx-tex-set* u8 64) (*vdgfx-tex* u32 11)
               (*vdgfx-texel-buf* u32 65536) (*vdgfx-texel-words* u16 65536))
(declaim (type u32 *vdgfx-tex-gen* *vdgfx-tex-round*))
(defvar *vdgfx-tex-gen* 0)
(defvar *vdgfx-tex-round* 0)

(defun vdgfx-tex-cache-clear ()
  (dotimes (i 64) (setf (aref *vdgfx-tex-set* i) 0))
  (setq *vdgfx-tex-round* 0)
  nil)

(defun vdgfx-tex-reset ()
  (vdgfx-tex-cache-clear)
  (vd-tmu-reset)
  nil)

(defun vdgfx-tex-find ()
  "find matching entry for *VDGFX-TEX-KEY* in the 64-entry texture cache, or 64"
  (let ((out 64))
    (dotimes (e +vdgfx-tex-entries+)
      (when (and (= out 64) (= (aref *vdgfx-tex-set* e) 1))
        (let ((same 1))
          (dotimes (i +vdgfx-tex-key-words+)
            (unless (= (aref *vdgfx-tex-keys* (+ (* e +vdgfx-tex-key-words+) i)) (aref *vdgfx-tex-key* i))
              (setq same 0)))
          (when (= same 1) (setq out e)))))
    out))

(defun vdgfx-tex-load-hit (e)
  (declare (type u32 e))
  (dotimes (i +vdgfx-e-words+) (setf (aref *vdgfx-tex* i) (aref *vdgfx-tex-entry* (+ (* e +vdgfx-e-words+) i))))
  nil)

(defun vdgfx-tex-upload (w h clamp-s clamp-t off-s off-t)
  "pick Voodoo2 texel format for *VDGFX-TEXEL-BUF* (W x H RGBA32), upload to TMU0, cache under
   *VDGFX-TEX-KEY* -> flags (bit 0 precision loss, bit 1 TMU memory wrapped)"
  (declare (type s32 w h clamp-s clamp-t off-s off-t))
  (let* ((n (* w h))
         (cf (vd-choose-tex-format *vd-ref* *vdgfx-texel-buf* n))
         (format (logand cf #xFF))
         (hash 14695981039346656037)
         (flags (if (logbitp 8 cf) 1 0)))
    (declare (type u64 hash) (type u8 flags))
    (dotimes (i n)
      (let ((x (vd-texel-encode format (aref *vdgfx-texel-buf* i))))
        (setf (aref *vdgfx-texel-words* i) x)
        (setq hash (wrap 64 (* (logxor hash x) 1099511628211)))))
    (setq hash (wrap 64 (* (logxor hash (logior w (ash h 9) (ash format 18))) 1099511628211)))
    (setq *vdgfx-writes* (wrap 64 (+ *vdgfx-writes* (vd-tmu-upload *vdgfx-tex* *vdgfx-texel-words* w h format hash clamp-s clamp-t)))
          *vdgfx-texels* (wrap 64 (+ *vdgfx-texels* *vd-tmu-last-texels*)))
    (when (= *vd-tmu-wrapped* 1)
      (vdgfx-tex-cache-clear)
      (setq flags (logior flags 2)))
    (setf (aref *vdgfx-tex* +vdgfx-e-off-s+) off-s (aref *vdgfx-tex* +vdgfx-e-off-t+) off-t)
    (let ((slot *vdgfx-tex-round*))
      (setq *vdgfx-tex-round* (logand (+ slot 1) 63))
      (setf (aref *vdgfx-tex-set* slot) 1)
      (dotimes (i +vdgfx-tex-key-words+)
        (setf (aref *vdgfx-tex-keys* (+ (* slot +vdgfx-tex-key-words+) i)) (aref *vdgfx-tex-key* i)))
      (dotimes (i +vdgfx-e-words+)
        (setf (aref *vdgfx-tex-entry* (+ (* slot +vdgfx-e-words+) i)) (aref *vdgfx-tex* i))))
    flags))

;;; ---- Voodoo2 draw state emission & lifecycle -----------------------------------------------------

(declaim (type u32 *vdgfx-color0* *vdgfx-color1*))
(defvar *vdgfx-color0* 0) (defvar *vdgfx-color1* 0)

(defun vdgfx-emit-state (ci ai textured persp bilinear dither zc zfunc zu zbias alpha-mode fog-on fog-rgb)
  "emit Voodoo2 fixed-function pipeline registers for a primitive"
  (declare (type u32 ci ai alpha-mode fog-rgb) (type u8 textured persp bilinear dither zc zfunc zu zbias fog-on))
  (vdgfx-ws "color0" *vdgfx-color0*)
  (vdgfx-ws "color1" *vdgfx-color1*)
  (vdgfx-ws "fbzColorPath" (vdgfx-colour-path ci ai textured))
  (when (= textured 1)
    (setq *vdgfx-writes* (wrap 64 (+ *vdgfx-writes* (vd-tmu-regs *vdgfx-tex* persp bilinear)))))
  (let ((fm 0))
    (declare (type u32 fm))
    (macrolet ((ff (field val) `(setq fm (vd-set-field fbzMode ,field fm ,val))))
      (ff clip 1) (ff rgb-write 1) (ff draw-buffer 1) (ff dither dither)
      (ff depth zc) (ff depth-func (if (= zc 1) zfunc 7))
      (ff aux-write zu) (ff depth-bias zbias))
    (vdgfx-ws "fbzMode" fm))
  (when (= zbias 1) (vdgfx-ws "zaColor" (logand (- 64) #xFFFF)))
  (vdgfx-ws "alphaMode" alpha-mode)
  (vdgfx-ws "fogMode" (if (= fog-on 1) (logior (vd-set-field fogMode enable 0 1) (vd-set-field fogMode fogalpha 0 1)) 0))
  (when (= fog-on 1) (vdgfx-ws "fogColor" fog-rgb))
  nil)

(defun vdgfx-init ()
  "reset Voodoo2 fixed-function presenter caches, shadow state, and counters"
  (vd-shadow-reset)
  (dotimes (i 64) (setf (aref *vdgfx-plan-set* i) 0))
  (dotimes (i 32) (setf (aref *vdgfx-blend-set* i) 0))
  (setq *vdgfx-tex-gen* 0)
  (rtcache-reset-of *vdgfx-rtc*)
  (rtepoch-reset *vdgfx-epoch*)
  (vdgfx-tex-reset)
  (vdgfx-totals-reset)
  nil)
