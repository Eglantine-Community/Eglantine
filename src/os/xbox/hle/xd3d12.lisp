;;;; xd3d12.lisp - D3D12_XS: the device object, the frame clock, the telemetry and the refusals, offline (d3d12_xs.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3): src/shims/d3d12_xs_shim.cpp (the entry points named below, their argument
;;;; checks, their codes and what they store), src/shims/d3d12_xs_exports.cpp (D3D12ConfigureVirtualMemoryX's rule and
;;;; the ID3D12Device IID), include/blackwall/gpu/d3d12_xs_abi.h (the records and their field order). The records are
;;;; the shim's own ABI; the console's layouts are not checked against them (*unverified*).
;;;;
;;;; Served in this slice (no GPU and no graphics path):
;;;; - D3D12ConfigureVirtualMemoryX: the shim's rule. A null argument, a flag other than bit 0, or more than 33 units of
;;;;   4 MB is E_INVALIDARG (nothing written); else Result0 and Result1 are 0 and the result is 0x10000000.
;;;; - D3D12XsCreateDevice: a device object of 16 bytes (its vtable and a spare word) on the title's heap. Its address is
;;;;   the device handle of the calls below. Eight devices at most (E_OUTOFMEMORY past that). The riid must be
;;;;   ID3D12Device or IUnknown (else E_NOINTERFACE, *ppDevice 0). Its methods are refused (see the gaps).
;;;; - D3D12XsGetDebugInterface: E_INVALIDARG for a null argument, else E_NOINTERFACE: no debug layer exists here.
;;;; - D3D12XboxSetProcessDebugFlags and D3D12XboxGetProcessDebugFlags: one word for the process.
;;;; - D3D12XboxQueryCapabilities and D3D12XboxQueryBackendInfo: no adapter. RaytracingTier 0, the backend none, the
;;;;   name empty, the shim's render limit 3840 by 2160.
;;;; - The frame clock, a logical one (no clock is read, no wait is done):
;;;;   SetFrameIntervalX keeps the interval and flags (60 Hz at first, as the shim); ScheduleFrameEventX with a null
;;;;   event handle counts the event; WaitFrameEventX and WaitFrameEventXEx issue a token (1 at first, per device);
;;;;   GetFrameStatisticsX reads them; AdvanceFrameBoundary counts the frame; SuspendX and ResumeX set the flag.
;;;; - D3D12XboxPresentX: the shim's checks (a null plane -1, an unknown device -2, a suspended device -4). A flip is
;;;;   counted and its token kept, and it shows the target of the last ClearRenderTargetView through the machine's hook
;;;;   (src/os/xbox/hle/xd3gfx.lisp, docs/xbox-gfx.md); with no presenter the hook shows nothing.
;;;; - D3D12XboxSetTextureSwizzleMode: the mode 1, 5 or 9 is kept for the process (state-wide, not per resource: the
;;;;   resource argument is only checked for null); another mode is -1 and counted.
;;;; - The pacing stats get and reset. The counts are the flips and the refused presents; the timing fields (missed and
;;;;   late frames, the vblank and software waits, the latencies, the budget) are 0 because no clock is read.
;;;; - The telemetry get and reset (TDR, vtable slots, barrier, spill arena, heap placement, shadow sync, tiled
;;;;   textures): the records are zero, which is the truth for a device that has run no command. The vtable slot list is
;;;;   empty: the device methods are refused by one shared thunk, which counts them in its own counter.
;;;; - BlackwallGraphicsCompileCount and BlackwallResetGraphicsCompileCount: no graphics pipeline is compiled here.
;;;;
;;;; Refused (E_NOTIMPL, counted, named once with say). Where E_NOTIMPL is no HRESULT of the call, the refusal returns the
;;;; failing value of that call: 0 for GetDescriptorHandleIncrementSize and BlackwallGetNativeDevice5, -1 for the swizzle
;;;; calls. The list is the slice's gaps; the GPU path will serve them through the abstract graphics state
;;;; (src/core/gfx/gfx.lisp) and the dx12 ISA (src/isa/dx12):
;;;;   BlackwallGetNativeDevice5: no host device exists in this slice; the helper returns null
;;;;   D3D12XboxAcquireShadow: resources, shadows and readbacks: need the GPU path (not in this slice)
;;;;   D3D12XboxBuildRaytracingAccelerationStructure: raytracing: needs the GPU path (not in this slice)
;;;;   D3D12XboxClampIndirectArguments: indirect argument clamping: needs the GPU path (not in this slice)
;;;;   D3D12XboxCreateBindlessRootSignature: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxCreateComputePipelineState: pipeline states and libraries: need the GPU path (not in this slice)
;;;;   D3D12XboxCreateDescriptorHeap: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxCreateDevice: the device's host object: needs the GPU path (not in this slice)
;;;;   D3D12XboxCreateGraphicsPipelineState: pipeline states and libraries: need the GPU path (not in this slice)
;;;;   D3D12XboxCreateGuestDevice: the device's host object: needs the GPU path (not in this slice)
;;;;   D3D12XboxCreatePipelineLibrary: pipeline states and libraries: need the GPU path (not in this slice)
;;;;   D3D12XboxCreateRaytracingPipelineState: raytracing: needs the GPU path (not in this slice)
;;;;   D3D12XboxCreateRootSignature: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxCreateSyntheticDevice: the device's host object: needs the GPU path (not in this slice)
;;;;   D3D12XboxDestroyDescriptorHeap: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxDestroyDevice: the device's host object: needs the GPU path (not in this slice)
;;;;   D3D12XboxDestroyPipelineLibrary: pipeline states and libraries: need the GPU path (not in this slice)
;;;;   D3D12XboxDestroyPipelineState: pipeline states and libraries: need the GPU path (not in this slice)
;;;;   D3D12XboxDestroyRaytracingAccelerationStructure: raytracing: needs the GPU path (not in this slice)
;;;;   D3D12XboxDestroyRootSignature: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxDispatchCompute: draws and dispatches: need the GPU path (not in this slice)
;;;;   D3D12XboxDispatchRays: raytracing: needs the GPU path (not in this slice)
;;;;   D3D12XboxExecuteVulkanBufferCopy: the Vulkan path and the test triangle: need the GPU path (not in this slice)
;;;;   D3D12XboxFormatTdrDiagnostics: TDR text: not in this slice
;;;;   D3D12XboxGetActivePipelineLibrary: pipeline states and libraries: need the GPU path (not in this slice)
;;;;   D3D12XboxGetBindlessRootSignatureObject: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxGetCommandBreadcrumbs: command breadcrumbs: need the command path (not in this slice)
;;;;   D3D12XboxGetDescriptorHandleIncrementSize: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxGetGuestDescriptorHeapMirrorStats: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxGetGuestDescriptorRange: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxGetIndirectClampStats: indirect argument clamping: needs the GPU path (not in this slice)
;;;;   D3D12XboxGetNativeDevice: the device's host object: needs the GPU path (not in this slice)
;;;;   D3D12XboxGetPipelineCacheDirectory: pipeline cache file I/O: not in this slice
;;;;   D3D12XboxGetPipelineCacheStats: pipeline states and libraries: need the GPU path (not in this slice)
;;;;   D3D12XboxGetRaytracingAccelerationStructurePrebuildInfo: raytracing: needs the GPU path (not in this slice)
;;;;   D3D12XboxGetResourceAllocationInfo: resources, shadows and readbacks: need the GPU path (not in this slice)
;;;;   D3D12XboxGetRootBindingInfo: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxGetRootBindingStats: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxGetShaderIdentifier: raytracing: needs the GPU path (not in this slice)
;;;;   D3D12XboxInspectConsoleDescriptor: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxInspectConsoleSampler: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxInspectShader: shader inspection: not described yet
;;;;   D3D12XboxIsKnownDescriptorHandle: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxLoadPipelineCache: pipeline cache file I/O: not in this slice
;;;;   D3D12XboxPlanBindlessRootSignature: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxPresentVulkanFrame: the Vulkan path and the test triangle: need the GPU path (not in this slice)
;;;;   D3D12XboxPresentXParams: present parameters: only D3D12XboxPresentX is served by the null presenter
;;;;   D3D12XboxQueryRaytracingCapabilities: raytracing: needs the GPU path (not in this slice)
;;;;   D3D12XboxReadBackShadow: resources, shadows and readbacks: need the GPU path (not in this slice)
;;;;   D3D12XboxReadBackTexture: resources, shadows and readbacks: need the GPU path (not in this slice)
;;;;   D3D12XboxRegisterResourceRange: resources, shadows and readbacks: need the GPU path (not in this slice)
;;;;   D3D12XboxRenderTestTriangle: the Vulkan path and the test triangle: need the GPU path (not in this slice)
;;;;   D3D12XboxRenderWithPipelineState: draws and dispatches: need the GPU path (not in this slice)
;;;;   D3D12XboxSavePipelineCache: pipeline cache file I/O: not in this slice
;;;;   D3D12XboxSerializePipelineLibrary: pipeline cache file I/O: not in this slice
;;;;   D3D12XboxSetActivePipelineLibrary: pipeline states and libraries: need the GPU path (not in this slice)
;;;;   D3D12XboxSetPipelineCacheDirectory: pipeline cache file I/O: not in this slice
;;;;   D3D12XboxSetRootConstants: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxSetRootDescriptor: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxSetRootTable: root signatures and root bindings: need the GPU path (not in this slice)
;;;;   D3D12XboxStageConsoleDescriptorTable: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxTakeShadowDirtyRanges: resources, shadows and readbacks: need the GPU path (not in this slice)
;;;;   D3D12XboxTraceRayInline: raytracing: needs the GPU path (not in this slice)
;;;;   D3D12XboxUnregisterResourceRange: resources, shadows and readbacks: need the GPU path (not in this slice)
;;;;   D3D12XboxWriteConsoleDescriptor: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XboxWriteConsoleSampler: descriptors and heaps: need the GPU path (not in this slice)
;;;;   D3D12XsCreateRootSignatureDeserializer: the root-signature blob format is not described yet
;;;;   D3D12XsEnableExperimentalFeatures: the device's host object: needs the GPU path (not in this slice)
;;;;   D3D12XsSerializeRootSignature: the root-signature blob format is not described yet
;;;;   D3D12XsSerializeVersionedRootSignature: the root-signature blob format is not described yet
;;;;
;;;; A call the shim answers with a code (-1, -2, -4) returns that code as the shim does, in the low 32 bits of RAX.
;;;; Every state is per process; xd3d12-reset clears it at a boot. The layouts, the codes and the device handle as the
;;;; address of the object are assumptions *(unverified: the console's d3d12_xs.dll was not read)*.

(in-package :os.xbox)

(defconstant +xd3-max+ 8)
(defconstant +xd3-vt-slots+ 136)
(defconstant +xd3-nidx+ 97)                  ; the refusal indices: 0..92 here and in xd3d12r.lisp, 93..96 in xd3gfx.lisp
(defconstant +xd3-i-devm+ 70)
(defconstant +xd3-i-event+ 71)
(defconstant +xd3-i-debug+ 72)
(defconstant +xd3-i-swzset+ 73)
(defconstant +xd3-i-swzget+ 74)
(defconstant +xd3-i-cqnew+ 75)               ; a second command queue (the reference has one queue)
(defconstant +xd3-i-clinit+ 76)              ; a command list with an initial pipeline state (no pipeline path)
(defconstant +xd3-i-clnew+ 77)               ; a second command list (the reference has one open list)
(defconstant +xd3-i-ev+ 78)                  ; SetEventOnCompletion: no event is signalled in this slice
(defconstant +xd3-i-fovf+ 79)                ; a 33rd fence: the reference has 32 slots
(defconstant +xd3-i-alloc+ 80)               ; CreateCommandAllocator: no allocator object (no core)
(defconstant +xd3-i-allocr+ 81)              ; ID3D12CommandAllocator::Reset: no core for the allocator
(defconstant +xd3-i-lreset+ 82)              ; ID3D12GraphicsCommandList::Reset with an initial state
(defconstant +xd3-i-badobj+ 83)              ; a method of a fence, queue or list on another object
(defconstant +xd3-bad-arg+ #xFFFFFFFF)       ; -1: the shim's bad argument
(defconstant +xd3-bad-handle+ #xFFFFFFFE)    ; -2: a handle that is no device
(defconstant +xd3-suspended+ #xFFFFFFFC)     ; -4: a present on a suspended device

(declaim (type (simple-array u32 (97)) *xd3-refused*)
         (type (simple-array u8 (97)) *xd3-said*)
         (type (simple-array u64 (8)) *xd3-dev* *xd3-presented* *xd3-last* *xd3-issued* *xd3-next*)
         (type (simple-array u32 (8)) *xd3-ival* *xd3-iflags* *xd3-susp*)
         (type u32 *xd3-ndev* *xd3-pflags*)
         (type u64 *xd3-vt* *xd3-pace-ok* *xd3-pace-refused* *xd3-epoch* *xd3-scheduled*))
(defparameter *xd3-refused* (make-array 97 :element-type 'u32 :initial-element 0))
(defparameter *xd3-said* (make-array 97 :element-type 'u8 :initial-element 0))
(defparameter *xd3-dev* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *xd3-presented* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *xd3-last* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *xd3-issued* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *xd3-next* (make-array 8 :element-type 'u64 :initial-element 1))
(defparameter *xd3-ival* (make-array 8 :element-type 'u32 :initial-element 1))
(defparameter *xd3-iflags* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xd3-susp* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xd3-ndev* 0)
(defparameter *xd3-pflags* 0)
(defparameter *xd3-vt* 0)
(defparameter *xd3-pace-ok* 0)
(defparameter *xd3-pace-refused* 0)
(defparameter *xd3-epoch* 0)
(defparameter *xd3-scheduled* 0)
(declaim (type u32 *xd3-nq* *xd3-nl*) (type u64 *xd3-vt-fence* *xd3-vt-queue* *xd3-vt-list*))
(defparameter *xd3-nq* 0)
(defparameter *xd3-nl* 0)
(defparameter *xd3-vt-fence* 0)
(defparameter *xd3-vt-queue* 0)
(defparameter *xd3-vt-list* 0)
;; The dx12 reference state the cores act on (src/isa/dx12, xs12's model): one record per process. Its
;; slots are typed, so the cores lower with it. The record is built at load time and not reset at a boot.
(defparameter *xd3-dx12* (isa.dx12::make-dx12-state))

(defun xd3d12-reset ()
  (dotimes (i +xd3-nidx+) (setf (aref *xd3-refused* i) 0 (aref *xd3-said* i) 0))
  (dotimes (i +xd3-max+)
    (setf (aref *xd3-dev* i) 0 (aref *xd3-presented* i) 0 (aref *xd3-last* i) 0 (aref *xd3-issued* i) 0
          (aref *xd3-next* i) 1 (aref *xd3-ival* i) 1 (aref *xd3-iflags* i) 0 (aref *xd3-susp* i) 0))
  (setq *xd3-ndev* 0 *xd3-pflags* 0 *xd3-vt* 0 *xd3-pace-ok* 0 *xd3-pace-refused* 0 *xd3-epoch* 0
        *xd3-scheduled* 0
        *xd3-nq* 0 *xd3-nl* 0 *xd3-vt-fence* 0 *xd3-vt-queue* 0 *xd3-vt-list* 0)
  (xd3g-reset)
  nil)

;;; ---- the refusals: counted, and named once -----------------------------------------------------

(defmacro xd3-refuse (idx text value)
  "count a refusal of IDX, name it once with TEXT (a literal), -> VALUE"
  `(progn (setf (aref *xd3-refused* ,idx) (wrap 32 (+ (aref *xd3-refused* ,idx) 1)))
          (when (= (aref *xd3-said* ,idx) 0)
            (setf (aref *xd3-said* ,idx) 1)
            (say 0 ,text))
          ,value))

(defmacro defxd3-refused (name idx text value)
  "the export NAME (its prototype from the table) refused: VALUE, counted at IDX and named once with TEXT"
  `(defxhle "d3d12_xs.dll" ,name (xd3-refuse ,idx ,text ,value)))

(defmacro xd3-thunk (name)
  `(+ +thunk-base+ (* 16 (hle-resolve ,(import-key-of "d3d12_xs.dll" name)))))

;;; ---- helpers -----------------------------------------------------------------------------------

(defun xd3-zero (addr n)
  "the N bytes at ADDR (a multiple of 8) set to 0"
  (declare (type u64 addr) (type u32 n))
  (dotimes (j (ash n -3)) (mem-write 64 (+ addr (* 8 j)) 0 :le))
  nil)

(defun xd3-clear (out n)
  "a record of N bytes at OUT set to 0 -> the shim's code (-1 for a null OUT, else 0)"
  (declare (type u64 out) (type u32 n))
  (if (= out 0) +xd3-bad-arg+ (progn (xd3-zero out n) 0)))

(defun xd3-slot (h)
  "the slot of the device handle H -> its index, +xd3-max+ when H is no device"
  (declare (type u64 h))
  (let ((r +xd3-max+))
    (declare (type u32 r))
    (dotimes (i *xd3-ndev*)
      (when (and (= r +xd3-max+) (= (aref *xd3-dev* i) h)) (setq r i)))
    r))

(defun xd3-hz (iv)
  "the rate of the interval IV, as the shim maps it (any other value: 60)"
  (declare (type u32 iv))
  (cond ((= iv 4) 120) ((= iv 1) 60) ((= iv 2) 30) ((= iv 3) 24) (t 60)))

(defun xd3-clear-dev (h out n)
  "a record of N bytes for the device H -> the shim's code"
  (declare (type u64 h out) (type u32 n))
  (cond ((= out 0) +xd3-bad-arg+)
        ((= (xd3-slot h) +xd3-max+) +xd3-bad-handle+)
        (t (xd3-zero out n) 0)))

(defun xd3-set-susp (h v)
  (declare (type u64 h) (type u32 v))
  (let ((s (xd3-slot h)))
    (declare (type u32 s))
    (if (= s +xd3-max+) +xd3-bad-handle+ (progn (setf (aref *xd3-susp* s) v) 0))))

(defun xd3-wait (h out)
  "the next frame token of the device H, written to OUT"
  (declare (type u64 h out))
  (let ((s (xd3-slot h)))
    (declare (type u32 s))
    (cond ((= out 0) +xd3-bad-arg+)
          ((= s +xd3-max+) +xd3-bad-handle+)
          (t (let ((tok (aref *xd3-next* s)))
               (declare (type u64 tok))
               (setf (aref *xd3-next* s) (wrap 64 (+ tok 1)) (aref *xd3-issued* s) tok)
               (mem-write 64 out tok :le)
               0)))))

(defun xd3-frame-stats (h out)
  (declare (type u64 h out))
  (let ((s (xd3-slot h)))
    (declare (type u32 s))
    (cond ((= out 0) +xd3-bad-arg+)
          ((= s +xd3-max+) +xd3-bad-handle+)
          (t (mem-write 64 out (aref *xd3-presented* s) :le)
             (mem-write 64 (+ out 8) (aref *xd3-last* s) :le)
             (mem-write 64 (+ out 16) (aref *xd3-issued* s) :le)
             (mem-write 32 (+ out 24) (xd3-hz (aref *xd3-ival* s)) :le)
             (mem-write 32 (+ out 28) (aref *xd3-susp* s) :le)
             (mem-write 64 (+ out 32) 0 :le)
             0))))

(defun xd3-present (h plane)
  "one flip of the device H from PLANE (a D3D12XBOX_PRESENT_PLANE_PARAMETERS): counted, and the last cleared target shown (xd3gfx.lisp)"
  (declare (type u64 h plane))
  (let ((s (xd3-slot h)))
    (declare (type u32 s))
    (cond ((= plane 0) +xd3-bad-arg+)
          ((= s +xd3-max+) +xd3-bad-handle+)
          ((/= (aref *xd3-susp* s) 0)
           (setq *xd3-pace-refused* (wrap 64 (+ *xd3-pace-refused* 1)))
           +xd3-suspended+)
          (t (setf (aref *xd3-last* s) (mem-read 64 (+ plane 8) :le)
                   (aref *xd3-presented* s) (wrap 64 (+ (aref *xd3-presented* s) 1)))
             (setq *xd3-pace-ok* (wrap 64 (+ *xd3-pace-ok* 1)))
             (xd3g-show-last)
             0))))

(defun xd3-configure-vm (p)
  "D3D12ConfigureVirtualMemoryX's rule on the record at P"
  (declare (type u64 p))
  (cond ((= p 0) +e-invalidarg+)
        ((/= (logand (mem-read 32 p :le) #xFFFFFFFE) 0) +e-invalidarg+)
        ((> (mem-read 32 (+ p 4) :le) 33) +e-invalidarg+)
        (t (mem-write 64 (+ p 16) 0 :le)
           (mem-write 64 (+ p 24) 0 :le)
           #x10000000)))

;;; ---- the objects the device creates: each a 16-byte guest object [vtable, tagged handle] --------

(defun xd3-vt-new ()
  "a vtable of +xd3-vt-slots+ slots, each the refusal thunk and IUnknown's three the device's -> its address (0 when full)"
  (let ((v (heap-alloc (* 8 +xd3-vt-slots+))))
    (declare (type u64 v))
    (when (/= v 0)
      (dotimes (j +xd3-vt-slots+)
        (mem-write 64 (+ v (* 8 j)) (xd3-thunk "$xd3d12$notimpl") :le))
      (mem-write 64 v (xd3-thunk "$xd3d12$QueryInterface") :le)
      (mem-write 64 (+ v 8) (xd3-thunk "$xd3d12$AddRef") :le)
      (mem-write 64 (+ v 16) (xd3-thunk "$xd3d12$Release") :le))
    v))

(defun xd3-obj-new (vt h)
  "a 16-byte object with vtable VT and tagged handle H -> its address (0 when the heap is full)"
  (declare (type u64 vt h))
  (let ((o (heap-alloc 16)))
    (declare (type u64 o))
    (when (/= o 0)
      (mem-write 64 o vt :le)
      (mem-write 64 (+ o 8) h :le))
    o))

(defun xd3-obj-handle (obj vt)
  "the tagged handle of OBJ when its vtable is VT, else 0"
  (declare (type u64 obj vt))
  (if (and (/= obj 0) (= (mem-read 64 obj :le) vt)) (mem-read 64 (+ obj 8) :le) 0))

;;; ---- the fence object and the device's CreateFence (device slot 36; Blackwall's d3d12_xs proxy) --------

(defun xd3-fence-vt ()
  "the ID3D12Fence vtable (GetCompletedValue 8, SetEventOnCompletion 9, Signal 10), made once -> its address"
  (when (= *xd3-vt-fence* 0)
    (let ((v (xd3-vt-new)))
      (declare (type u64 v))
      (when (/= v 0)
        (mem-write 64 (+ v 64) (xd3-thunk "$xd3d12$FenceGetCompletedValue") :le)
        (mem-write 64 (+ v 72) (xd3-thunk "$xd3d12$FenceSetEventOnCompletion") :le)
        (mem-write 64 (+ v 80) (xd3-thunk "$xd3d12$FenceSignal") :le)
        (setq *xd3-vt-fence* v))))
  *xd3-vt-fence*)

(defun xd3-fence-slot-of (obj)
  "the reference state's fence slot of the fence object OBJ, or 255 when OBJ is no fence"
  (declare (type u64 obj))
  (if (= *xd3-vt-fence* 0)
      255
      (let ((h (xd3-obj-handle obj *xd3-vt-fence*)))
        (declare (type u64 h))
        (if (= h 0) 255 (isa.dx12::dx12-fence-slot h)))))

(defun xd3-create-fence (this initial flags riid pp)
  "ID3D12Device::CreateFence: a fence of the reference state, its object written to PP"
  (declare (type u64 this initial riid pp) (type u32 flags))
  (cond ((or (= pp 0) (= riid 0)) +e-invalidarg+)
        ((= (xd3-slot this) +xd3-max+) (mem-write 64 pp 0 :le) +e-invalidarg+)
        ((not (or (guid-is riid "00000000-0000-0000-C000-000000000046")
                  (guid-is riid "0a753dcf-c4d8-4b91-adf6-be5a60d95a76")))
         (mem-write 64 pp 0 :le)
         +e-nointerface+)
        ((>= (isa.dx12::dx12-state-fence-count *xd3-dx12*) 32)
         (mem-write 64 pp 0 :le)
         (xd3-refuse +xd3-i-fovf+
                     "d3d12_xs: CreateFence refused (E_OUTOFMEMORY): the reference state has 32 fence slots, a 33rd would alias one"
                     +e-outofmemory+))
        (t (let* ((h (isa.dx12:dx12-register-fence *xd3-dx12* initial flags))
                  (o (xd3-obj-new (xd3-fence-vt) h)))
             (declare (type u64 h o))
             (if (= o 0)
                 (progn (mem-write 64 pp 0 :le) +e-outofmemory+)
                 (progn (mem-write 64 pp o :le) 0))))))

(defun xd3-install-device-slots (v)
  "the device vtable V's slots this part serves (CreateCommandQueue 8, CreateCommandList 12, CreateFence 36); the others stay the refusal thunk"
  (declare (type u64 v))
  (mem-write 64 (+ v (* 8 8)) (xd3-thunk "$xd3d12$CreateCommandQueue") :le)
  (mem-write 64 (+ v (* 8 12)) (xd3-thunk "$xd3d12$CreateCommandList") :le)
  (mem-write 64 (+ v (* 8 36)) (xd3-thunk "$xd3d12$CreateFence") :le)
  (xd3r-install-device-slots v)
  nil)

(defxhle "d3d12_xs.dll" "$xd3d12$CreateFence" :ret :u64
  :args ((this :addr) (initial :u64) (flags :u32) (riid :addr) (pp :addr))
  (xd3-create-fence this initial flags riid pp))

(defxhle "d3d12_xs.dll" "$xd3d12$FenceGetCompletedValue" :ret :u64 :args ((this :addr))
  (let ((slot (xd3-fence-slot-of this)))
    (declare (type u64 slot))
    (if (= slot 255)
        (xd3-refuse +xd3-i-badobj+
                    "d3d12_xs: ID3D12Fence::GetCompletedValue on an object that is no fence (0 returned)" 0)
        (isa.dx12:dx12-fence-completed *xd3-dx12* slot))))

(defxhle "d3d12_xs.dll" "$xd3d12$FenceSetEventOnCompletion" :ret :u64 :args ()
  (xd3-refuse +xd3-i-ev+
              "d3d12_xs: ID3D12Fence::SetEventOnCompletion refused (E_NOTIMPL): no event is signalled in this slice"
              +e-notimpl+))

(defxhle "d3d12_xs.dll" "$xd3d12$FenceSignal" :ret :u64 :args ((this :addr) (value :u64))
  (let ((slot (xd3-fence-slot-of this)))
    (declare (type u64 slot))
    (if (= slot 255)
        +e-invalidarg+
        (isa.dx12:dx12-fence-set-value *xd3-dx12* slot value))))

;;; ---- the queue object and the device's CreateCommandQueue (device slot 8) ------------------------

(defun xd3-queue-vt ()
  "the ID3D12CommandQueue vtable (ExecuteCommandLists 10, Signal 14, Wait 15), made once -> its address"
  (when (= *xd3-vt-queue* 0)
    (let ((v (xd3-vt-new)))
      (declare (type u64 v))
      (when (/= v 0)
        (mem-write 64 (+ v 80) (xd3-thunk "$xd3d12$QueueExecuteCommandLists") :le)
        (mem-write 64 (+ v 112) (xd3-thunk "$xd3d12$QueueSignal") :le)
        (mem-write 64 (+ v 120) (xd3-thunk "$xd3d12$QueueWait") :le)
        (setq *xd3-vt-queue* v))))
  *xd3-vt-queue*)

(defun xd3-create-queue (this pdesc riid pp)
  "ID3D12Device::CreateCommandQueue: the reference's one queue, decoded from the guest descriptor"
  (declare (type u64 this pdesc riid pp))
  (cond ((or (= pp 0) (= riid 0)) +e-invalidarg+)
        ((or (= pdesc 0) (= (xd3-slot this) +xd3-max+))
         (mem-write 64 pp 0 :le)
         +e-invalidarg+)
        ((not (or (guid-is riid "00000000-0000-0000-C000-000000000046")
                  (guid-is riid "0ec870a6-5d7e-4c22-8cfc-5baae07616ed")))
         (mem-write 64 pp 0 :le)
         +e-nointerface+)
        ((/= *xd3-nq* 0)
         (mem-write 64 pp 0 :le)
         (xd3-refuse +xd3-i-cqnew+
                     "d3d12_xs: CreateCommandQueue refused (E_NOTIMPL): the reference state has one queue, a second would share its counters"
                     +e-notimpl+))
        (t
         ;; D3D12_COMMAND_QUEUE_DESC: Type, Priority, Flags (UINT, INT, UINT) at 0, 4, 8 [D3D12SPEC] (*unverified* here)
         (isa.dx12:dx12-queue-set-desc *xd3-dx12* (mem-read 32 pdesc :le)
                                       (mem-read 32 (+ pdesc 4) :le) (mem-read 32 (+ pdesc 8) :le))
         (let* ((h (isa.dx12:dx12-alloc-handle *xd3-dx12* #xC0))
                (o (xd3-obj-new (xd3-queue-vt) h)))
           (declare (type u64 h o))
           (if (= o 0)
               (progn (mem-write 64 pp 0 :le) +e-outofmemory+)
               (progn (setq *xd3-nq* (+ *xd3-nq* 1))
                      (mem-write 64 pp o :le)
                      0))))))

(defxhle "d3d12_xs.dll" "$xd3d12$CreateCommandQueue" :ret :u64
  :args ((this :addr) (pdesc :addr) (riid :addr) (pp :addr))
  (xd3-create-queue this pdesc riid pp))

(defxhle "d3d12_xs.dll" "$xd3d12$QueueExecuteCommandLists" :ret :u64 :args ((this :addr) (num :u32))
  (if (= (xd3-obj-handle this *xd3-vt-queue*) 0)
      (xd3-refuse +xd3-i-badobj+ "d3d12_xs: ExecuteCommandLists on an object that is no queue (ignored)" 0)
      (progn (isa.dx12:dx12-queue-execute *xd3-dx12* num) 0)))

(defxhle "d3d12_xs.dll" "$xd3d12$QueueSignal" :ret :u64 :args ((this :addr) (pfence :addr) (value :u64))
  (let ((slot (xd3-fence-slot-of pfence)))
    (declare (type u64 slot))
    (cond ((= (xd3-obj-handle this *xd3-vt-queue*) 0) +e-invalidarg+)
          ((= slot 255) +e-invalidarg+)
          (t (isa.dx12:dx12-queue-signal *xd3-dx12* slot value)))))

(defxhle "d3d12_xs.dll" "$xd3d12$QueueWait" :ret :u64 :args ((this :addr) (pfence :addr) (value :u64))
  (let ((slot (xd3-fence-slot-of pfence)))
    (declare (type u64 slot))
    (cond ((= (xd3-obj-handle this *xd3-vt-queue*) 0) +e-invalidarg+)
          ((= slot 255) +e-invalidarg+)
          (t (isa.dx12:dx12-queue-wait *xd3-dx12* slot value)))))

;;; ---- the command list object and the device's CreateCommandList (device slot 12) ---------------

(defun xd3-list-vt ()
  "the ID3D12GraphicsCommandList vtable (Close 9, Reset 10) [Blackwall's CmdList proxy], made once -> its address"
  (when (= *xd3-vt-list* 0)
    (let ((v (xd3-vt-new)))
      (declare (type u64 v))
      (when (/= v 0)
        (xd3g-install-list-slots v)
        (setq *xd3-vt-list* v))))
  *xd3-vt-list*)

(defun xd3-create-list (this type pinit riid pp)
  "ID3D12Device::CreateCommandList: the reference's one open list of TYPE, its object written to PP"
  (declare (type u64 this pinit riid pp) (type u32 type))
  (cond ((or (= pp 0) (= riid 0)) +e-invalidarg+)
        ((= (xd3-slot this) +xd3-max+) (mem-write 64 pp 0 :le) +e-invalidarg+)
        ((not (or (guid-is riid "00000000-0000-0000-C000-000000000046")
                  (guid-is riid "5b160d0f-ac1b-4185-8ba8-b3ae42a5a455")))
         (mem-write 64 pp 0 :le)
         +e-nointerface+)
        ((/= pinit 0)
         (mem-write 64 pp 0 :le)
         (xd3-refuse +xd3-i-clinit+
                     "d3d12_xs: CreateCommandList refused (E_NOTIMPL): an initial pipeline state needs the pipeline path (not in this slice)"
                     +e-notimpl+))
        ((/= *xd3-nl* 0)
         (mem-write 64 pp 0 :le)
         (xd3-refuse +xd3-i-clnew+
                     "d3d12_xs: CreateCommandList refused (E_NOTIMPL): the reference state has one open list, a second would share its flag and counters"
                     +e-notimpl+))
        (t (isa.dx12:dx12-cmdlist-open-as *xd3-dx12* type)
           (let* ((h (isa.dx12:dx12-alloc-handle *xd3-dx12* #xC1))
                  (o (xd3-obj-new (xd3-list-vt) h)))
             (declare (type u64 h o))
             (if (= o 0)
                 (progn (mem-write 64 pp 0 :le) +e-outofmemory+)
                 (progn (setq *xd3-nl* (+ *xd3-nl* 1))
                        (mem-write 64 pp o :le)
                        0))))))

(defxhle "d3d12_xs.dll" "$xd3d12$CreateCommandList" :ret :u64
  :args ((this :addr) (node-mask :u32) (type :u32) (palloc :addr) (pinit :addr) (riid :addr) (pp :addr))
  (xd3-create-list this type pinit riid pp))

(defxhle "d3d12_xs.dll" "$xd3d12$ListClose" :ret :u64 :args ((this :addr))
  (if (= (xd3-obj-handle this *xd3-vt-list*) 0)
      +e-invalidarg+
      (isa.dx12:dx12-cmdlist-close *xd3-dx12*)))

(defxhle "d3d12_xs.dll" "$xd3d12$ListReset" :ret :u64 :args ((this :addr) (palloc :addr) (pinit :addr))
  (cond ((= (xd3-obj-handle this *xd3-vt-list*) 0) +e-invalidarg+)
        ((/= pinit 0)
         (xd3-refuse +xd3-i-lreset+
                     "d3d12_xs: ID3D12GraphicsCommandList::Reset refused (E_NOTIMPL): an initial pipeline state needs the pipeline path (not in this slice)"
                     +e-notimpl+))
        (t (isa.dx12:dx12-cmdlist-reset *xd3-dx12*)
           0)))

;;; ---- the device object: IUnknown, then the refused methods ---------------------------------------

(defxhle "d3d12_xs.dll" "$xd3d12$QueryInterface" :ret :u64 :args ((this :addr) (riid :addr) (out :addr))
  (cond ((= out 0) +e-pointer+)
        ((= riid 0) (progn (mem-write 64 out 0 :le) +e-pointer+))
        ((or (guid-is riid "189819f1-1db6-4b57-be54-1821339b85f7")
             (guid-is riid "00000000-0000-0000-C000-000000000046"))
         (mem-write 64 out this :le)
         0)
        (t (mem-write 64 out 0 :le) +e-nointerface+)))

(defxhle "d3d12_xs.dll" "$xd3d12$AddRef" :ret :u64 :args ((this :addr)) 1)
(defxhle "d3d12_xs.dll" "$xd3d12$Release" :ret :u64 :args ((this :addr)) 1)

(defxhle "d3d12_xs.dll" "$xd3d12$notimpl" :ret :u64 :args ()
  (xd3-refuse +xd3-i-devm+
              "d3d12_xs: a device method refused (E_NOTIMPL): the device's methods need the GPU path (not in this slice)"
              +e-notimpl+))

(defun xd3-vtable ()
  "the device vtable, made at the first device -> its address, 0 when the heap is full"
  (when (= *xd3-vt* 0)
    (let ((v (heap-alloc (* 8 +xd3-vt-slots+))))
      (declare (type u64 v))
      (when (/= v 0)
        (mem-write 64 v (xd3-thunk "$xd3d12$QueryInterface") :le)
        (mem-write 64 (+ v 8) (xd3-thunk "$xd3d12$AddRef") :le)
        (mem-write 64 (+ v 16) (xd3-thunk "$xd3d12$Release") :le)
        (dotimes (j (- +xd3-vt-slots+ 3))
          (mem-write 64 (+ v (* 8 (+ j 3))) (xd3-thunk "$xd3d12$notimpl") :le))
        (xd3-install-device-slots v)
        (setq *xd3-vt* v))))
  *xd3-vt*)

(defun xd3-create (riid pp)
  "D3D12XsCreateDevice's checks and the new device object written to PP"
  (declare (type u64 riid pp))
  (cond ((or (= riid 0) (= pp 0)) +e-invalidarg+)
        ((= *xd3-ndev* +xd3-max+) (mem-write 64 pp 0 :le) +e-outofmemory+)
        ((not (or (guid-is riid "189819f1-1db6-4b57-be54-1821339b85f7")
                  (guid-is riid "00000000-0000-0000-C000-000000000046")))
         (mem-write 64 pp 0 :le)
         +e-nointerface+)
        (t (let ((o (heap-alloc 16)) (vt (xd3-vtable)))
             (declare (type u64 o vt))
             (if (or (= o 0) (= vt 0))
                 (progn (mem-write 64 pp 0 :le) +e-outofmemory+)
                 (let ((i *xd3-ndev*))
                   (declare (type u32 i))
                   (mem-write 64 o vt :le)
                   (setf (aref *xd3-dev* i) o)
                   (setq *xd3-ndev* (+ i 1))
                   (mem-write 64 pp o :le)
                   0))))))

;;; ---- the exports served here -------------------------------------------------------------------

(defxhle "d3d12_xs.dll" "D3D12ConfigureVirtualMemoryX" (xd3-configure-vm p-config))

(defxhle "d3d12_xs.dll" "D3D12XsCreateDevice" (xd3-create riid pp-device))

(defxhle "d3d12_xs.dll" "D3D12XsGetDebugInterface"
  (if (or (= riid 0) (= ppv-debug 0))
      +e-invalidarg+
      (progn (mem-write 64 ppv-debug 0 :le)
             (xd3-refuse +xd3-i-debug+
                         "d3d12_xs: D3D12XsGetDebugInterface: no debug layer in this slice (E_NOINTERFACE)"
                         +e-nointerface+))))

(defxhle "d3d12_xs.dll" "D3D12XboxSetProcessDebugFlags"
  (setq *xd3-pflags* (wrap 32 flags)))

(defxhle "d3d12_xs.dll" "D3D12XboxGetProcessDebugFlags" *xd3-pflags*)

(defxhle "d3d12_xs.dll" "D3D12XboxQueryCapabilities"
  (cond ((= out-caps 0) +xd3-bad-arg+)
        ((= (xd3-slot device-handle) +xd3-max+) +xd3-bad-handle+)
        (t (xd3-zero out-caps 144)
           (mem-write 32 (+ out-caps 8) 3840 :le)
           (mem-write 32 (+ out-caps 12) 2160 :le)
           0)))

(defxhle "d3d12_xs.dll" "D3D12XboxQueryBackendInfo" (xd3-clear-dev device-handle out-info 152))

(defxhle "d3d12_xs.dll" "D3D12XboxSetFrameIntervalX"
  (let ((s (xd3-slot device-handle)))
    (declare (type u32 s))
    (if (= s +xd3-max+)
        +xd3-bad-handle+
        (progn (setf (aref *xd3-ival* s) (wrap 32 interval)
                     (aref *xd3-iflags* s) (wrap 32 flags))
               0))))

(defxhle "d3d12_xs.dll" "D3D12XboxScheduleFrameEventX"
  (let ((s (xd3-slot device-handle)))
    (declare (type u32 s))
    (cond ((= s +xd3-max+) +xd3-bad-handle+)
          ((/= event-handle 0)
           (xd3-refuse +xd3-i-event+
                       "d3d12_xs: D3D12XboxScheduleFrameEventX with an event handle refused (E_NOTIMPL): no event is signalled in this slice"
                       +e-notimpl+))
          (t (setq *xd3-scheduled* (wrap 64 (+ *xd3-scheduled* 1)))
             0))))

(defxhle "d3d12_xs.dll" "D3D12XboxWaitFrameEventX" (xd3-wait device-handle out-frame-token))

(defxhle "d3d12_xs.dll" "D3D12XboxWaitFrameEventXEx" (xd3-wait device-handle out-frame-token))

(defxhle "d3d12_xs.dll" "D3D12XboxGetFrameStatisticsX" (xd3-frame-stats device-handle out-stats))

(defxhle "d3d12_xs.dll" "D3D12XboxAdvanceFrameBoundary"
  (progn (setq *xd3-epoch* (wrap 64 (+ *xd3-epoch* 1)))
         0))

(defxhle "d3d12_xs.dll" "D3D12XboxSuspendX" (xd3-set-susp device-handle 1))

(defxhle "d3d12_xs.dll" "D3D12XboxResumeX" (xd3-set-susp device-handle 0))

(defxhle "d3d12_xs.dll" "D3D12XboxPresentX" (xd3-present device-handle plane))

(defxhle "d3d12_xs.dll" "D3D12XboxGetPresentPacingStats"
  (if (= out-stats 0)
      +xd3-bad-arg+
      (progn (xd3-zero out-stats 96)
             (mem-write 64 out-stats *xd3-pace-ok* :le)
             (mem-write 64 (+ out-stats 8) *xd3-pace-refused* :le)
             0)))

(defxhle "d3d12_xs.dll" "D3D12XboxResetPresentPacingStats"
  (progn (setq *xd3-pace-ok* 0 *xd3-pace-refused* 0)
         0))

(defxhle "d3d12_xs.dll" "D3D12XboxGetTdrDiagnostics" (xd3-clear-dev device-handle out-diagnostics 128))

(defxhle "d3d12_xs.dll" "D3D12XboxResetTdrDiagnostics"
  (if (= (xd3-slot device-handle) +xd3-max+) +xd3-bad-handle+ 0))

(defxhle "d3d12_xs.dll" "D3D12XboxGetVtableSlotTelemetry"
  (progn (when (/= out-count 0) (mem-write 32 out-count 0 :le))
         0))

(defxhle "d3d12_xs.dll" "D3D12XboxResetVtableSlotTelemetry" 0)

(defxhle "d3d12_xs.dll" "D3D12XboxGetBarrierStats" (xd3-clear out-stats 32))

(defxhle "d3d12_xs.dll" "D3D12XboxGetSpillArenaStats" (xd3-clear out-stats 24))

(defxhle "d3d12_xs.dll" "D3D12XboxGetHeapPlacementStats" (xd3-clear out-stats 240))

(defxhle "d3d12_xs.dll" "D3D12XboxGetShadowSyncStats" (xd3-clear out-stats 160))

(defxhle "d3d12_xs.dll" "D3D12XboxGetTiledTextureStats" (xd3-clear out-stats 144))

;; the mode is one for the whole state (dx12-state's texture-swizzle-mode), not per resource: a gap, see xd3d12's header
(defxhle "d3d12_xs.dll" "D3D12XboxSetTextureSwizzleMode"
  (cond ((= resource 0) +xd3-bad-arg+)
        ((or (= xg-swizzle-mode 1) (= xg-swizzle-mode 5) (= xg-swizzle-mode 9))
         (setf (isa.dx12::dx12-state-texture-swizzle-mode *xd3-dx12*) xg-swizzle-mode)
         0)
        (t (xd3-refuse +xd3-i-swzset+
                       "d3d12_xs: D3D12XboxSetTextureSwizzleMode refused (-1): the surface layouts hold the modes 1, 5 and 9 only"
                       +xd3-bad-arg+))))

(defxhle "d3d12_xs.dll" "D3D12XboxGetTextureSwizzleMode"
  (xd3-refuse +xd3-i-swzget+
              "d3d12_xs: D3D12XboxGetTextureSwizzleMode refused (-1): the mode is not read back in this slice"
              +xd3-bad-arg+))

(defxhle "d3d12_xs.dll" "BlackwallGraphicsCompileCount" 0)

(defxhle "d3d12_xs.dll" "BlackwallResetGraphicsCompileCount" nil)

;;; ---- the refused exports: each returns its failing value, is counted and named once ------------

(defxd3-refused "BlackwallGetNativeDevice5" 0 "d3d12_xs: BlackwallGetNativeDevice5 refused (returns 0): no host device exists in this slice; the helper returns null" 0)
(defxd3-refused "D3D12XboxAcquireShadow" 1 "d3d12_xs: D3D12XboxAcquireShadow refused (E_NOTIMPL): resources, shadows and readbacks: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxBuildRaytracingAccelerationStructure" 2 "d3d12_xs: D3D12XboxBuildRaytracingAccelerationStructure refused (E_NOTIMPL): raytracing: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxClampIndirectArguments" 3 "d3d12_xs: D3D12XboxClampIndirectArguments refused (E_NOTIMPL): indirect argument clamping: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateBindlessRootSignature" 4 "d3d12_xs: D3D12XboxCreateBindlessRootSignature refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateComputePipelineState" 5 "d3d12_xs: D3D12XboxCreateComputePipelineState refused (E_NOTIMPL): pipeline states and libraries: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateDescriptorHeap" 6 "d3d12_xs: D3D12XboxCreateDescriptorHeap refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateDevice" 7 "d3d12_xs: D3D12XboxCreateDevice refused (E_NOTIMPL): the device's host object: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateGraphicsPipelineState" 8 "d3d12_xs: D3D12XboxCreateGraphicsPipelineState refused (E_NOTIMPL): pipeline states and libraries: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateGuestDevice" 9 "d3d12_xs: D3D12XboxCreateGuestDevice refused (E_NOTIMPL): the device's host object: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreatePipelineLibrary" 10 "d3d12_xs: D3D12XboxCreatePipelineLibrary refused (E_NOTIMPL): pipeline states and libraries: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateRaytracingPipelineState" 11 "d3d12_xs: D3D12XboxCreateRaytracingPipelineState refused (E_NOTIMPL): raytracing: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateRootSignature" 12 "d3d12_xs: D3D12XboxCreateRootSignature refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxCreateSyntheticDevice" 13 "d3d12_xs: D3D12XboxCreateSyntheticDevice refused (E_NOTIMPL): the device's host object: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxDestroyDescriptorHeap" 14 "d3d12_xs: D3D12XboxDestroyDescriptorHeap refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxDestroyDevice" 15 "d3d12_xs: D3D12XboxDestroyDevice refused (E_NOTIMPL): the device's host object: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxDestroyPipelineLibrary" 16 "d3d12_xs: D3D12XboxDestroyPipelineLibrary refused (E_NOTIMPL): pipeline states and libraries: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxDestroyPipelineState" 17 "d3d12_xs: D3D12XboxDestroyPipelineState refused (E_NOTIMPL): pipeline states and libraries: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxDestroyRaytracingAccelerationStructure" 18 "d3d12_xs: D3D12XboxDestroyRaytracingAccelerationStructure refused (E_NOTIMPL): raytracing: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxDestroyRootSignature" 19 "d3d12_xs: D3D12XboxDestroyRootSignature refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxDispatchCompute" 20 "d3d12_xs: D3D12XboxDispatchCompute refused (E_NOTIMPL): draws and dispatches: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxDispatchRays" 21 "d3d12_xs: D3D12XboxDispatchRays refused (E_NOTIMPL): raytracing: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxExecuteVulkanBufferCopy" 22 "d3d12_xs: D3D12XboxExecuteVulkanBufferCopy refused (E_NOTIMPL): the Vulkan path and the test triangle: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxFormatTdrDiagnostics" 23 "d3d12_xs: D3D12XboxFormatTdrDiagnostics refused (E_NOTIMPL): TDR text: not in this slice" +e-notimpl+)
(defxd3-refused "D3D12XboxGetActivePipelineLibrary" 24 "d3d12_xs: D3D12XboxGetActivePipelineLibrary refused (E_NOTIMPL): pipeline states and libraries: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetBindlessRootSignatureObject" 25 "d3d12_xs: D3D12XboxGetBindlessRootSignatureObject refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetCommandBreadcrumbs" 26 "d3d12_xs: D3D12XboxGetCommandBreadcrumbs refused (E_NOTIMPL): command breadcrumbs: need the command path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetDescriptorHandleIncrementSize" 27 "d3d12_xs: D3D12XboxGetDescriptorHandleIncrementSize refused (returns 0): descriptors and heaps: need the GPU path (not in this slice)" 0)
(defxd3-refused "D3D12XboxGetGuestDescriptorHeapMirrorStats" 28 "d3d12_xs: D3D12XboxGetGuestDescriptorHeapMirrorStats refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetGuestDescriptorRange" 29 "d3d12_xs: D3D12XboxGetGuestDescriptorRange refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetIndirectClampStats" 30 "d3d12_xs: D3D12XboxGetIndirectClampStats refused (E_NOTIMPL): indirect argument clamping: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetNativeDevice" 31 "d3d12_xs: D3D12XboxGetNativeDevice refused (E_NOTIMPL): the device's host object: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetPipelineCacheDirectory" 32 "d3d12_xs: D3D12XboxGetPipelineCacheDirectory refused (E_NOTIMPL): pipeline cache file I/O: not in this slice" +e-notimpl+)
(defxd3-refused "D3D12XboxGetPipelineCacheStats" 33 "d3d12_xs: D3D12XboxGetPipelineCacheStats refused (E_NOTIMPL): pipeline states and libraries: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetRaytracingAccelerationStructurePrebuildInfo" 34 "d3d12_xs: D3D12XboxGetRaytracingAccelerationStructurePrebuildInfo refused (E_NOTIMPL): raytracing: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetResourceAllocationInfo" 35 "d3d12_xs: D3D12XboxGetResourceAllocationInfo refused (E_NOTIMPL): resources, shadows and readbacks: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetRootBindingInfo" 36 "d3d12_xs: D3D12XboxGetRootBindingInfo refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetRootBindingStats" 37 "d3d12_xs: D3D12XboxGetRootBindingStats refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxGetShaderIdentifier" 38 "d3d12_xs: D3D12XboxGetShaderIdentifier refused (E_NOTIMPL): raytracing: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxInspectConsoleDescriptor" 39 "d3d12_xs: D3D12XboxInspectConsoleDescriptor refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxInspectConsoleSampler" 40 "d3d12_xs: D3D12XboxInspectConsoleSampler refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxInspectShader" 41 "d3d12_xs: D3D12XboxInspectShader refused (E_NOTIMPL): shader inspection: not described yet" +e-notimpl+)
(defxd3-refused "D3D12XboxIsKnownDescriptorHandle" 42 "d3d12_xs: D3D12XboxIsKnownDescriptorHandle refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxLoadPipelineCache" 43 "d3d12_xs: D3D12XboxLoadPipelineCache refused (E_NOTIMPL): pipeline cache file I/O: not in this slice" +e-notimpl+)
(defxd3-refused "D3D12XboxPlanBindlessRootSignature" 44 "d3d12_xs: D3D12XboxPlanBindlessRootSignature refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxPresentVulkanFrame" 45 "d3d12_xs: D3D12XboxPresentVulkanFrame refused (E_NOTIMPL): the Vulkan path and the test triangle: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxPresentXParams" 46 "d3d12_xs: D3D12XboxPresentXParams refused (E_NOTIMPL): present parameters: only D3D12XboxPresentX is served by the null presenter" +e-notimpl+)
(defxd3-refused "D3D12XboxQueryRaytracingCapabilities" 47 "d3d12_xs: D3D12XboxQueryRaytracingCapabilities refused (E_NOTIMPL): raytracing: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxReadBackShadow" 48 "d3d12_xs: D3D12XboxReadBackShadow refused (E_NOTIMPL): resources, shadows and readbacks: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxReadBackTexture" 49 "d3d12_xs: D3D12XboxReadBackTexture refused (E_NOTIMPL): resources, shadows and readbacks: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxRegisterResourceRange" 50 "d3d12_xs: D3D12XboxRegisterResourceRange refused (E_NOTIMPL): resources, shadows and readbacks: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxRenderTestTriangle" 51 "d3d12_xs: D3D12XboxRenderTestTriangle refused (E_NOTIMPL): the Vulkan path and the test triangle: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxRenderWithPipelineState" 52 "d3d12_xs: D3D12XboxRenderWithPipelineState refused (E_NOTIMPL): draws and dispatches: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxSavePipelineCache" 53 "d3d12_xs: D3D12XboxSavePipelineCache refused (E_NOTIMPL): pipeline cache file I/O: not in this slice" +e-notimpl+)
(defxd3-refused "D3D12XboxSerializePipelineLibrary" 54 "d3d12_xs: D3D12XboxSerializePipelineLibrary refused (E_NOTIMPL): pipeline cache file I/O: not in this slice" +e-notimpl+)
(defxd3-refused "D3D12XboxSetActivePipelineLibrary" 55 "d3d12_xs: D3D12XboxSetActivePipelineLibrary refused (E_NOTIMPL): pipeline states and libraries: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxSetPipelineCacheDirectory" 56 "d3d12_xs: D3D12XboxSetPipelineCacheDirectory refused (E_NOTIMPL): pipeline cache file I/O: not in this slice" +e-notimpl+)
(defxd3-refused "D3D12XboxSetRootConstants" 57 "d3d12_xs: D3D12XboxSetRootConstants refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxSetRootDescriptor" 58 "d3d12_xs: D3D12XboxSetRootDescriptor refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxSetRootTable" 59 "d3d12_xs: D3D12XboxSetRootTable refused (E_NOTIMPL): root signatures and root bindings: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxStageConsoleDescriptorTable" 60 "d3d12_xs: D3D12XboxStageConsoleDescriptorTable refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxTakeShadowDirtyRanges" 61 "d3d12_xs: D3D12XboxTakeShadowDirtyRanges refused (E_NOTIMPL): resources, shadows and readbacks: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxTraceRayInline" 62 "d3d12_xs: D3D12XboxTraceRayInline refused (E_NOTIMPL): raytracing: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxUnregisterResourceRange" 63 "d3d12_xs: D3D12XboxUnregisterResourceRange refused (E_NOTIMPL): resources, shadows and readbacks: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxWriteConsoleDescriptor" 64 "d3d12_xs: D3D12XboxWriteConsoleDescriptor refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XboxWriteConsoleSampler" 65 "d3d12_xs: D3D12XboxWriteConsoleSampler refused (E_NOTIMPL): descriptors and heaps: need the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XsCreateRootSignatureDeserializer" 66 "d3d12_xs: D3D12XsCreateRootSignatureDeserializer refused (E_NOTIMPL): the root-signature blob format is not described yet" +e-notimpl+)
(defxd3-refused "D3D12XsEnableExperimentalFeatures" 67 "d3d12_xs: D3D12XsEnableExperimentalFeatures refused (E_NOTIMPL): the device's host object: needs the GPU path (not in this slice)" +e-notimpl+)
(defxd3-refused "D3D12XsSerializeRootSignature" 68 "d3d12_xs: D3D12XsSerializeRootSignature refused (E_NOTIMPL): the root-signature blob format is not described yet" +e-notimpl+)
(defxd3-refused "D3D12XsSerializeVersionedRootSignature" 69 "d3d12_xs: D3D12XsSerializeVersionedRootSignature refused (E_NOTIMPL): the root-signature blob format is not described yet" +e-notimpl+)
