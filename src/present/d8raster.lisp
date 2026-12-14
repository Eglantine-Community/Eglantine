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
      (+dp-textured+ :cpu "textured: the texture read from the memory, the texture window, the modulation and the transparent texel are not described on the Direct3D 8 path yet")
      (+dp-mask+ :cpu "the mask test: a draw that reads the memory's mask bit (no stencil of it on the Direct3D 8 path)")
      (+dp-blend+ :cpu "semi-transparency: no described Direct3D 8 blend equals the guest's combine equation with this mask bit (the build's search: *DP-BLEND-PLANS*; the multiplying factors are not described, src/hostisa/d3d8/blend.lisp)")
      (+dp-rules+ :cpu "rasterization rules other than psx-spans")
      (+dp-target+ :cpu "a target other than the a1b5g5r5 memory at 0, pitch 2048")
      (+dp-size+ :cpu "a primitive 1024 pixels wide or 512 high, or more")
      (+dp-topology+ :refused "a topology the presenter does not draw on Direct3D 8")
      (+dp-a-dither+ :approx "the guest's dither not drawn: the Direct3D 8 path writes the colour undithered")
      (+dp-a-shade+ :approx "Gouraud colours: Direct3D 8 interpolates the vertex colours, not the guest's steps")
      (+dp-a-line+ :approx "a line drawn as a parallelogram of two triangles, not the guest's line steps"))))

(defmacro define-dp-reasons ()
  `(progn ,@(loop for (name) in *dp-reasons* for i from 0 collect `(defconstant ,name ,i))))
(define-dp-reasons)

(declaim (type (simple-array u32 (16)) *dp-count*) (type (simple-array u8 (16)) *dp-said*))
(defvar *dp-count* (make-array 16 :element-type 'u32 :initial-element 0))
(defvar *dp-said* (make-array 16 :element-type 'u8 :initial-element 0))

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

(defun present-raster-closed (frames)
  (declare (type u64 frames))
  (host-write-string "present: Direct3D 8: ") (host-write-udec frames) (host-write-string " frames shown")
  (host-newline)
  (dotimes (i 16)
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

  (defun dp-colour-shifts ()
    "the D3DCOLOR shifts of the guest's R G B (#xBBGGRR's bytes 0, 8, 16): where the vertex colour format
     holds the channel the memory keeps the guest's in"
    (let ((rename (cdr (dp-surface-plan))) (vc (dp-fields (texfmt-find 'hostisa.d3d8::d3d8-vtx-color))))
      (mapcar (lambda (n) (second (find (cdr (assoc n rename :test #'string=)) vc :key #'first :test #'string=)))
              '("R" "G" "B"))))

  (defun dp-alpha-shift ()
    (second (find "A" (dp-fields (texfmt-find 'hostisa.d3d8::d3d8-vtx-color)) :key #'first :test #'string=)))

  (defun dp-write (force)
    "(encoding alpha) of the write with the blend off and the mask bit FORCE"
    (let ((r (isel:d3d8-write-match '(ash isel::s8 -3) force)))
      (unless (eq (first r) :exact) (error "present (Direct3D 8): no draw colour writes the guest's: ~S" r))
      (list (getf (second r) :encoding) (getf (second r) :alpha))))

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

(defmacro present-raster-put16 (at v)
  "the pixel at byte offset AT of the room PRESENT-RASTER-UPLOAD-BEGIN gave"
  `(host-d3d8-put16 (ash ,at -1) (logand ,v #xFFFF)))

(defun present-raster-upload (x y w h at)
  "the pixels put at AT into the memory's rectangle (X, Y, W, H)"
  (declare (type u32 x y w h at) (ignorable at))
  (when (= *dp-raster* 1)
    (host-d3d8-upload +dp-vram+ x y w h))
  nil)

(defun present-raster-read (x y w h)
  "the memory's rectangle read back -> 0, or -1; then (present-raster-get (* 2 i) 2) is pixel i, rows packed"
  (declare (type u32 x y w h))
  (if (or (= *dp-raster* 0) (> (* w h) 524288)) -1 (host-d3d8-read +dp-vram+ x y w h)))

(defun present-raster-get (at bytes)
  "the 16-bit pixel at byte offset AT of the last PRESENT-RASTER-READ (BYTES 2)"
  (declare (type u32 at bytes) (ignorable bytes))
  (host-d3d8-get16 (ash at -1)))

(defmacro dp-rgba (p)
  "a memory pixel (the guest's a1b5g5r5 bits) as R G B A bytes, each 5-bit value widened by its top bits"
  `(let ((r (ldb (byte 5 0) ,p)) (g (ldb (byte 5 5) ,p)) (b (ldb (byte 5 10) ,p)))
     (logior (logior (ash r 3) (ash r -2)) (ash (logior (ash g 3) (ash g -2)) 8)
             (ash (logior (ash b 3) (ash b -2)) 16) #xFF000000)))

(defun present-raster-show (x y w h wide)
  "the memory's display area (X, Y, W x H; WIDE 1 24-bit) shown -> 0, or 1 when the memory cannot show it
   (24-bit: its pixels are 16-bit colours, not the guest's bytes)"
  (declare (type u32 x y w h wide))
  (cond ((or (= *dp-raster* 0) (= wide 1) (> w 1024) (> h 512)) 1)
        ((/= (host-d3d8-read +dp-vram+ x y w h) 0) 1)
        (t
         (host-scr-begin w h)
         (dotimes (i (* w h))
           (host-scr-put i (dp-rgba (host-d3d8-get16 i))))
         (sp-screen-show w h)
         0)))

;;; ---- the primitives ----------------------------------------------------------------------------

(defmacro dx-v (g i field) `(gfx-ref ,g immediate ,i ,field))

(declaim (type u32 *dp-plan* *dp-set-slot*))
(defparameter *dp-plan* 0)          ; the draw's plan (DP-PLAN)
(defparameter *dp-set-slot* 0)      ; the blend slot whose calls were made last

(defun dp-vertex (k x y c)
  "vertex K: the pixel corner X Y, the guest's colour #xBBGGRR under the draw's plan"
  (declare (type u32 k c) (type s32 x y))
  (host-d3d8-vertex k (f32-bits (float x 1.0)) (f32-bits (float y 1.0)) (dp-colour c *dp-plan*))
  nil)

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
          ((= (gfx-ref g texture 0 enable) 1)
           (return-from present-raster-draw (dp-cpu +dp-textured+)))
          ((= (gfx-ref g mask-bit test) 1)
           (return-from present-raster-draw (dp-cpu +dp-mask+))))
    (setq plan (dp-plan g))
    (when (>= (ldb (byte 8 0) plan) #xFE)
      (return-from present-raster-draw (dp-cpu +dp-blend+)))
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
    (dp-count +dp-d3d8+)
    (when (= (gfx-ref g raster dither) 1) (dp-count +dp-a-dither+))
    (when (= kind 3) (dp-count +dp-a-line+))
    (when (and (/= kind 4) (= (gfx-ref g raster shade-model) (gfx-code shade-model smooth))) (dp-count +dp-a-shade+))
    1))
