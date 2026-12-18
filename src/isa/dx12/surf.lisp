;;;; surf.lisp - a 2D texture surface in a standard swizzle mode: the DXGI element bytes, the block and the padded size.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Moved here from src/os/xbox/hle/xgtile.lisp (round 4 of the refactor), where the xg_xs computers kept them, so the
;;;; Direct3D 12 resource path can size a texture too. The element offsets are the standard modes 1, 5 and 9 of RDNA 2's
;;;; gfx10 addressing ([MESAADDR], [KYTYPS5]). The bit tables and the offset rule are the same as src/isa/rdna/tile.lisp's
;;;; std-tile-offset: a copy, not a load. This file reads no isa.rdna symbol, so every list that loads the dx12 ISA
;;;; (XSPE_DX12, in any test or build) loads it once and alone; isa.rdna keeps its own. The DXGI element sizes are those of
;;;; [DXHEADERS] (dxgiformat.idl). A block-compressed format counts 4x4 texels an element. The xg_xs facts are
;;;; [BLACKWALL-XG] as xgtile.lisp states them (*unverified against the console*).
;;;;
;;;; Not described here, so the callers refuse them: a mip chain, an array of slices, a sample count above 1, a 1D or 3D
;;;; surface, a mode other than 1, 5 or 9, and a format the table does not hold (dx12-surf-bytes gives 0 for it).

(in-package :isa.dx12)

(defparameter *dx12-surf-tile-bits*
  ;; bytes an element -> the source of byte-offset bits 0..15 (0: none), as src/isa/rdna/tile.lisp's *std-tile-bits*
  '((1 (x0 x1 x2 x3 y0 y1 y2 y3  y4 x4 y5 x5  y6 x6 y7 x7))
    (2 (0 x0 x1 x2 y0 y1 y2 x3   y3 x4 y4 x5  y5 x6 y6 x7))
    (4 (0 0 x0 x1 y0 y1 y2 x2    y3 x3 y4 x4  y5 x5 y6 x6))
    (8 (0 0 0 x0 y0 y1 x1 x2     y2 x3 y3 x4  y4 x5 y5 x6))
    (16 (0 0 0 0 y0 y1 x0 x1     y2 x2 y3 x3  y4 x4 y5 x5))))

(defun dx12-surf-src (s)
  "(axis . bit) of a pattern entry, nil for 0"
  (unless (eql s 0)
    (let ((n (symbol-name s)))
      (cons (if (char-equal (char n 0) #\x) :x :y) (parse-integer n :start 1)))))

(defun dx12-surf-side (bits places axis)
  "log2 of the block's side along AXIS: the highest bit of AXIS its first PLACES entries name, plus 1"
  (let ((top 0))
    (dolist (s (subseq bits 0 places) (1+ top))
      (let ((src (dx12-surf-src s)))
        (when (and src (eq (car src) axis) (> (cdr src) top))
          (setq top (cdr src)))))))

(defun dx12-surf-tile-offset (mode bytes x y width)
  "the byte offset of element (X, Y) of a surface of standard tile MODE (1, 5 or 9), WIDTH elements wide, of BYTES (1,
   2, 4, 8 or 16) an element, from its first byte; 0 for another mode or size"
  (let ((places (case mode (1 8) (5 12) (9 16) (t 0)))
        (bits (second (assoc bytes *dx12-surf-tile-bits*))))
    (if (or (= places 0) (null bits))
        0
        (let* ((lw (dx12-surf-side bits places :x))
               (lh (dx12-surf-side bits places :y))
               (bx (ash x (- lw)))
               (by (ash y (- lh)))
               (row (ash (+ width (1- (ash 1 lw))) (- lw)))
               (inblock 0))
          (dotimes (i places)
            (let ((src (dx12-surf-src (nth i bits))))
              (when src
                (setq inblock (logior inblock
                                      (ash (ldb (byte 1 (cdr src))
                                                (if (eq (car src) :x) x y))
                                           i))))))
          (+ (* (ash 1 places) (+ bx (* by row))) inblock)))))

(defun dx12-surf-bytes (code)
  "bytes an element of DXGI format CODE (per 4x4 block when block-compressed); 0 for a format the table does not hold"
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

(defun dx12-surf-compressed-p (code)
  "true for a BC format (its element is a 4x4 block of texels)"
  (or (<= 70 code 84) (<= 94 code 99)))

(defun dx12-surf-block-bytes (mode)
  "the swizzle block of MODE in bytes (1, 5 or 9 only; 0 for another mode)"
  (case mode (1 256) (5 4096) (9 65536) (t 0)))

(defun dx12-surf-block-dims (mode bpe)
  "the block's width and height in elements, read from the standard offsets: the first power of two at which an element
   starts a new block (its offset is the block's size), along x, then along y in one block column"
  (let ((bb (dx12-surf-block-bytes mode)) (bw 0) (bh 0) (w 1) (h 1))
    (loop while (and (< w 65536) (= bw 0))
          do (when (= (dx12-surf-tile-offset mode bpe w 0 (* 2 w)) bb) (setq bw w))
             (setq w (* w 2)))
    (loop while (and (< h 65536) (= bh 0))
          do (when (= (dx12-surf-tile-offset mode bpe 0 h bw) bb) (setq bh h))
             (setq h (* h 2)))
    (values bw bh)))

(defun dx12-surf-elements (w h code)
  "the surface's width and height in elements (a block-compressed element is 4x4 texels) -> (values ew eh)"
  (if (dx12-surf-compressed-p code)
      (values (max 1 (ceiling w 4)) (max 1 (ceiling h 4)))
      (values w h)))

(defun dx12-surf-size (w h code mode)
  "the surface's size in bytes and its padded width and height in elements -> (values size pw ph)"
  (let ((bpe (dx12-surf-bytes code)))
    (multiple-value-bind (ew eh) (dx12-surf-elements w h code)
      (multiple-value-bind (bw bh) (dx12-surf-block-dims mode bpe)
        (let* ((cols (ceiling ew bw)) (rows (ceiling eh bh)))
          (values (* cols rows (dx12-surf-block-bytes mode)) (* cols bw) (* rows bh)))))))
