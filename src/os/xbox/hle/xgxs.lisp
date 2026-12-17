;;;; xgxs.lisp - xg_xs.dll offline: the swizzle mode suggestions and the buffer layout (the other layouts and the computers stay stubs).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (xg_xs_shim.cpp, src/gpu/xg_layout.cpp, include/blackwall/gpu/xg_xs_abi.h at commit 04b83c3),
;;;; the shim's answers, not the console's *(unverified against the console)*.
;;;; - The swizzle choice is a function of the bind flags (XGComputeOptimalSwizzleMode: depth stencil 40h, render target
;;;;   20h) or of the description's flags (XGSuggestSwizzleMode: depth stencil 2, render target 1; its flags argument is
;;;;   not read). Depth stencil gives 64KB_Z_X (24), a render target 64KB_R_X (27), anything else 4KB_S (5). The
;;;;   dimension, format, size and samples do not change the answer.
;;;; - XGGetBufferLayout: a linear layout of one plane and one mip. The layout is 6976 bytes; the size is the buffer's
;;;;   width (the width clamped to 32 bits); the base alignment and the mip alignment are 65536; the element is 1 byte;
;;;;   the mip pitch is the width; the reserved fields are the ones the shim sets (Reserved60 = 1).
;;;; - Ours: nothing is kept between calls; every answer is a function of its arguments. The other eight exports (the
;;;;   computers of each dimension and the 1D, 2D and 3D layouts) stay stubs: their layouts are the tiling of
;;;;   xg_layout.cpp, and their computers need a guest vtable.

(in-package :os.xbox)

(defparameter *xg-refused* 0)
(declaim (type u64 *xg-refused*))

(defun xgxs-reset ()
  (setq *xg-refused* 0)
  "no state: every answer is a function of its arguments"
  nil)

(defun gxs-suggest (depth-stencil render-target)
  "the swizzle mode of the shim for these flags (see the header)"
  (cond (depth-stencil 24)
        (render-target 27)
        (t 5)))

(defun gxs-buffer-layout (out size)
  "the linear buffer layout of SIZE bytes at OUT (XG_RESOURCE_LAYOUT, 6976 bytes; offsets from the ABI header)"
  (declare (type u64 out size))
  (let ((w (if (> size #xFFFFFFFF) #xFFFFFFFF size)))
    (declare (type u64 w))
    (guest-zero out 6976)
    ;; the layout header: SizeBytes, BaseAlignmentBytes, MipLevels, Planes; Dimension (buffer = 1) at 1B38h
    (mem-write 64 out size :le)
    (mem-write 64 (+ out 8) 65536 :le)
    (mem-write 32 (+ out 16) 1 :le)
    (mem-write 32 (+ out 20) 1 :le)
    (mem-write 32 (+ out #x1B38) 1 :le)
    ;; plane 0 (at 18h): Usage, SizeBytes, Reserved10, BaseOffsetBytes (zero), BaseAlignmentBytes, BytesPerElement
    (mem-write 32 (+ out #x18) 1 :le)
    (mem-write 64 (+ out #x20) size :le)
    (mem-write 64 (+ out #x28) size :le)
    (mem-write 64 (+ out #x38) 65536 :le)
    (mem-write 32 (+ out #x40) 1 :le)
    ;; the mip 0 of plane 0 (at 50h, 70h bytes): sizes, pitch, alignment, the element counts and the reserved fields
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

(defxhle "xg_xs.dll" "XGComputeOptimalSwizzleMode"
  (gxs-suggest (/= 0 (logand bind-flags #x40)) (/= 0 (logand bind-flags #x20))))

;; XG_RESOURCE_DESC: Flags u32 at +30h (the depth stencil bit 2, the render target bit 1)
(defxhle "xg_xs.dll" "XGSuggestSwizzleMode"
  (if (or (= desc 0) (= out-swizzle-mode 0))
      +e-invalidarg+
      (let ((flags (mem-read 32 (+ desc 48) :le)))
        (declare (type u64 flags))
        (mem-write 32 out-swizzle-mode
                   (gxs-suggest (/= 0 (logand flags 2)) (/= 0 (logand flags 1)))
                   :le)
        0)))

;; XG_BUFFER_DESC: Width u64 at +0
(defxhle "xg_xs.dll" "XGGetBufferLayout"
  (if (or (= desc 0) (= layout 0))
      +e-invalidarg+
      (progn (gxs-buffer-layout layout (mem-read 64 desc :le)) 0)))

;;; The computers and the 1D/2D/3D layouts need the tiling code (not described yet): refused, counted, named once.
(defxhle "xg_xs.dll" "XGCreateBufferComputer"
  (progn (when (= *xg-refused* 0) (say 0 "xg_xs: XGCreateBufferComputer is refused (the tiling code is not described yet): E_NOTIMPL"))
         (setq *xg-refused* (+ *xg-refused* 1))
         +e-notimpl+))
(defxhle "xg_xs.dll" "XGCreateTexture1DComputer"
  (progn (when (= *xg-refused* 0) (say 0 "xg_xs: XGCreateTexture1DComputer is refused (the tiling code is not described yet): E_NOTIMPL"))
         (setq *xg-refused* (+ *xg-refused* 1))
         +e-notimpl+))
(defxhle "xg_xs.dll" "XGCreateTexture2DComputer"
  (progn (when (= *xg-refused* 0) (say 0 "xg_xs: XGCreateTexture2DComputer is refused (the tiling code is not described yet): E_NOTIMPL"))
         (setq *xg-refused* (+ *xg-refused* 1))
         +e-notimpl+))
(defxhle "xg_xs.dll" "XGCreateTexture3DComputer"
  (progn (when (= *xg-refused* 0) (say 0 "xg_xs: XGCreateTexture3DComputer is refused (the tiling code is not described yet): E_NOTIMPL"))
         (setq *xg-refused* (+ *xg-refused* 1))
         +e-notimpl+))
(defxhle "xg_xs.dll" "XGCreateTextureComputer"
  (progn (when (= *xg-refused* 0) (say 0 "xg_xs: XGCreateTextureComputer is refused (the tiling code is not described yet): E_NOTIMPL"))
         (setq *xg-refused* (+ *xg-refused* 1))
         +e-notimpl+))
(defxhle "xg_xs.dll" "XGGetTexture1DLayout"
  (progn (when (= *xg-refused* 0) (say 0 "xg_xs: XGGetTexture1DLayout is refused (the tiling code is not described yet): E_NOTIMPL"))
         (setq *xg-refused* (+ *xg-refused* 1))
         +e-notimpl+))
(defxhle "xg_xs.dll" "XGGetTexture2DLayout"
  (progn (when (= *xg-refused* 0) (say 0 "xg_xs: XGGetTexture2DLayout is refused (the tiling code is not described yet): E_NOTIMPL"))
         (setq *xg-refused* (+ *xg-refused* 1))
         +e-notimpl+))
(defxhle "xg_xs.dll" "XGGetTexture3DLayout"
  (progn (when (= *xg-refused* 0) (say 0 "xg_xs: XGGetTexture3DLayout is refused (the tiling code is not described yet): E_NOTIMPL"))
         (setq *xg-refused* (+ *xg-refused* 1))
         +e-notimpl+))
