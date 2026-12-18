;;;; sem-device.lisp - Direct3D 12 device creation, query & residency semantics.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Covers ID3D12Device through ID3D12Device17: queue/allocator/list/PSO/heap/
;;;; resource/view/fence/query/state-object/cache/library creation, descriptor
;;;; copies, allocation info, copyable footprints, tiling, residency, and
;;;; feature support queries.

(in-package :isa.dx12)

;; ---- internal device helpers ----

(defun dx12-desc-handle-increment (dtype)
  "descriptor handle stride in bytes for D3D12_DESCRIPTOR_HEAP_TYPE"
  (case dtype
    (0 32) ; CBV_SRV_UAV
    (1 16) ; SAMPLER
    (2 8)  ; RTV
    (3 8)  ; DSV
    (otherwise 32)))

(defun dx12-register-resource-from-desc (s arena desc-type p-desc init-state
                                         heap-type heap-flags castable-count pp-out)
  (let* ((dim (if (= p-desc 0) 1
                  (case desc-type
                    (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "Dimension"))
                    (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "Dimension"))
                    (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "Dimension")))))
         (width (if (= p-desc 0) 65536
                    (case desc-type
                      (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "Width"))
                      (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "Width"))
                      (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "Width")))))
         (height (if (= p-desc 0) 1
                     (case desc-type
                       (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "Height"))
                       (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "Height"))
                       (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "Height")))))
         (depth (if (= p-desc 0) 1
                    (case desc-type
                      (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "DepthOrArraySize"))
                      (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "DepthOrArraySize"))
                      (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "DepthOrArraySize")))))
         (mips (if (= p-desc 0) 1
                   (case desc-type
                     (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "MipLevels"))
                     (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "MipLevels"))
                     (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "MipLevels")))))
         (fmt (if (= p-desc 0) 0
                  (case desc-type
                    (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "Format"))
                    (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "Format"))
                    (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "Format")))))
         (flags (if (= p-desc 0) 0
                    (case desc-type
                      (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "Flags"))
                      (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "Flags"))
                      (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "Flags")))))
         (samples (if (= p-desc 0) 1
                      (case desc-type
                        (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "SampleDesc.Count"))
                        (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "SampleDesc.Count"))
                        (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "SampleDesc.Count")))))
         )
    ;; a buffer, or a texture the surface layout serves (dx12-resource-servable-p: the swizzle mode must be set, else
    ;; refused). A refused resource registers nothing and returns E_NOTIMPL.
    (cond ((dx12-resource-servable-p s dim fmt mips depth samples)
           (dx12-store-u64 arena pp-out
                           (dx12-register-resource s dim width height depth mips fmt flags
                                                   init-state heap-type heap-flags castable-count))
           0)
          (t (dx12-store-u64 arena pp-out 0)
             #x80004001))))

(defun dx12-compute-alloc-info (s arena desc-type num-descs p-descs p-info1)
  "the allocation info of NUM-DESCS descriptions: a buffer or a servable texture (dx12-resource-servable-p) gets its
   size from dx12-resource-size; any other is refused (SizeInBytes -1, as D3D12 reports an invalid description)"
  (let ((total 0)
        (bad 0)
        (align 65536))
    (dotimes (i num-descs)
      (let* ((d (case desc-type
                  (0 (dx12-elt "D3D12_RESOURCE_DESC" p-descs i))
                  (1 (dx12-elt "D3D12_RESOURCE_DESC1" p-descs i))
                  (otherwise (dx12-elt "D3D12_RESOURCE_DESC2" p-descs i))))
             (dim (if (= p-descs 0) 1
                      (case desc-type
                        (0 (dx12-read arena "D3D12_RESOURCE_DESC" d "Dimension"))
                        (1 (dx12-read arena "D3D12_RESOURCE_DESC1" d "Dimension"))
                        (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" d "Dimension")))))
             (w (if (= p-descs 0) 65536
                    (case desc-type
                      (0 (dx12-read arena "D3D12_RESOURCE_DESC" d "Width"))
                      (1 (dx12-read arena "D3D12_RESOURCE_DESC1" d "Width"))
                      (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" d "Width")))))
             (h (if (= p-descs 0) 1
                    (case desc-type
                      (0 (dx12-read arena "D3D12_RESOURCE_DESC" d "Height"))
                      (1 (dx12-read arena "D3D12_RESOURCE_DESC1" d "Height"))
                      (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" d "Height")))))
             (dp (if (= p-descs 0) 1
                     (case desc-type
                       (0 (dx12-read arena "D3D12_RESOURCE_DESC" d "DepthOrArraySize"))
                       (1 (dx12-read arena "D3D12_RESOURCE_DESC1" d "DepthOrArraySize"))
                       (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" d "DepthOrArraySize")))))
             (fmt (if (= p-descs 0) 0
                      (case desc-type
                        (0 (dx12-read arena "D3D12_RESOURCE_DESC" d "Format"))
                        (1 (dx12-read arena "D3D12_RESOURCE_DESC1" d "Format"))
                        (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" d "Format")))))
             (mips (if (= p-descs 0) 1
                       (case desc-type
                         (0 (dx12-read arena "D3D12_RESOURCE_DESC" d "MipLevels"))
                         (1 (dx12-read arena "D3D12_RESOURCE_DESC1" d "MipLevels"))
                         (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" d "MipLevels")))))
             (samples (if (= p-descs 0) 1
                          (case desc-type
                            (0 (dx12-read arena "D3D12_RESOURCE_DESC" d "SampleDesc.Count"))
                            (1 (dx12-read arena "D3D12_RESOURCE_DESC1" d "SampleDesc.Count"))
                            (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" d "SampleDesc.Count")))))
             (sz (if (dx12-resource-servable-p s dim fmt mips dp samples)
                     (dx12-resource-size s dim w h dp fmt)
                     #xFFFFFFFFFFFFFFFF)))
        (when (/= p-info1 0)
          (let ((e (dx12-elt "D3D12_RESOURCE_ALLOCATION_INFO1" p-info1 i)))
            (dx12-set arena "D3D12_RESOURCE_ALLOCATION_INFO1" e
                      "Offset" total "Alignment" align "SizeInBytes" sz)))
        (if (= sz #xFFFFFFFFFFFFFFFF) (setq bad 1) (incf total sz))))
    (let ((out (dx12-alloc arena "D3D12_RESOURCE_ALLOCATION_INFO")))
      (dx12-set arena "D3D12_RESOURCE_ALLOCATION_INFO" out
                "SizeInBytes" (if (= bad 0) total #xFFFFFFFFFFFFFFFF) "Alignment" align)
      out)))

(defun dx12-fill-copyable-footprints (arena desc-type p-desc num-subresources base-offset
                                      p-layouts p-num-rows p-row-size p-total-bytes)
  (let* ((w (max 1 (if (= p-desc 0) 1
                       (case desc-type
                         (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "Width"))
                         (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "Width"))
                         (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "Width"))))))
         (h (max 1 (if (= p-desc 0) 1
                       (case desc-type
                         (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "Height"))
                         (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "Height"))
                         (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "Height"))))))
         (fmt (if (= p-desc 0) 0
                  (case desc-type
                    (0 (dx12-read arena "D3D12_RESOURCE_DESC" p-desc "Format"))
                    (1 (dx12-read arena "D3D12_RESOURCE_DESC1" p-desc "Format"))
                    (otherwise (dx12-read arena "D3D12_RESOURCE_DESC2" p-desc "Format")))))
         (row-bytes (* w 4))
         (row-pitch (logand (+ row-bytes 255) (lognot 255)))
         (off base-offset))
    (dotimes (i num-subresources)
      (when (/= p-layouts 0)
        (let ((lay (dx12-elt "D3D12_PLACED_SUBRESOURCE_FOOTPRINT" p-layouts i)))
          (dx12-set arena "D3D12_PLACED_SUBRESOURCE_FOOTPRINT" lay
                    "Offset" off
                    "Footprint.Format" fmt
                    "Footprint.Width" (logand w #xFFFFFFFF)
                    "Footprint.Height" h
                    "Footprint.Depth" 1
                    "Footprint.RowPitch" (logand row-pitch #xFFFFFFFF))))
      (when (/= p-num-rows 0)
        (dx12-store-u32 arena (dx12-elt "uint32_t" p-num-rows i) h))
      (when (/= p-row-size 0)
        (dx12-store-u64 arena (dx12-elt "uint64_t" p-row-size i) row-bytes))
      (incf off (logand (+ (* row-pitch h) 511) (lognot 511))))
    (dx12-store-u64 arena p-total-bytes (- off base-offset))))

;; ---- ID3D12Device ----

(defdx12 ("ID3D12Device" "GetNodeCount") ()
  "return the number of physical GPU nodes managed by the device"
  (:cost :commands)
  (dx12-model-node-count m))

(defdx12 ("ID3D12Device" "CreateCommandQueue") (p-desc riid pp-command-queue)
  "create a Direct3D 12 command queue from P-DESC"
  (:cost :commands)
  (declare (ignore riid))
  (when (/= p-desc 0)
    (dx12-queue-set-desc m (dx12-in "D3D12_COMMAND_QUEUE_DESC" p-desc "Type")
                         (dx12-in "D3D12_COMMAND_QUEUE_DESC" p-desc "Priority")
                         (dx12-in "D3D12_COMMAND_QUEUE_DESC" p-desc "Flags")))
  (dx12-store-u64 arena pp-command-queue (dx12-alloc-handle m #xC0))
  0)

(defdx12 ("ID3D12Device" "CreateCommandAllocator") (type riid pp-command-allocator)
  "create a command allocator for command-list TYPE"
  (:cost :commands)
  (declare (ignore riid))
  (setf (dx12-model-cmdlist-type m) type)
  (dx12-store-u64 arena pp-command-allocator (dx12-alloc-handle m #xCA))
  0)

(defdx12 ("ID3D12Device" "CreateComputePipelineState") (p-desc riid pp-pipeline-state)
  "bake a compute ID3D12PipelineState from P-DESC"
  (:cost :bake)
  (declare (ignore riid))
  (let* ((rs (if (= p-desc 0) 0
                 (dx12-in "D3D12_COMPUTE_PIPELINE_STATE_DESC" p-desc "pRootSignature")))
         (id (dx12-pipe-add m rs)))
    (when (< id 256)
      (setf (aref (dx12-model-pipes m) id) (make-gfx)))
    (dx12-store-u64 arena pp-pipeline-state id)
    0))

(defdx12 ("ID3D12Device" "CreateCommandList")
    (node-mask type p-command-allocator p-initial-state riid pp-command-list)
  "create an open graphics command list of TYPE with optional P-INITIAL-STATE"
  (:cost :commands)
  (declare (ignore node-mask p-command-allocator riid))
  (dx12-cmdlist-open-as m type)
  (when (/= p-initial-state 0)
    (dx12-pipeline-apply m p-initial-state))
  (dx12-store-u64 arena pp-command-list (dx12-alloc-handle m #xC1))
  0)

(defdx12 ("ID3D12Device" "CheckFeatureSupport")
    (feature p-feature-support-data feature-support-data-size)
  "query optional device feature support for FEATURE"
  (:cost :commands)
  (declare (ignore feature p-feature-support-data feature-support-data-size))
  0)

(defdx12 ("ID3D12Device" "CreateDescriptorHeap") (p-descriptor-heap-desc riid ppv-heap)
  "create a descriptor heap from P-DESCRIPTOR-HEAP-DESC"
  (:cost :commands)
  (declare (ignore riid))
  (let* ((dtype (if (= p-descriptor-heap-desc 0) 0
                    (dx12-in "D3D12_DESCRIPTOR_HEAP_DESC" p-descriptor-heap-desc "Type")))
         (num (if (= p-descriptor-heap-desc 0) 1
                  (dx12-in "D3D12_DESCRIPTOR_HEAP_DESC" p-descriptor-heap-desc "NumDescriptors")))
         (flags (if (= p-descriptor-heap-desc 0) 0
                    (dx12-in "D3D12_DESCRIPTOR_HEAP_DESC" p-descriptor-heap-desc "Flags")))
         (h (dx12-register-dheap m dtype num flags)))
    (dx12-store-u64 arena ppv-heap h)
    0))

(defdx12 ("ID3D12Device" "GetDescriptorHandleIncrementSize") (descriptor-heap-type)
  "return descriptor stride in bytes for DESCRIPTOR-HEAP-TYPE"
  (:cost :commands)
  (dx12-desc-handle-increment descriptor-heap-type))

(defdx12 ("ID3D12Device" "CreateConstantBufferView") (p-desc dest-descriptor)
  "write a constant buffer view descriptor into DEST-DESCRIPTOR"
  (:cost :commands)
  (let ((va (if (= p-desc 0) 0
                (dx12-in "D3D12_CONSTANT_BUFFER_VIEW_DESC" p-desc "BufferLocation"))))
    (dx12-view-put m dest-descriptor 1 va 0 p-desc)
    (setf (gethash dest-descriptor (dx12-model-views m)) (list :cbv va p-desc))))

(defdx12 ("ID3D12Device" "CreateShaderResourceView") (p-resource p-desc dest-descriptor)
  "write a shader resource view descriptor for P-RESOURCE into DEST-DESCRIPTOR"
  (:cost :commands)
  (dx12-view-put m dest-descriptor 2 p-resource 0 p-desc)
  (setf (gethash dest-descriptor (dx12-model-views m)) (list :srv p-resource p-desc)))

(defdx12 ("ID3D12Device" "CreateUnorderedAccessView")
    (p-resource p-counter-resource p-desc dest-descriptor)
  "write an unordered access view descriptor for P-RESOURCE into DEST-DESCRIPTOR"
  (:cost :commands)
  (dx12-view-put m dest-descriptor 3 p-resource p-counter-resource p-desc)
  (setf (gethash dest-descriptor (dx12-model-views m))
        (list :uav p-resource p-counter-resource p-desc)))

(defdx12 ("ID3D12Device" "CreateRenderTargetView") (p-resource p-desc dest-descriptor)
  "write a render target view descriptor for P-RESOURCE into DEST-DESCRIPTOR"
  (:cost :commands)
  (dx12-view-put m dest-descriptor 4 p-resource 0 p-desc)
  (setf (gethash dest-descriptor (dx12-model-views m)) (list :rtv p-resource p-desc)))

(defdx12 ("ID3D12Device" "CreateDepthStencilView") (p-resource p-desc dest-descriptor)
  "write a depth-stencil view descriptor for P-RESOURCE into DEST-DESCRIPTOR"
  (:cost :commands)
  (dx12-view-put m dest-descriptor 5 p-resource 0 p-desc)
  (setf (gethash dest-descriptor (dx12-model-views m)) (list :dsv p-resource p-desc)))

(defdx12 ("ID3D12Device" "CopyDescriptors")
    (num-dest-descriptor-ranges p-dest-descriptor-range-starts p-dest-descriptor-range-sizes
     num-src-descriptor-ranges p-src-descriptor-range-starts p-src-descriptor-range-sizes
     descriptor-heaps-type)
  "copy descriptor ranges across descriptor heaps"
  (:cost :commands)
  (declare (ignore p-dest-descriptor-range-starts p-dest-descriptor-range-sizes
                   num-src-descriptor-ranges p-src-descriptor-range-starts
                   p-src-descriptor-range-sizes descriptor-heaps-type))
  (setf (dx12-model-desc-copy-count m)
        (+ (dx12-model-desc-copy-count m) num-dest-descriptor-ranges)))

(defdx12 ("ID3D12Device" "CopyDescriptorsSimple")
    (num-descriptors dest-descriptor-range-start src-descriptor-range-start descriptor-heaps-type)
  "copy a contiguous range of NUM-DESCRIPTORS handles"
  (:cost :commands)
  (let ((stride (dx12-desc-handle-increment descriptor-heaps-type)))
    (dotimes (i num-descriptors)
      (let* ((src (+ src-descriptor-range-start (* i stride)))
             (dst (+ dest-descriptor-range-start (* i stride)))
             (v (gethash src (dx12-model-views m))))
        (dx12-view-copy m dst src)
        (when v
          (setf (gethash dst (dx12-model-views m)) v))))
    (setf (dx12-model-desc-copy-count m)
          (+ (dx12-model-desc-copy-count m) num-descriptors))))

(defdx12 ("ID3D12Device" "GetResourceAllocationInfo")
    (visible-mask num-resource-descs p-resource-descs)
  "compute size and alignment for NUM-RESOURCE-DESCS resources"
  (:cost :commands)
  (declare (ignore visible-mask))
  (dx12-compute-alloc-info m arena 0 num-resource-descs p-resource-descs 0))

(defdx12 ("ID3D12Device" "GetCustomHeapProperties") (node-mask heap-type)
  "return the equivalent custom D3D12_HEAP_PROPERTIES for HEAP-TYPE"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_HEAP_PROPERTIES")))
    (dx12-out "D3D12_HEAP_PROPERTIES" out
              "Type" 4 ; D3D12_HEAP_TYPE_CUSTOM
              "CPUPageProperty" (if (= heap-type 1) 1 2)
              "MemoryPoolPreference" (if (= heap-type 1) 2 1)
              "CreationNodeMask" (max 1 node-mask)
              "VisibleNodeMask" (max 1 node-mask))
    out))

(defdx12 ("ID3D12Device" "CreateCommittedResource")
    (p-heap-properties heap-flags p-desc initial-resource-state
     p-optimized-clear-value riid-resource ppv-resource)
  "create a resource with an implicit committed heap"
  (:cost :commands)
  (declare (ignore p-optimized-clear-value riid-resource))
  (let ((htype (if (= p-heap-properties 0) 1
                   (dx12-in "D3D12_HEAP_PROPERTIES" p-heap-properties "Type"))))
    (dx12-register-resource-from-desc m arena 0 p-desc initial-resource-state
                                      htype heap-flags 0 ppv-resource)))

(defdx12 ("ID3D12Device" "CreateHeap") (p-desc riid ppv-heap)
  "allocate a Direct3D 12 memory heap from P-DESC"
  (:cost :commands)
  (declare (ignore riid))
  (let* ((sz (if (= p-desc 0) 65536 (dx12-in "D3D12_HEAP_DESC" p-desc "SizeInBytes")))
         (htype (if (= p-desc 0) 1 (dx12-in "D3D12_HEAP_DESC" p-desc "Properties.Type")))
         (hflags (if (= p-desc 0) 0 (dx12-in "D3D12_HEAP_DESC" p-desc "Flags")))
         (h (dx12-register-heap m sz htype hflags)))
    (dx12-store-u64 arena ppv-heap h)
    0))

(defdx12 ("ID3D12Device" "CreatePlacedResource")
    (p-heap heap-offset p-desc initial-state p-optimized-clear-value riid ppv-resource)
  "place a resource at HEAP-OFFSET within P-HEAP"
  (:cost :commands)
  (declare (ignore heap-offset p-optimized-clear-value riid))
  (let* ((hslot (dx12-heap-slot p-heap))
         (htype (aref (dx12-model-heap-type m) hslot))
         (hflags (aref (dx12-model-heap-flags m) hslot)))
    (dx12-register-resource-from-desc m arena 0 p-desc initial-state
                                      htype hflags 0 ppv-resource)))

(defdx12 ("ID3D12Device" "CreateReservedResource")
    (p-desc initial-state p-optimized-clear-value riid ppv-resource)
  "create a virtual tiled resource without backing heap memory"
  (:cost :commands)
  (declare (ignore p-optimized-clear-value riid))
  (dx12-register-resource-from-desc m arena 0 p-desc initial-state 1 0 0 ppv-resource))

(defdx12 ("ID3D12Device" "CreateSharedHandle") (p-object p-attributes access name p-handle)
  "export an OS shared handle for P-OBJECT"
  (:cost :commands)
  (declare (ignore p-object p-attributes access name))
  (setf (dx12-model-shared-handle-count m) (1+ (dx12-model-shared-handle-count m)))
  (dx12-store-u64 arena p-handle (dx12-alloc-handle m #x54))
  0)

(defdx12 ("ID3D12Device" "OpenSharedHandle") (nt-handle riid ppv-obj)
  "import a shared object handle into this device"
  (:cost :commands)
  (declare (ignore riid))
  (dx12-store-u64 arena ppv-obj (if (/= nt-handle 0) nt-handle (dx12-alloc-handle m #x54)))
  0)

(defdx12 ("ID3D12Device" "OpenSharedHandleByName") (name access p-nt-handle)
  "open an existing named shared handle"
  (:cost :commands)
  (declare (ignore name access))
  (dx12-store-u64 arena p-nt-handle (dx12-alloc-handle m #x54))
  0)

(defdx12 ("ID3D12Device" "MakeResident") (num-objects pp-objects)
  "make NUM-OBJECTS pageable objects resident in GPU memory"
  (:cost :commands)
  (declare (ignore pp-objects))
  (setf (dx12-model-resident-count m) (+ (dx12-model-resident-count m) num-objects))
  0)

(defdx12 ("ID3D12Device" "Evict") (num-objects pp-objects)
  "evict NUM-OBJECTS pageable objects from GPU memory"
  (:cost :commands)
  (declare (ignore pp-objects))
  (setf (dx12-model-resident-count m) (max 0 (- (dx12-model-resident-count m) num-objects)))
  0)

(defdx12 ("ID3D12Device" "CreateFence") (initial-value flags riid pp-fence)
  "create a GPU/CPU synchronisation fence initialised to INITIAL-VALUE"
  (:cost :commands)
  (declare (ignore riid))
  (let ((h (dx12-register-fence m initial-value flags)))
    (dx12-store-u64 arena pp-fence h)
    0))

(defdx12 ("ID3D12Device" "GetDeviceRemovedReason") ()
  "return the HRESULT reason for device removal (0 = S_OK)"
  (:cost :commands)
  (dx12-model-device-removed-reason m))

(defdx12 ("ID3D12Device" "GetCopyableFootprints")
    (p-resource-desc first-subresource num-subresources base-offset
     p-layouts p-num-rows p-row-size-in-bytes p-total-bytes)
  "compute placed subresource footprints for buffer-to-texture copies"
  (:cost :commands)
  (declare (ignore first-subresource))
  (dx12-fill-copyable-footprints arena 0 p-resource-desc num-subresources base-offset
                                 p-layouts p-num-rows p-row-size-in-bytes p-total-bytes))

(defdx12 ("ID3D12Device" "CreateQueryHeap") (p-desc riid ppv-heap)
  "create a query heap from P-DESC"
  (:cost :commands)
  (declare (ignore p-desc riid))
  (setf (dx12-model-query-heap-count m) (1+ (dx12-model-query-heap-count m)))
  (dx12-store-u64 arena ppv-heap (dx12-alloc-handle m #x09))
  0)

(defdx12 ("ID3D12Device" "SetStablePowerState") (enable)
  "enable or disable stable GPU clock frequencies for profiling"
  (:cost :commands)
  (setf (dx12-model-stable-power-state m) (dx12-bool enable))
  0)

(defdx12 ("ID3D12Device" "CreateCommandSignature")
    (p-desc p-root-signature riid ppv-command-signature)
  "create an indirect draw/dispatch command signature"
  (:cost :commands)
  (declare (ignore p-desc p-root-signature riid))
  (dx12-store-u64 arena ppv-command-signature (dx12-alloc-handle m #xC5))
  0)

(defdx12 ("ID3D12Device" "GetResourceTiling")
    (p-tiled-resource p-num-tiles-for-entire-resource p-packed-mip-desc
     p-standard-tile-shape-for-non-packed-mips p-num-subresource-tilings
     first-subresource-tiling-to-get p-subresource-tilings-for-non-packed-mips)
  "query tile layout parameters for P-TILED-RESOURCE"
  (:cost :commands)
  (declare (ignore first-subresource-tiling-to-get))
  (let* ((slot (dx12-resource-slot p-tiled-resource))
         (sz (dx12-resource-byte-size (aref (dx12-model-resource-dim m) slot)
                                      (aref (dx12-model-resource-width m) slot)
                                      (aref (dx12-model-resource-height m) slot)
                                      (aref (dx12-model-resource-depth m) slot)))
         (ntiles (max 1 (ash sz -16))))
    (dx12-store-u32 arena p-num-tiles-for-entire-resource (logand ntiles #xFFFFFFFF))
    (when (/= p-packed-mip-desc 0)
      (dx12-out "D3D12_PACKED_MIP_INFO" p-packed-mip-desc
                "NumStandardMips" 1 "NumPackedMips" 0
                "NumTilesForPackedMips" 0 "StartTileIndexInOverallResource" 0))
    (when (/= p-standard-tile-shape-for-non-packed-mips 0)
      (dx12-out "D3D12_TILE_SHAPE" p-standard-tile-shape-for-non-packed-mips
                "WidthInTexels" 128 "HeightInTexels" 128 "DepthInTexels" 1))
    (when (/= p-num-subresource-tilings 0)
      (dx12-store-u32 arena p-num-subresource-tilings 1))
    (when (/= p-subresource-tilings-for-non-packed-mips 0)
      (dx12-out "D3D12_SUBRESOURCE_TILING" p-subresource-tilings-for-non-packed-mips
                "WidthInTiles" (logand ntiles #xFFFFFFFF)
                "HeightInTiles" 1 "DepthInTiles" 1
                "StartTileIndexInOverallResource" 0))))

(defdx12 ("ID3D12Device" "GetAdapterLuid") ()
  "return the locally unique identifier (LUID) of the backing adapter"
  (:cost :commands)
  (let ((out (dx12-alloc arena "LUID")))
    (dx12-out "LUID" out
              "LowPart" (dx12-model-adapter-luid-lo m)
              "HighPart" (dx12-model-adapter-luid-hi m))
    out))

;; ---- ID3D12Device1..Device9 ----

(defdx12 ("ID3D12Device1" "CreatePipelineLibrary")
    (p-library-blob blob-length riid pp-pipeline-library)
  "create or deserialise a pipeline state library"
  (:cost :commands)
  (declare (ignore p-library-blob blob-length riid))
  (dx12-store-u64 arena pp-pipeline-library (dx12-alloc-handle m #xB1))
  0)

(defdx12 ("ID3D12Device1" "SetEventOnMultipleFenceCompletion")
    (pp-fences p-fence-values num-fences flags h-event)
  "associate H-EVENT with completion of NUM-FENCES fences"
  (:cost :commands)
  (declare (ignore p-fence-values flags))
  (when (/= pp-fences 0)
    (dotimes (i (min num-fences 32))
      (let ((f (dx12-in "uint64_t" (dx12-elt "uint64_t" pp-fences i))))
        (setf (aref (dx12-model-fence-event m) (dx12-fence-slot f)) h-event))))
  0)

(defdx12 ("ID3D12Device1" "SetResidencyPriority") (num-objects pp-objects p-priorities)
  "set residency eviction priority hints for NUM-OBJECTS"
  (:cost :commands)
  (declare (ignore num-objects pp-objects p-priorities))
  0)

(defdx12 ("ID3D12Device2" "CreatePipelineState") (p-desc riid pp-pipeline-state)
  "bake a pipeline state object from a versioned subobject stream P-DESC"
  (:cost :bake)
  (declare (ignore p-desc riid))
  (let ((id (dx12-model-pipe-count m)))
    (when (< id 256)
      (setf (dx12-model-pipe-count m) (1+ id)
            (aref (dx12-model-pipes m) id) (make-gfx)
            (aref (dx12-model-pipe-root-sigs m) id) 0))
    (dx12-store-u64 arena pp-pipeline-state id)
    0))

(defdx12 ("ID3D12Device3" "OpenExistingHeapFromAddress") (p-address riid ppv-heap)
  "create a heap wrapping an existing system-memory allocation at P-ADDRESS"
  (:cost :commands)
  (declare (ignore p-address riid))
  (let ((h (dx12-register-heap m 65536 4 0)))
    (dx12-store-u64 arena ppv-heap h)
    0))

(defdx12 ("ID3D12Device3" "OpenExistingHeapFromFileMapping") (h-file-mapping riid ppv-heap)
  "create a heap wrapping an existing OS file-mapping handle"
  (:cost :commands)
  (declare (ignore h-file-mapping riid))
  (let ((h (dx12-register-heap m 65536 4 0)))
    (dx12-store-u64 arena ppv-heap h)
    0))

(defdx12 ("ID3D12Device3" "EnqueueMakeResident")
    (flags num-objects pp-objects p-fence-to-signal fence-value-to-signal)
  "asynchronously make NUM-OBJECTS resident and signal P-FENCE-TO-SIGNAL"
  (:cost :commands)
  (declare (ignore flags pp-objects))
  (setf (dx12-model-resident-count m) (+ (dx12-model-resident-count m) num-objects))
  (when (/= p-fence-to-signal 0)
    (setf (aref (dx12-model-fence-value m) (dx12-fence-slot p-fence-to-signal))
          fence-value-to-signal))
  0)

(defdx12 ("ID3D12Device4" "CreateCommandList1") (node-mask type flags riid pp-command-list)
  "create a closed graphics command list without an initial allocator"
  (:cost :commands)
  (declare (ignore node-mask flags riid))
  (setf (dx12-model-cmdlist-type m) type
        (dx12-model-cmdlist-open m) 0)
  (dx12-store-u64 arena pp-command-list (dx12-alloc-handle m #xC1))
  0)

(defdx12 ("ID3D12Device4" "CreateProtectedResourceSession") (p-desc riid pp-session)
  "create a hardware content-protection resource session"
  (:cost :commands)
  (declare (ignore riid))
  (when (/= p-desc 0)
    (setf (dx12-model-protected-session-flags m)
          (dx12-in "D3D12_PROTECTED_RESOURCE_SESSION_DESC" p-desc "Flags")))
  (let ((h (dx12-alloc-handle m #x90)))
    (setf (dx12-model-protected-session m) h
          (dx12-model-protected-session-status m) 0)
    (dx12-store-u64 arena pp-session h)
    0))

(defdx12 ("ID3D12Device4" "CreateCommittedResource1")
    (p-heap-properties heap-flags p-desc initial-resource-state
     p-optimized-clear-value p-protected-session riid-resource ppv-resource)
  "create a committed resource optionally bound to P-PROTECTED-SESSION"
  (:cost :commands)
  (declare (ignore p-optimized-clear-value p-protected-session riid-resource))
  (let ((htype (if (= p-heap-properties 0) 1
                   (dx12-in "D3D12_HEAP_PROPERTIES" p-heap-properties "Type"))))
    (dx12-register-resource-from-desc m arena 0 p-desc initial-resource-state
                                      htype heap-flags 0 ppv-resource)))

(defdx12 ("ID3D12Device4" "CreateHeap1") (p-desc p-protected-session riid ppv-heap)
  "create a memory heap optionally bound to P-PROTECTED-SESSION"
  (:cost :commands)
  (declare (ignore p-protected-session riid))
  (let* ((sz (if (= p-desc 0) 65536 (dx12-in "D3D12_HEAP_DESC" p-desc "SizeInBytes")))
         (htype (if (= p-desc 0) 1 (dx12-in "D3D12_HEAP_DESC" p-desc "Properties.Type")))
         (hflags (if (= p-desc 0) 0 (dx12-in "D3D12_HEAP_DESC" p-desc "Flags")))
         (h (dx12-register-heap m sz htype hflags)))
    (dx12-store-u64 arena ppv-heap h)
    0))

(defdx12 ("ID3D12Device4" "CreateReservedResource1")
    (p-desc initial-state p-optimized-clear-value p-protected-session riid ppv-resource)
  "create a reserved tiled resource optionally bound to P-PROTECTED-SESSION"
  (:cost :commands)
  (declare (ignore p-optimized-clear-value p-protected-session riid))
  (dx12-register-resource-from-desc m arena 0 p-desc initial-state 1 0 0 ppv-resource))

(defdx12 ("ID3D12Device4" "GetResourceAllocationInfo1")
    (visible-mask num-resource-descs p-resource-descs p-resource-allocation-info1)
  "compute total and per-resource allocation info for NUM-RESOURCE-DESCS"
  (:cost :commands)
  (declare (ignore visible-mask))
  (dx12-compute-alloc-info m arena 0 num-resource-descs p-resource-descs p-resource-allocation-info1))

(defdx12 ("ID3D12Device5" "CreateLifetimeTracker") (p-owner riid ppv-tracker)
  "create a lifetime tracker associated with P-OWNER"
  (:cost :commands)
  (declare (ignore p-owner riid))
  (dx12-store-u64 arena ppv-tracker (dx12-alloc-handle m #x17))
  0)

(defdx12 ("ID3D12Device5" "RemoveDevice") ()
  "trigger simulated device removal on the current device"
  (:cost :commands)
  (setf (dx12-model-device-removed-reason m) #x887A0005 ; DXGI_ERROR_DEVICE_REMOVED
        (dx12-model-device-error-code m) 1))

(defdx12 ("ID3D12Device5" "EnumerateMetaCommands") (p-num-meta-commands p-descs)
  "enumerate available driver meta-commands"
  (:cost :commands)
  (declare (ignore p-descs))
  (dx12-store-u32 arena p-num-meta-commands (dx12-model-meta-cmd-count m))
  0)

(defdx12 ("ID3D12Device5" "EnumerateMetaCommandParameters")
    (command-id stage p-total-structure-size-in-bytes p-parameter-count p-parameter-descs)
  "enumerate parameter metadata for meta-command COMMAND-ID at STAGE"
  (:cost :commands)
  (declare (ignore command-id stage p-parameter-descs))
  (dx12-store-u32 arena p-total-structure-size-in-bytes 0)
  (dx12-store-u32 arena p-parameter-count 0)
  0)

(defdx12 ("ID3D12Device5" "CreateMetaCommand")
    (command-id node-mask p-creation-parameters-data creation-parameters-data-size-in-bytes
     riid pp-meta-command)
  "instantiate a driver meta-command object"
  (:cost :commands)
  (declare (ignore command-id node-mask p-creation-parameters-data
                   creation-parameters-data-size-in-bytes riid))
  (setf (dx12-model-meta-cmd-count m) (1+ (dx12-model-meta-cmd-count m)))
  (dx12-store-u64 arena pp-meta-command (dx12-alloc-handle m #x3C))
  0)

(defdx12 ("ID3D12Device5" "CreateStateObject") (p-desc riid pp-state-object)
  "create a raytracing or work-graph ID3D12StateObject from P-DESC"
  (:cost :bake)
  (declare (ignore p-desc riid))
  (let ((h (dx12-alloc-handle m #x50)))
    (setf (dx12-model-state-object-count m) (1+ (dx12-model-state-object-count m)))
    (dx12-store-u64 arena pp-state-object h)
    0))

(defdx12 ("ID3D12Device5" "GetRaytracingAccelerationStructurePrebuildInfo") (p-desc p-info)
  "compute acceleration structure result and scratch buffer size requirements"
  (:cost :commands)
  (let* ((num (if (= p-desc 0) 1
                  (max 1 (dx12-in "D3D12_BUILD_RAYTRACING_ACCELERATION_STRUCTURE_INPUTS"
                                  p-desc "NumDescs"))))
         (res-sz (* num 4096))
         (scr-sz (* num 2048)))
    (when (/= p-info 0)
      (dx12-out "D3D12_RAYTRACING_ACCELERATION_STRUCTURE_PREBUILD_INFO" p-info
                "ResultDataMaxSizeInBytes" res-sz
                "ScratchDataSizeInBytes" scr-sz
                "UpdateScratchDataSizeInBytes" (* num 1024)))))

(defdx12 ("ID3D12Device5" "CheckDriverMatchingIdentifier")
    (serialized-data-type p-identifier-to-check)
  "validate whether serialised acceleration structure data matches this driver"
  (:cost :commands)
  (declare (ignore serialized-data-type p-identifier-to-check))
  0) ; D3D12_DRIVER_MATCHING_IDENTIFIER_COMPATIBLE_WITH_DEVICE

(defdx12 ("ID3D12Device6" "SetBackgroundProcessingMode")
    (mode measurements-action h-event-to-signal-upon-completion pb-further-measurements-desired)
  "configure driver background shader recompilation mode"
  (:cost :commands)
  (declare (ignore measurements-action h-event-to-signal-upon-completion))
  (setf (dx12-model-bg-proc-mode m) mode)
  (dx12-store-u32 arena pb-further-measurements-desired 0)
  0)

(defdx12 ("ID3D12Device7" "AddToStateObject")
    (p-addition p-state-object-to-grow-from riid pp-new-state-object)
  "incrementally grow an existing ID3D12StateObject with P-ADDITION"
  (:cost :bake)
  (declare (ignore p-addition p-state-object-to-grow-from riid))
  (let ((h (dx12-alloc-handle m #x50)))
    (setf (dx12-model-state-object-count m) (1+ (dx12-model-state-object-count m)))
    (dx12-store-u64 arena pp-new-state-object h)
    0))

(defdx12 ("ID3D12Device7" "CreateProtectedResourceSession1") (p-desc riid pp-session)
  "create a protected resource session with an explicit protection type GUID"
  (:cost :commands)
  (declare (ignore p-desc riid))
  (let ((h (dx12-alloc-handle m #x90)))
    (setf (dx12-model-protected-session m) h
          (dx12-model-protected-session-status m) 0)
    (dx12-store-u64 arena pp-session h)
    0))

(defdx12 ("ID3D12Device8" "GetResourceAllocationInfo2")
    (visible-mask num-resource-descs p-resource-descs p-resource-allocation-info1)
  "compute allocation info for D3D12_RESOURCE_DESC1 resources"
  (:cost :commands)
  (declare (ignore visible-mask))
  (dx12-compute-alloc-info m arena 1 num-resource-descs p-resource-descs p-resource-allocation-info1))

(defdx12 ("ID3D12Device8" "CreateCommittedResource2")
    (p-heap-properties heap-flags p-desc initial-resource-state
     p-optimized-clear-value p-protected-session riid-resource ppv-resource)
  "create a committed resource with D3D12_RESOURCE_DESC1 sampler-feedback metadata"
  (:cost :commands)
  (declare (ignore p-optimized-clear-value p-protected-session riid-resource))
  (let ((htype (if (= p-heap-properties 0) 1
                   (dx12-in "D3D12_HEAP_PROPERTIES" p-heap-properties "Type"))))
    (dx12-register-resource-from-desc m arena 1 p-desc initial-resource-state
                                      htype heap-flags 0 ppv-resource)))

(defdx12 ("ID3D12Device8" "CreatePlacedResource1")
    (p-heap heap-offset p-desc initial-state p-optimized-clear-value riid ppv-resource)
  "place a D3D12_RESOURCE_DESC1 resource within P-HEAP"
  (:cost :commands)
  (declare (ignore heap-offset p-optimized-clear-value riid))
  (let* ((hslot (dx12-heap-slot p-heap))
         (htype (aref (dx12-model-heap-type m) hslot))
         (hflags (aref (dx12-model-heap-flags m) hslot)))
    (dx12-register-resource-from-desc m arena 1 p-desc initial-state
                                      htype hflags 0 ppv-resource)))

(defdx12 ("ID3D12Device8" "CreateSamplerFeedbackUnorderedAccessView")
    (p-targeted-resource p-feedback-resource dest-descriptor)
  "write a sampler-feedback UAV descriptor into DEST-DESCRIPTOR"
  (:cost :commands)
  (setf (gethash dest-descriptor (dx12-model-views m))
        (list :feedback-uav p-targeted-resource p-feedback-resource)))

(defdx12 ("ID3D12Device8" "GetCopyableFootprints1")
    (p-resource-desc first-subresource num-subresources base-offset
     p-layouts p-num-rows p-row-size-in-bytes p-total-bytes)
  "compute copyable footprints for a D3D12_RESOURCE_DESC1 resource"
  (:cost :commands)
  (declare (ignore first-subresource))
  (dx12-fill-copyable-footprints arena 1 p-resource-desc num-subresources base-offset
                                 p-layouts p-num-rows p-row-size-in-bytes p-total-bytes))

(defdx12 ("ID3D12Device9" "CreateShaderCacheSession") (p-desc riid ppv-session)
  "open or create a shader cache session"
  (:cost :commands)
  (declare (ignore riid))
  (when (/= p-desc 0)
    (setf (dx12-model-cache-mode m)
          (dx12-in "D3D12_SHADER_CACHE_SESSION_DESC" p-desc "Mode")))
  (dx12-store-u64 arena ppv-session (dx12-alloc-handle m #x5C))
  0)

(defdx12 ("ID3D12Device9" "ShaderCacheControl") (kinds control)
  "enable, disable, or clear shader caches selected by KINDS"
  (:cost :commands)
  (declare (ignore kinds))
  (when (= control 3) ; D3D12_SHADER_CACHE_CONTROL_FLAG_CLEAR
    (setf (dx12-model-cache-entry-count m) 0
          (dx12-model-cache-size-bytes m) 0))
  0)

(defdx12 ("ID3D12Device9" "CreateCommandQueue1") (p-desc creator-id riid pp-command-queue)
  "create a command queue annotated with CREATOR-ID"
  (:cost :commands)
  (declare (ignore creator-id riid))
  (when (/= p-desc 0)
    (dx12-queue-set-desc m (dx12-in "D3D12_COMMAND_QUEUE_DESC" p-desc "Type")
                         (dx12-in "D3D12_COMMAND_QUEUE_DESC" p-desc "Priority")
                         (dx12-in "D3D12_COMMAND_QUEUE_DESC" p-desc "Flags")))
  (dx12-store-u64 arena pp-command-queue (dx12-alloc-handle m #xC0))
  0)

;; ---- ID3D12Device10..Device17 ----

(defdx12 ("ID3D12Device10" "CreateCommittedResource3")
    (p-heap-properties heap-flags p-desc initial-layout p-optimized-clear-value
     p-protected-session num-castable-formats p-castable-formats riid-resource ppv-resource)
  "create a committed resource with enhanced-barrier INITIAL-LAYOUT and castable formats"
  (:cost :commands)
  (declare (ignore p-optimized-clear-value p-protected-session p-castable-formats riid-resource))
  (let ((htype (if (= p-heap-properties 0) 1
                   (dx12-in "D3D12_HEAP_PROPERTIES" p-heap-properties "Type"))))
    (dx12-register-resource-from-desc m arena 1 p-desc initial-layout
                                      htype heap-flags num-castable-formats ppv-resource)))

(defdx12 ("ID3D12Device10" "CreatePlacedResource2")
    (p-heap heap-offset p-desc initial-layout p-optimized-clear-value
     num-castable-formats p-castable-formats riid ppv-resource)
  "place a resource with enhanced-barrier INITIAL-LAYOUT and castable formats"
  (:cost :commands)
  (declare (ignore heap-offset p-optimized-clear-value p-castable-formats riid))
  (let* ((hslot (dx12-heap-slot p-heap))
         (htype (aref (dx12-model-heap-type m) hslot))
         (hflags (aref (dx12-model-heap-flags m) hslot)))
    (dx12-register-resource-from-desc m arena 1 p-desc initial-layout
                                      htype hflags num-castable-formats ppv-resource)))

(defdx12 ("ID3D12Device10" "CreateReservedResource2")
    (p-desc initial-layout p-optimized-clear-value p-protected-session
     num-castable-formats p-castable-formats riid ppv-resource)
  "create a reserved resource with enhanced-barrier INITIAL-LAYOUT and castable formats"
  (:cost :commands)
  (declare (ignore p-optimized-clear-value p-protected-session p-castable-formats riid))
  (dx12-register-resource-from-desc m arena 0 p-desc initial-layout
                                    1 0 num-castable-formats ppv-resource))

(defdx12 ("ID3D12Device11" "CreateSampler2") (p-desc dest-descriptor)
  "write a D3D12_SAMPLER_DESC2 sampler descriptor into DEST-DESCRIPTOR"
  (:cost :commands)
  (setf (gethash dest-descriptor (dx12-model-views m)) (list :sampler2 p-desc)))

(defdx12 ("ID3D12Device12" "GetResourceAllocationInfo3")
    (visible-mask num-resource-descs p-resource-descs p-num-castable-formats
     pp-castable-formats p-resource-allocation-info1)
  "compute allocation info for D3D12_RESOURCE_DESC1 resources with castable format lists"
  (:cost :commands)
  (declare (ignore visible-mask p-num-castable-formats pp-castable-formats))
  (dx12-compute-alloc-info m arena 1 num-resource-descs p-resource-descs p-resource-allocation-info1))

(defdx12 ("ID3D12Device13" "OpenExistingHeapFromAddress1") (p-address size riid ppv-heap)
  "create a sized heap wrapping an existing system-memory allocation"
  (:cost :commands)
  (declare (ignore p-address riid))
  (let ((h (dx12-register-heap m (max 65536 size) 4 0)))
    (dx12-store-u64 arena ppv-heap h)
    0))

(defdx12 ("ID3D12Device14" "CreateRootSignatureFromSubobjectInLibrary")
    (node-mask p-library-blob blob-length-in-bytes subobject-name riid ppv-root-signature)
  "create a root signature from a named DXIL library subobject"
  (:cost :bake)
  (declare (ignore node-mask p-library-blob blob-length-in-bytes subobject-name riid))
  (let ((id (dx12-model-root-sig-count m)))
    (when (< id 64)
      (setf (dx12-model-root-sig-count m) (1+ id)
            (aref (dx12-model-root-sigs m) id) (list :library-subobject)))
    (dx12-store-u64 arena ppv-root-signature id)
    0))

(defdx12 ("ID3D12Device15" "RegisterTrimNotificationCallback") (p-data)
  "register a memory-trim notification callback and return its cookie"
  (:cost :commands)
  (declare (ignore p-data))
  (setf (dx12-model-trim-cookie-count m) (1+ (dx12-model-trim-cookie-count m)))
  0)

(defdx12 ("ID3D12Device15" "UnregisterTrimNotificationCallback") (callback-cookie)
  "unregister a previously registered memory-trim notification callback"
  (:cost :commands)
  (declare (ignore callback-cookie))
  (when (> (dx12-model-trim-cookie-count m) 0)
    (setf (dx12-model-trim-cookie-count m) (1- (dx12-model-trim-cookie-count m))))
  0)

(defdx12 ("ID3D12Device15" "TryCreateShaderResourceView") (p-resource p-desc dest-descriptor)
  "create an SRV descriptor and return an HRESULT status"
  (:cost :commands)
  (setf (gethash dest-descriptor (dx12-model-views m)) (list :srv p-resource p-desc))
  0)

(defdx12 ("ID3D12Device15" "TryCreateUnorderedAccessView")
    (p-resource p-counter-resource p-desc dest-descriptor)
  "create a UAV descriptor and return an HRESULT status"
  (:cost :commands)
  (setf (gethash dest-descriptor (dx12-model-views m))
        (list :uav p-resource p-counter-resource p-desc))
  0)

(defdx12 ("ID3D12Device15" "TryCreateConstantBufferView") (p-desc dest-descriptor)
  "create a CBV descriptor and return an HRESULT status"
  (:cost :commands)
  (let ((va (if (= p-desc 0) 0
                (dx12-in "D3D12_CONSTANT_BUFFER_VIEW_DESC" p-desc "BufferLocation"))))
    (setf (gethash dest-descriptor (dx12-model-views m)) (list :cbv va p-desc)))
  0)

(defdx12 ("ID3D12Device15" "TryCreateSampler2") (p-desc dest-descriptor)
  "create a D3D12_SAMPLER_DESC2 sampler descriptor and return an HRESULT status"
  (:cost :commands)
  (setf (gethash dest-descriptor (dx12-model-views m)) (list :sampler2 p-desc))
  0)

(defdx12 ("ID3D12Device15" "TryCreateRenderTargetView") (p-resource p-desc dest-descriptor)
  "create an RTV descriptor and return an HRESULT status"
  (:cost :commands)
  (setf (gethash dest-descriptor (dx12-model-views m)) (list :rtv p-resource p-desc))
  0)

(defdx12 ("ID3D12Device15" "TryCreateDepthStencilView") (p-resource p-desc dest-descriptor)
  "create a DSV descriptor and return an HRESULT status"
  (:cost :commands)
  (setf (gethash dest-descriptor (dx12-model-views m)) (list :dsv p-resource p-desc))
  0)

(defdx12 ("ID3D12Device15" "TryCreateSamplerFeedbackUnorderedAccessView")
    (p-targeted-resource p-feedback-resource dest-descriptor)
  "create a sampler-feedback UAV descriptor and return an HRESULT status"
  (:cost :commands)
  (setf (gethash dest-descriptor (dx12-model-views m))
        (list :feedback-uav p-targeted-resource p-feedback-resource))
  0)

(defdx12 ("ID3D12Device15" "CreateQueryHeap1") (p-desc flags riid ppv-heap)
  "create a query heap with explicit D3D12_QUERY_HEAP_FLAGS"
  (:cost :commands)
  (declare (ignore p-desc flags riid))
  (setf (dx12-model-query-heap-count m) (1+ (dx12-model-query-heap-count m)))
  (dx12-store-u64 arena ppv-heap (dx12-alloc-handle m #x09))
  0)

(defdx12 ("ID3D12Device15" "ResolveQueryData")
    (p-query-heap type start-index num-queries p-resolved-query-data)
  "resolve completed query data directly into CPU-accessible P-RESOLVED-QUERY-DATA"
  (:cost :commands)
  (declare (ignore p-query-heap type))
  (when (/= p-resolved-query-data 0)
    (dotimes (i num-queries)
      (dx12-store-u64 arena
                      (dx12-elt "uint64_t" p-resolved-query-data i)
                      (aref (dx12-model-query-values m) (logand (+ start-index i) 63)))))
  (setf (dx12-model-query-resolved-count m)
        (+ (dx12-model-query-resolved-count m) num-queries))
  0)

(defdx12 ("ID3D12Device16" "GetTextureLayoutCount") (p-filter p-num-guids)
  "query the number of opaque texture layout GUIDs matching P-FILTER"
  (:cost :commands)
  (declare (ignore p-filter))
  (dx12-store-u32 arena p-num-guids 0)
  0)

(defdx12 ("ID3D12Device16" "GetTextureLayouts") (p-filter num-guids p-guids)
  "enumerate opaque texture layout GUIDs matching P-FILTER"
  (:cost :commands)
  (declare (ignore p-filter num-guids p-guids))
  0)

(defdx12 ("ID3D12Device16" "CreateCommittedResource4")
    (p-heap-properties heap-flags p-resource-desc initial-layout p-optimized-clear-value
     p-protected-session num-castable-formats p-castable-formats riid-resource ppv-resource)
  "create a committed resource with D3D12_RESOURCE_DESC2 opaque layout GUID"
  (:cost :commands)
  (declare (ignore p-optimized-clear-value p-protected-session p-castable-formats riid-resource))
  (let ((htype (if (= p-heap-properties 0) 1
                   (dx12-in "D3D12_HEAP_PROPERTIES" p-heap-properties "Type"))))
    (dx12-register-resource-from-desc m arena 2 p-resource-desc initial-layout
                                      htype heap-flags num-castable-formats ppv-resource)))

(defdx12 ("ID3D12Device16" "CreatePlacedResource3")
    (p-heap heap-offset p-resource-desc initial-layout p-optimized-clear-value
     num-castable-formats p-castable-formats riid ppv-resource)
  "place a D3D12_RESOURCE_DESC2 resource within P-HEAP"
  (:cost :commands)
  (declare (ignore heap-offset p-optimized-clear-value p-castable-formats riid))
  (let* ((hslot (dx12-heap-slot p-heap))
         (htype (aref (dx12-model-heap-type m) hslot))
         (hflags (aref (dx12-model-heap-flags m) hslot)))
    (dx12-register-resource-from-desc m arena 2 p-resource-desc initial-layout
                                      htype hflags num-castable-formats ppv-resource)))

(defdx12 ("ID3D12Device16" "GetResourceAllocationInfo4")
    (visible-mask num-resource-descs p-resource-descs p-num-castable-formats
     pp-castable-formats p-resource-allocation-info1)
  "compute allocation info for D3D12_RESOURCE_DESC2 resources"
  (:cost :commands)
  (declare (ignore visible-mask p-num-castable-formats pp-castable-formats))
  (dx12-compute-alloc-info m arena 2 num-resource-descs p-resource-descs p-resource-allocation-info1))

(defdx12 ("ID3D12Device16" "GetCopyableFootprints2")
    (p-resource-desc first-subresource num-subresources base-offset
     p-layouts p-num-rows p-row-size-in-bytes p-total-bytes)
  "compute copyable footprints for a D3D12_RESOURCE_DESC2 resource"
  (:cost :commands)
  (declare (ignore first-subresource))
  (dx12-fill-copyable-footprints arena 2 p-resource-desc num-subresources base-offset
                                 p-layouts p-num-rows p-row-size-in-bytes p-total-bytes))

(defdx12 ("ID3D12Device16" "GetRowMajorTextureLayoutInfo")
    (p-resource-desc first-subresource num-subresources p-layout-info)
  "compute linear row-major subresource layout offsets and pitches"
  (:cost :commands)
  (declare (ignore first-subresource))
  (let* ((w (max 1 (if (= p-resource-desc 0) 1
                       (dx12-in "D3D12_RESOURCE_DESC2" p-resource-desc "Width"))))
         (h (max 1 (if (= p-resource-desc 0) 1
                       (dx12-in "D3D12_RESOURCE_DESC2" p-resource-desc "Height"))))
         (pitch (logand (+ (* w 4) 255) (lognot 255)))
         (sz (* pitch h)))
    (when (/= p-layout-info 0)
      (dotimes (i num-subresources)
        (let ((info (dx12-elt "D3D12_ROW_MAJOR_TEXTURE_LAYOUT_INFO" p-layout-info i)))
          (dx12-out "D3D12_ROW_MAJOR_TEXTURE_LAYOUT_INFO" info
                    "Offset" (* i sz)
                    "RowPitch" (logand pitch #xFFFFFFFF)
                    "HeightInRows" h
                    "SizeInBytes" sz)))))
  0)

(defdx12 ("ID3D12Device16" "CreateShaderCacheSession1") (p-desc riid ppv-session)
  "create an extended shader cache session from D3D12_SHADER_CACHE_SESSION_DESC1"
  (:cost :commands)
  (declare (ignore riid))
  (when (/= p-desc 0)
    (setf (dx12-model-cache-mode m)
          (dx12-in "D3D12_SHADER_CACHE_SESSION_DESC1" p-desc "Mode")))
  (dx12-store-u64 arena ppv-session (dx12-alloc-handle m #x5C))
  0)

(defdx12 ("ID3D12Device16" "DeleteShaderCache") (p-desc)
  "delete a shader cache store identified by P-DESC"
  (:cost :commands)
  (declare (ignore p-desc))
  (setf (dx12-model-cache-entry-count m) 0
        (dx12-model-cache-size-bytes m) 0)
  0)

(defdx12 ("ID3D12Device16" "CheckFeatureSupport1")
    (feature p-feature-support-data feature-support-data-size sdk-version)
  "query versioned device feature support for SDK-VERSION"
  (:cost :commands)
  (declare (ignore feature p-feature-support-data feature-support-data-size))
  (setf (dx12-model-sdk-version m) sdk-version)
  0)

(defdx12 ("ID3D12Device17" "GetLinearAlgebraMatrixConversionDestinationInfo") (p-desc)
  "populate destination stride and size in P-DESC for cooperative matrix conversion"
  (:cost :commands)
  (when (/= p-desc 0)
    (let* ((rows (max 1 (dx12-in "D3D12_LINEAR_ALGEBRA_MATRIX_CONVERSION_DEST_INFO" p-desc "NumRows")))
           (cols (max 1 (dx12-in "D3D12_LINEAR_ALGEBRA_MATRIX_CONVERSION_DEST_INFO" p-desc "NumColumns")))
           (stride (* cols 4)))
      (dx12-out "D3D12_LINEAR_ALGEBRA_MATRIX_CONVERSION_DEST_INFO" p-desc
                "DestStride" stride
                "DestSize" (* rows stride)))))

(defdx12 ("ID3D12Device17" "SetDefaultPrecompiledShaderCacheSession") (p-session flags)
  "bind P-SESSION as the device's default precompiled shader cache"
  (:cost :commands)
  (declare (ignore flags))
  (setf (dx12-model-default-cache-session m) p-session)
  0)
