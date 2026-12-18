;;;; xd3gfx.lisp - D3D12_XS's first frame path: render target clears and the flip, on the abstract graphics state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The design is docs/xbox-gfx.md. ID3D12GraphicsCommandList::ClearRenderTargetView (list slot 48) makes the clear of
;;;; the abstract state *xd3g-gfx* (core:gfx): the pass, colour attachment 0 and the clear event, as the defdx12 body of
;;;; ClearRenderTargetView (src/isa/dx12/sem.lisp) states them. The machine's hooks (src/sys/xsx/main.lisp) record the
;;;; clear in the presenter and show a target. With no presenter the hooks do nothing.
;;;; D3D12XboxPresentX shows the target of the last clear (xd3d12.lisp calls xd3g-show-last).
;;;;
;;;; Served: a clear of a render target of DXGI_FORMAT_R8G8B8A8_UNORM (28, the guest surface a8b8g8r8). Its rectangle is
;;;; the first of pRects (its left, top, right, bottom as INT32), else the resource's whole size.
;;;; Refused, counted and named once, with no change of state (the methods are void: no HRESULT):
;;;;   93: every other command list method (draws, dispatches, copies, pipeline and root bindings, render target sets,
;;;;       barriers): their vtable slots all lead here
;;;;   94: a clear of a handle that is no render target view
;;;;   95: a method on an object that is no command list
;;;;   96: a clear of a resource whose format is not 28 (one index a message: each index is named once)
;;;; The Vulkan-free rule: nothing here names a host API; the presenter's surface is the machine's hooks.
;;;; Layout facts (the list's vtable slots, the flip's plane) are *unverified*: see docs/xbox-gfx.md.

(in-package :os.xbox)

(declaim (ftype function xd3g-hook-clear xd3g-hook-show))

(defconstant +xd3g-i-list+ 93)
(defconstant +xd3g-i-clear+ 94)
(defconstant +xd3g-i-notlist+ 95)
(defconstant +xd3g-i-format+ 96)
(defconstant +xd3g-dxgi-rgba8+ 28)            ; DXGI_FORMAT_R8G8B8A8_UNORM (gen/formats.lisp)
(defconstant +xd3g-surface-rgba8+ #x13000)    ; texfmt a8b8g8r8 (src/core/texfmt.lisp): the guest surface of format 28
(defconstant +xd3g-rtv-kind+ 4)               ; the view kinds of dx12-view-put: 4 RTV
(defconstant +xd3g-list-clear-slot+ 48)       ; ID3D12GraphicsCommandList::ClearRenderTargetView (IDL order, gen/cmds.lisp)

(declaim (type u32 *xd3g-rt-w* *xd3g-rt-h*) (type u64 *xd3g-rt-gva*) (type u8 *xd3g-said*))
(defparameter *xd3g-gfx* (make-gfx))          ; the abstract state the clears write (core:gfx)
(defparameter *xd3g-rt-gva* 0)                ; the target of the last clear: its GPU address (0: none yet)
(defparameter *xd3g-rt-w* 0)
(defparameter *xd3g-rt-h* 0)
(defparameter *xd3g-said* 0)                  ; bit 0: the flip's line was said; bit 1: the black line

(defun xd3g-reset ()
  "the last clear and the names said are cleared at a boot"
  (setq *xd3g-rt-gva* 0 *xd3g-rt-w* 0 *xd3g-rt-h* 0 *xd3g-said* 0)
  nil)

;;; ---- the command list's vtable: every method refused, Close and Reset served, the clear served ----------

(defxhle "d3d12_xs.dll" "$xd3g$ListRefused" :ret :u64 :args ()
  (xd3-refuse +xd3g-i-list+
              "d3d12_xs: a command list method refused (void, ignored): draws, dispatches, copies, pipeline and root bindings, render target sets and barriers need the GPU path (not in this slice)"
              0))

(defxhle "d3d12_xs.dll" "$xd3g$ListClearRenderTargetView" :ret :u64
  :args ((this :addr) (rtv :u64) (rgba :addr) (num :u32) (prects :addr))
  (progn (xd3g-clear-rtv this rtv rgba num prects) 0))

(defun xd3g-install-list-slots (v)
  "the command list vtable V: each slot from 3 on refused (93), Close (9) and Reset (10) as the list serves them, and
   ClearRenderTargetView (48) served here"
  (declare (type u64 v))
  (dotimes (j (- +xd3-vt-slots+ 3))
    (mem-write 64 (+ v (* 8 (+ j 3))) (xd3-thunk "$xd3g$ListRefused") :le))
  (mem-write 64 (+ v (* 8 9)) (xd3-thunk "$xd3d12$ListClose") :le)
  (mem-write 64 (+ v (* 8 10)) (xd3-thunk "$xd3d12$ListReset") :le)
  (mem-write 64 (+ v (* 8 +xd3g-list-clear-slot+)) (xd3-thunk "$xd3g$ListClearRenderTargetView") :le)
  nil)

;;; ---- the clear: the RTV's view, its resource, the pass, and the clear event -----------------------------

(defun xd3g-view-slot (dest)
  "the slot of the render target view at the descriptor handle DEST in the reference state's view table -> its index,
   256 when there is none"
  (declare (type u64 dest))
  (let ((r 256))
    (declare (type u32 r))
    (dotimes (i (isa.dx12::dx12-state-view-count *xd3-dx12*))
      (when (and (= r 256)
                 (= (aref (isa.dx12::dx12-state-view-keys *xd3-dx12*) i) dest)
                 (= (aref (isa.dx12::dx12-state-view-kinds *xd3-dx12*) i) +xd3g-rtv-kind+))
        (setq r i)))
    r))

(defun xd3g-rect (prects num width height)
  "the rectangle a clear covers: the first of NUM rectangles at PRECTS (left, top, right, bottom), else WIDTH x HEIGHT at 0, 0"
  (declare (type u64 prects) (type u32 num width height))
  (let ((x 0) (y 0) (w width) (h height))
    (declare (type s32 x y) (type u32 w h))
    (when (and (> num 0) (/= prects 0))
      (let* ((l (sext 32 (mem-read 32 prects :le)))
             (tp (sext 32 (mem-read 32 (+ prects 4) :le)))
             (r (sext 32 (mem-read 32 (+ prects 8) :le)))
             (b (sext 32 (mem-read 32 (+ prects 12) :le))))
        (declare (type s32 l tp r b))
        (setq x l y tp w (max 0 (- r l)) h (max 0 (- b tp)))))
    (values x y w h)))

(defun xd3g-clear-target (res rgba prects num)
  "the clear of resource RES (its reference index) to the colour at RGBA (four floats), over the rectangle of PRECTS"
  (declare (type u32 res num) (type u64 rgba prects))
  (let* ((s *xd3-dx12*)
         (w (aref (isa.dx12::dx12-state-resource-width s) res))
         (h (aref (isa.dx12::dx12-state-resource-height s) res))
         (gva (isa.dx12::dx12-resource-gpu-va s res))
         (g *xd3g-gfx*)
         (cr (bits-f32 (mem-read 32 rgba :le)))
         (cg (bits-f32 (mem-read 32 (+ rgba 4) :le)))
         (cb (bits-f32 (mem-read 32 (+ rgba 8) :le)))
         (ca (bits-f32 (mem-read 32 (+ rgba 12) :le))))
    (declare (type u32 w h) (type u64 gva) (type single-float cr cg cb ca))
    (multiple-value-bind (x y rw rh) (xd3g-rect prects num w h)
      (declare (type s32 x y) (type u32 rw rh))
      (setf (gfx-ref g pass active) 1
            (gfx-ref g pass x) x
            (gfx-ref g pass y) y
            (gfx-ref g pass width) rw
            (gfx-ref g pass height) rh
            (gfx-ref g pass layers) 1
            (gfx-ref g color-target count) 1
            (gfx-ref g color-target 0 format) +xd3g-surface-rgba8+
            (gfx-ref g attachment 0 view) 0
            (gfx-ref g attachment 0 address) gva
            (gfx-ref g attachment 0 pitch) (* w 4)
            (gfx-ref g attachment 0 layout) (gfx-code texture-layout linear))
      (gfx-clear g 1 0 cr cg cb ca 0.0 0 x y rw rh)
      (setq *xd3g-rt-gva* gva *xd3g-rt-w* w *xd3g-rt-h* h)
      (xd3g-hook-clear g)))
  nil)

(defun xd3g-clear-rtv (this rtv rgba num prects)
  "ID3D12GraphicsCommandList::ClearRenderTargetView on the command list THIS: the render target view RTV (a CPU
   descriptor handle) cleared to the colour at RGBA over the first of NUM rectangles at PRECTS"
  (declare (type u64 this rtv rgba prects) (type u32 num))
  (let ((vs (xd3g-view-slot rtv)))
    (declare (type u32 vs))
    (cond ((= (xd3-obj-handle this *xd3-vt-list*) 0)
           (xd3-refuse +xd3g-i-notlist+ "d3d12_xs: ClearRenderTargetView on an object that is no command list (ignored)" 0))
          ((= vs 256)
           (xd3-refuse +xd3g-i-clear+
                       "d3d12_xs: ClearRenderTargetView of a handle that is no render target view (ignored): the view is not in the table"
                       0))
          (t (let ((res (isa.dx12::dx12-resource-slot (aref (isa.dx12::dx12-state-view-res *xd3-dx12*) vs))))
               (declare (type u32 res))
               (if (/= (aref (isa.dx12::dx12-state-resource-format *xd3-dx12*) res) +xd3g-dxgi-rgba8+)
                   (xd3-refuse +xd3g-i-format+
                               "d3d12_xs: ClearRenderTargetView of a format other than DXGI_FORMAT_R8G8B8A8_UNORM refused (ignored): the other formats need their surface mapping (docs/xbox-gfx.md)"
                               0)
                   (xd3g-clear-target res rgba prects num)))))
    nil))

;;; ---- the flip: the target of the last clear -------------------------------------------------------------

(defun xd3g-show-last ()
  "the picture of a flip: the target of the last clear through the machine's hook, black when no clear has been made"
  (if (= *xd3g-rt-gva* 0)
      (progn
        (when (= (logand *xd3g-said* 2) 0)
          (setq *xd3g-said* (logior *xd3g-said* 2))
          (say 0 "d3d12_xs: D3D12XboxPresentX: no render target was cleared yet: black is shown"))
        (xd3g-hook-show 0 0 0 0))
      (progn
        (when (= (logand *xd3g-said* 1) 0)
          (setq *xd3g-said* (logior *xd3g-said* 1))
          (say 0 "d3d12_xs: D3D12XboxPresentX shows the last cleared render target: the plane's resource field is not read (its layout is unverified)"))
        (xd3g-hook-show *xd3g-rt-gva* *xd3g-rt-w* *xd3g-rt-h* +xd3g-surface-rgba8+)))
  nil)
