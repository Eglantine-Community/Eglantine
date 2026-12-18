;;;; xd3d12r.lisp - D3D12_XS resources, descriptor heaps, views and copies on the reference state
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The resource part of the bridge (round 5). Each method decodes the guest's structures and calls a value-taking core
;;;; of the dx12 description (src/isa/dx12: dx12-resource-create, dx12-dheap-cpu-start, dx12-view-put, dx12-copy-range),
;;;; on the reference state *xd3-dx12* that xd3d12.lisp holds. The objects use the helpers of xd3d12.lisp (xd3-vt-new,
;;;; xd3-obj-new, xd3-obj-handle, xd3-slot, xd3-refuse); the refusals are the indices 85 to 92.
;;;;
;;;; Device slots served here (installed by xd3r-install-device-slots, called from xd3-install-device-slots):
;;;;   14 CreateDescriptorHeap, 17 CreateConstantBufferView, 18 CreateShaderResourceView, 19 CreateUnorderedAccessView,
;;;;   20 CreateRenderTargetView, 21 CreateDepthStencilView, 23 CopyDescriptors, 24 CopyDescriptorsSimple,
;;;;   27 CreateCommittedResource.
;;;; Resource slots: 8 Map, 9 Unmap, 10 GetDesc (refused: no path yet), 11 GetGPUVirtualAddress. Descriptor heap slots:
;;;; 8 GetDesc (refused), 9 GetCPUDescriptorHandleForHeapStart, 10 GetGPUDescriptorHandleForHeapStart.
;;;; The slot numbers follow the IDL order, where ID3D12DeviceChild::GetDevice is slot 7 (*unverified* here).
;;;; The interface IDs are from memory of the Windows headers *(unverified: the console's d3d12_xs.dll was not read)*.
;;;;
;;;; Refused, counted and named once: a texture unless the swizzle mode is set (85), a committed resource with a clear
;;;; value (86), the 33rd resource (87), the 17th descriptor heap (88), a CopyDescriptors whose ranges differ in count or
;;;; size (89, a split is not described yet), the resource and heap methods not served (90), a 257th view (92).

(in-package :os.xbox)

(defparameter *xd3r-vt-res* 0)
(defparameter *xd3r-vt-heap* 0)

(defun xd3r-reset ()
  "the vtables of this file cleared at a boot (their memory is reset with the heap)"
  (setq *xd3r-vt-res* 0 *xd3r-vt-heap* 0)
  nil)

(defun xd3r-res-vt ()
  "the ID3D12Resource vtable (Map 8, Unmap 9, GetDesc 10 refused; GetGPUVirtualAddress 11), made once -> its address"
  (when (= *xd3r-vt-res* 0)
    (let ((v (xd3-vt-new)))
      (declare (type u64 v))
      (when (/= v 0)
        (mem-write 64 (+ v (* 8 8)) (xd3-thunk "$xd3r$Unserved") :le)
        (mem-write 64 (+ v (* 8 9)) (xd3-thunk "$xd3r$Unserved") :le)
        (mem-write 64 (+ v (* 8 10)) (xd3-thunk "$xd3r$Unserved") :le)
        (mem-write 64 (+ v (* 8 11)) (xd3-thunk "$xd3r$ResourceGetGPUVirtualAddress") :le)
        (setq *xd3r-vt-res* v))))
  *xd3r-vt-res*)

(defun xd3r-heap-vt ()
  "the ID3D12DescriptorHeap vtable (GetDesc 8 refused; the CPU and GPU start handles 9 and 10), made once -> its address"
  (when (= *xd3r-vt-heap* 0)
    (let ((v (xd3-vt-new)))
      (declare (type u64 v))
      (when (/= v 0)
        (mem-write 64 (+ v (* 8 8)) (xd3-thunk "$xd3r$Unserved") :le)
        (mem-write 64 (+ v (* 8 9)) (xd3-thunk "$xd3r$HeapGetCPUStart") :le)
        (mem-write 64 (+ v (* 8 10)) (xd3-thunk "$xd3r$HeapGetGPUStart") :le)
        (setq *xd3r-vt-heap* v))))
  *xd3r-vt-heap*)

(defun xd3r-install-device-slots (v)
  "the device vtable V's slots this file serves (see the header)"
  (declare (type u64 v))
  (mem-write 64 (+ v (* 8 14)) (xd3-thunk "$xd3r$CreateDescriptorHeap") :le)
  (mem-write 64 (+ v (* 8 17)) (xd3-thunk "$xd3r$CreateConstantBufferView") :le)
  (mem-write 64 (+ v (* 8 18)) (xd3-thunk "$xd3r$CreateShaderResourceView") :le)
  (mem-write 64 (+ v (* 8 19)) (xd3-thunk "$xd3r$CreateUnorderedAccessView") :le)
  (mem-write 64 (+ v (* 8 20)) (xd3-thunk "$xd3r$CreateRenderTargetView") :le)
  (mem-write 64 (+ v (* 8 21)) (xd3-thunk "$xd3r$CreateDepthStencilView") :le)
  (mem-write 64 (+ v (* 8 23)) (xd3-thunk "$xd3r$CopyDescriptors") :le)
  (mem-write 64 (+ v (* 8 24)) (xd3-thunk "$xd3r$CopyDescriptorsSimple") :le)
  (mem-write 64 (+ v (* 8 27)) (xd3-thunk "$xd3r$CreateCommittedResource") :le)
  nil)

;;; ---- the methods this file does not serve, and the resource's and the heap's served methods ---------

(defxhle "d3d12_xs.dll" "$xd3r$Unserved" :ret :u64 :args ()
  (xd3-refuse 90 "d3d12_xs: a resource or heap method refused (E_NOTIMPL): Map, Unmap and GetDesc need the resource path (not in this slice)"
              +e-notimpl+))

(defxhle "d3d12_xs.dll" "$xd3r$ResourceGetGPUVirtualAddress" :ret :u64 :args ((this :addr))
  (let ((h (xd3-obj-handle this (xd3r-res-vt))))
    (declare (type u64 h))
    (if (= h 0) 0 (isa.dx12:dx12-resource-gpu-va *xd3-dx12* h))))

(defxhle "d3d12_xs.dll" "$xd3r$HeapGetCPUStart" :ret :u64 :args ((this :addr))
  (let ((h (xd3-obj-handle this (xd3r-heap-vt))))
    (declare (type u64 h))
    (if (= h 0) 0 (isa.dx12:dx12-dheap-cpu-start (logand h 15)))))

(defxhle "d3d12_xs.dll" "$xd3r$HeapGetGPUStart" :ret :u64 :args ((this :addr))
  (let ((h (xd3-obj-handle this (xd3r-heap-vt))))
    (declare (type u64 h))
    (if (= h 0) 0 (isa.dx12:dx12-dheap-gpu-start (logand h 15)))))

;;; ---- CreateDescriptorHeap (device 14): D3D12_DESCRIPTOR_HEAP_DESC: Type, NumDescriptors, Flags, NodeMask ----

(defun xd3r-create-heap (this pdesc riid pp)
  "ID3D12Device::CreateDescriptorHeap: a descriptor heap of the reference state, its object written to PP"
  (declare (type u64 this pdesc riid pp))
  (cond ((or (= pp 0) (= riid 0) (= pdesc 0)) +e-invalidarg+)
        ((= (xd3-slot this) +xd3-max+) (mem-write 64 pp 0 :le) +e-invalidarg+)
        ((not (or (guid-is riid "00000000-0000-0000-C000-000000000046")
                  (guid-is riid "8efb471d-616c-4f49-90f7-127bb763fa51")))
         (mem-write 64 pp 0 :le)
         +e-nointerface+)
        ((> (mem-read 32 pdesc :le) 3)
         (mem-write 64 pp 0 :le)
         +e-invalidarg+)
        ((not (isa.dx12:dx12-dheap-room *xd3-dx12*))
         (mem-write 64 pp 0 :le)
         (xd3-refuse 88 "d3d12_xs: CreateDescriptorHeap refused (E_OUTOFMEMORY): the reference state has 16 descriptor heap slots, a 17th would alias one"
                     +e-outofmemory+))
        (t (let* ((h (isa.dx12:dx12-register-dheap *xd3-dx12* (mem-read 32 pdesc :le)
                                                   (mem-read 32 (+ pdesc 4) :le)
                                                   (mem-read 32 (+ pdesc 8) :le)))
                  (o (xd3-obj-new (xd3r-heap-vt) h)))
             (declare (type u64 h o))
             (if (= o 0)
                 (progn (mem-write 64 pp 0 :le) +e-outofmemory+)
                 (progn (mem-write 64 pp o :le) 0))))))

(defxhle "d3d12_xs.dll" "$xd3r$CreateDescriptorHeap" :ret :u64
  :args ((this :addr) (pdesc :addr) (riid :addr) (pp :addr))
  (xd3r-create-heap this pdesc riid pp))

;;; ---- CreateCommittedResource (device 27) ------------------------------------------------------------
;;; (this, pHeapProperties, HeapFlags, pDesc, InitialResourceState, pOptimizedClearValue, riid, ppv) [DXHEADERS]

(defun xd3r-create-resource (this pheap heapflags pdesc state pclear riid pp)
  "ID3D12Device::CreateCommittedResource: a committed resource of the reference state from the guest's descriptions"
  (declare (type u64 this pheap heapflags pdesc state pclear riid pp))
  (cond ((or (= pp 0) (= riid 0) (= pdesc 0) (= pheap 0)) +e-invalidarg+)
        ((= (xd3-slot this) +xd3-max+) (mem-write 64 pp 0 :le) +e-invalidarg+)
        ((not (or (guid-is riid "00000000-0000-0000-C000-000000000046")
                  (guid-is riid "696442be-a72e-4059-bc79-5b5c98040fad")))
         (mem-write 64 pp 0 :le)
         +e-nointerface+)
        ((/= pclear 0)
         (mem-write 64 pp 0 :le)
         (xd3-refuse 86 "d3d12_xs: CreateCommittedResource with an optimized clear value refused (E_NOTIMPL): the clear path is not described"
                     +e-notimpl+))
        ((not (isa.dx12:dx12-resource-room *xd3-dx12*))
         (mem-write 64 pp 0 :le)
         (xd3-refuse 87 "d3d12_xs: CreateCommittedResource refused (E_OUTOFMEMORY): the reference state has 32 resource slots, a 33rd would alias one"
                     +e-outofmemory+))
        (t (let* ((htype (mem-read 32 pheap :le))
                  (dim (mem-read 32 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_RESOURCE_DESC" "Dimension")) :le))
                  (width (mem-read 64 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_RESOURCE_DESC" "Width")) :le))
                  (height (mem-read 32 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_RESOURCE_DESC" "Height")) :le))
                  (depth (mem-read 16 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_RESOURCE_DESC" "DepthOrArraySize")) :le))
                  (mips (mem-read 16 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_RESOURCE_DESC" "MipLevels")) :le))
                  (fmt (mem-read 32 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_RESOURCE_DESC" "Format")) :le))
                  (flags (mem-read 32 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_RESOURCE_DESC" "Flags")) :le))
                  (samples (mem-read 32 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_RESOURCE_DESC" "SampleDesc")) :le))
                  (h (isa.dx12:dx12-resource-create *xd3-dx12* dim width height depth mips fmt flags state htype
                                                    heapflags samples)))
             (declare (type u64 htype dim width height depth mips fmt flags samples h))
             (if (= h 0)
                 (progn (mem-write 64 pp 0 :le)
                        (xd3-refuse 85 "d3d12_xs: CreateCommittedResource refused (E_NOTIMPL): a texture needs the swizzle mode set (D3D12XboxSetTextureSwizzleMode) and one level, one slice, one sample, in a format the layout holds"
                                    +e-notimpl+))
                 (let ((o (xd3-obj-new (xd3r-res-vt) h)))
                   (declare (type u64 o))
                   (if (= o 0)
                       (progn (mem-write 64 pp 0 :le) +e-outofmemory+)
                       (progn (mem-write 64 pp o :le) 0))))))))

(defxhle "d3d12_xs.dll" "$xd3r$CreateCommittedResource" :ret :u64
  :args ((this :addr) (pheap :addr) (heapflags :u32) (pdesc :addr) (state :u32) (pclear :addr) (riid :addr) (pp :addr))
  (xd3r-create-resource this pheap heapflags pdesc state pclear riid pp))

;;; ---- the views (devices 17 to 21) ------------------------------------------------------------------
;;; The reference convention: the view record holds the resource handle (for a CBV, the buffer's GPU address), and the
;;; description pointer, as the reference wrappers write it.

(defun xd3r-resource-of (obj)
  "the tagged handle of the resource object OBJ, 0 for a null or a non-resource object"
  (declare (type u64 obj))
  (if (= obj 0) 0 (xd3-obj-handle obj (xd3r-res-vt))))

(defun xd3r-view (this kind res aux pdesc dest)
  "a view of KIND at the descriptor handle DEST, from the resource handle RES, AUX and the description PDESC"
  (declare (type u64 this res aux pdesc dest) (type u32 kind))
  (cond ((= (xd3-slot this) +xd3-max+) +e-invalidarg+)
        ((= dest 0) +e-invalidarg+)
        ((= (isa.dx12:dx12-view-put *xd3-dx12* dest kind res aux pdesc) 256)
         (xd3-refuse 92 "d3d12_xs: a view refused (E_OUTOFMEMORY): the reference state has 256 view slots, a 257th would alias one"
                     +e-outofmemory+))
        (t 0)))

(defxhle "d3d12_xs.dll" "$xd3r$CreateConstantBufferView" :ret :u64
  :args ((this :addr) (pdesc :addr) (dest :u64))
  (if (= pdesc 0)
      +e-invalidarg+
      (xd3r-view this 1 (mem-read 64 (+ pdesc (isa.dx12:dx12-offsetof "D3D12_CONSTANT_BUFFER_VIEW_DESC" "BufferLocation")) :le)
                 0 pdesc dest)))

(defxhle "d3d12_xs.dll" "$xd3r$CreateShaderResourceView" :ret :u64
  :args ((this :addr) (pres :addr) (pdesc :addr) (dest :u64))
  (xd3r-view this 2 (xd3r-resource-of pres) 0 pdesc dest))

(defxhle "d3d12_xs.dll" "$xd3r$CreateUnorderedAccessView" :ret :u64
  :args ((this :addr) (pres :addr) (pcounter :addr) (pdesc :addr) (dest :u64))
  (xd3r-view this 3 (xd3r-resource-of pres) (xd3r-resource-of pcounter) pdesc dest))

(defxhle "d3d12_xs.dll" "$xd3r$CreateRenderTargetView" :ret :u64
  :args ((this :addr) (pres :addr) (pdesc :addr) (dest :u64))
  (xd3r-view this 4 (xd3r-resource-of pres) 0 pdesc dest))

(defxhle "d3d12_xs.dll" "$xd3r$CreateDepthStencilView" :ret :u64
  :args ((this :addr) (pres :addr) (pdesc :addr) (dest :u64))
  (xd3r-view this 5 (xd3r-resource-of pres) 0 pdesc dest))

;;; ---- the copies (devices 24 and 23) ------------------------------------------------------------------

(defxhle "d3d12_xs.dll" "$xd3r$CopyDescriptorsSimple" :ret :u64
  :args ((this :addr) (num :u32) (dst :u64) (src :u64) (type :u32))
  (cond ((= (xd3-slot this) +xd3-max+) +e-invalidarg+)
        ((> type 3) +e-invalidarg+)
        (t (isa.dx12:dx12-copy-range *xd3-dx12* dst src num type)
           0)))

(defun xd3r-range-size (p i)
  "the size of range I of the UINT array P (a null array: each range is 1)"
  (declare (type u64 p) (type u32 i))
  (if (= p 0) 1 (mem-read 32 (+ p (* 4 i)) :le)))

(defun xd3r-ranges-match (ndst pdstsz nsrc psrcsz)
  "T when the two range lists pair one to one with equal sizes (a split is needed otherwise)"
  (declare (type u32 ndst nsrc) (type u64 pdstsz psrcsz))
  (and (= ndst nsrc)
       (dotimes (i ndst t)
         (when (/= (xd3r-range-size pdstsz i) (xd3r-range-size psrcsz i))
           (return nil)))))

(defxhle "d3d12_xs.dll" "$xd3r$CopyDescriptors" :ret :u64
  :args ((this :addr) (ndst :u32) (pdst :addr) (pdstsz :addr) (nsrc :u32) (psrc :addr) (psrcsz :addr) (type :u32))
  (cond ((= (xd3-slot this) +xd3-max+) +e-invalidarg+)
        ((or (> type 3) (= pdst 0) (= psrc 0)) +e-invalidarg+)
        ((not (xd3r-ranges-match ndst pdstsz nsrc psrcsz))
         ;; checked before any copy, so a refusal copies nothing
         (xd3-refuse 89 "d3d12_xs: CopyDescriptors refused (E_NOTIMPL): ranges that differ in count or size need a split (not described yet)"
                     +e-notimpl+))
        (t (dotimes (i ndst)
             (isa.dx12:dx12-copy-range *xd3-dx12*
                                       (mem-read 64 (+ pdst (* 8 i)) :le)
                                       (mem-read 64 (+ psrc (* 8 i)) :le)
                                       (xd3r-range-size pdstsz i) type))
           0)))
