;;;; picacube.lisp - PICA200 cube, projected and shadow textures in unit 0 through the shared Vulkan presenter (src/present/vkgfx.lisp), on the device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A 64 x 64 RGBA8 colour buffer; stage 0 takes texture 0 as it is.
;;;; Cube: six faces of 8 x 8 of one colour each (+x red, -x green, +y
;;;; blue, -y yellow, +z cyan, -z magenta), the five other faces' addresses
;;;; in #x86-#x8A; six squares, each with one direction (s, t, w) whose
;;;; major axis is one face's, must show that face. Then +x's rows 4-7
;;;; (memory's) white and +z's columns 4-7 black: the direction (1, 0.5,
;;;; 0.2) reads +x's row 5 and (1, -0.5, 0.2) its row 1; (0.5, 0.1, 1) +z's
;;;; column 6 and (-0.5, 0.1, 1) its column 2 ([SCARLETNX] raster.c cube).
;;;; Projected: a 16 x 16 texture, its left half white and its right half
;;;; black, on a quad whose s runs from 0 to 2 with w 2: three eighths in,
;;;; s / w is 0.375 (white), where s alone would be 0.75 (black).
;;;; Shadow: an 8 x 8 shadow texture, its left half at depth #x100000 with
;;;; intensity #xC0, its right half at #xF00000 with #x80; a fragment at w
;;;; 0.5 (depth #x7FFFFF), orthographic: the left is 0, the right #x80; with
;;;; a bias of #xF00000 the depth is 0 and the left is #xC0 too.
;;;; Lowered with the vulkan resolute (gpu.cmake); prints "SKIP: ..."
;;;; without a device.

(in-package :present)

(defconstant +fb+ #x18000000)

(declaim (type isa.pica:pica-gpu *g*))
(defvar *g* (isa.pica:make-pica-gpu))

(defun put-reg (id v)
  (declare (type u32 id v))
  (setf (aref (isa.pica:pg-regs *g*) id) v)
  nil)

(defun f24 (x)
  (declare (type single-float x))
  (isa.pica:pica-f32->f24 (f32-bits x)))

(defconstant +tex+ #x18200000)

(defun vertex (b i x y s tt w)
  "vertex I of batch B: clip (X, Y, -0.5, 1), white, texture coordinate 0 (S, TT, W)"
  (declare (type isa.pica:pica-batch b) (type u32 i) (type single-float x y s tt w))
  (let ((v (isa.pica:pb-words b)) (at (* i isa.pica:+pica-vertex-words+)))
    (declare (type u32 at))
    (dotimes (k isa.pica:+pica-vertex-words+) (setf (aref v (+ at k)) (f32-bits 0.0)))
    (setf (aref v at) (f32-bits x) (aref v (+ at 1)) (f32-bits y) (aref v (+ at 2)) (f32-bits -0.5)
          (aref v (+ at 3)) (f32-bits 1.0) (aref v (+ at 7)) (f32-bits 1.0)
          (aref v (+ at 8)) (f32-bits 1.0) (aref v (+ at 9)) (f32-bits 1.0) (aref v (+ at 10)) (f32-bits 1.0)
          (aref v (+ at 11)) (f32-bits 1.0)
          (aref v (+ at 12)) (f32-bits s) (aref v (+ at 13)) (f32-bits tt) (aref v (+ at 16)) (f32-bits w)
          (aref v (+ at 20)) (f32-bits 1.0)))
  nil)

(defun quad (px py pw ph s0 t0 s1 t1 w)
  "the PW x PH pixels from (PX, PY) (row 0 the buffer's top), texture coordinates from (S0, T0) at the left
   bottom to (S1, T1), W everywhere, drawn"
  (declare (type u32 px py pw ph) (type single-float s0 t0 s1 t1 w))
  (let ((b (isa.pica:pg-batch *g*))
        (x0 (- (/ (float px 1.0) 32.0) 1.0)) (x1 (- (/ (float (+ px pw) 1.0) 32.0) 1.0))
        (y0 (- 1.0 (/ (float (+ py ph) 1.0) 32.0))) (y1 (- 1.0 (/ (float py 1.0) 32.0))))
    (declare (type single-float x0 x1 y0 y1))
    (vertex b 0 x0 y0 s0 t0 w) (vertex b 1 x1 y0 s1 t0 w) (vertex b 2 x0 y1 s0 t1 w)
    (vertex b 3 x1 y0 s1 t0 w) (vertex b 4 x1 y1 s1 t1 w) (vertex b 5 x0 y1 s0 t1 w)
    (setf (isa.pica:pb-count b) 6)
    (isa.pica:pica-derive *g*)
    (present-pica-draw *g* b))
  nil)

(defun line (label v)
  (declare (type u32 v))
  (host-write-string label)
  (host-write-string " ")
  (host-write-hex v 8)
  (host-newline))

(defun count-line (label x)
  (declare (type u32 x))
  (host-write-string label)
  (host-write-string " ")
  (host-write-udec x)
  (host-newline))

(defun colour-at (x row)
  (declare (type u32 x row))
  (isa.pica:pica-pixel-decode 0 (isa.pica:pica-read32 (+ +fb+ (isa.pica:pica-tile8-offset x row 64 4)))))

(defun fill-texture (address w h left right raw)
  "a W x H RGBA8 texture at ADDRESS: LEFT in its left half, RIGHT in its right (RAW 2: LEFT in its first rows,
   RIGHT in its last); RAW 1: the words as they are in memory, else colours #xAABBGGRR"
  (declare (type u32 address w h left right raw))
  (dotimes (y h)
    (dotimes (x w)
      (let ((c (if (< (if (= raw 2) y x) (floor (if (= raw 2) h w) 2)) left right)))
        (declare (type u32 c))
        (isa.pica:pica-write32 (+ address (isa.pica:pica-tile8-offset x y w 4))
                               (if (= raw 1) c (isa.pica:pica-pixel-encode 0 c)))))))

(defun unit0 (address w h type)
  (declare (type u32 address w h type))
  (put-reg (+ isa.pica::+r-tex0+ 1) (logior (ash w 16) h))
  (put-reg (+ isa.pica::+r-tex0+ 2) (ash type 28))
  (put-reg (+ isa.pica::+r-tex0+ 3) 0)
  (put-reg (+ isa.pica::+r-tex0+ 4) (floor address 8))
  nil)

(define-entry main "main" ()
  (let ((g *g*))
    (isa.pica:pica-gpu-init g)
    (dotimes (y 64)
      (dotimes (x 64)
        (isa.pica:pica-write32 (+ +fb+ (isa.pica:pica-tile8-offset x y 64 4)) (isa.pica:pica-pixel-encode 0 #xFF404040))))
    ;; the cube's faces, 256 bytes apart; the projected texture; the shadow texture
    (dotimes (f 6)
      (let ((c (case f (0 #xFF0000FF) (1 #xFF00FF00) (2 #xFFFF0000) (3 #xFF00FFFF) (4 #xFFFFFF00) (otherwise #xFFFF00FF))))
        (declare (type u32 c))
        (fill-texture (+ +tex+ (* 256 f)) 8 8 c c 0)
        (unless (= f 0) (put-reg (+ isa.pica::+r-tex-cube+ (- f 1)) (ldb (byte 22 0) (floor (+ +tex+ (* 256 f)) 8))))))
    (fill-texture (+ +tex+ #x1000) 16 16 #xFFFFFFFF #xFF000000 0)
    (fill-texture (+ +tex+ #x2000) 8 8 (logior (ash #x100000 8) #xC0) (logior (ash #xF00000 8) #x80) 1)
    (put-reg isa.pica::+r-fb-size+ (logior 64 (ash 63 12)))
    (put-reg isa.pica::+r-fb-color-format+ 0)
    (put-reg isa.pica::+r-fb-color-addr+ (floor +fb+ 8))
    (put-reg isa.pica::+r-fb-color-write+ 15)
    (put-reg isa.pica::+r-om-depth-color+ (ash #xF 8))
    (put-reg isa.pica::+r-om-logic+ 3)
    (put-reg isa.pica::+r-viewport-x+ (f24 32.0))
    (put-reg isa.pica::+r-viewport-y+ (f24 32.0))
    (put-reg isa.pica::+r-viewport-corner+ 0)
    (put-reg isa.pica::+r-depth-near+ (f24 0.0))
    (put-reg isa.pica::+r-depth-range+ (f24 -1.0))
    (put-reg isa.pica::+r-lighting-disable+ 1)
    (dotimes (s 5)
      (let ((at (+ isa.pica::+r-tev0+ (case s (0 8) (1 16) (2 24) (3 48) (otherwise 56)))))
        (put-reg at #x000F000F) (put-reg (+ at 1) 0) (put-reg (+ at 2) 0)))
    (put-reg isa.pica::+r-tev0+ #x00030003)                         ; texture 0, replace
    (put-reg (+ isa.pica::+r-tev0+ 1) 0)
    (put-reg (+ isa.pica::+r-tev0+ 2) 0)
    (put-reg isa.pica::+r-tex-main+ 1)
    (put-reg isa.pica::+r-tex0-format+ 0)
    (if (/= (present-open 64 64 2) 0)
        (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
        (progn
          ;; the cube: one square of 8 x 8 pixels per direction in the top row of cells
          (unit0 +tex+ 8 8 1)
          (quad 0 0 8 8 1.0 0.1 1.0 0.1 0.2)
          (quad 10 0 8 8 -1.0 0.1 -1.0 0.1 0.2)
          (quad 20 0 8 8 0.1 1.0 0.1 1.0 0.2)
          (quad 30 0 8 8 0.1 -1.0 0.1 -1.0 0.2)
          (quad 40 0 8 8 0.1 0.2 0.1 0.2 1.0)
          (quad 50 0 8 8 0.1 0.2 0.1 0.2 -1.0)
          ;; projected: 32 x 8 pixels, s 0 to 2, w 2
          (unit0 (+ +tex+ #x1000) 16 16 3)
          (quad 0 16 32 8 0.0 0.0 2.0 2.0 2.0)
          ;; shadow, orthographic: 32 x 8 pixels over the texture, w 0.5; then with the bias
          (unit0 (+ +tex+ #x2000) 8 8 2)
          (put-reg isa.pica::+r-tex-shadow+ 1)
          (quad 0 32 32 8 0.0 0.0 1.0 1.0 0.5)
          (put-reg isa.pica::+r-tex-shadow+ (logior 1 #xF00000))
          (quad 0 48 32 8 0.0 0.0 1.0 1.0 0.5)
          ;; the cube's orientation
          ;; (new +x and +z faces at #x3000 and #x3400: the texture cache looks at memory once a frame)
          (fill-texture (+ +tex+ #x3000) 8 8 #xFF0000FF #xFFFFFFFF 2)
          (fill-texture (+ +tex+ #x3400) 8 8 #xFFFFFF00 #xFF000000 0)
          (put-reg (+ isa.pica::+r-tex-cube+ 3) (ldb (byte 22 0) (floor (+ +tex+ #x3400) 8)))
          (unit0 (+ +tex+ #x3000) 8 8 1)
          (quad 40 16 8 8 1.0 0.5 1.0 0.5 0.2)
          (quad 50 16 8 8 1.0 -0.5 1.0 -0.5 0.2)
          (quad 40 26 8 8 0.5 0.1 0.5 0.1 1.0)
          (quad 50 26 8 8 -0.5 0.1 -0.5 0.1 1.0)
          (present-pica-sync 0 0)
          (count-line "draws" (vgx-draws *vkgfx*))
          (count-line "skipped" (vgx-skips *vkgfx*))
          (line "cube +x (4,4)" (colour-at 4 4))
          (line "cube -x (14,4)" (colour-at 14 4))
          (line "cube +y (24,4)" (colour-at 24 4))
          (line "cube -y (34,4)" (colour-at 34 4))
          (line "cube +z (44,4)" (colour-at 44 4))
          (line "cube -z (54,4)" (colour-at 54 4))
          (line "cube +x row 5, white (44,20)" (colour-at 44 20))
          (line "cube +x row 1, red (54,20)" (colour-at 54 20))
          (line "cube +z column 6, black (44,30)" (colour-at 44 30))
          (line "cube +z column 2, cyan (54,30)" (colour-at 54 30))
          (line "projected, s/w 0.375 (12,20)" (colour-at 12 20))
          (line "projected, s/w 0.875 (28,20)" (colour-at 28 20))
          (line "shadow, nearer (10,36)" (colour-at 10 36))
          (line "shadow, farther (22,36)" (colour-at 22 36))
          (line "shadow biased, nearer (10,52)" (colour-at 10 52))
          (line "shadow biased, farther (22,52)" (colour-at 22 52))
          (present-close)))))
