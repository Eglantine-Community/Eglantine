;;;; surf.lisp - a 2D texture surface in a standard swizzle mode: the DXGI element bytes, the block and the padded size.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Moved here from src/os/xbox/hle/xgtile.lisp (round 4 of the refactor), where the xg_xs computers kept them, so the
;;;; Direct3D 12 resource path can size a texture too. The element offsets come from isa.rdna's std-tile-offset
;;;; (src/isa/rdna/tile.lisp), the standard modes 1, 5 and 9 of RDNA 2's gfx10 addressing ([MESAADDR], [KYTYPS5]). The
;;;; DXGI element sizes are those of [DXHEADERS] (dxgiformat.idl). A block-compressed format counts 4x4 texels an
;;;; element. The xg_xs facts are [BLACKWALL-XG] as xgtile.lisp states them (*unverified against the console*).
;;;;
;;;; Not described here, so the callers refuse them: a mip chain, an array of slices, a sample count above 1, a 1D or 3D
;;;; surface, a mode other than 1, 5 or 9, and a format the table does not hold (dx12-surf-bytes gives 0 for it).

(in-package :isa.dx12)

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
          do (when (= (isa.rdna:std-tile-offset mode bpe w 0 (* 2 w)) bb) (setq bw w))
             (setq w (* w 2)))
    (loop while (and (< h 65536) (= bh 0))
          do (when (= (isa.rdna:std-tile-offset mode bpe 0 h bw) bb) (setq bh h))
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
