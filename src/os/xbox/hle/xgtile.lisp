;;;; xgtile.lisp - the XG layouts of the texture and buffer computers: the swizzle block, the element offsets and the layout record (xg_xs.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL-XG] (src/gpu/xg_layout.cpp, src/shims/xg_xs_shim.cpp, include/blackwall/gpu/xg_xs_abi.h at
;;;; commit 04b83c3): the swizzle mode numbers, the block sizes, the record's offsets and the computers' slot order. These
;;;; are the shim's answers, not the console's *(unverified against the console)*.
;;;;
;;;; Exact here (the standard modes 256B_S, 4KB_S and 64KB_S, modes 1, 5 and 9, of RDNA 2's gfx10 addressing):
;;;; - the element offset inside a surface of one level and one slice comes from LIB.SURFACE's std-tile-offset (src/lib/surface.lisp), whose bit
;;;;   tables cite addrlib's standard patterns [MESAADDR] (the render-target mode of [KYTYPS5] is not used here);
;;;; - the block is 256, 4096 or 65536 bytes; its width and height in elements are probed from that offset function (a
;;;;   new block starts where the offset reaches the block's size), so no second copy of the pattern is kept here;
;;;; - the surface is the padded width and height in blocks, the pitch is the padded width (elements times the element
;;;;   size) and the size is the blocks times the block size. The element sizes are the DXGI formats of [DXHEADERS];
;;;;   a block-compressed format counts 4x4 texels an element.
;;;;
;;;; Refused, one name each (xgxs.lisp): a mip chain (the tail block's packing is not described: the shim's constants are
;;;; its own), an array of slices, a sample count above 1, a 1D surface, a volume (the thick pattern), a mode other than
;;;; 1, 5 or 9 (the linear, display, Z, render and pipe-XOR families: their patterns are not described here), and a format
;;;; not in the table below.
;;;;
;;;; The record (XG_RESOURCE_LAYOUT, 6976 bytes): SizeBytes +0, BaseAlignmentBytes +8, MipLevels +16, Planes +20, Plane[i]
;;;; at 18h + i * 6C8h, Dimension at 1B38h. A plane: Usage +0, SizeBytes +8, Reserved10 +10h, BaseOffsetBytes +18h,
;;;; BaseAlignmentBytes +20h, BytesPerElement +28h, MipLayout[15] at +38h, 70h bytes each (offsets as xg_xs_abi.h
;;;; states them; the static asserts there hold them).

(in-package :os.xbox)

(defconstant +xgl-bytes+ 6976)

;;; The record's offsets. A plane's header is 38h bytes, a mip's entry 70h bytes, the planes 1C0h... (a plane is 6C8h).
(defconstant +xgl-plane0+ #x18)
(defconstant +xgl-plane-stride+ #x6C8)
(defconstant +xgl-dimension+ #x1B38)

(defun xgt-mip (out plane mip)
  "the address of the MIP's entry of PLANE in the record at OUT"
  (declare (type u64 out) (type u32 plane mip))
  (+ out +xgl-plane0+ (* plane +xgl-plane-stride+) #x38 (* mip #x70)))

(defun xgt-write-texture (out dim w h code mode)
  "the layout record of the one-level, one-slice 2D texture (DIM is D3D12_RESOURCE_DIMENSION_TEXTURE2D = 3) at OUT"
  (declare (type u64 out) (type u32 dim w h code mode))
  (let ((bpe (lib.surface:dxgi-element-bytes code)) (bc (lib.surface:dxgi-compressed-p code)) (bb (lib.surface:surface-block-bytes mode)))
    (declare (type u32 bpe bb))
    (multiple-value-bind (size pw ph) (lib.surface:surface-size w h code mode)
      (multiple-value-bind (ew eh) (lib.surface:surface-elements w h code)
        (let ((p (+ out +xgl-plane0+)) (m (xgt-mip out 0 0)))
          (guest-zero out +xgl-bytes+)
            ;; the record
            (mem-write 64 out size :le)
            (mem-write 64 (+ out 8) bb :le)
            (mem-write 32 (+ out 16) 1 :le)
            (mem-write 32 (+ out 20) 1 :le)
            (mem-write 32 (+ out +xgl-dimension+) dim :le)
            ;; plane 0: usage 1, size, Reserved10 = size, base offset 0, base alignment, bytes per element
            (mem-write 32 p 1 :le)
            (mem-write 64 (+ p 8) size :le)
            (mem-write 64 (+ p #x10) size :le)
            (mem-write 64 (+ p #x20) bb :le)
            (mem-write 32 (+ p #x28) bpe :le)
            ;; mip 0 of plane 0
            (mem-write 64 m size :le)
            (mem-write 64 (+ m #x10) size :le)
            (mem-write 32 (+ m #x18) (* pw (if bc 4 1)) :le)
            (mem-write 32 (+ m #x1C) (* pw bpe) :le)
            (mem-write 32 (+ m #x20) bb :le)
            (mem-write 32 (+ m #x24) pw :le)
            (mem-write 32 (+ m #x28) ph :le)
            (mem-write 32 (+ m #x2C) 1 :le)
            (mem-write 32 (+ m #x30) ew :le)
            (mem-write 32 (+ m #x34) eh :le)
            (mem-write 32 (+ m #x38) w :le)
            (mem-write 32 (+ m #x3C) h :le)
            (mem-write 32 (+ m #x40) 1 :le)
            (mem-write 32 (+ m #x44) 1 :le)
            (mem-write 32 (+ m #x48) mode :le)
            (mem-write 32 (+ m #x60) 1 :le)
            nil)))))

(defun xgt-write-buffer (out size)
  "the record of a linear buffer of SIZE bytes at OUT (one row, byte elements, 64 KiB aligned), whose plane and mip
   fields follow the layout xgxs.lisp has always written"
  (declare (type u64 out size))
  (let ((w (if (> size #xFFFFFFFF) #xFFFFFFFF size)))
    (declare (type u64 w))
    (guest-zero out +xgl-bytes+)
    (mem-write 64 out size :le)
    (mem-write 64 (+ out 8) 65536 :le)
    (mem-write 32 (+ out 16) 1 :le)
    (mem-write 32 (+ out 20) 1 :le)
    (mem-write 32 (+ out +xgl-dimension+) 1 :le)
    (mem-write 32 (+ out #x18) 1 :le)
    (mem-write 64 (+ out #x20) size :le)
    (mem-write 64 (+ out #x28) size :le)
    (mem-write 64 (+ out #x38) 65536 :le)
    (mem-write 32 (+ out #x40) 1 :le)
    (mem-write 64 (+ out #x50) size :le)
    (mem-write 64 (+ out #x60) size :le)
    (mem-write 32 (+ out #x68) w :le)
    (mem-write 32 (+ out #x6C) w :le)
    (mem-write 32 (+ out #x70) 65536 :le)
    (mem-write 32 (+ out #x74) w :le)
    (mem-write 32 (+ out #x78) 1 :le)
    (mem-write 32 (+ out #x7C) 1 :le)
    (mem-write 32 (+ out #x80) w :le)
    (mem-write 32 (+ out #x84) 1 :le)
    (mem-write 32 (+ out #x88) w :le)
    (mem-write 32 (+ out #x8C) 1 :le)
    (mem-write 32 (+ out #x90) 1 :le)
    (mem-write 32 (+ out #x94) 1 :le)
    (mem-write 32 (+ out #xB0) 1 :le)
    nil))

(defun xgt-element-offset (mode bpe ew x y)
  "the byte offset of element (X, Y) of a surface EW elements wide in standard MODE, from the surface's first byte"
  (declare (type u32 mode bpe ew x y))
  (lib.surface:std-tile-offset mode bpe x y ew))
