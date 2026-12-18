;;;; surface.lisp - a 2D surface's layout in the standard swizzle modes: the element offsets, the DXGI element bytes, the block and the padded size.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The one copy of the standard tile rule and of the DXGI element sizes. src/isa/rdna (tile.lisp's std-tile-offset),
;;;; src/isa/dx12 (surf.lisp) and src/os/xbox/hle (xgtile.lisp, which xone loads with neither ISA) call it and keep no copy.
;;;; Package LIB.SURFACE. Loaded by src/lib/files.cmake, so every build has it, and by the test lists that load one of its
;;;; users without XSPE_LIB (tests/isa/rdna/tests.cmake, tests/isa/dx12/tests.cmake, tests/present/tests.cmake).
;;;;
;;;; The standard modes 1, 5 and 9 (SW_256B_S, SW_4KB_S, SW_64KB_S) of RDNA 2's gfx10 addressing: the modes of Mesa's
;;;; addrlib [MESAADDR] (gfx10SwizzlePattern.h), KytyPS5's kStandard256B, kStandard4KB and kStandard64KB [KYTYPS5]. An
;;;; element's byte offset in a block has bit i from the coordinate bit named at place i of its bytes' pattern:
;;;; GFX10_SW_64K_S_PATINFO's nibbles for one pipe (the standard modes take no pipe XOR), NIBBLE01 then NIBBLE2 then
;;;; NIBBLE3. A block of 2^8 bytes takes places 0..7, one of 2^12 0..11, one of 2^16 all 16; the block's width and height
;;;; are the coordinate bits its places name. Blocks lie in rows, the surface's width rounded up to the block's
;;;; (Gfx10Lib::ComputeSurfaceInfoMicroTiled and MacroTiled, PowTwoAlign). One level alone: a mip chain and its tail are
;;;; not described.
;;;;
;;;; The DXGI element bytes are those of [DXHEADERS] (dxgiformat.idl); a block-compressed format counts 4x4 texels an
;;;; element.
;;;;
;;;; Not described, so the callers refuse them: a mip chain, an array of slices, a sample count above 1, a 1D or 3D
;;;; surface, a mode other than 1, 5 or 9, and a format the table does not hold (dxgi-element-bytes gives 0 for it).

(defpackage :lib.surface
  (:use :cl :core)
  (:export #:std-tile-offset #:dxgi-element-bytes #:dxgi-compressed-p #:surface-block-bytes
           #:surface-block-dims #:surface-elements #:surface-size))

(in-package :lib.surface)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *std-tile-bits*
    ;; bytes an element -> the source of byte-offset bits 0..15 (0: none)
    '((1 (x0 x1 x2 x3 y0 y1 y2 y3  y4 x4 y5 x5  y6 x6 y7 x7))
      (2 (0 x0 x1 x2 y0 y1 y2 x3   y3 x4 y4 x5  y5 x6 y6 x7))
      (4 (0 0 x0 x1 y0 y1 y2 x2    y3 x3 y4 x4  y5 x5 y6 x6))
      (8 (0 0 0 x0 y0 y1 x1 x2     y2 x3 y3 x4  y4 x5 y5 x6))
      (16 (0 0 0 0 y0 y1 x0 x1     y2 x2 y3 x3  y4 x4 y5 x5))))

  (defun std-tile-source (s)
    "(axis . bit) of a pattern entry, nil for 0"
    (unless (eql s 0)
      (let ((n (symbol-name s)))
        (cons (if (char-equal (char n 0) #\x) 'x 'y) (parse-integer n :start 1)))))

  (defun std-tile-side (bits places axis)
    "log2 of the block's side along AXIS: the highest bit of AXIS its first PLACES name, plus 1"
    (1+ (loop for s in (subseq bits 0 places)
              for src = (std-tile-source s)
              when (and src (eq (car src) axis)) maximize (cdr src)))))

(defmacro define-std-tile-offset ()
  `(defun std-tile-offset (mode bytes x y width)
     "the byte offset of element (X, Y) of a surface of standard tile MODE (1, 5 or 9), WIDTH elements wide,
      of BYTES (1, 2, 4, 8 or 16) an element, from its first byte; 0 for another mode or size"
     (declare (type u32 mode bytes x y width))
     (case mode
       ,@(loop for (mode places) in '((1 8) (5 12) (9 16))
               collect
               `(,mode
                 (case bytes
                   ,@(loop for (b bits) in *std-tile-bits*
                           collect
                           (let ((lw (std-tile-side bits places 'x)) (lh (std-tile-side bits places 'y)))
                             `(,b (let ((bx (ash x ,(- lw))) (by (ash y ,(- lh))))
                                    (declare (type u32 bx by))
                                    (wrap 32 (+ (* ,(ash 1 places)
                                                   (+ bx (* by (ash (+ width ,(1- (ash 1 lw))) ,(- lw)))))
                                                (logior
                                                 ,@(loop for s in (subseq bits 0 places) for i from 0
                                                         for src = (std-tile-source s)
                                                         when src
                                                           collect `(ash (ldb (byte 1 ,(cdr src))
                                                                              ,(if (eq (car src) 'x) 'x 'y))
                                                                         ,i)))))))))
                   (otherwise 0))))
       (otherwise 0))))

(define-std-tile-offset)

(defun dxgi-element-bytes (code)
  "bytes an element of DXGI format CODE (per 4x4 block when block-compressed); 0 for a format the table does not hold"
  (declare (type u32 code))
  (cond ((<= 1 code 4) 16)
        ((<= 5 code 8) 12)
        ((<= 9 code 22) 8)
        ((<= 23 code 47) 4)
        ((<= 48 code 59) 2)
        ((<= 60 code 65) 1)
        ((<= 70 code 72) 8)
        ((<= 73 code 78) 16)
        ((<= 79 code 81) 8)
        ((<= 82 code 84) 16)
        ((<= 85 code 86) 2)
        ((<= 87 code 93) 4)
        ((<= 94 code 99) 16)
        ((= code 115) 2)
        (t 0)))

(defun dxgi-compressed-p (code)
  "true for a BC format (its element is a 4x4 block of texels)"
  (declare (type u32 code))
  (or (<= 70 code 84) (<= 94 code 99)))

(defun surface-block-bytes (mode)
  "the swizzle block of MODE in bytes (1, 5 or 9 only; 0 for another mode)"
  (declare (type u32 mode))
  (case mode (1 256) (5 4096) (9 65536) (t 0)))

(defun surface-block-dims (mode bpe)
  "the block's width and height in elements, read from the standard offsets: the first power of two at which an element
   starts a new block (its offset is the block's size), along x, then along y in one block column"
  (declare (type u32 mode bpe))
  (let ((bb (surface-block-bytes mode)) (bw 0) (bh 0) (w 1) (h 1))
    (declare (type u32 bb bw bh w h))
    (loop while (and (< w 65536) (= bw 0))
          do (when (= (std-tile-offset mode bpe w 0 (* 2 w)) bb) (setq bw w))
             (setq w (* w 2)))
    (loop while (and (< h 65536) (= bh 0))
          do (when (= (std-tile-offset mode bpe 0 h bw) bb) (setq bh h))
             (setq h (* h 2)))
    (values bw bh)))

(defun surface-elements (w h code)
  "the surface's width and height in elements (a block-compressed element is 4x4 texels) -> (values ew eh)"
  (declare (type u32 w h code))
  (if (dxgi-compressed-p code)
      (values (max 1 (ceiling w 4)) (max 1 (ceiling h 4)))
      (values w h)))

(defun surface-size (w h code mode)
  "the surface's size in bytes and its padded width and height in elements -> (values size pw ph)"
  (declare (type u32 w h code mode))
  (let ((bpe (dxgi-element-bytes code)))
    (multiple-value-bind (ew eh) (surface-elements w h code)
      (multiple-value-bind (bw bh) (surface-block-dims mode bpe)
        (let* ((cols (ceiling ew bw)) (rows (ceiling eh bh)))
          (values (* cols rows (surface-block-bytes mode)) (* cols bw) (* rows bh)))))))
