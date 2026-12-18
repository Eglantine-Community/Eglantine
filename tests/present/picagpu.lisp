;;;; picagpu.lisp - a PICA200 triangle through the shared Vulkan presenter (src/present/vkgfx.lisp), on the real device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A 64 x 64 RGBA8 colour buffer at #x18000000 is filled with grey in guest
;;;; memory; the registers say that buffer, the whole viewport, the
;;;; texture-environment stage 0 passing the vertex colour (stages 1-5
;;;; passing the previous one). A batch of one triangle in clip coordinates,
;;;; (-1, -1) (1, -1) (-1, 1) at z -0.5, red, green and blue, is drawn; then
;;;; the machine's sync writes the target back to memory in 8x8 tiles. The
;;;; pixels printed are read from memory: (x, row) with row 0 the buffer's
;;;; top (the PICA's y up), so the lower left half is the triangle. A
;;;; second triangle over the upper right half samples an 8 x 8 RGBA8
;;;; texture whose memory rows 0-3 are yellow and 4-7 cyan, at s = (x + 1) / 2,
;;;; t = (y + 1) / 2: its top shows rows 0-3 (a texture's memory starts with
;;;; its top row, t = 1) [AZAHAR] (rasterizer: t = height - 1 - t). Then a
;;;; lit triangle over the middle: one directional light along +z, the
;;;; normal +z (the identity quaternion), the view +z; diffuse (0.5, 0, 0),
;;;; the ambient (0, 0, 0.25), specular0 white times d0 (a table of 0.5 at
;;;; N.H); stage 0 adds the primary and the secondary colours. Lowered
;;;; with the vulkan resolute (gpu.cmake); prints "SKIP: ..." without a
;;;; device.

(in-package :present)

(defconstant +fb+ #x18000000)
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

(defun vertex (b i x y r g bl)
  "vertex I of batch B: clip (X, Y, -0.5, 1), colour (R, G, BL, 1), texture coordinate 0 ((X + 1) / 2, (Y + 1) / 2)"
  (declare (type isa.pica:pica-batch b) (type u32 i) (type single-float x y r g bl))
  (let ((w (isa.pica:pb-words b)) (at (* i isa.pica:+pica-vertex-words+)))
    (declare (type u32 at))
    (dotimes (k isa.pica:+pica-vertex-words+) (setf (aref w (+ at k)) (f32-bits 0.0)))
    (setf (aref w at) (f32-bits x) (aref w (+ at 1)) (f32-bits y) (aref w (+ at 2)) (f32-bits -0.5)
          (aref w (+ at 3)) (f32-bits 1.0)
          (aref w (+ at 8)) (f32-bits r) (aref w (+ at 9)) (f32-bits g) (aref w (+ at 10)) (f32-bits bl)
          (aref w (+ at 11)) (f32-bits 1.0)
          (aref w (+ at 12)) (f32-bits (* 0.5 (+ x 1.0))) (aref w (+ at 13)) (f32-bits (* 0.5 (+ y 1.0)))
          (aref w (+ at 7)) (f32-bits 1.0) (aref w (+ at 20)) (f32-bits 1.0)))
  nil)

(defun pixel (label x row)
  "the word of pixel (X, ROW) of the buffer in memory, as #xAABBGGRR"
  (declare (type u32 x row))
  (host-write-string label)
  (host-write-string " ")
  (host-write-hex (isa.pica:pica-pixel-decode 0 (isa.pica:pica-read32 (+ +fb+ (isa.pica:pica-tile8-offset x row 64 4)))) 8)
  (host-newline))

(defun count-line (label x)
  (declare (type u32 x))
  (host-write-string label)
  (host-write-string " ")
  (host-write-udec x)
  (host-newline))

(define-entry main "main" ()
  (let ((g *g*))
    (isa.pica:pica-gpu-init g)
    ;; grey in memory
    (dotimes (i (* 64 64)) (isa.pica:pica-write32 (+ +fb+ (* 4 i)) (isa.pica:pica-pixel-encode 0 #xFF404040)))
    (put-reg isa.pica::+r-fb-size+ (logior 64 (ash 63 12)))
    (put-reg isa.pica::+r-fb-color-format+ 0)
    (put-reg isa.pica::+r-fb-color-addr+ (floor +fb+ 8))
    (put-reg isa.pica::+r-fb-depth-addr+ 0)
    (put-reg isa.pica::+r-fb-color-write+ 15)
    (put-reg isa.pica::+r-om-depth-color+ (ash #xF 8))
    (put-reg isa.pica::+r-om-logic+ 3)                 ; COPY: no blending, the colour as it is
    (put-reg isa.pica::+r-viewport-x+ (f24 32.0))
    (put-reg isa.pica::+r-viewport-y+ (f24 32.0))
    (put-reg isa.pica::+r-viewport-corner+ 0)
    (put-reg isa.pica::+r-depth-near+ (f24 0.0))
    (put-reg isa.pica::+r-depth-range+ (f24 -1.0))
    (put-reg isa.pica::+r-lighting-disable+ 1)
    ;; stage 0: the vertex colour; the others: the previous stage
    (put-reg isa.pica::+r-tev0+ 0)
    (put-reg (+ isa.pica::+r-tev0+ 1) 0)
    (put-reg (+ isa.pica::+r-tev0+ 2) 0)
    (dotimes (s 5)
      (let ((at (+ isa.pica::+r-tev0+ (case s (0 8) (1 16) (2 24) (3 48) (otherwise 56)))))
        (put-reg at #x000F000F) (put-reg (+ at 1) 0) (put-reg (+ at 2) 0)))
    (if (/= (present-open 64 64 2) 0)
        (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
        (let ((p *present*) (b (isa.pica:pg-batch g)))
          (vertex b 0 -1.0 -1.0 1.0 0.0 0.0)
          (vertex b 1 1.0 -1.0 0.0 1.0 0.0)
          (vertex b 2 -1.0 1.0 0.0 0.0 1.0)
          (setf (isa.pica:pb-count b) 3)
          (isa.pica:pica-derive g)
          (present-pica-draw g b)
          ;; the textured triangle: stage 0 takes texture 0
          (dotimes (y 8)
            (dotimes (x 8)
              (isa.pica:pica-write32 (+ +tex+ (* 4 (isa.pica:pica-morton8 x y)))
                                     (isa.pica:pica-pixel-encode 0 (if (< y 4) #xFF00FFFF #xFFFFFF00)))))
          (put-reg isa.pica::+r-tex-main+ 1)
          (put-reg (+ isa.pica::+r-tex0+ 1) (logior (ash 8 16) 8))
          (put-reg (+ isa.pica::+r-tex0+ 2) 0)
          (put-reg (+ isa.pica::+r-tex0+ 3) 0)
          (put-reg (+ isa.pica::+r-tex0+ 4) (floor +tex+ 8))
          (put-reg isa.pica::+r-tex0-format+ 0)
          (put-reg isa.pica::+r-tev0+ #x00030003)
          (vertex b 0 1.0 1.0 0.0 0.0 0.0)
          (vertex b 1 -1.0 1.0 0.0 0.0 0.0)
          (vertex b 2 1.0 -1.0 0.0 0.0 0.0)
          (setf (isa.pica:pb-count b) 3)
          (isa.pica:pica-derive g)
          (present-pica-draw g b)
          ;; the lit triangle: light 0 directional at +z, d0 on (N.H, absolute), the other factors off
          (put-reg isa.pica::+r-tex-main+ 0)
          (put-reg isa.pica::+r-lighting-disable+ 0)
          (put-reg #x140 (logior (ash 255 20) (ash 255 10) 255))         ; specular0 white
          (put-reg #x142 (ash 128 20))                                   ; diffuse (0.5, 0, 0)
          (put-reg #x144 0)                                              ; position x 0, y 0
          (put-reg #x145 #x3C00)                                         ; z 1.0 (float16)
          (put-reg #x149 1)                                              ; directional
          (put-reg #x1c0 64)                                             ; ambient (0, 0, 0.25)
          (put-reg #x1c2 0)                                              ; one light
          (put-reg #x1c3 0)                                              ; configuration 0
          (put-reg #x1c4 (logior (ash #xFF 8) (ash #xFF 24) (ash 1 17) (ash 1 19) (ash 7 20)))  ; d0 only
          (put-reg #x1d0 0)                                              ; absolute inputs
          (put-reg #x1d1 0)                                              ; N.H
          (put-reg #x1d2 0)                                              ; scale 1
          (put-reg #x1d9 0)                                              ; light 0 first
          (dotimes (i 256) (setf (aref (isa.pica:pg-lut-light g) i) 2048))
          (put-reg isa.pica::+r-tev0+ #x00210021)                         ; lit primary, lit secondary
          (put-reg (+ isa.pica::+r-tev0+ 2) #x00020002)                   ; add
          (vertex b 0 -0.5 -0.5 0.0 0.0 0.0)
          (vertex b 1 0.5 -0.5 0.0 0.0 0.0)
          (vertex b 2 0.0 0.5 0.0 0.0 0.0)
          (setf (isa.pica:pb-count b) 3)
          (isa.pica:pica-derive g)
          (present-pica-draw g b)
          (present-pica-sync 0 0)
          (count-line "draws" (vgx-draws *vkgfx*))
          (count-line "skipped" (vgx-skips *vkgfx*))
          (count-line "loads" (vgx-loads *vkgfx*))
          (count-line "write-backs" (vgx-writebacks *vkgfx*))
          (pixel "inside, left (2,32)" 2 32)
          (pixel "inside, bottom (32,61)" 32 61)
          (pixel "inside, corner (1,62)" 1 62)
          (pixel "texture's top (60,4)" 60 4)
          (pixel "texture's top (32,2)" 32 2)
          (pixel "texture's bottom (61,40)" 61 40)
          (pixel "texture's bottom (61,60)" 61 60)
          (pixel "lit (32,36)" 32 36)
          (present-close)))))
