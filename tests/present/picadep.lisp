;;;; picadep.lisp - PICA200 depth buffers in memory and texture levels through the shared Vulkan presenter (src/present/vkgfx.lisp), on the device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Depth: a 64 x 64 RGBA8 colour buffer (grey) and a D24S8 depth buffer
;;;; in guest memory, the depth of column x being x * #x40000 and every
;;;; stencil byte #x5A. A quad over the whole buffer at depth 0.5 (#x7FFFFF),
;;;; red, depth test LESS, depth write on: it must land only where memory's
;;;; depth is larger (x >= 32), and the sync must write its depth back there
;;;; and keep the stencil bytes.
;;;; Levels: a 32 x 32 RGBA8 texture of three levels in memory one after
;;;; another (level 0 red, 1 green, 2 blue), nearest filters and nearest
;;;; mipmapping, levels 0-2. The whole texture on a quad of 32 x 32 pixels
;;;; reads level 0; on a quad of 8 x 8 pixels level 2; on 32 x 32 with a
;;;; bias of +1 level 1.
;;;; Lowered with the vulkan resolute (gpu.cmake); prints "SKIP: ..."
;;;; without a device.

(in-package :present)

(defconstant +fb+ #x18000000)
(defconstant +zb+ #x18100000)
(defconstant +tex+ #x18200000)

(declaim (type isa.pica:pica-gpu *g*))
(defvar *g* (isa.pica:make-pica-gpu))

(defun put-reg (id v)
  (declare (type u32 id v))
  (setf (aref (isa.pica:pg-regs *g*) id) v)
  nil)

(defun f24 (x)
  (declare (type single-float x))
  (isa.pica:pica-f32->f24 (f32-bits x)))

(defun vertex (b i x y s tt r)
  "vertex I of batch B: clip (X, Y, -0.5, 1), colour (R, 0, 0, 1), texture coordinate 0 (S, TT)"
  (declare (type isa.pica:pica-batch b) (type u32 i) (type single-float x y s tt r))
  (let ((w (isa.pica:pb-words b)) (at (* i isa.pica:+pica-vertex-words+)))
    (declare (type u32 at))
    (dotimes (k isa.pica:+pica-vertex-words+) (setf (aref w (+ at k)) (f32-bits 0.0)))
    (setf (aref w at) (f32-bits x) (aref w (+ at 1)) (f32-bits y) (aref w (+ at 2)) (f32-bits -0.5)
          (aref w (+ at 3)) (f32-bits 1.0)
          (aref w (+ at 8)) (f32-bits r) (aref w (+ at 11)) (f32-bits 1.0)
          (aref w (+ at 12)) (f32-bits s) (aref w (+ at 13)) (f32-bits tt)
          (aref w (+ at 7)) (f32-bits 1.0) (aref w (+ at 20)) (f32-bits 1.0)))
  nil)

(defun quad (x0 y0 x1 y1 r)
  "the rectangle (X0, Y0)-(X1, Y1) in clip coordinates as two triangles, the texture over it, drawn"
  (declare (type single-float x0 y0 x1 y1 r))
  (let ((b (isa.pica:pg-batch *g*)))
    (vertex b 0 x0 y0 0.0 0.0 r) (vertex b 1 x1 y0 1.0 0.0 r) (vertex b 2 x0 y1 0.0 1.0 r)
    (vertex b 3 x1 y0 1.0 0.0 r) (vertex b 4 x1 y1 1.0 1.0 r) (vertex b 5 x0 y1 0.0 1.0 r)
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

(defun depth-at (x row)
  (declare (type u32 x row))
  (isa.pica:pica-read32 (+ +zb+ (isa.pica:pica-tile8-offset x row 64 4))))

(define-entry main "main" ()
  (let ((g *g*))
    (isa.pica:pica-gpu-init g)
    (dotimes (y 64)
      (dotimes (x 64)
        (isa.pica:pica-write32 (+ +fb+ (isa.pica:pica-tile8-offset x y 64 4)) (isa.pica:pica-pixel-encode 0 #xFF404040))
        (isa.pica:pica-write32 (+ +zb+ (isa.pica:pica-tile8-offset x y 64 4)) (logior (* x #x40000) (ash #x5A 24)))))
    (put-reg isa.pica::+r-fb-size+ (logior 64 (ash 63 12)))
    (put-reg isa.pica::+r-fb-color-format+ 0)
    (put-reg isa.pica::+r-fb-color-addr+ (floor +fb+ 8))
    (put-reg isa.pica::+r-fb-depth-addr+ (floor +zb+ 8))
    (put-reg isa.pica::+r-fb-depth-format+ 3)
    (put-reg isa.pica::+r-fb-color-write+ 15)
    (put-reg isa.pica::+r-fb-depth-read+ 3)
    (put-reg isa.pica::+r-fb-depth-write+ 3)
    (put-reg isa.pica::+r-om-depth-color+ (logior 1 (ash 4 4) (ash #xF 8) (ash 1 12)))   ; LESS, depth written
    (put-reg isa.pica::+r-om-logic+ 3)
    (put-reg isa.pica::+r-viewport-x+ (f24 32.0))
    (put-reg isa.pica::+r-viewport-y+ (f24 32.0))
    (put-reg isa.pica::+r-viewport-corner+ 0)
    (put-reg isa.pica::+r-depth-near+ (f24 0.0))
    (put-reg isa.pica::+r-depth-range+ (f24 -1.0))
    (put-reg isa.pica::+r-lighting-disable+ 1)
    (put-reg isa.pica::+r-tev0+ 0)
    (put-reg (+ isa.pica::+r-tev0+ 1) 0)
    (put-reg (+ isa.pica::+r-tev0+ 2) 0)
    (dotimes (s 5)
      (let ((at (+ isa.pica::+r-tev0+ (case s (0 8) (1 16) (2 24) (3 48) (otherwise 56)))))
        (put-reg at #x000F000F) (put-reg (+ at 1) 0) (put-reg (+ at 2) 0)))
    (if (/= (present-open 64 64 2) 0)
        (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
        (progn
          (quad -1.0 -1.0 1.0 1.0 1.0)
          (present-pica-sync 0 0)
          (count-line "draws" (vgx-draws *vkgfx*))
          (count-line "skipped" (vgx-skips *vkgfx*))
          (count-line "depth loads" (vgx-depth-loads *vkgfx*))
          (count-line "depth write-backs" (vgx-depth-writebacks *vkgfx*))
          (line "colour, memory nearer (10,20)" (colour-at 10 20))
          (line "colour, memory farther (50,20)" (colour-at 50 20))
          (line "depth, kept (10,20)" (depth-at 10 20))
          (line "depth, written (50,20)" (depth-at 50 20))
          (line "depth, written (63,63)" (depth-at 63 63))
          ;; the levels: no depth from here on; stage 0 takes texture 0
          (put-reg isa.pica::+r-om-depth-color+ (ash #xF 8))
          (put-reg isa.pica::+r-fb-depth-write+ 0)
          (dotimes (k 3)
            (let* ((w (ash 32 (- k))) (base (+ +tex+ (case k (0 0) (1 4096) (otherwise 5120))))
                   (c (case k (0 #xFF0000FF) (1 #xFF00FF00) (otherwise #xFFFF0000))))
              (declare (type u32 w base c))
              (dotimes (y w)
                (dotimes (x w)
                  (isa.pica:pica-write32 (+ base (isa.pica:pica-tile8-offset x y w 4))
                                         (isa.pica:pica-pixel-encode 0 c))))))
          (put-reg isa.pica::+r-tex-main+ 1)
          (put-reg (+ isa.pica::+r-tex0+ 1) (logior (ash 32 16) 32))
          (put-reg (+ isa.pica::+r-tex0+ 2) 0)                          ; nearest, nearest mipmapping
          (put-reg (+ isa.pica::+r-tex0+ 3) (ash 2 16))                 ; levels 0-2, no bias
          (put-reg (+ isa.pica::+r-tex0+ 4) (floor +tex+ 8))
          (put-reg isa.pica::+r-tex0-format+ 0)
          (put-reg isa.pica::+r-tev0+ #x00030003)
          (quad -1.0 -1.0 0.0 0.0 0.0)                              ; 32 x 32 pixels: level 0
          (quad 0.5 0.5 0.75 0.75 0.0)                              ; 8 x 8 pixels: level 2
          (put-reg (+ isa.pica::+r-tex0+ 3) (logior (ash 2 16) 256))    ; a bias of +1
          (quad 0.0 -1.0 1.0 0.0 0.0)                               ; 32 x 32 pixels, biased: level 1
          (present-pica-sync 0 0)
          (count-line "draws" (vgx-draws *vkgfx*))
          (count-line "skipped" (vgx-skips *vkgfx*))
          (line "level 0 (16,48)" (colour-at 16 48))
          (line "level 2 (51,12)" (colour-at 51 12))
          (line "level 1 (48,48)" (colour-at 48 48))
          (present-close)))))
