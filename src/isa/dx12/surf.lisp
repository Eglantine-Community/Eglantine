;;;; surf.lisp - a 2D texture surface in a standard swizzle mode: the DXGI element bytes, the block and the padded size.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Moved here from src/os/xbox/hle/xgtile.lisp (round 4 of the refactor), so the Direct3D 12 resource path can size a
;;;; texture too. The standard offsets, the block and the size are one copy, src/lib/surface.lisp (LIB.SURFACE), which
;;;; src/isa/rdna/tile.lisp and src/os/xbox/hle/xgtile.lisp call as well; this file keeps the dx12-surf names its callers
;;;; use and keeps no table. The DXGI element sizes are those of [DXHEADERS] (dxgiformat.idl). A block-compressed format
;;;; counts 4x4 texels an element. The xg_xs facts are [BLACKWALL-XG] as xgtile.lisp states them (*unverified against the
;;;; console*).
;;;;
;;;; Not described here, so the callers refuse them: a mip chain, an array of slices, a sample count above 1, a 1D or 3D
;;;; surface, a mode other than 1, 5 or 9, and a format the table does not hold (dx12-surf-bytes gives 0 for it).
;;;;
;;;; The file reads LIB.SURFACE's symbols, so a list that loads it loads src/lib/surface.lisp before it (XSPE_LIB does;
;;;; the test lists without XSPE_LIB name it: tests/isa/dx12/tests.cmake, tests/present/tests.cmake, tests/isel/tests.cmake).

(in-package :isa.dx12)

(defun dx12-surf-bytes (code)
  "bytes an element of DXGI format CODE (per 4x4 block when block-compressed); 0 for a format the table does not hold"
  (lib.surface:dxgi-element-bytes code))

(defun dx12-surf-compressed-p (code)
  "true for a BC format (its element is a 4x4 block of texels)"
  (lib.surface:dxgi-compressed-p code))

(defun dx12-surf-block-bytes (mode)
  "the swizzle block of MODE in bytes (1, 5 or 9 only; 0 for another mode)"
  (lib.surface:surface-block-bytes mode))

(defun dx12-surf-block-dims (mode bpe)
  "the block's width and height in elements, read from the standard offsets (lib.surface:surface-block-dims)"
  (lib.surface:surface-block-dims mode bpe))

(defun dx12-surf-elements (w h code)
  "the surface's width and height in elements (a block-compressed element is 4x4 texels) -> (values ew eh)"
  (lib.surface:surface-elements w h code))

(defun dx12-surf-size (w h code mode)
  "the surface's size in bytes and its padded width and height in elements -> (values size pw ph)"
  (lib.surface:surface-size w h code mode))
