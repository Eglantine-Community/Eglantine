;;;; picalit.lisp - PICA200 fragment lighting's shadow and bump map through the presenter (src/present/envshade.lisp), on the device.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A 64 x 64 RGBA8 colour buffer; light 0 directional along +z, white
;;;; diffuse, no specular, no ambient, every table off; the normal the
;;;; identity quaternion's +z; stage 0 takes the lit primary colour. Unit 0
;;;; is an 8 x 8 texture of two halves on bands of 8 rows (s from 0 to 1
;;;; across the buffer). [SCARLETNX] src/3ds/gpu/lighting.c says what each
;;;; band must show:
;;;;   shadow       the texture's colour (#x20 #x80 #x40, then white) is the
;;;;                shadow on the diffuse term
;;;;   inverted     1 - the colour
;;;;   light off    light 0's shadow off (config1 bit 0): white
;;;;   normal map   (128, 128, 255) is +z (lit), (255, 128, 255) renormalized
;;;;                is +x (N.L 0, black)
;;;;   no renorm    the same without renormalization: (1, 0, 1), N.L 1
;;;;   tangent map  the normal stays +z: white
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

(defun vertex (b i x y s)
  "vertex I of batch B: clip (X, Y, -0.5, 1), white, texture coordinate 0 (S, 0.5), the identity quaternion,
   the view +z"
  (declare (type isa.pica:pica-batch b) (type u32 i) (type single-float x y s))
  (let ((v (isa.pica:pb-words b)) (at (* i isa.pica:+pica-vertex-words+)))
    (declare (type u32 at))
    (dotimes (k isa.pica:+pica-vertex-words+) (setf (aref v (+ at k)) (f32-bits 0.0)))
    (setf (aref v at) (f32-bits x) (aref v (+ at 1)) (f32-bits y) (aref v (+ at 2)) (f32-bits -0.5)
          (aref v (+ at 3)) (f32-bits 1.0) (aref v (+ at 7)) (f32-bits 1.0)
          (aref v (+ at 8)) (f32-bits 1.0) (aref v (+ at 9)) (f32-bits 1.0) (aref v (+ at 10)) (f32-bits 1.0)
          (aref v (+ at 11)) (f32-bits 1.0)
          (aref v (+ at 12)) (f32-bits s) (aref v (+ at 13)) (f32-bits 0.5) (aref v (+ at 20)) (f32-bits 1.0)))
  nil)

(defun band (row)
  "the 64 x 8 pixels from ROW, texture coordinate s from 0 to 1 across, drawn"
  (declare (type u32 row))
  (let ((b (isa.pica:pg-batch *g*))
        (y0 (- 1.0 (/ (float (+ row 8) 1.0) 32.0))) (y1 (- 1.0 (/ (float row 1.0) 32.0))))
    (declare (type single-float y0 y1))
    (vertex b 0 -1.0 y0 0.0) (vertex b 1 1.0 y0 1.0) (vertex b 2 -1.0 y1 0.0)
    (vertex b 3 1.0 y0 1.0) (vertex b 4 1.0 y1 1.0) (vertex b 5 -1.0 y1 0.0)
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

(defconstant +tables-off+ (logior (ash #xFF 8) (ash 1 16) (ash 1 17) (ash 1 19) (ash 7 20) (ash #xFF 24)))

(define-entry main "main" ()
  (let ((g *g*))
    (isa.pica:pica-gpu-init g)
    (dotimes (y 64)
      (dotimes (x 64)
        (isa.pica:pica-write32 (+ +fb+ (isa.pica:pica-tile8-offset x y 64 4)) (isa.pica:pica-pixel-encode 0 #xFF404040))))
    (fill-texture +tex+ 8 8 #xFF408020 #xFFFFFFFF 0)
    (fill-texture (+ +tex+ #x1000) 8 8 #xFFFF8080 #xFFFF80FF 0)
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
    (dotimes (s 5)
      (let ((at (+ isa.pica::+r-tev0+ (case s (0 8) (1 16) (2 24) (3 48) (otherwise 56)))))
        (put-reg at #x000F000F) (put-reg (+ at 1) 0) (put-reg (+ at 2) 0)))
    (put-reg isa.pica::+r-tev0+ #x00010001)                         ; the lit primary, replace
    (put-reg (+ isa.pica::+r-tev0+ 1) 0)
    (put-reg (+ isa.pica::+r-tev0+ 2) 0)
    (put-reg isa.pica::+r-tex-main+ 1)
    (put-reg isa.pica::+r-tex0-format+ 0)
    (unit0 +tex+ 8 8 0)
    ;; the light
    (put-reg isa.pica::+r-lighting-disable+ 0)
    (put-reg #x140 0)                                              ; no specular
    (put-reg #x141 0)
    (put-reg #x142 (logior (ash 255 20) (ash 255 10) 255))         ; diffuse white
    (put-reg #x143 0)
    (put-reg #x144 0)                                              ; position x 0, y 0
    (put-reg #x145 #x3C00)                                         ; z 1.0 (float16)
    (put-reg #x149 1)                                              ; directional
    (put-reg #x1c0 0)                                              ; no ambient
    (put-reg #x1c2 0)                                              ; one light
    (put-reg #x1c4 +tables-off+)
    (put-reg #x1d9 0)
    (if (/= (present-open 64 64 2) 0)
        (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
        (progn
          (put-reg #x1c3 (logior 1 (ash 1 16)))                       ; shadow from unit 0 on the diffuse
          (band 0)
          (put-reg #x1c3 (logior 1 (ash 1 16) (ash 1 18)))            ; inverted
          (band 10)
          (put-reg #x1c3 (logior 1 (ash 1 16)))
          (put-reg #x1c4 (logior +tables-off+ 1))                     ; light 0's shadow off
          (band 20)
          (put-reg #x1c4 +tables-off+)
          (unit0 (+ +tex+ #x1000) 8 8 0)
          (put-reg #x1c3 (ash 1 28))                                  ; normal map from unit 0, renormalized
          (band 30)
          (put-reg #x1c3 (logior (ash 1 28) (ash 1 30)))              ; not renormalized
          (band 40)
          (put-reg #x1c3 (ash 2 28))                                  ; tangent map
          (band 50)
          (present-pica-sync 0 0)
          (count-line "draws" (vgx-draws *vkgfx*))
          (count-line "skipped" (vgx-skips *vkgfx*))
          (line "shadow, left (16,4)" (colour-at 16 4))
          (line "shadow, right (48,4)" (colour-at 48 4))
          (line "inverted, left (16,14)" (colour-at 16 14))
          (line "inverted, right (48,14)" (colour-at 48 14))
          (line "light's shadow off, left (16,24)" (colour-at 16 24))
          (line "normal map, +z (16,34)" (colour-at 16 34))
          (line "normal map, +x (48,34)" (colour-at 48 34))
          (line "no renorm, +z (16,44)" (colour-at 16 44))
          (line "no renorm, (1, 0, 1) (48,44)" (colour-at 48 44))
          (line "tangent map (48,54)" (colour-at 48 54))
          (present-close)))))
