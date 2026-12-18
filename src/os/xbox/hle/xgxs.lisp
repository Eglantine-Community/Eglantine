;;;; xgxs.lisp - xg_xs.dll offline: the swizzle mode suggestions, the buffer and 2D texture layouts and their computers (COM).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL-XG] (xg_xs_shim.cpp, src/gpu/xg_layout.cpp, include/blackwall/gpu/xg_xs_abi.h at commit 04b83c3),
;;;; the shim's answers, not the console's *(unverified against the console)*; the layout rules are xgtile.lisp's header.
;;;; - The swizzle choice is a function of the bind flags (XGComputeOptimalSwizzleMode: depth stencil 40h, render target
;;;;   20h) or of the description's flags (XGSuggestSwizzleMode: depth stencil 2, render target 1; its flags argument is
;;;;   not read). Depth stencil gives 64KB_Z_X (24), a render target 64KB_R_X (27), anything else 4KB_S (5).
;;;; - Exact here: XGGetBufferLayout and XGCreateBufferComputer (a linear record of one plane and one mip, 64 KiB
;;;;   aligned); XGGetTexture2DLayout and XGCreateTexture2DComputer and XGCreateTextureComputer's 2D path for one mip, one
;;;;   slice, one sample, a format in the table, and a standard mode (256B_S, 4KB_S, 64KB_S: 1, 5, 9).
;;;; - Refused, counted and named once each (*xg-refused*): a 1D surface (XGCreateTexture1DComputer, XGGetTexture1DLayout,
;;;;   and XGCreateTextureComputer's 1D dimension is refused by the same name), a volume (the 3D ones), a mip chain, an
;;;;   array, a sample count above 1, a format not in the table, and a mode other than 1, 5 or 9 (the Z, R, D, X and
;;;;   linear families). XGCreateTextureComputer's refusals are the 2D computer's, since it makes one.
;;;; - The computer: an object of 48 bytes (the vtable at 0, the references at 8, the record's heap block at 16). Its
;;;;   vtable is Blackwall's slot order, with no QueryInterface: AddRef, Release, GetResourceLayout, GetResourceSizeBytes,
;;;;   GetResourceBaseAlignmentBytes, GetMipLevelOffsetBytes, GetTexelElementOffsetBytes, CopyIntoSubresource,
;;;;   CopyFromSubresource *(unverified: no console vtable)*. The copies walk the elements with their offsets; a source or
;;;;   destination row pitch below the row's bytes is E_INVALIDARG (the shim would read the next row).

(in-package :os.xbox)

(defparameter *xg-refused* 0)
(declaim (type u64 *xg-refused*))
(defparameter *xg-named* 0)
(declaim (type u64 *xg-named*))
(defparameter *xg-vt* 0)
(declaim (type u64 *xg-vt*))

(defmacro xgthunk (name)
  `(+ +thunk-base+ (* 16 (hle-resolve ,(import-key-of "xg_xs.dll" name)))))

(defxhle "xg_xs.dll" "$com$xg$AddRef" :ret :u64 :args ((this :addr))
  (if (= this 0)
      0
      (progn (mem-write 32 (+ this 8) (+ (mem-read 32 (+ this 8) :le) 1) :le)
             (mem-read 32 (+ this 8) :le))))

(defun xgxs-reset ()
  (setq *xg-refused* 0 *xg-named* 0 *xg-vt* 0)
  "no state across runs: every answer is a function of its arguments, the computers' vtable is made again"
  nil)

;; count a refusal and name it once: BIT numbers it in *XG-NAMED*, TEXT (a literal, as SAY takes it) is the note
(defmacro xg-refuse (bit text)
  `(progn (setq *xg-refused* (+ *xg-refused* 1))
          (when (= (logand *xg-named* (ash 1 ,bit)) 0)
            (setq *xg-named* (logior *xg-named* (ash 1 ,bit)))
            (say 0 ,text))
          +e-notimpl+))

(defun gxs-suggest (depth-stencil render-target)
  "the swizzle mode of the shim for these flags (see the header)"
  (cond (depth-stencil 24)
        (render-target 27)
        (t 5)))

;;; The texture's description, read as the shim's ABI states it (xg_xs_abi.h's XG_TEXTURE2D_DESC).
(defun gxs-desc2d-check (desc)
  "the reason a 2D texture description at DESC is refused (GXS-REFUSE-TEXTURE names it), or 0 when the layout describes
   it. The reasons: 1 a zero size, 2 a mip chain, 3 an array, 4 samples, 5 a format, 6 a mode."
  (declare (type u64 desc))
  (let ((w (mem-read 32 desc :le)) (h (mem-read 32 (+ desc 4) :le))
        (mips (mem-read 32 (+ desc 8) :le)) (array (mem-read 32 (+ desc 12) :le))
        (fmt (mem-read 32 (+ desc 16) :le)) (samples (mem-read 32 (+ desc 20) :le))
        (mode (mem-read 32 (+ desc 44) :le)))
    (declare (type u64 w h mips array fmt samples mode))
    (cond ((or (= w 0) (= h 0)) 1)
          ((/= mips 1) 2)
          ((/= array 1) 3)
          ((/= samples 1) 4)
          ((= (lib.surface:dxgi-element-bytes fmt) 0) 5)
          ((= (lib.surface:surface-block-bytes mode) 0) 6)
          (t 0))))

(defun gxs-refuse-texture (why)
  "the refusal of a 2D texture for the reason WHY (see gxs-desc2d-check)"
  (declare (type u64 why))
  (case why
    (1 (xg-refuse 7 "xg_xs: a 2D texture of a zero width or height is refused: E_NOTIMPL"))
    (2 (xg-refuse 2 "xg_xs: a mip chain is refused (the mip tail's packing is not described): E_NOTIMPL"))
    (3 (xg-refuse 3 "xg_xs: an array of slices is refused (the slice stride is not described): E_NOTIMPL"))
    (4 (xg-refuse 4 "xg_xs: a multisampled texture is refused (the sample layout is not described): E_NOTIMPL"))
    (5 (xg-refuse 5 "xg_xs: a format not in the table is refused (its element size is not known): E_NOTIMPL"))
    (t (xg-refuse 6 "xg_xs: a swizzle mode other than 1, 5 or 9 is refused (the Z, R, D, X and linear families are not described): E_NOTIMPL"))))

;;; ---- the record and the computer -------------------------------------------------------------------

(defun gxs-vtable ()
  "the computer's vtable on the heap, made once -> its address, 0 when the heap is full"
  (when (= *xg-vt* 0)
    (let ((v (heap-alloc 72)))
      (declare (type u64 v))
      (unless (= v 0)
        (mem-write 64 v (xgthunk "$com$xg$AddRef") :le)
        (mem-write 64 (+ v 8) (xgthunk "$com$xg$Release") :le)
        (mem-write 64 (+ v 16) (xgthunk "$com$xg$GetResourceLayout") :le)
        (mem-write 64 (+ v 24) (xgthunk "$com$xg$GetResourceSizeBytes") :le)
        (mem-write 64 (+ v 32) (xgthunk "$com$xg$GetResourceBaseAlignmentBytes") :le)
        (mem-write 64 (+ v 40) (xgthunk "$com$xg$GetMipLevelOffsetBytes") :le)
        (mem-write 64 (+ v 48) (xgthunk "$com$xg$GetTexelElementOffsetBytes") :le)
        (mem-write 64 (+ v 56) (xgthunk "$com$xg$CopyIntoSubresource") :le)
        (mem-write 64 (+ v 64) (xgthunk "$com$xg$CopyFromSubresource") :le)
        (setq *xg-vt* v))))
  *xg-vt*)

(defun gxs-computer (layout computer)
  "a computer over the record at LAYOUT (a heap block, given to the object) -> HRESULT; its address to *COMPUTER"
  (declare (type u64 layout computer))
  (let* ((vt (gxs-vtable))
         (o (if (= vt 0) 0 (heap-alloc 48))))
    (declare (type u64 vt o))
    (cond ((or (= vt 0) (= o 0))
           (heap-free layout)
           +e-outofmemory+)
          (t (mem-write 64 o vt :le)
             (mem-write 32 (+ o 8) 1 :le)
             (mem-write 64 (+ o 16) layout :le)
             (mem-write 64 computer o :le)
             0))))

(defun gxs-layout-of (this)
  "the record of the computer THIS (0 for a null object)"
  (declare (type u64 this))
  (if (= this 0) 0 (mem-read 64 (+ this 16) :le)))

(defun gxs-copy-record (dst src)
  "the whole record (6976 bytes) from SRC to DST"
  (declare (type u64 dst src))
  (dotimes (i (floor +xgl-bytes+ 8))
    (mem-write 64 (+ dst (* 8 i)) (mem-read 64 (+ src (* 8 i)) :le) :le))
  nil)

(defconstant +gxs-no-element+ #xFFFFFFFFFFFFFFFF)

(defun gxs-element-address (rec x y)
  "the byte offset of element (X, Y) of the surface of the record REC (2D, one mip, one slice) -> the offset, or
   +GXS-NO-ELEMENT+ when the element is outside the surface"
  (declare (type u64 rec x y))
  (let* ((m (xgt-mip rec 0 0))
         (ew (mem-read 32 (+ m #x30) :le)) (eh (mem-read 32 (+ m #x34) :le))
         (mode (mem-read 32 (+ m #x48) :le))
         (bpe (mem-read 32 (+ rec +xgl-plane0+ #x28) :le)))
    (declare (type u64 ew eh mode bpe))
    (if (or (>= x ew) (>= y eh))
        +gxs-no-element+
        (xgt-element-offset mode bpe ew x y))))

(defun gxs-copy-elements (rec surface rows pitch into)
  "the 2D surface of the record REC at SURFACE and the rows at ROWS (PITCH bytes apart): INTO = 1 copies the rows into
   the surface, 0 the surface into the rows. Each element is bpe bytes at its own offset."
  (declare (type u64 rec surface rows pitch into))
  (let* ((m (xgt-mip rec 0 0))
         (ew (mem-read 32 (+ m #x30) :le)) (eh (mem-read 32 (+ m #x34) :le))
         (bpe (mem-read 32 (+ rec +xgl-plane0+ #x28) :le)))
    (declare (type u64 ew eh bpe))
    (dotimes (y eh)
      (dotimes (x ew)
        (let ((off (gxs-element-address rec x y))
              (row (+ rows (* y pitch) (* x bpe))))
          (declare (type u64 off row))
          (dotimes (k bpe)
            (if (= into 1)
                (mem-write 8 (+ surface off k) (mem-read 8 (+ row k) :le) :le)
                (mem-write 8 (+ row k) (mem-read 8 (+ surface off k) :le) :le))))))
    nil))

(defun gxs-copy-buffer (rec surface rows pitch into)
  "the linear buffer of the record REC: one row of min(PITCH, its size) bytes, INTO as gxs-copy-elements"
  (declare (type u64 rec surface rows pitch into))
  (let* ((size (mem-read 64 rec :le))
         (n (if (< pitch size) pitch size)))
    (declare (type u64 size n))
    (dotimes (k n)
      (if (= into 1)
          (mem-write 8 (+ surface k) (mem-read 8 (+ rows k) :le) :le)
          (mem-write 8 (+ rows k) (mem-read 8 (+ surface k) :le) :le)))
    nil))

(defun gxs-copy-check (rec pitch)
  "0 when a copy of the record REC with a row pitch PITCH is one the copy covers, else E_INVALIDARG"
  (declare (type u64 rec pitch))
  (let* ((dim (mem-read 32 (+ rec +xgl-dimension+) :le)))
    (declare (type u64 dim))
    (if (= dim 1)
        0
        (let* ((m (xgt-mip rec 0 0))
               (ew (mem-read 32 (+ m #x30) :le))
               (bpe (mem-read 32 (+ rec +xgl-plane0+ #x28) :le)))
          (declare (type u64 ew bpe))
          (if (< pitch (* ew bpe)) +e-invalidarg+ 0)))))

;;; The computer's methods: slot 0 is AddRef, 1 Release, 2 the layout and so on (gxs-vtable).

(defxhle "xg_xs.dll" "$com$xg$Release" :ret :u64 :args ((this :addr))
  (if (= this 0)
      0
      (let ((r (- (mem-read 32 (+ this 8) :le) 1)))
        (declare (type u64 r))
        (mem-write 32 (+ this 8) r :le)
        (when (= r 0)
          (heap-free (gxs-layout-of this))
          (heap-free this))
        r)))

(defxhle "xg_xs.dll" "$com$xg$GetResourceLayout" :ret :i32 :args ((this :addr) (layout :addr))
  (if (or (= this 0) (= layout 0))
      +e-invalidarg+
      (progn (gxs-copy-record layout (gxs-layout-of this)) 0)))

(defxhle "xg_xs.dll" "$com$xg$GetResourceSizeBytes" :ret :u64 :args ((this :addr))
  (if (= this 0) 0 (mem-read 64 (gxs-layout-of this) :le)))

(defxhle "xg_xs.dll" "$com$xg$GetResourceBaseAlignmentBytes" :ret :u64 :args ((this :addr))
  (if (= this 0) 65536 (mem-read 64 (+ (gxs-layout-of this) 8) :le)))

(defxhle "xg_xs.dll" "$com$xg$GetMipLevelOffsetBytes" :ret :u64 :args ((this :addr) (plane :u32) (mip :u32))
  (if (or (= this 0) (/= plane 0) (/= mip 0))
      0
      (mem-read 64 (+ (xgt-mip (gxs-layout-of this) 0 0) 8) :le)))

(defxhle "xg_xs.dll" "$com$xg$GetTexelElementOffsetBytes" :ret :u64
    :args ((this :addr) (plane :u32) (mip :u32) (x :u64) (y :u32) (z :u32) (sample :u32))
  (let ((rec (gxs-layout-of this)))
    (cond ((or (= this 0) (/= plane 0) (/= mip 0) (/= z 0) (/= sample 0)) 0)
          ;; a buffer is one row of bytes: the offset is x (its element is one byte, pitch and size of the record)
          ((= (mem-read 32 (+ rec +xgl-dimension+) :le) 1)
           (if (or (/= y 0) (>= x (mem-read 32 (+ (xgt-mip rec 0 0) #x30) :le))) 0 x))
          (t (let ((off (gxs-element-address rec x y)))
               (declare (type u64 off))
               (if (= off +gxs-no-element+) 0 off))))))

(defxhle "xg_xs.dll" "$com$xg$CopyIntoSubresource" :ret :i32
    :args ((this :addr) (dst :addr) (plane :u32) (subresource :u32) (src :addr) (row-pitch :u32) (depth-pitch :u32))
  (let ((rec (gxs-layout-of this)))
    (cond ((or (= this 0) (= dst 0) (= src 0) (/= plane 0) (/= subresource 0)) +e-invalidarg+)
          ((/= 0 (gxs-copy-check rec row-pitch)) +e-invalidarg+)
          ((= (mem-read 32 (+ rec +xgl-dimension+) :le) 1) (gxs-copy-buffer rec dst src row-pitch 1) 0)
          (t (gxs-copy-elements rec dst src row-pitch 1) 0))))

(defxhle "xg_xs.dll" "$com$xg$CopyFromSubresource" :ret :i32
    :args ((this :addr) (dst :addr) (row-pitch :u32) (depth-pitch :u32) (src :addr) (plane :u32) (subresource :u32))
  (let ((rec (gxs-layout-of this)))
    (cond ((or (= this 0) (= dst 0) (= src 0) (/= plane 0) (/= subresource 0)) +e-invalidarg+)
          ((/= 0 (gxs-copy-check rec row-pitch)) +e-invalidarg+)
          ((= (mem-read 32 (+ rec +xgl-dimension+) :le) 1) (gxs-copy-buffer rec src dst row-pitch 0) 0)
          (t (gxs-copy-elements rec src dst row-pitch 0) 0))))

;;; ---- the exports ---------------------------------------------------------------------------------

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
      (progn (xgt-write-buffer layout (mem-read 64 desc :le)) 0)))

(defxhle "xg_xs.dll" "XGCreateBufferComputer"
  (if (or (= desc 0) (= computer 0))
      +e-invalidarg+
      (let ((rec (heap-alloc +xgl-bytes+)))
        (declare (type u64 rec))
        (cond ((= rec 0) +e-outofmemory+)
              (t (xgt-write-buffer rec (mem-read 64 desc :le))
                 (mem-write 64 computer 0 :le)
                 (gxs-computer rec computer))))))

;; XG_TEXTURE2D_DESC: Width +0, Height +4, MipLevels +8, ArraySize +C, Format +10h, SampleDesc.Count +14h, SwizzleMode +2Ch
(defxhle "xg_xs.dll" "XGGetTexture2DLayout"
  (let ((why (if (or (= desc 0) (= layout 0)) 0 (gxs-desc2d-check desc))))
    (declare (type u64 why))
    (cond ((or (= desc 0) (= layout 0)) +e-invalidarg+)
          ((/= why 0) (gxs-refuse-texture why))
          (t (xgt-write-texture layout 3 (mem-read 32 desc :le) (mem-read 32 (+ desc 4) :le)
                                (mem-read 32 (+ desc 16) :le) (mem-read 32 (+ desc 44) :le))
             0))))

(defun gxs-texture2d-computer (desc computer)
  "a 2D texture computer over the XG_TEXTURE2D_DESC at DESC (checked by the caller) -> HRESULT, its address to COMPUTER"
  (declare (type u64 desc computer))
  (let ((rec (heap-alloc +xgl-bytes+)))
    (declare (type u64 rec))
    (cond ((= rec 0) +e-outofmemory+)
          (t (xgt-write-texture rec 3 (mem-read 32 desc :le) (mem-read 32 (+ desc 4) :le)
                                (mem-read 32 (+ desc 16) :le) (mem-read 32 (+ desc 44) :le))
             (mem-write 64 computer 0 :le)
             (gxs-computer rec computer)))))

(defxhle "xg_xs.dll" "XGCreateTexture2DComputer"
  (let ((why (if (or (= desc 0) (= computer 0)) 0 (gxs-desc2d-check desc))))
    (declare (type u64 why))
    (cond ((or (= desc 0) (= computer 0)) +e-invalidarg+)
          ((/= why 0) (gxs-refuse-texture why))
          (t (gxs-texture2d-computer desc computer)))))

(defun gxs-from-resource-desc (desc computer)
  "the 2D texture of the XG_RESOURCE_DESC at DESC: its XG_TEXTURE2D_DESC is made on the heap, the same checks and
   computer as XGCreateTexture2DComputer; the swizzle mode comes from the description's flags (XGSuggestSwizzleMode)"
  (declare (type u64 desc computer))
  (let* ((flags (mem-read 32 (+ desc 48) :le))
         (d2 (heap-alloc 48)))
    (declare (type u64 flags d2))
    (if (= d2 0)
        +e-outofmemory+
        (progn
          (mem-write 32 d2 (mem-read 64 (+ desc 16) :le) :le)
          (mem-write 32 (+ d2 4) (mem-read 32 (+ desc 24) :le) :le)
          (mem-write 32 (+ d2 8) (mem-read 16 (+ desc 30) :le) :le)
          (mem-write 32 (+ d2 12) (mem-read 16 (+ desc 28) :le) :le)
          (mem-write 32 (+ d2 16) (mem-read 32 (+ desc 32) :le) :le)
          (mem-write 32 (+ d2 20) (mem-read 32 (+ desc 36) :le) :le)
          (mem-write 32 (+ d2 44) (gxs-suggest (/= 0 (logand flags 2)) (/= 0 (logand flags 1))) :le)
          (let ((why (gxs-desc2d-check d2)))
            (declare (type u64 why))
            (prog1 (if (/= why 0)
                       (gxs-refuse-texture why)
                       (gxs-texture2d-computer d2 computer))
              (heap-free d2)))))))

;; XG_RESOURCE_DESC: Dimension +0, Width u64 +10h, Height +18h, DepthOrArraySize u16 +1Ch, MipLevels u16 +1Eh, Format
;; +20h, SampleDesc.Count +24h, Flags +30h. A buffer goes to the buffer computer, a 2D texture to the 2D one.
(defxhle "xg_xs.dll" "XGCreateTextureComputer"
  (let ((dim (if (or (= desc 0) (= computer 0)) 0 (mem-read 32 desc :le))))
    (declare (type u64 dim))
    (cond ((or (= desc 0) (= computer 0)) +e-invalidarg+)
          ((= dim 1)
           (let ((rec (heap-alloc +xgl-bytes+)))
             (declare (type u64 rec))
             (cond ((= rec 0) +e-outofmemory+)
                   (t (xgt-write-buffer rec (mem-read 64 (+ desc 16) :le))
                      (mem-write 64 computer 0 :le)
                      (gxs-computer rec computer)))))
          ((= dim 2) (xg-refuse 0 "xg_xs: a 1D surface is refused (XGCreateTextureComputer's 1D dimension; the 1D addressing is not described): E_NOTIMPL"))
          ((= dim 4) (xg-refuse 1 "xg_xs: a 3D volume is refused (the thick swizzle patterns are not described): E_NOTIMPL"))
          ((= dim 3) (gxs-from-resource-desc desc computer))
          (t +e-invalidarg+))))

;;; The 1D and 3D ones: refused, counted and named.
(defxhle "xg_xs.dll" "XGCreateTexture1DComputer"
  (xg-refuse 0 "xg_xs: a 1D surface is refused (the 1D addressing is not described): E_NOTIMPL"))
(defxhle "xg_xs.dll" "XGCreateTexture3DComputer"
  (xg-refuse 1 "xg_xs: a 3D volume is refused (the thick swizzle patterns are not described): E_NOTIMPL"))
(defxhle "xg_xs.dll" "XGGetTexture1DLayout"
  (xg-refuse 0 "xg_xs: a 1D surface is refused (the 1D addressing is not described): E_NOTIMPL"))
(defxhle "xg_xs.dll" "XGGetTexture3DLayout"
  (xg-refuse 1 "xg_xs: a 3D volume is refused (the thick swizzle patterns are not described): E_NOTIMPL"))
