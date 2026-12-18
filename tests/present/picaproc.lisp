;;;; picaproc.lisp - the PICA200's procedural texture through the presenter's shader (envshade.lisp), on the device, against proctex.lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A 64 x 64 RGBA8 colour buffer; unit 3 on with texture coordinate 0
;;;; running from 0 to 2 over the buffer, noise on (amplitudes 800 and
;;;; -500), u mirrored and shifted on odd rows, v repeated, the colour by
;;;; min(sqrt(u^2 + v^2), 1) through a linear colour table of 64 entries
;;;; from 16 (linear filter), the alpha by (u + v) / 2 through its own map.
;;;; The tables are ramps of our own. Stage 0 takes the texture as it is.
;;;; At a few pixels the frame's colour and ISA.PICA:PICA-PROCTEX's at the
;;;; pixel's centre are printed, and whether each channel is within 4.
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

(defun quad ()
  "the whole buffer as two triangles, texture coordinate 0 from (0, 0) to (2, 2), drawn"
  (let ((b (isa.pica:pg-batch *g*)))
    (vertex b 0 -1.0 -1.0 0.0 0.0 0.0) (vertex b 1 1.0 -1.0 2.0 0.0 0.0) (vertex b 2 -1.0 1.0 0.0 2.0 0.0)
    (vertex b 3 1.0 -1.0 2.0 0.0 0.0) (vertex b 4 1.0 1.0 2.0 2.0 0.0) (vertex b 5 -1.0 1.0 0.0 2.0 0.0)
    (setf (isa.pica:pb-count b) 6)
    (isa.pica:pica-derive *g*)
    (present-pica-draw *g* b))
  nil)

(defun line (label v)
  (declare (type u32 v))
  (host-write-string label)
  (host-write-string " ")
  (host-write-hex v 8))

(defun count-line (label x)
  (declare (type u32 x))
  (host-write-string label)
  (host-write-string " ")
  (host-write-udec x)
  (host-newline))

(defun colour-at (x row)
  (declare (type u32 x row))
  (isa.pica:pica-pixel-decode 0 (isa.pica:pica-read32 (+ +fb+ (isa.pica:pica-tile8-offset x row 64 4)))))

(defun near-p (a b)
  "each byte of A within 4 of B's"
  (declare (type u32 a b))
  (let ((ok 1))
    (declare (type u32 ok))
    (dotimes (k 4)
      (let ((x (ldb (byte 8 (* 8 k)) a)) (y (ldb (byte 8 (* 8 k)) b)))
        (declare (type u32 x y))
        (when (> (if (> x y) (- x y) (- y x)) 4) (setq ok 0))))
    ok))

(defun probe (x row)
  "the frame's colour at (X, ROW) and the description's at its centre"
  (declare (type u32 x row))
  (let* ((s (* 2.0 (/ (+ (float x 1.0) 0.5) 64.0))) (tt (* 2.0 (- 1.0 (/ (+ (float row 1.0) 0.5) 64.0))))
         (got (colour-at x row))
         (want (isa.pica:pica-proctex (isa.pica:pg-gfx *g*) (isa.pica:pg-lut-proctex *g*) s tt)))
    (declare (type single-float s tt) (type u32 got want))
    (host-write-string "(")
    (host-write-udec x)
    (host-write-string ",")
    (host-write-udec row)
    (host-write-string ")")
    (line " frame" got)
    (line " described" want)
    (host-write-string (if (= (near-p got want) 1) " near" " FAR"))
    (host-newline))
  nil)

(define-entry main "main" ()
  (let* ((g *g*) (lut (isa.pica:pg-lut-proctex g)))
    (isa.pica:pica-gpu-init g)
    (dotimes (y 64)
      (dotimes (x 64)
        (isa.pica:pica-write32 (+ +fb+ (isa.pica:pica-tile8-offset x y 64 4)) (isa.pica:pica-pixel-encode 0 #xFF404040))))
    ;; the tables: noise and the maps ramps (12-bit value, 12-bit signed difference), the colours steps of
    ;; 2 in red and -2 in green (their differences, halved, +1 and -1)
    (dotimes (i 128)
      (setf (aref lut i) (logior (* i 32) (ash 32 12))
            (aref lut (+ 128 i)) (logior (* i 32) (ash 32 12))
            (aref lut (+ 256 i)) (logior (- 4095 (* i 32)) (ash (- 4096 32) 12))))
    (dotimes (i 256)
      (setf (aref lut (+ 384 i)) (logior (logand (* 2 i) 255) (ash (logand (- 255 (* 2 i)) 255) 8) (ash 128 16) (ash 255 24))
            (aref lut (+ 640 i)) (logior 1 (ash #xFF 8))))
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
    (put-reg isa.pica::+r-tev0+ #x00060006)                         ; texture 3, replace
    (put-reg (+ isa.pica::+r-tev0+ 1) 0)
    (put-reg (+ isa.pica::+r-tev0+ 2) 0)
    (put-reg isa.pica::+r-tex-main+ 8)                              ; unit 3 alone, coordinate 0
    (put-reg isa.pica::+r-proctex+ (logior 3 (ash 2 3) (ash 6 6) (ash 4 10) (ash 1 14) (ash 1 15) (ash 1 16)))
    (put-reg isa.pica::+r-proctex-noise-u+ (logior 800 (ash #x3400 16)))          ; 800, phase 0.25
    (put-reg isa.pica::+r-proctex-noise-v+ (logior #xFE0C (ash #x3800 16)))       ; -500, phase 0.5
    (put-reg isa.pica::+r-proctex-noise-freq+ (logior #x3800 (ash #x3400 16)))    ; 0.5, 0.25
    (put-reg isa.pica::+r-proctex-lut+ (logior 1 (ash 64 11)))                    ; linear, 64 wide
    (put-reg isa.pica::+r-proctex-lut-offset+ 16)
    (if (/= (present-open 64 64 2) 0)
        (progn (host-write-string "SKIP: no Vulkan device") (host-newline))
        (progn
          (quad)
          (present-pica-sync 0 0)
          (count-line "draws" (vgx-draws *vkgfx*))
          (count-line "skipped" (vgx-skips *vkgfx*))
          (probe 5 5) (probe 20 9) (probe 37 30) (probe 50 44) (probe 60 61) (probe 11 52)
          (present-close)))))
