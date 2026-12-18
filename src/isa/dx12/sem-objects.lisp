;;;; sem-objects.lisp - Direct3D 12 queue, fence, resource, heap, cache & tool semantics.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Covers all non-device, non-command-list Direct3D 12 COM interfaces:
;;;; command queues, fences, resources, heaps, descriptor heaps, pipelines,
;;;; pipeline libraries, root signature deserialisers, object metadata, blobs,
;;;; destruction notifications, protected sessions, lifetime tracking,
;;;; meta-commands, state-object & work-graph properties, shader caches,
;;;; state-object databases, device configuration/factory/SDK, DRED, dump
;;;; files, diagnostics, tools, swapchain assistant, virtualisation, and
;;;; runtime validation controls.

(in-package :isa.dx12)

;; ---- ID3D12CommandQueue & ID3D12CommandQueue1 ----

(defdx12 ("ID3D12CommandQueue" "UpdateTileMappings")
    (p-resource num-resource-regions p-resource-region-start-coordinates
     p-resource-region-sizes p-heap num-ranges p-range-flags
     p-heap-range-start-offsets p-range-tile-counts flags)
  "update virtual tile-to-heap page mappings on a reserved resource"
  (:cost :commands)
  (declare (ignore p-resource p-resource-region-start-coordinates p-resource-region-sizes
                   p-heap p-range-flags p-heap-range-start-offsets p-range-tile-counts flags))
  (setf (dx12-model-tile-update-count m)
        (+ (dx12-model-tile-update-count m) (max 1 num-resource-regions num-ranges))))

(defdx12 ("ID3D12CommandQueue" "CopyTileMappings")
    (p-dst-resource p-dst-region-start-coordinate p-src-resource
     p-src-region-start-coordinate p-region-size flags)
  "copy virtual tile mappings from P-SRC-RESOURCE to P-DST-RESOURCE"
  (:cost :commands)
  (declare (ignore p-dst-resource p-dst-region-start-coordinate p-src-resource
                   p-src-region-start-coordinate p-region-size flags))
  (setf (dx12-model-tile-update-count m) (1+ (dx12-model-tile-update-count m))))

(defdx12 ("ID3D12CommandQueue" "ExecuteCommandLists") (num-command-lists pp-command-lists)
  "submit NUM-COMMAND-LISTS recorded command lists to the GPU queue"
  (:cost :commands)
  (declare (ignore pp-command-lists))
  (dx12-queue-execute m num-command-lists))

(defdx12 ("ID3D12CommandQueue" "SetMarker") (metadata p-data size)
  "insert an instant debug marker into the command queue"
  (:cost :commands)
  (declare (ignore metadata p-data size))
  (setf (dx12-model-marker-count m) (1+ (dx12-model-marker-count m))))

(defdx12 ("ID3D12CommandQueue" "BeginEvent") (metadata p-data size)
  "push a scoped debug event region onto the command queue"
  (:cost :commands)
  (declare (ignore metadata p-data size))
  (setf (dx12-model-event-depth m) (1+ (dx12-model-event-depth m))))

(defdx12 ("ID3D12CommandQueue" "EndEvent") ()
  "pop the innermost debug event region on the command queue"
  (:cost :commands)
  (when (> (dx12-model-event-depth m) 0)
    (setf (dx12-model-event-depth m) (1- (dx12-model-event-depth m)))))

(defdx12 ("ID3D12CommandQueue" "Signal") (p-fence value)
  "update P-FENCE to VALUE from the GPU command queue"
  (:cost :commands)
  (dx12-queue-signal m (dx12-fence-slot p-fence) value))

(defdx12 ("ID3D12CommandQueue" "Wait") (p-fence value)
  "stall the GPU command queue until P-FENCE reaches VALUE"
  (:cost :commands)
  (dx12-queue-wait m (dx12-fence-slot p-fence) value))

(defdx12 ("ID3D12CommandQueue" "GetTimestampFrequency") (p-frequency)
  "write the GPU timestamp counter tick rate in Hz to P-FREQUENCY"
  (:cost :commands)
  (dx12-store-u64 arena p-frequency (dx12-model-timestamp-frequency m))
  0)

(defdx12 ("ID3D12CommandQueue" "GetClockCalibration") (p-gpu-timestamp p-cpu-timestamp)
  "sample correlated GPU and CPU timestamps"
  (:cost :commands)
  (setf (dx12-model-gpu-timestamp m) (+ (dx12-model-gpu-timestamp m) 100)
        (dx12-model-cpu-timestamp m) (+ (dx12-model-cpu-timestamp m) 100))
  (dx12-store-u64 arena p-gpu-timestamp (dx12-model-gpu-timestamp m))
  (dx12-store-u64 arena p-cpu-timestamp (dx12-model-cpu-timestamp m))
  0)

(defdx12 ("ID3D12CommandQueue" "GetDesc") ()
  "return the D3D12_COMMAND_QUEUE_DESC of the active command queue"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_COMMAND_QUEUE_DESC")))
    (dx12-out "D3D12_COMMAND_QUEUE_DESC" out
              "Type" (dx12-model-queue-type m)
              "Priority" (dx12-model-queue-priority m)
              "Flags" (dx12-model-queue-flags m)
              "NodeMask" 1)
    out))

(defdx12 ("ID3D12CommandQueue1" "SetProcessPriority") (priority)
  "set intra-process scheduling PRIORITY for the command queue"
  (:cost :commands)
  (setf (dx12-model-queue-process-priority m) priority)
  0)

(defdx12 ("ID3D12CommandQueue1" "GetProcessPriority") (p-out-value)
  "query intra-process scheduling priority of the command queue"
  (:cost :commands)
  (dx12-store-u32 arena p-out-value (dx12-model-queue-process-priority m))
  0)

(defdx12 ("ID3D12CommandQueue1" "SetGlobalPriority") (priority)
  "set system-wide scheduling PRIORITY for the command queue"
  (:cost :commands)
  (setf (dx12-model-queue-global-priority m) priority)
  0)

(defdx12 ("ID3D12CommandQueue1" "GetGlobalPriority") (p-out-value)
  "query system-wide scheduling priority of the command queue"
  (:cost :commands)
  (dx12-store-u32 arena p-out-value (dx12-model-queue-global-priority m))
  0)

;; ---- ID3D12Fence & ID3D12Fence1 ----

(defdx12 ("ID3D12Fence" "GetCompletedValue") ()
  "return the current completed value of the active fence"
  (:cost :commands)
  (dx12-fence-completed m (dx12-model-active-fence m)))

(defdx12 ("ID3D12Fence" "SetEventOnCompletion") (value h-event)
  "register OS event handle H-EVENT to trigger when the fence reaches VALUE"
  (:cost :commands)
  (declare (ignore value))
  (dx12-fence-set-event m (dx12-model-active-fence m) h-event))

(defdx12 ("ID3D12Fence" "Signal") (value)
  "set the active fence to VALUE from the CPU"
  (:cost :commands)
  (dx12-fence-set-value m (dx12-model-active-fence m) value))

(defdx12 ("ID3D12Fence1" "GetCreationFlags") ()
  "return D3D12_FENCE_FLAGS used to create the active fence"
  (:cost :commands)
  (aref (dx12-model-fence-flags m) (dx12-model-active-fence m)))

;; ---- ID3D12Resource..3 & ID3D12ResourceOpaqueTextureLayout ----

(defdx12 ("ID3D12Resource" "Map") (subresource p-read-range pp-data)
  "map SUBRESOURCE for CPU access and write its virtual address to PP-DATA"
  (:cost :commands)
  (declare (ignore subresource p-read-range))
  (let ((slot (dx12-model-active-resource m)))
    (setf (aref (dx12-model-resource-mapped m) slot) 1)
    (dx12-store-u64 arena pp-data (aref (dx12-model-resource-va m) slot)))
  0)

(defdx12 ("ID3D12Resource" "Unmap") (subresource p-written-range)
  "unmap CPU access to SUBRESOURCE and flush optional P-WRITTEN-RANGE"
  (:cost :commands)
  (declare (ignore subresource p-written-range))
  (setf (aref (dx12-model-resource-mapped m) (dx12-model-active-resource m)) 0))

(defdx12 ("ID3D12Resource" "GetDesc") ()
  "return D3D12_RESOURCE_DESC of the active resource"
  (:cost :commands)
  (let ((slot (dx12-model-active-resource m))
        (out (dx12-alloc arena "D3D12_RESOURCE_DESC")))
    (dx12-out "D3D12_RESOURCE_DESC" out
              "Dimension" (aref (dx12-model-resource-dim m) slot)
              "Alignment" 65536
              "Width" (aref (dx12-model-resource-width m) slot)
              "Height" (aref (dx12-model-resource-height m) slot)
              "DepthOrArraySize" (logand (aref (dx12-model-resource-depth m) slot) #xFFFF)
              "MipLevels" (logand (aref (dx12-model-resource-mips m) slot) #xFFFF)
              "Format" (aref (dx12-model-resource-format m) slot)
              "Flags" (aref (dx12-model-resource-flags m) slot))
    out))

(defdx12 ("ID3D12Resource" "GetGPUVirtualAddress") ()
  "return the GPU virtual address of the active buffer resource"
  (:cost :commands)
  (aref (dx12-model-resource-va m) (dx12-model-active-resource m)))

(defdx12 ("ID3D12Resource" "WriteToSubresource")
    (dst-subresource p-dst-box p-src-data src-row-pitch src-depth-pitch)
  "upload CPU memory directly into a swizzled resource subresource"
  (:cost :commands)
  (declare (ignore dst-subresource p-dst-box p-src-data src-row-pitch src-depth-pitch))
  (setf (dx12-model-copy-count m) (1+ (dx12-model-copy-count m)))
  0)

(defdx12 ("ID3D12Resource" "ReadFromSubresource")
    (p-dst-data dst-row-pitch dst-depth-pitch src-subresource p-src-box)
  "read a swizzled resource subresource back into CPU memory"
  (:cost :commands)
  (declare (ignore p-dst-data dst-row-pitch dst-depth-pitch src-subresource p-src-box))
  (setf (dx12-model-copy-count m) (1+ (dx12-model-copy-count m)))
  0)

(defdx12 ("ID3D12Resource" "GetHeapProperties") (p-heap-properties p-heap-flags)
  "retrieve heap properties and flags for the active resource"
  (:cost :commands)
  (let ((slot (dx12-model-active-resource m)))
    (when (/= p-heap-properties 0)
      (dx12-out "D3D12_HEAP_PROPERTIES" p-heap-properties
                "Type" (aref (dx12-model-resource-heap-type m) slot)
                "CPUPageProperty" 0
                "MemoryPoolPreference" 0
                "CreationNodeMask" 1
                "VisibleNodeMask" 1))
    (dx12-store-u32 arena p-heap-flags (aref (dx12-model-resource-heap-flags m) slot)))
  0)

(defdx12 ("ID3D12Resource1" "GetProtectedResourceSession") (riid pp-protected-session)
  "retrieve the protected resource session attached to the active resource"
  (:cost :commands)
  (declare (ignore riid))
  (dx12-store-u64 arena pp-protected-session (dx12-model-protected-session m))
  0)

(defdx12 ("ID3D12Resource2" "GetDesc1") ()
  "return D3D12_RESOURCE_DESC1 of the active resource"
  (:cost :commands)
  (let ((slot (dx12-model-active-resource m))
        (out (dx12-alloc arena "D3D12_RESOURCE_DESC1")))
    (dx12-out "D3D12_RESOURCE_DESC1" out
              "Dimension" (aref (dx12-model-resource-dim m) slot)
              "Alignment" 65536
              "Width" (aref (dx12-model-resource-width m) slot)
              "Height" (aref (dx12-model-resource-height m) slot)
              "DepthOrArraySize" (logand (aref (dx12-model-resource-depth m) slot) #xFFFF)
              "MipLevels" (logand (aref (dx12-model-resource-mips m) slot) #xFFFF)
              "Format" (aref (dx12-model-resource-format m) slot)
              "Flags" (aref (dx12-model-resource-flags m) slot))
    out))

(defdx12 ("ID3D12Resource3" "GetDesc2") ()
  "return D3D12_RESOURCE_DESC2 of the active resource"
  (:cost :commands)
  (let ((slot (dx12-model-active-resource m))
        (out (dx12-alloc arena "D3D12_RESOURCE_DESC2")))
    (dx12-out "D3D12_RESOURCE_DESC2" out
              "Dimension" (aref (dx12-model-resource-dim m) slot)
              "Alignment" 65536
              "Width" (aref (dx12-model-resource-width m) slot)
              "Height" (aref (dx12-model-resource-height m) slot)
              "DepthOrArraySize" (logand (aref (dx12-model-resource-depth m) slot) #xFFFF)
              "MipLevels" (logand (aref (dx12-model-resource-mips m) slot) #xFFFF)
              "Format" (aref (dx12-model-resource-format m) slot)
              "Flags" (aref (dx12-model-resource-flags m) slot))
    out))

(defdx12 ("ID3D12Resource3" "GetCastableFormatsCount") ()
  "return the count of castable DXGI formats on the active resource"
  (:cost :commands)
  (aref (dx12-model-resource-castable-count m) (dx12-model-active-resource m)))

(defdx12 ("ID3D12Resource3" "GetCastableFormats") (p-castable-formats)
  "write the castable DXGI format list of the active resource"
  (:cost :commands)
  (let* ((slot (dx12-model-active-resource m))
         (n (aref (dx12-model-resource-castable-count m) slot))
         (fmt (aref (dx12-model-resource-format m) slot)))
    (when (/= p-castable-formats 0)
      (dotimes (i n)
        (dx12-store-u32 arena (dx12-elt "uint32_t" p-castable-formats i) fmt))))
  0)

(defdx12 ("ID3D12ResourceOpaqueTextureLayout" "GetOpaqueTextureRowMajorLayoutInfo")
    (first-subresource num-subresources p-layout-info)
  "query row-major layout properties of an opaque-layout texture"
  (:cost :commands)
  (declare (ignore first-subresource))
  (let* ((slot (dx12-model-active-resource m))
         (w (max 1 (logand (aref (dx12-model-resource-width m) slot) #xFFFFFFFF)))
         (h (max 1 (aref (dx12-model-resource-height m) slot)))
         (pitch (logand (+ (* w 4) 255) (lognot 255))))
    (when (/= p-layout-info 0)
      (dotimes (i num-subresources)
        (let ((info (dx12-elt "D3D12_OPAQUE_TEXTURE_ROW_MAJOR_LAYOUT_INFO" p-layout-info i)))
          (dx12-out "D3D12_OPAQUE_TEXTURE_ROW_MAJOR_LAYOUT_INFO" info
                    "IsRowMajor" 1
                    "Offset" (* i pitch h)
                    "RowPitch" pitch
                    "Width" w
                    "Height" h)))))
  0)

;; ---- ID3D12Heap, ID3D12Heap1 & ID3D12DescriptorHeap ----

(defdx12 ("ID3D12Heap" "GetDesc") ()
  "return D3D12_HEAP_DESC of the active memory heap"
  (:cost :commands)
  (let ((slot (dx12-model-active-heap m))
        (out (dx12-alloc arena "D3D12_HEAP_DESC")))
    (dx12-out "D3D12_HEAP_DESC" out
              "SizeInBytes" (aref (dx12-model-heap-size m) slot)
              "Properties.Type" (aref (dx12-model-heap-type m) slot)
              "Alignment" 65536
              "Flags" (aref (dx12-model-heap-flags m) slot))
    out))

(defdx12 ("ID3D12Heap1" "GetProtectedResourceSession") (riid pp-protected-session)
  "retrieve the protected resource session attached to the active heap"
  (:cost :commands)
  (declare (ignore riid))
  (dx12-store-u64 arena pp-protected-session (dx12-model-protected-session m))
  0)

(defdx12 ("ID3D12DescriptorHeap" "GetDesc") ()
  "return D3D12_DESCRIPTOR_HEAP_DESC of the active descriptor heap"
  (:cost :commands)
  (let ((slot (dx12-model-active-dheap m))
        (out (dx12-alloc arena "D3D12_DESCRIPTOR_HEAP_DESC")))
    (dx12-out "D3D12_DESCRIPTOR_HEAP_DESC" out
              "Type" (aref (dx12-model-dheap-type m) slot)
              "NumDescriptors" (aref (dx12-model-dheap-num m) slot)
              "Flags" (aref (dx12-model-dheap-flags m) slot)
              "NodeMask" 1)
    out))

(defdx12 ("ID3D12DescriptorHeap" "GetCPUDescriptorHandleForHeapStart") ()
  "return the base CPU descriptor handle for the active descriptor heap"
  (:cost :commands)
  (let ((slot (dx12-model-active-dheap m))
        (out (dx12-alloc arena "D3D12_CPU_DESCRIPTOR_HANDLE")))
    (dx12-out "D3D12_CPU_DESCRIPTOR_HANDLE" out
              "ptr" (+ #x10000 (* (1+ slot) #x1000)))
    out))

(defdx12 ("ID3D12DescriptorHeap" "GetGPUDescriptorHandleForHeapStart") ()
  "return the base GPU descriptor handle for the active descriptor heap"
  (:cost :commands)
  (let ((slot (dx12-model-active-dheap m))
        (out (dx12-alloc arena "D3D12_GPU_DESCRIPTOR_HANDLE")))
    (dx12-out "D3D12_GPU_DESCRIPTOR_HANDLE" out
              "ptr" (+ #x20000000 (* (1+ slot) #x10000)))
    out))

;; ---- ID3D12PipelineState, ID3D12PipelineLibrary, RootSignature & Blob ----

(defdx12 ("ID3D12PipelineState" "GetCachedBlob") (pp-blob)
  "export the compiled binary representation of the active PSO into a blob"
  (:cost :commands)
  (let ((h (dx12-alloc-handle m #xB0)))
    (setf (dx12-model-blob-ptr m) h
          (dx12-model-blob-size m) 256)
    (dx12-store-u64 arena pp-blob h))
  0)

(defdx12 ("ID3D12PipelineState1" "GetRootSignature") (riid ppv-root-signature)
  "retrieve the root signature associated with the active PSO"
  (:cost :commands)
  (declare (ignore riid))
  (let* ((pso (dx12-model-current-pso m))
         (rs (if (and (> pso 0) (< pso 256))
                 (aref (dx12-model-pipe-root-sigs m) pso)
                 (dx12-model-graphics-root-sig m))))
    (dx12-store-u64 arena ppv-root-signature rs))
  0)

(defdx12 ("ID3D12PipelineLibrary" "StorePipeline") (p-name p-pipeline)
  "store P-PIPELINE into the pipeline library under P-NAME"
  (:cost :commands)
  (declare (ignore p-name p-pipeline))
  (setf (dx12-model-lib-pipe-count m) (1+ (dx12-model-lib-pipe-count m)))
  0)

(defdx12 ("ID3D12PipelineLibrary" "LoadGraphicsPipeline") (p-name p-desc riid pp-pipeline-state)
  "load a cached graphics PSO from the pipeline library"
  (:cost :bake)
  (declare (ignore p-name p-desc riid))
  (let ((id (dx12-model-pipe-count m)))
    (when (< id 256)
      (setf (dx12-model-pipe-count m) (1+ id)
            (aref (dx12-model-pipes m) id) (make-gfx)
            (aref (dx12-model-pipe-root-sigs m) id) 0))
    (dx12-store-u64 arena pp-pipeline-state id)
    0))

(defdx12 ("ID3D12PipelineLibrary" "LoadComputePipeline") (p-name p-desc riid pp-pipeline-state)
  "load a cached compute PSO from the pipeline library"
  (:cost :bake)
  (declare (ignore p-name p-desc riid))
  (let ((id (dx12-model-pipe-count m)))
    (when (< id 256)
      (setf (dx12-model-pipe-count m) (1+ id)
            (aref (dx12-model-pipes m) id) (make-gfx)
            (aref (dx12-model-pipe-root-sigs m) id) 0))
    (dx12-store-u64 arena pp-pipeline-state id)
    0))

(defdx12 ("ID3D12PipelineLibrary" "GetSerializedSize") ()
  "return the serialised byte size of the pipeline library"
  (:cost :commands)
  (* (max 1 (dx12-model-lib-pipe-count m)) 256))

(defdx12 ("ID3D12PipelineLibrary" "Serialize") (p-data data-size-in-bytes)
  "serialise the pipeline library contents into P-DATA"
  (:cost :commands)
  (declare (ignore p-data data-size-in-bytes))
  0)

(defdx12 ("ID3D12PipelineLibrary1" "LoadPipeline") (p-name p-desc riid pp-pipeline-state)
  "load a cached stream-described PSO from the pipeline library"
  (:cost :bake)
  (declare (ignore p-name p-desc riid))
  (let ((id (dx12-model-pipe-count m)))
    (when (< id 256)
      (setf (dx12-model-pipe-count m) (1+ id)
            (aref (dx12-model-pipes m) id) (make-gfx)
            (aref (dx12-model-pipe-root-sigs m) id) 0))
    (dx12-store-u64 arena pp-pipeline-state id)
    0))

(defdx12 ("ID3D12RootSignature1" "GetSerializedSize") ()
  "return the byte size of the serialised root signature blob"
  (:cost :commands)
  128)

(defdx12 ("ID3D12RootSignature1" "GetSerializedData") (p-data size)
  "copy serialised root signature bytes into P-DATA"
  (:cost :commands)
  (declare (ignore p-data size))
  0)

(defdx12 ("ID3D12RootSignatureDeserializer" "GetRootSignatureDesc") ()
  "return the deserialised D3D12_ROOT_SIGNATURE_DESC"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_ROOT_SIGNATURE_DESC")))
    (dx12-out "D3D12_ROOT_SIGNATURE_DESC" out
              "NumParameters" 0 "pParameters" 0
              "NumStaticSamplers" 0 "pStaticSamplers" 0
              "Flags" 0)
    out))

(defdx12 ("ID3D12VersionedRootSignatureDeserializer" "GetRootSignatureDescAtVersion")
    (convert-to-version pp-desc)
  "convert and return the root signature description at CONVERT-TO-VERSION"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_VERSIONED_ROOT_SIGNATURE_DESC")))
    (dx12-out "D3D12_VERSIONED_ROOT_SIGNATURE_DESC" out "Version" convert-to-version)
    (dx12-store-u64 arena pp-desc out)
    0))

(defdx12 ("ID3D12VersionedRootSignatureDeserializer" "GetUnconvertedRootSignatureDesc") ()
  "return the unconverted versioned root signature description"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_VERSIONED_ROOT_SIGNATURE_DESC")))
    (dx12-out "D3D12_VERSIONED_ROOT_SIGNATURE_DESC" out "Version" 2)
    out))

(defdx12 ("ID3D10Blob" "GetBufferPointer") ()
  "return the base pointer of the active binary blob"
  (:cost :commands)
  (dx12-model-blob-ptr m))

(defdx12 ("ID3D10Blob" "GetBufferSize") ()
  "return the byte size of the active binary blob"
  (:cost :commands)
  (dx12-model-blob-size m))

;; ---- ID3D12Object, ID3D12DeviceChild, Destruction, Protected, Lifetime, MetaCommand ----

(defdx12 ("ID3D12Object" "GetPrivateData") (guid p-data-size p-data)
  "retrieve application-defined private data keyed by GUID"
  (:cost :commands)
  (declare (ignore guid p-data))
  (dx12-store-u32 arena p-data-size (dx12-model-private-data-size m))
  0)

(defdx12 ("ID3D12Object" "SetPrivateData") (guid data-size p-data)
  "attach application-defined private data bytes keyed by GUID"
  (:cost :commands)
  (declare (ignore guid))
  (setf (dx12-model-private-data-size m) data-size
        (dx12-model-private-data-ptr m) p-data)
  0)

(defdx12 ("ID3D12Object" "SetPrivateDataInterface") (guid p-data)
  "attach a COM interface pointer as private data keyed by GUID"
  (:cost :commands)
  (declare (ignore guid))
  (setf (dx12-model-private-data-size m) 8
        (dx12-model-private-data-ptr m) p-data)
  0)

(defdx12 ("ID3D12Object" "SetName") (name)
  "associate a debug name string pointer with the object"
  (:cost :commands)
  (setf (dx12-model-object-name m) name)
  0)

(defdx12 ("ID3D12DeviceChild" "GetDevice") (riid ppv-device)
  "retrieve the parent ID3D12Device handle"
  (:cost :commands)
  (declare (ignore riid))
  (dx12-store-u64 arena ppv-device (dx12-model-device-handle m))
  0)

(defdx12 ("ID3DDestructionNotifier" "RegisterDestructionCallback")
    (callback-fn p-data p-callback-id)
  "register an object destruction callback and write its identifier"
  (:cost :commands)
  (declare (ignore callback-fn p-data))
  (let ((id (1+ (dx12-model-callback-count m))))
    (setf (dx12-model-callback-count m) id)
    (dx12-store-u32 arena p-callback-id id))
  0)

(defdx12 ("ID3DDestructionNotifier" "UnregisterDestructionCallback") (callback-id)
  "unregister a previously registered destruction callback"
  (:cost :commands)
  (declare (ignore callback-id))
  (when (> (dx12-model-callback-count m) 0)
    (setf (dx12-model-callback-count m) (1- (dx12-model-callback-count m))))
  0)

(defdx12 ("ID3D12ProtectedSession" "GetStatusFence") (riid pp-fence)
  "retrieve the fence tracking protected session validity"
  (:cost :commands)
  (declare (ignore riid))
  (dx12-store-u64 arena pp-fence (dx12-register-fence m 0 0))
  0)

(defdx12 ("ID3D12ProtectedSession" "GetSessionStatus") ()
  "return the current D3D12_PROTECTED_SESSION_STATUS"
  (:cost :commands)
  (dx12-model-protected-session-status m))

(defdx12 ("ID3D12ProtectedResourceSession" "GetDesc") ()
  "return D3D12_PROTECTED_RESOURCE_SESSION_DESC of the active session"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_PROTECTED_RESOURCE_SESSION_DESC")))
    (dx12-out "D3D12_PROTECTED_RESOURCE_SESSION_DESC" out
              "NodeMask" 1
              "Flags" (dx12-model-protected-session-flags m))
    out))

(defdx12 ("ID3D12ProtectedResourceSession1" "GetDesc1") ()
  "return D3D12_PROTECTED_RESOURCE_SESSION_DESC1 of the active session"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_PROTECTED_RESOURCE_SESSION_DESC1")))
    (dx12-out "D3D12_PROTECTED_RESOURCE_SESSION_DESC1" out
              "NodeMask" 1
              "Flags" (dx12-model-protected-session-flags m))
    out))

(defdx12 ("ID3D12LifetimeOwner" "LifetimeStateUpdated") (new-state)
  "record a lifetime-tracked object state transition"
  (:cost :commands)
  (setf (dx12-model-lifetime-state m) new-state))

(defdx12 ("ID3D12LifetimeTracker" "DestroyOwnedObject") (p-object)
  "mark P-OBJECT destroyed under the lifetime tracker"
  (:cost :commands)
  (declare (ignore p-object))
  (setf (dx12-model-owned-destroyed-count m)
        (1+ (dx12-model-owned-destroyed-count m)))
  0)

(defdx12 ("ID3D12MetaCommand" "GetRequiredParameterResourceSize") (stage parameter-index)
  "return scratch resource byte size required for meta-command parameter"
  (:cost :commands)
  (declare (ignore stage parameter-index))
  4096)

;; ---- ID3D12StateObjectProperties..2 & ID3D12WorkGraphProperties ----

(defdx12 ("ID3D12StateObjectProperties" "GetShaderIdentifier") (p-export-name)
  "return a 32-byte shader identifier pointer for P-EXPORT-NAME"
  (:cost :commands)
  (let ((out (dx12-alloc arena "uint64_t" 4)))
    (dx12-store-u64 arena out (logxor p-export-name (dx12-model-active-state-object m)))
    out))

(defdx12 ("ID3D12StateObjectProperties" "GetShaderStackSize") (p-export-name)
  "return the required raytracing stack size in bytes for P-EXPORT-NAME"
  (:cost :commands)
  (declare (ignore p-export-name))
  256)

(defdx12 ("ID3D12StateObjectProperties" "GetPipelineStackSize") ()
  "return the configured raytracing pipeline stack size in bytes"
  (:cost :commands)
  (dx12-model-pipeline-stack-size m))

(defdx12 ("ID3D12StateObjectProperties" "SetPipelineStackSize") (pipeline-stack-size-in-bytes)
  "configure the raytracing pipeline stack size in bytes"
  (:cost :commands)
  (setf (dx12-model-pipeline-stack-size m) pipeline-stack-size-in-bytes))

(defdx12 ("ID3D12StateObjectProperties1" "GetProgramIdentifier") (p-program-name)
  "return the D3D12_PROGRAM_IDENTIFIER for P-PROGRAM-NAME"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_PROGRAM_IDENTIFIER")))
    (dx12-out "D3D12_PROGRAM_IDENTIFIER" out
              "OpaqueData[0]" (logxor p-program-name (dx12-model-active-state-object m))
              "OpaqueData[1]" 1
              "OpaqueData[2]" 0
              "OpaqueData[3]" 0)
    out))

(defdx12 ("ID3D12StateObjectProperties2" "GetGlobalRootSignatureForProgram")
    (p-program-name riid ppv-root-signature)
  "retrieve the global root signature bound to work-graph P-PROGRAM-NAME"
  (:cost :commands)
  (declare (ignore p-program-name riid))
  (dx12-store-u64 arena ppv-root-signature (dx12-model-compute-root-sig m))
  0)

(defdx12 ("ID3D12StateObjectProperties2" "GetGlobalRootSignatureForShader")
    (p-export-name riid ppv-root-signature)
  "retrieve the global root signature bound to shader P-EXPORT-NAME"
  (:cost :commands)
  (declare (ignore p-export-name riid))
  (dx12-store-u64 arena ppv-root-signature (dx12-model-compute-root-sig m))
  0)

(defdx12 ("ID3D12WorkGraphProperties" "GetNumWorkGraphs") ()
  "return the number of work graphs in the active state object"
  (:cost :commands)
  (max 1 (dx12-model-state-object-count m)))

(defdx12 ("ID3D12WorkGraphProperties" "GetProgramName") (work-graph-index)
  "return the program name pointer for WORK-GRAPH-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index))
  (dx12-model-object-name m))

(defdx12 ("ID3D12WorkGraphProperties" "GetWorkGraphIndex") (p-program-name)
  "return the index of the work graph named P-PROGRAM-NAME"
  (:cost :commands)
  (declare (ignore p-program-name))
  0)

(defdx12 ("ID3D12WorkGraphProperties" "GetNumNodes") (work-graph-index)
  "return the number of nodes in WORK-GRAPH-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index))
  1)

(defdx12 ("ID3D12WorkGraphProperties" "GetNodeID") (work-graph-index node-index)
  "return the D3D12_NODE_ID of NODE-INDEX within WORK-GRAPH-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index))
  (let ((out (dx12-alloc arena "D3D12_NODE_ID")))
    (dx12-out "D3D12_NODE_ID" out "Name" 0 "ArrayIndex" node-index)
    out))

(defdx12 ("ID3D12WorkGraphProperties" "GetNodeIndex") (work-graph-index node-id)
  "resolve NODE-ID to its node index within WORK-GRAPH-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index node-id))
  0)

(defdx12 ("ID3D12WorkGraphProperties" "GetNodeLocalRootArgumentsTableIndex")
    (work-graph-index node-index)
  "return the local root arguments table index for NODE-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index))
  node-index)

(defdx12 ("ID3D12WorkGraphProperties" "GetNumEntrypoints") (work-graph-index)
  "return the number of entrypoints in WORK-GRAPH-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index))
  1)

(defdx12 ("ID3D12WorkGraphProperties" "GetEntrypointID") (work-graph-index entrypoint-index)
  "return the D3D12_NODE_ID for ENTRYPOINT-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index))
  (let ((out (dx12-alloc arena "D3D12_NODE_ID")))
    (dx12-out "D3D12_NODE_ID" out "Name" 0 "ArrayIndex" entrypoint-index)
    out))

(defdx12 ("ID3D12WorkGraphProperties" "GetEntrypointIndex") (work-graph-index node-id)
  "resolve NODE-ID to its entrypoint index in WORK-GRAPH-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index node-id))
  0)

(defdx12 ("ID3D12WorkGraphProperties" "GetEntrypointRecordSizeInBytes")
    (work-graph-index entrypoint-index)
  "return the input record byte size for ENTRYPOINT-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index entrypoint-index))
  16)

(defdx12 ("ID3D12WorkGraphProperties" "GetWorkGraphMemoryRequirements")
    (work-graph-index p-work-graph-memory-requirements)
  "populate backing memory size requirements for WORK-GRAPH-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index))
  (when (/= p-work-graph-memory-requirements 0)
    (dx12-out "D3D12_WORK_GRAPH_MEMORY_REQUIREMENTS" p-work-graph-memory-requirements
              "MinSizeInBytes" 65536
              "MaxSizeInBytes" 262144
              "SizeGranularityInBytes" 65536)))

(defdx12 ("ID3D12WorkGraphProperties" "GetEntrypointRecordAlignmentInBytes")
    (work-graph-index entrypoint-index)
  "return the input record alignment requirement in bytes for ENTRYPOINT-INDEX"
  (:cost :commands)
  (declare (ignore work-graph-index entrypoint-index))
  16)

;; ---- ID3D12ShaderCacheSession & ID3D12ShaderCacheSession1 ----

(defdx12 ("ID3D12ShaderCacheSession" "FindValue") (p-key key-size p-value p-value-size)
  "look up a cached shader value by key in the shader cache session"
  (:cost :commands)
  (declare (ignore p-key key-size p-value))
  (dx12-store-u32 arena p-value-size
                  (if (> (dx12-model-cache-entry-count m) 0) 64 0))
  (if (> (dx12-model-cache-entry-count m) 0) 0 #x80070490)) ; E_NOTFOUND when empty

(defdx12 ("ID3D12ShaderCacheSession" "StoreValue") (p-key key-size p-value value-size)
  "store a shader value of VALUE-SIZE bytes into the shader cache session"
  (:cost :commands)
  (declare (ignore p-key key-size p-value))
  (setf (dx12-model-cache-entry-count m) (1+ (dx12-model-cache-entry-count m))
        (dx12-model-cache-size-bytes m) (+ (dx12-model-cache-size-bytes m) value-size))
  0)

(defdx12 ("ID3D12ShaderCacheSession" "SetDeleteOnDestroy") ()
  "mark the shader cache session store for deletion on release"
  (:cost :commands)
  (setf (dx12-model-cache-delete-on-destroy m) 1))

(defdx12 ("ID3D12ShaderCacheSession" "GetDesc") ()
  "return D3D12_SHADER_CACHE_SESSION_DESC of the active shader cache session"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_SHADER_CACHE_SESSION_DESC")))
    (dx12-out "D3D12_SHADER_CACHE_SESSION_DESC" out
              "Mode" (dx12-model-cache-mode m)
              "Flags" 0
              "MaximumInMemoryCacheSizeBytes" 67108864
              "MaximumInMemoryCacheEntries" 4096
              "MaximumValueFileSizeBytes" 67108864
              "Version" 1)
    out))

(defdx12 ("ID3D12ShaderCacheSession1" "FindValue1")
    (p-value-key p-typed-values num-typed-values p-callback-func p-context)
  "look up typed values by key in the extended shader cache session"
  (:cost :commands)
  (declare (ignore p-value-key p-typed-values num-typed-values p-callback-func p-context))
  (if (> (dx12-model-cache-entry-count m) 0) 0 #x80070490))

(defdx12 ("ID3D12ShaderCacheSession1" "StoreValue1")
    (p-value-key p-typed-values num-typed-values flags)
  "store NUM-TYPED-VALUES typed entries into the extended shader cache session"
  (:cost :commands)
  (declare (ignore p-value-key p-typed-values flags))
  (setf (dx12-model-cache-entry-count m)
        (+ (dx12-model-cache-entry-count m) (max 1 num-typed-values))
        (dx12-model-cache-size-bytes m)
        (+ (dx12-model-cache-size-bytes m) (* (max 1 num-typed-values) 256)))
  0)

(defdx12 ("ID3D12ShaderCacheSession1" "GetSessionInfo") (p-info)
  "write current cache entry count and byte occupancy to P-INFO"
  (:cost :commands)
  (when (/= p-info 0)
    (dx12-out "D3D12_SHADER_CACHE_SESSION_INFO" p-info
              "CurrentSizeBytes" (dx12-model-cache-size-bytes m)
              "MaximumSizeBytes" 67108864
              "ReservedSizeBytes" 0
              "EntryCount" (dx12-model-cache-entry-count m)
              "LifetimeEvictedEntryCount" 0))
  0)

(defdx12 ("ID3D12ShaderCacheSession1" "TrimTo") (size-bytes flags)
  "evict cached entries until byte occupancy is within SIZE-BYTES"
  (:cost :commands)
  (declare (ignore flags))
  (when (> (dx12-model-cache-size-bytes m) size-bytes)
    (setf (dx12-model-cache-size-bytes m) size-bytes)
    (when (= size-bytes 0)
      (setf (dx12-model-cache-entry-count m) 0)))
  0)

;; ---- ID3D12StateObjectDatabase, 1, Capture, Factory, Factory1 ----

(defdx12 ("ID3D12StateObjectDatabase" "SetApplicationDesc") (p-application-desc)
  "record application metadata in the state object database"
  (:cost :commands)
  (setf (dx12-model-sodb-app-desc m) p-application-desc)
  0)

(defdx12 ("ID3D12StateObjectDatabase" "GetApplicationDesc") (callback-func p-context)
  "query recorded application metadata from the state object database"
  (:cost :commands)
  (declare (ignore callback-func p-context))
  0)

(defdx12 ("ID3D12StateObjectDatabase" "StorePipelineStateDesc")
    (p-key key-size version p-desc)
  "persist a pipeline state stream description in the state object database"
  (:cost :commands)
  (declare (ignore p-key key-size version p-desc))
  (setf (dx12-model-sodb-pso-count m) (1+ (dx12-model-sodb-pso-count m)))
  0)

(defdx12 ("ID3D12StateObjectDatabase" "FindPipelineStateDesc")
    (p-key key-size callback-func p-context)
  "look up a persisted pipeline state description by key"
  (:cost :commands)
  (declare (ignore p-key key-size callback-func p-context))
  (if (> (dx12-model-sodb-pso-count m) 0) 0 #x80070490))

(defdx12 ("ID3D12StateObjectDatabase" "StoreStateObjectDesc")
    (p-key key-size version p-desc p-state-object-to-grow-from-key
     state-object-to-grow-from-key-size)
  "persist a state object description in the state object database"
  (:cost :commands)
  (declare (ignore p-key key-size version p-desc p-state-object-to-grow-from-key
                   state-object-to-grow-from-key-size))
  (setf (dx12-model-sodb-so-count m) (1+ (dx12-model-sodb-so-count m)))
  0)

(defdx12 ("ID3D12StateObjectDatabase" "FindStateObjectDesc")
    (p-key key-size callback-func p-context)
  "look up a persisted state object description by key"
  (:cost :commands)
  (declare (ignore p-key key-size callback-func p-context))
  (if (> (dx12-model-sodb-so-count m) 0) 0 #x80070490))

(defdx12 ("ID3D12StateObjectDatabase" "FindObjectVersion") (p-key key-size p-version)
  "query the stored schema version for a database key"
  (:cost :commands)
  (declare (ignore p-key key-size))
  (dx12-store-u32 arena p-version 1)
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "EnumeratePipelineStates") (callback-func p-context)
  "enumerate all pipeline state descriptions in the database"
  (:cost :commands)
  (declare (ignore callback-func p-context))
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "EnumerateStateObjects") (callback-func p-context)
  "enumerate all state object descriptions in the database"
  (:cost :commands)
  (declare (ignore callback-func p-context))
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "GetStateObjectDependencies")
    (p-group-key p-state-object-key callback-func p-context)
  "query collection/parent dependencies of a state object database entry"
  (:cost :commands)
  (declare (ignore p-group-key p-state-object-key callback-func p-context))
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "SetApplicationDesc1") (p-application-desc app-id)
  "record application metadata and GUID in the state object database"
  (:cost :commands)
  (declare (ignore app-id))
  (setf (dx12-model-sodb-app-desc m) p-application-desc)
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "GetApplicationDesc1") (callback-func p-context)
  "query extended application metadata from the state object database"
  (:cost :commands)
  (declare (ignore callback-func p-context))
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "FindPipelineStateDesc1")
    (p-group-key p-pipeline-state-key flags callback-func
     pfn-create-root-signature pfn-lookup-root-signature p-context)
  "look up a grouped pipeline state description in the database"
  (:cost :commands)
  (declare (ignore p-group-key p-pipeline-state-key flags callback-func
                   pfn-create-root-signature pfn-lookup-root-signature p-context))
  (if (> (dx12-model-sodb-pso-count m) 0) 0 #x80070490))

(defdx12 ("ID3D12StateObjectDatabase1" "FindStateObjectDesc1")
    (p-group-key p-state-object-key flags callback-func
     pfn-lookup-state-object pfn-create-root-signature pfn-lookup-root-signature p-context)
  "look up a grouped state object description in the database"
  (:cost :commands)
  (declare (ignore p-group-key p-state-object-key flags callback-func
                   pfn-lookup-state-object pfn-create-root-signature
                   pfn-lookup-root-signature p-context))
  (if (> (dx12-model-sodb-so-count m) 0) 0 #x80070490))

(defdx12 ("ID3D12StateObjectDatabase1" "GetPipelineStateDescCount") (p-count)
  "write the number of stored pipeline state descriptions to P-COUNT"
  (:cost :commands)
  (dx12-store-u32 arena p-count (dx12-model-sodb-pso-count m))
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "GetStateObjectDescCount") (p-count)
  "write the number of stored state object descriptions to P-COUNT"
  (:cost :commands)
  (dx12-store-u32 arena p-count (dx12-model-sodb-so-count m))
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "BeginTransaction") (type)
  "begin a state object database transaction of TYPE"
  (:cost :commands)
  (setf (dx12-model-sodb-tx-active m) 1
        (dx12-model-sodb-tx-type m) type)
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "CommitTransaction") ()
  "commit the active state object database transaction"
  (:cost :commands)
  (setf (dx12-model-sodb-tx-active m) 0)
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "RollbackTransaction") ()
  "abort and roll back the active state object database transaction"
  (:cost :commands)
  (setf (dx12-model-sodb-tx-active m) 0)
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "IsTransactionActive") ()
  "return 1 if a state object database transaction is active, else 0"
  (:cost :commands)
  (dx12-model-sodb-tx-active m))

(defdx12 ("ID3D12StateObjectDatabase1" "Checkpoint")
    (checkpoint-mode journal-mode p-previous-journal-mode)
  "checkpoint the database WAL and update journal mode"
  (:cost :commands)
  (declare (ignore checkpoint-mode))
  (dx12-store-u32 arena p-previous-journal-mode (dx12-model-sodb-journal-mode m))
  (setf (dx12-model-sodb-journal-mode m) journal-mode)
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "StorePipelineStateDesc1")
    (p-group-keys p-versions num-group-keys p-desc)
  "store a pipeline state description across NUM-GROUP-KEYS groups"
  (:cost :commands)
  (declare (ignore p-group-keys p-versions p-desc))
  (setf (dx12-model-sodb-pso-count m)
        (+ (dx12-model-sodb-pso-count m) (max 1 num-group-keys)))
  0)

(defdx12 ("ID3D12StateObjectDatabase1" "StoreStateObjectDesc1")
    (p-group-keys p-versions num-group-keys p-desc
     p-state-object-to-grow-from-group-key p-created-object p-state-object-to-grow-from)
  "store a state object description across NUM-GROUP-KEYS groups"
  (:cost :commands)
  (declare (ignore p-group-keys p-versions p-desc p-state-object-to-grow-from-group-key
                   p-created-object p-state-object-to-grow-from))
  (setf (dx12-model-sodb-so-count m)
        (+ (dx12-model-sodb-so-count m) (max 1 num-group-keys)))
  0)

(defdx12 ("ID3D12StateObjectDatabaseCapture" "EnableCapture") (enable p-database-file)
  "enable or disable automatic state object database capture"
  (:cost :commands)
  (declare (ignore p-database-file))
  (setf (dx12-model-sodb-capture-enabled m) (dx12-bool enable)))

(defdx12 ("ID3D12StateObjectDatabaseFactory" "CreateStateObjectDatabaseFromFile")
    (p-database-file flags riid ppv-state-object-database)
  "open or create a state object database from P-DATABASE-FILE"
  (:cost :commands)
  (declare (ignore p-database-file flags riid))
  (dx12-store-u64 arena ppv-state-object-database (dx12-alloc-handle m #xDB))
  0)

(defdx12 ("ID3D12StateObjectDatabaseFactory1" "CreateStateObjectDatabaseFromFile1")
    (p-database-file p-desc p-info-queue riid ppv-state-object-database)
  "open or create a state object database with extended descriptor P-DESC"
  (:cost :commands)
  (declare (ignore p-database-file p-desc p-info-queue riid))
  (dx12-store-u64 arena ppv-state-object-database (dx12-alloc-handle m #xDB))
  0)

;; ---- Configuration, Factory, SDK, DRED, Dump, Statistics & Tools ----

(defdx12 ("ID3D12DeviceConfiguration" "GetDesc") ()
  "return D3D12_DEVICE_CONFIGURATION_DESC for the active device"
  (:cost :commands)
  (let ((out (dx12-alloc arena "D3D12_DEVICE_CONFIGURATION_DESC")))
    (dx12-out "D3D12_DEVICE_CONFIGURATION_DESC" out
              "Flags" (dx12-model-factory-flags m)
              "GpuBasedValidationFlags" 0
              "SDKVersion" (dx12-model-sdk-version m)
              "NumEnabledExperimentalFeatures" (dx12-model-experimental-feature-count m))
    out))

(defdx12 ("ID3D12DeviceConfiguration" "GetEnabledExperimentalFeatures") (p-guids num-guids)
  "retrieve enabled experimental feature GUIDs"
  (:cost :commands)
  (declare (ignore p-guids num-guids))
  0)

(defdx12 ("ID3D12DeviceConfiguration" "SerializeVersionedRootSignature")
    (p-desc pp-result pp-error)
  "serialise P-DESC into a binary root signature blob"
  (:cost :commands)
  (declare (ignore p-desc))
  (let ((h (dx12-alloc-handle m #xB0)))
    (setf (dx12-model-blob-ptr m) h
          (dx12-model-blob-size m) 128)
    (dx12-store-u64 arena pp-result h)
    (dx12-store-u64 arena pp-error 0))
  0)

(defdx12 ("ID3D12DeviceConfiguration" "CreateVersionedRootSignatureDeserializer")
    (p-blob size riid ppv-deserializer)
  "create a versioned root signature deserialiser over P-BLOB"
  (:cost :commands)
  (declare (ignore p-blob size riid))
  (dx12-store-u64 arena ppv-deserializer (dx12-alloc-handle m #xDE))
  0)

(defdx12 ("ID3D12DeviceConfiguration1" "CreateVersionedRootSignatureDeserializerFromSubobjectInLibrary")
    (p-library-blob size root-signature-subobject-name riid ppv-deserializer)
  "create a root signature deserialiser from a named DXIL library subobject"
  (:cost :commands)
  (declare (ignore p-library-blob size root-signature-subobject-name riid))
  (dx12-store-u64 arena ppv-deserializer (dx12-alloc-handle m #xDE))
  0)

(defdx12 ("ID3D12DeviceFactory" "InitializeFromGlobalState") ()
  "copy process-global Direct3D 12 configuration into the device factory"
  (:cost :commands)
  0)

(defdx12 ("ID3D12DeviceFactory" "ApplyToGlobalState") ()
  "apply device factory configuration to process-global state"
  (:cost :commands)
  0)

(defdx12 ("ID3D12DeviceFactory" "SetFlags") (flags)
  "set D3D12_DEVICE_FACTORY_FLAGS on the device factory"
  (:cost :commands)
  (setf (dx12-model-factory-flags m) flags)
  0)

(defdx12 ("ID3D12DeviceFactory" "GetFlags") ()
  "return D3D12_DEVICE_FACTORY_FLAGS configured on the device factory"
  (:cost :commands)
  (dx12-model-factory-flags m))

(defdx12 ("ID3D12DeviceFactory" "GetConfigurationInterface") (clsid iid ppv)
  "obtain a configuration interface (such as DRED settings or debug) from the factory"
  (:cost :commands)
  (declare (ignore clsid iid))
  (dx12-store-u64 arena ppv (dx12-alloc-handle m #xCF))
  0)

(defdx12 ("ID3D12DeviceFactory" "EnableExperimentalFeatures")
    (num-features p-iids p-configuration-structs p-configuration-struct-sizes)
  "enable NUM-FEATURES experimental features on devices created by this factory"
  (:cost :commands)
  (declare (ignore p-iids p-configuration-structs p-configuration-struct-sizes))
  (setf (dx12-model-experimental-feature-count m) num-features)
  0)

(defdx12 ("ID3D12DeviceFactory" "CreateDevice") (adapter feature-level riid ppv-device)
  "create an ID3D12Device on ADAPTER at minimum FEATURE-LEVEL"
  (:cost :commands)
  (declare (ignore adapter feature-level riid))
  (let ((h (dx12-alloc-handle m #xD1)))
    (setf (dx12-model-device-handle m) h)
    (dx12-store-u64 arena ppv-device h))
  0)

(defdx12 ("ID3D12SDKConfiguration" "SetSDKVersion") (sdk-version sdk-path)
  "select the Agility SDK version and redistributable path"
  (:cost :commands)
  (declare (ignore sdk-path))
  (setf (dx12-model-sdk-version m) sdk-version)
  0)

(defdx12 ("ID3D12SDKConfiguration1" "CreateDeviceFactory")
    (sdk-version sdk-path riid ppv-factory)
  "create an isolated ID3D12DeviceFactory bound to SDK-VERSION"
  (:cost :commands)
  (declare (ignore sdk-path riid))
  (setf (dx12-model-sdk-version m) sdk-version)
  (dx12-store-u64 arena ppv-factory (dx12-alloc-handle m #xDF))
  0)

(defdx12 ("ID3D12SDKConfiguration1" "FreeUnusedSDKs") ()
  "unload Agility SDK runtimes no longer referenced by any factory"
  (:cost :commands)
  0)

(defdx12 ("ID3D12DeviceRemovedExtendedData" "GetAutoBreadcrumbsOutput") (p-output)
  "populate DRED auto-breadcrumb diagnostics in P-OUTPUT"
  (:cost :commands)
  (when (/= p-output 0)
    (dx12-out "D3D12_DRED_AUTO_BREADCRUMBS_OUTPUT" p-output
              "pHeadAutoBreadcrumbNode" 0))
  0)

(defdx12 ("ID3D12DeviceRemovedExtendedData" "GetPageFaultAllocationOutput") (p-output)
  "populate DRED GPU page-fault allocation diagnostics in P-OUTPUT"
  (:cost :commands)
  (when (/= p-output 0)
    (dx12-out "D3D12_DRED_PAGE_FAULT_OUTPUT" p-output
              "PageFaultVA" 0
              "pHeadExistingAllocationNode" 0
              "pHeadRecentFreedAllocationNode" 0))
  0)

(defdx12 ("ID3D12DeviceRemovedExtendedData1" "GetAutoBreadcrumbsOutput1") (p-output)
  "populate extended DRED1 auto-breadcrumb diagnostics in P-OUTPUT"
  (:cost :commands)
  (when (/= p-output 0)
    (dx12-out "D3D12_DRED_AUTO_BREADCRUMBS_OUTPUT1" p-output
              "pHeadAutoBreadcrumbNode" 0))
  0)

(defdx12 ("ID3D12DeviceRemovedExtendedData1" "GetPageFaultAllocationOutput1") (p-output)
  "populate extended DRED1 GPU page-fault diagnostics in P-OUTPUT"
  (:cost :commands)
  (when (/= p-output 0)
    (dx12-out "D3D12_DRED_PAGE_FAULT_OUTPUT1" p-output
              "PageFaultVA" 0
              "pHeadExistingAllocationNode" 0
              "pHeadRecentFreedAllocationNode" 0))
  0)

(defdx12 ("ID3D12DeviceRemovedExtendedData2" "GetPageFaultAllocationOutput2") (p-output)
  "populate extended DRED2 GPU page-fault diagnostics in P-OUTPUT"
  (:cost :commands)
  (when (/= p-output 0)
    (dx12-out "D3D12_DRED_PAGE_FAULT_OUTPUT2" p-output
              "PageFaultVA" 0
              "pHeadExistingAllocationNode" 0
              "pHeadRecentFreedAllocationNode" 0
              "PageFaultFlags" 0))
  0)

(defdx12 ("ID3D12DeviceRemovedExtendedData2" "GetDeviceState") ()
  "return the DRED2 device state enum (0 = UNKNOWN, 1 = HUNG, 2 = FAULT, 3 = PAGEFAULT)"
  (:cost :commands)
  (if (zerop (dx12-model-device-removed-reason m)) 0 2))

(defdx12 ("ID3D12DeviceRemovedExtendedDataSettings" "SetAutoBreadcrumbsEnablement") (enablement)
  "configure DRED automatic breadcrumb recording"
  (:cost :commands)
  (setf (dx12-model-dred-breadcrumbs-enable m) enablement))

(defdx12 ("ID3D12DeviceRemovedExtendedDataSettings" "SetPageFaultEnablement") (enablement)
  "configure DRED GPU page-fault reporting"
  (:cost :commands)
  (setf (dx12-model-dred-pagefault-enable m) enablement))

(defdx12 ("ID3D12DeviceRemovedExtendedDataSettings" "SetWatsonDumpEnablement") (enablement)
  "configure DRED crash-dump inclusion"
  (:cost :commands)
  (setf (dx12-model-dred-watson-enable m) enablement))

(defdx12 ("ID3D12DeviceRemovedExtendedDataSettings1" "SetBreadcrumbContextEnablement") (enablement)
  "configure DRED breadcrumb string context recording"
  (:cost :commands)
  (setf (dx12-model-dred-context-enable m) enablement))

(defdx12 ("ID3D12DeviceRemovedExtendedDataSettings2" "UseMarkersOnlyAutoBreadcrumbs") (markers-only)
  "restrict DRED auto-breadcrumbs to user debug markers only"
  (:cost :commands)
  (setf (dx12-model-dred-markers-only m) (dx12-bool markers-only)))

(defdx12 ("ID3D12DeviceDumpFile" "ConfigureDumpFile") (driver-options)
  "configure driver crash-dump file generation options"
  (:cost :commands)
  (setf (dx12-model-dump-driver-options m) driver-options)
  0)

(defdx12 ("ID3D12DeviceDumpFile" "SetDumpFileCallbacks") (p-begin-callback p-end-callback)
  "register begin and end callbacks for GPU crash-dump writing"
  (:cost :commands)
  (declare (ignore p-begin-callback p-end-callback))
  (setf (dx12-model-callback-count m) (1+ (dx12-model-callback-count m))))

(defdx12 ("ID3D12DeviceDumpFile" "AddBlobToDumpFile") (p-blob size-bytes metadata)
  "append an application diagnostic blob to the GPU crash-dump file"
  (:cost :commands)
  (declare (ignore p-blob size-bytes metadata))
  (setf (dx12-model-dump-blob-count m) (1+ (dx12-model-dump-blob-count m)))
  0)

(defdx12 ("ID3D12DeviceDumpFile" "RetainDumpFile") (retain)
  "request retention or discard of the pending GPU crash-dump file"
  (:cost :commands)
  (setf (dx12-model-dump-retain m) (dx12-bool retain)))

(defdx12 ("ID3D12DeviceDumpFile" "GetDeviceErrorCode") ()
  "return the device error code associated with the dump file"
  (:cost :commands)
  (dx12-model-device-error-code m))

(defdx12 ("ID3D12DeviceStatistics" "GetStateObjectStatistics") (p-statistics)
  "write PSO and state-object creation statistics to P-STATISTICS"
  (:cost :commands)
  (when (/= p-statistics 0)
    (dx12-out "D3D12_STATE_OBJECT_STATISTICS" p-statistics
              "DefaultPSDBRegistered" (if (> (dx12-model-sodb-pso-count m) 0) 1 0)
              "PipelineStateObjectStatistics.NumCreated" (max 0 (1- (dx12-model-pipe-count m)))
              "StateObjectStatistics.NumCreated" (dx12-model-state-object-count m)))
  0)

(defdx12 ("ID3D12DeviceTools" "SetNextAllocationAddress") (next-allocation-virtual-address)
  "override the GPU virtual address assigned to the next resource allocation"
  (:cost :commands)
  (setf (dx12-model-forced-next-va m) next-allocation-virtual-address))

(defdx12 ("ID3D12DeviceTools1" "GetApplicationSpecificDriverState") (pp-blob)
  "retrieve driver-specific state blob recorded for replay tools"
  (:cost :commands)
  (dx12-store-u64 arena pp-blob (dx12-model-tools-driver-blob m))
  0)

(defdx12 ("ID3D12DeviceTools1" "GetApplicationSpecificDriverBlobStatus") ()
  "return status of the application-specific driver state blob"
  (:cost :commands)
  (if (= (dx12-model-tools-driver-blob m) 0) 0 1))

(defdx12 ("ID3D12DeviceTools2" "SetUserDefinedAnnotationMode") (mode)
  "set PIX / user-defined annotation handling mode"
  (:cost :commands)
  (setf (dx12-model-tools-annotation-mode m) mode)
  0)

(defdx12 ("ID3D12DeviceTools2" "GetUserDefinedAnnotationMode") ()
  "return the current user-defined annotation handling mode"
  (:cost :commands)
  (dx12-model-tools-annotation-mode m))

(defdx12 ("ID3D12Tools" "EnableShaderInstrumentation") (b-enable)
  "enable or disable shader instrumentation for capture tools"
  (:cost :commands)
  (setf (dx12-model-tools-instrumentation m) (dx12-bool b-enable)))

(defdx12 ("ID3D12Tools" "ShaderInstrumentationEnabled") ()
  "return 1 when shader instrumentation is enabled, else 0"
  (:cost :commands)
  (dx12-model-tools-instrumentation m))

(defdx12 ("ID3D12Tools1" "ReserveGPUVARangesAtCreate") (p-ranges ui-num-ranges)
  "reserve GPU virtual address ranges at device creation for deterministic replay"
  (:cost :commands)
  (declare (ignore p-ranges))
  (setf (dx12-model-tools-reserved-va-count m)
        (+ (dx12-model-tools-reserved-va-count m) ui-num-ranges))
  0)

(defdx12 ("ID3D12Tools1" "ClearReservedGPUVARangesList") ()
  "clear all reserved GPU virtual address ranges"
  (:cost :commands)
  (setf (dx12-model-tools-reserved-va-count m) 0))

(defdx12 ("ID3D12Tools2" "SetApplicationSpecificDriverState") (p-adapter p-blob)
  "supply a captured driver state blob for replay on P-ADAPTER"
  (:cost :commands)
  (declare (ignore p-adapter))
  (setf (dx12-model-tools-driver-blob m) p-blob)
  0)

;; ---- GBV Diagnostics, PageableTools, SwapChainAssistant, Virtualisation & Miscellaneous ----

(defdx12 ("ID3D12GBVDiagnostics" "GetGBVEntireSubresourceStatesData")
    (p-resource p-data data-size)
  "read GPU-based validation tracked states for all subresources of P-RESOURCE"
  (:cost :commands)
  (when (and (/= p-data 0) (>= data-size 4))
    (dx12-store-s32 arena p-data
                    (aref (dx12-model-resource-state m) (dx12-resource-slot p-resource))))
  0)

(defdx12 ("ID3D12GBVDiagnostics" "GetGBVSubresourceState") (p-resource subresource p-data)
  "read GPU-based validation tracked state for SUBRESOURCE of P-RESOURCE"
  (:cost :commands)
  (declare (ignore subresource))
  (dx12-store-s32 arena p-data
                  (aref (dx12-model-resource-state m) (dx12-resource-slot p-resource)))
  0)

(defdx12 ("ID3D12GBVDiagnostics" "GetGBVResourceUniformState") (p-resource p-data)
  "read uniform GBV resource state for P-RESOURCE"
  (:cost :commands)
  (dx12-store-s32 arena p-data
                  (aref (dx12-model-resource-state m) (dx12-resource-slot p-resource)))
  0)

(defdx12 ("ID3D12GBVDiagnostics" "GetGBVResourceInfo")
    (p-resource p-resource-desc p-resource-hash p-subresource-states-byte-offset)
  "query GBV descriptor, hash, and state offset for P-RESOURCE"
  (:cost :commands)
  (let ((slot (dx12-resource-slot p-resource)))
    (when (/= p-resource-desc 0)
      (dx12-out "D3D12_RESOURCE_DESC" p-resource-desc
                "Dimension" (aref (dx12-model-resource-dim m) slot)
                "Width" (aref (dx12-model-resource-width m) slot)
                "Height" (aref (dx12-model-resource-height m) slot)
                "Format" (aref (dx12-model-resource-format m) slot)))
    (dx12-store-u32 arena p-resource-hash (logand p-resource #xFFFFFFFF))
    (dx12-store-u32 arena p-subresource-states-byte-offset (* slot 64)))
  0)

(defdx12 ("ID3D12GBVDiagnostics" "GBVReserved0") ()
  "reserved GPU-based validation diagnostic hook 0"
  (:cost :commands)
  0)

(defdx12 ("ID3D12GBVDiagnostics" "GBVReserved1") ()
  "reserved GPU-based validation diagnostic hook 1"
  (:cost :commands)
  0)

(defdx12 ("ID3D12PageableTools" "GetAllocation") (p-allocation)
  "return the GPU virtual address range backing the active pageable object"
  (:cost :commands)
  (let* ((slot (dx12-model-active-resource m))
         (va (aref (dx12-model-resource-va m) slot))
         (sz (dx12-resource-byte-size (aref (dx12-model-resource-dim m) slot)
                                      (aref (dx12-model-resource-width m) slot)
                                      (aref (dx12-model-resource-height m) slot)
                                      (aref (dx12-model-resource-depth m) slot))))
    (when (/= p-allocation 0)
      (dx12-out "D3D12_GPU_VIRTUAL_ADDRESS_RANGE" p-allocation
                "StartAddress" va
                "SizeInBytes" sz)))
  0)

(defdx12 ("ID3D12SwapChainAssistant" "GetLUID") ()
  "return the adapter LUID associated with the swapchain"
  (:cost :commands)
  (let ((out (dx12-alloc arena "LUID")))
    (dx12-out "LUID" out
              "LowPart" (dx12-model-adapter-luid-lo m)
              "HighPart" (dx12-model-adapter-luid-hi m))
    out))

(defdx12 ("ID3D12SwapChainAssistant" "GetSwapChainObject") (riid ppv)
  "retrieve the underlying DXGI swapchain interface handle"
  (:cost :commands)
  (declare (ignore riid))
  (dx12-store-u64 arena ppv (dx12-alloc-handle m #x5C))
  0)

(defdx12 ("ID3D12SwapChainAssistant" "GetCurrentResourceAndCommandQueue")
    (riid-resource ppv-resource riid-queue ppv-queue)
  "retrieve the current back-buffer resource and presentation queue"
  (:cost :commands)
  (declare (ignore riid-resource riid-queue))
  (dx12-store-u64 arena ppv-resource
                  (logior (ash #x8E 32) (dx12-model-active-resource m)))
  (dx12-store-u64 arena ppv-queue (dx12-alloc-handle m #xC0))
  0)

(defdx12 ("ID3D12SwapChainAssistant" "InsertImplicitSync") ()
  "insert an implicit presentation synchronisation point"
  (:cost :commands)
  (setf (dx12-model-swapchain-sync-count m)
        (1+ (dx12-model-swapchain-sync-count m)))
  0)

(defdx12 ("ID3D12VirtualizationGuestDevice" "ShareWithHost") (p-object p-handle)
  "export a guest resource or fence to the virtualisation host"
  (:cost :commands)
  (declare (ignore p-object))
  (setf (dx12-model-shared-handle-count m) (1+ (dx12-model-shared-handle-count m)))
  (dx12-store-u64 arena p-handle (dx12-alloc-handle m #x77))
  0)

(defdx12 ("ID3D12VirtualizationGuestDevice" "CreateFenceFd") (p-fence fence-value p-fence-fd)
  "export a Linux sync file descriptor for P-FENCE at FENCE-VALUE"
  (:cost :commands)
  (let ((slot (dx12-fence-slot p-fence)))
    (setf (aref (dx12-model-fence-value m) slot) fence-value)
    (dx12-store-s32 arena p-fence-fd (+ 100 slot)))
  0)

(defdx12 ("ID3D12ApplicationIdentity" "SetApplicationIdentity") (p-desc app-id)
  "register application identity descriptor and GUID with the runtime"
  (:cost :commands)
  (declare (ignore app-id))
  (setf (dx12-model-sodb-app-desc m) p-desc)
  0)

(defdx12 ("ID3D12AsyncCommandsFallback" "SetFallbackLayerEnabled") (enable)
  "enable or disable the asynchronous-commands fallback emulation layer"
  (:cost :commands)
  (setf (dx12-model-async-fallback-enabled m) (dx12-bool enable))
  0)

(defdx12 ("ID3D12AsyncCommandsFallback" "GetFallbackLayerEnabled") ()
  "return 1 when the asynchronous-commands fallback layer is enabled, else 0"
  (:cost :commands)
  (dx12-model-async-fallback-enabled m))

(defdx12 ("ID3D12DSRDeviceFactory" "CreateDSRDevice")
    (p-d3d12-device node-mask riid ppv-dsr-device)
  "create a DirectSR super-resolution device bound to P-D3D12-DEVICE"
  (:cost :commands)
  (declare (ignore p-d3d12-device node-mask riid))
  (dx12-store-u64 arena ppv-dsr-device (dx12-alloc-handle m #x58))
  0)

(defdx12 ("ID3D12RuntimeValidationControl" "DisableFailuresFromStricterValidationInAppLocalRuntime")
    (b-disable)
  "toggle stricter validation failure suppression in app-local runtimes"
  (:cost :commands)
  (setf (dx12-model-strict-validation-disabled m) (dx12-bool b-disable)))

(defdx12 ("ID3D12RuntimeValidationControl" "FailuresFromStricterValidationInAppLocalRuntimeDisabled") ()
  "return 1 if stricter runtime validation failures are suppressed, else 0"
  (:cost :commands)
  (dx12-model-strict-validation-disabled m))
