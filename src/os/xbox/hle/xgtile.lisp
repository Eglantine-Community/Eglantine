;;;; xgtile.lisp - the XG layouts of the texture and buffer computers: the swizzle block, the element offsets and the layout record (xg_xs.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL-XG] (src/gpu/xg_layout.cpp, src/shims/xg_xs_shim.cpp, include/blackwall/gpu/xg_xs_abi.h at
;;;; commit 04b83c3): the swizzle mode numbers, the block sizes, the record's offsets and the computers' slot order. These
;;;; are the shim's answers, not the console's *(unverified against the console)*.
;;;;
;;;; Exact here (the standard modes 256B_S, 4KB_S and 64KB_S, modes 1, 5 and 9, of RDNA 2's gfx10 addressing):
;;;; - the element offset inside a surface of one level and one slice comes from isa.rdna's std-tile-offset, whose bit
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

;;; The size formula and the DXGI byte table below are a copy of the shared ones, isa.dx12:dx12-surf-* (src/isa/dx12/surf.lisp,
;;; round 4). The copy stays because xone loads this area (the Xbox HLE) without dx12 (XSPE_GUESTS x86 only), so it cannot
;;; name isa.dx12. Open question: when xone serves no xg_xs, switch this file to the shared functions (option (b)).

(defun xgt-bytes (code)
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

(defun xgt-compressed-p (code)
  "true for a BC format (its element is a 4x4 block of texels)"
  (declare (type u32 code))
  (or (<= 70 code 84) (<= 94 code 99)))

(defun xgt-block-bytes (mode)
  "the swizzle block of MODE in bytes (1, 5 or 9 only; 0 for another mode)"
  (declare (type u32 mode))
  (case mode (1 256) (5 4096) (9 65536) (t 0)))

(defun xgt-block-dims (mode bpe)
  "the block's width and height in elements, read from the standard offsets: the first power of two at which an element
   starts a new block (its offset is the block's size), along x, then along y in one block column"
  (declare (type u32 mode bpe))
  (let ((bb (xgt-block-bytes mode)) (bw 0) (bh 0) (w 1) (h 1))
    (declare (type u32 bb bw bh w h))
    (loop while (and (< w 65536) (= bw 0))
          do (when (= (isa.rdna:std-tile-offset mode bpe w 0 (* 2 w)) bb) (setq bw w))
             (setq w (* w 2)))
    (loop while (and (< h 65536) (= bh 0))
          do (when (= (isa.rdna:std-tile-offset mode bpe 0 h bw) bb) (setq bh h))
             (setq h (* h 2)))
    (values bw bh)))

(defun xgt-elements (w h code)
  "the surface's width and height in elements (4x4 texels a block-compressed element) -> (values ew eh)"
  (declare (type u32 w h code))
  (if (xgt-compressed-p code)
      (values (max 1 (ceiling w 4)) (max 1 (ceiling h 4)))
      (values w h)))

(defun xgt-texture-size (w h code mode)
  "the surface's size in bytes and its padded width and height in elements -> (values size pw ph)"
  (declare (type u32 w h code mode))
  (let ((bpe (xgt-bytes code)))
    (multiple-value-bind (ew eh) (xgt-elements w h code)
      (multiple-value-bind (bw bh) (xgt-block-dims mode bpe)
        (let* ((cols (ceiling ew bw)) (rows (ceiling eh bh)))
          (values (* cols rows (xgt-block-bytes mode)) (* cols bw) (* rows bh)))))))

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
  (let ((bpe (xgt-bytes code)) (bc (xgt-compressed-p code)) (bb (xgt-block-bytes mode)))
    (declare (type u32 bpe bb))
    (multiple-value-bind (size pw ph) (xgt-texture-size w h code mode)
      (multiple-value-bind (ew eh) (xgt-elements w h code)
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
  (isa.rdna:std-tile-offset mode bpe x y ew))
