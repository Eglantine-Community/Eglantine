;;;; defdx12.lisp - DEFDX12 macro, DX12 reference machine state, and canonical enum maps.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each (defdx12 (iface method) (args...) body...) attaches core:gfx state
;;;; semantics to an IDL command from gen/cmds.lisp, extracts :writes via
;;;; core:gfx-collect-writes, and generates a dx12/<method> reference function
;;;; on dx12-model.

(in-package :isa.dx12)

;; The static record of the reference state: integers and typed arrays only, the part a lowered run-time keeps
;; (docs/lisp.md). The host-only slots (gfx, arena, pipes, root-sigs, views: structs, vectors of objects and a hash
;; table) are dx12-model's own, below.
(defstruct (dx12-state (:conc-name dx12-state-))
  (pipe-root-sigs (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (256)))
  (pipe-count 1 :type (unsigned-byte 32))
  (current-pso 0 :type (unsigned-byte 64))
  (root-sig-count 1 :type (unsigned-byte 32))
  ;; the static record of the descriptor views (256 slots): the destination handle, the kind (1 CBV, 2 SRV, 3 UAV,
  ;; 4 RTV, 5 DSV), the resource (or the CBV's address), the counter resource (or 0), and the view's descriptor
  (view-count 0 :type (unsigned-byte 32))
  (view-keys (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (256)))
  (view-kinds (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (256)))
  (view-res (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (256)))
  (view-aux (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (256)))
  (view-desc (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (256)))
  ;; the texture swizzle mode (D3D12XboxSetTextureSwizzleMode sets it): 1, 5 or 9 once set; 0 is not set, and a texture
  ;; is refused until it is (src/isa/dx12/sem-device.lisp, round 3). The console's default is unverified.
  (texture-swizzle-mode 0 :type (unsigned-byte 32))
  ;; the static record of each root signature: its parameter and static sampler counts, and its flags (64 slots)
  (root-sig-params (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (64)))
  (root-sig-samplers (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (64)))
  (root-sig-flags (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (64)))
  (graphics-root-sig 0 :type (unsigned-byte 64))
  (compute-root-sig 0 :type (unsigned-byte 64))
  (desc-heaps (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (4)))
  (rtvs (make-array 8 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (8)))
  (rtv-count 0 :type (unsigned-byte 32))
  (dsv 0 :type (unsigned-byte 64))
  (render-pass-active nil :type boolean)
  ;; handle generator & device state
  (next-handle 1 :type (unsigned-byte 32))
  (node-count 1 :type (unsigned-byte 32))
  (device-removed-reason 0 :type (unsigned-byte 32))
  (device-error-code 0 :type (unsigned-byte 32))
  (stable-power-state 0 :type (unsigned-byte 8))
  (bg-proc-mode 0 :type (unsigned-byte 32))
  (device-handle 1 :type (unsigned-byte 64))
  (adapter-luid-lo #x12345678 :type (unsigned-byte 32))
  (adapter-luid-hi 0 :type (unsigned-byte 32))
  ;; command lists, allocators & queues
  (cmdlist-type 0 :type (unsigned-byte 32))
  (cmdlist-open 1 :type (unsigned-byte 8))
  (cmdlist-reset-count 0 :type (unsigned-byte 32))
  (cmdlist-close-count 0 :type (unsigned-byte 32))
  (cmdalloc-reset-count 0 :type (unsigned-byte 32))
  (bundle-exec-count 0 :type (unsigned-byte 32))
  (queue-exec-count 0 :type (unsigned-byte 32))
  (queue-type 0 :type (unsigned-byte 32))
  (queue-priority 0 :type (unsigned-byte 32))
  (queue-flags 0 :type (unsigned-byte 32))
  (queue-process-priority 0 :type (unsigned-byte 32))
  (queue-global-priority 0 :type (unsigned-byte 32))
  (timestamp-frequency 1000000000 :type (unsigned-byte 64))
  (gpu-timestamp 0 :type (unsigned-byte 64))
  (cpu-timestamp 0 :type (unsigned-byte 64))
  ;; resources (32 slots), heaps (16 slots), descriptor heaps (16 slots), fences (32 slots)
  (resource-count 0 :type (unsigned-byte 32))
  (resource-dim (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (32)))
  (resource-width (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (32)))
  (resource-height (make-array 32 :element-type '(unsigned-byte 32) :initial-element 1) :type (simple-array (unsigned-byte 32) (32)))
  (resource-depth (make-array 32 :element-type '(unsigned-byte 32) :initial-element 1) :type (simple-array (unsigned-byte 32) (32)))
  (resource-mips (make-array 32 :element-type '(unsigned-byte 32) :initial-element 1) :type (simple-array (unsigned-byte 32) (32)))
  (resource-format (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (32)))
  (resource-flags (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (32)))
  (resource-state (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (32)))
  (resource-va (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (32)))
  (resource-heap-type (make-array 32 :element-type '(unsigned-byte 32) :initial-element 1) :type (simple-array (unsigned-byte 32) (32)))
  (resource-heap-flags (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (32)))
  (resource-mapped (make-array 32 :element-type '(unsigned-byte 8) :initial-element 0) :type (simple-array (unsigned-byte 8) (32)))
  (resource-castable-count (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (32)))
  (active-resource 0 :type (unsigned-byte 32))
  (next-gpu-va #x100000000 :type (unsigned-byte 64))
  (forced-next-va 0 :type (unsigned-byte 64))
  (heap-count 0 :type (unsigned-byte 32))
  (heap-size (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (16)))
  (heap-type (make-array 16 :element-type '(unsigned-byte 32) :initial-element 1) :type (simple-array (unsigned-byte 32) (16)))
  (heap-flags (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (active-heap 0 :type (unsigned-byte 32))
  (dheap-count 0 :type (unsigned-byte 32))
  (dheap-type (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (dheap-num (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (dheap-flags (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (16)))
  (active-dheap 0 :type (unsigned-byte 32))
  (desc-copy-count 0 :type (unsigned-byte 32))
  (fence-count 0 :type (unsigned-byte 32))
  (fence-value (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (32)))
  (fence-flags (make-array 32 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (32)))
  (fence-event (make-array 32 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (32)))
  (active-fence 0 :type (unsigned-byte 32))
  ;; compute root bindings, graphics root UAV & inline 32-bit root constants
  (compute-desc-table (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (16)))
  (compute-cbv (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (16)))
  (compute-srv (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (16)))
  (compute-uav (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (16)))
  (graphics-uav (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (16)))
  (compute-root-const (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (64)))
  (graphics-root-const (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (64)))
  ;; stream output targets (4 slots)
  (so-va (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (4)))
  (so-size (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (4)))
  (so-filled-va (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (4)))
  ;; extended dynamic command-list state
  (shading-rate 0 :type (unsigned-byte 32))
  (shading-rate-combiner0 0 :type (unsigned-byte 32))
  (shading-rate-combiner1 0 :type (unsigned-byte 32))
  (shading-rate-image 0 :type (unsigned-byte 64))
  (view-instance-mask #xFFFFFFFF :type (unsigned-byte 32))
  (ib-strip-cut-value 0 :type (unsigned-byte 32))
  (sample-pos-per-pixel 0 :type (unsigned-byte 32))
  (sample-pos-pixels 0 :type (unsigned-byte 32))
  (predication-buffer 0 :type (unsigned-byte 64))
  (predication-offset 0 :type (unsigned-byte 64))
  (predication-op 0 :type (unsigned-byte 32))
  (protected-session 0 :type (unsigned-byte 64))
  (protected-session-flags 0 :type (unsigned-byte 32))
  (protected-session-status 0 :type (unsigned-byte 32))
  ;; dispatches, raytracing, mesh, work graphs, state objects & meta-commands
  (dispatch-x 0 :type (unsigned-byte 32))
  (dispatch-y 0 :type (unsigned-byte 32))
  (dispatch-z 0 :type (unsigned-byte 32))
  (dispatch-count 0 :type (unsigned-byte 32))
  (mesh-x 0 :type (unsigned-byte 32))
  (mesh-y 0 :type (unsigned-byte 32))
  (mesh-z 0 :type (unsigned-byte 32))
  (mesh-count 0 :type (unsigned-byte 32))
  (rays-width 0 :type (unsigned-byte 32))
  (rays-height 0 :type (unsigned-byte 32))
  (rays-depth 0 :type (unsigned-byte 32))
  (rays-count 0 :type (unsigned-byte 32))
  (bvh-build-count 0 :type (unsigned-byte 32))
  (bvh-copy-count 0 :type (unsigned-byte 32))
  (active-state-object 0 :type (unsigned-byte 64))
  (state-object-count 0 :type (unsigned-byte 32))
  (pipeline-stack-size 1024 :type (unsigned-byte 64))
  (program-type 0 :type (unsigned-byte 32))
  (graph-dispatch-count 0 :type (unsigned-byte 32))
  (meta-cmd-count 0 :type (unsigned-byte 32))
  (meta-cmd-init-count 0 :type (unsigned-byte 32))
  (meta-cmd-exec-count 0 :type (unsigned-byte 32))
  (linalg-convert-count 0 :type (unsigned-byte 32))
  ;; copies, barriers, clears, discards, queries, residency & tiling
  (copy-count 0 :type (unsigned-byte 32))
  (last-copy-bytes 0 :type (unsigned-byte 64))
  (resolve-count 0 :type (unsigned-byte 32))
  (barrier-count 0 :type (unsigned-byte 32))
  (uav-clear-count 0 :type (unsigned-byte 32))
  (discard-count 0 :type (unsigned-byte 32))
  (write-imm-count 0 :type (unsigned-byte 32))
  (tile-update-count 0 :type (unsigned-byte 32))
  (resident-count 0 :type (unsigned-byte 32))
  (query-heap-count 0 :type (unsigned-byte 32))
  (query-active-count 0 :type (unsigned-byte 32))
  (query-resolved-count 0 :type (unsigned-byte 32))
  (query-values (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (64)))
  ;; debug events, markers, private data, callbacks & lifetime
  (event-depth 0 :type (unsigned-byte 32))
  (marker-count 0 :type (unsigned-byte 32))
  (object-name 0 :type (unsigned-byte 64))
  (private-data-size 0 :type (unsigned-byte 32))
  (private-data-ptr 0 :type (unsigned-byte 64))
  (callback-count 0 :type (unsigned-byte 32))
  (trim-cookie-count 0 :type (unsigned-byte 32))
  (lifetime-state 0 :type (unsigned-byte 32))
  (owned-destroyed-count 0 :type (unsigned-byte 32))
  ;; pipeline library, shader cache, state-object DB, DRED, dump, tools & SDK
  (lib-pipe-count 0 :type (unsigned-byte 32))
  (cache-entry-count 0 :type (unsigned-byte 32))
  (cache-size-bytes 0 :type (unsigned-byte 64))
  (cache-delete-on-destroy 0 :type (unsigned-byte 8))
  (cache-mode 0 :type (unsigned-byte 32))
  (default-cache-session 0 :type (unsigned-byte 64))
  (sodb-pso-count 0 :type (unsigned-byte 32))
  (sodb-so-count 0 :type (unsigned-byte 32))
  (sodb-tx-active 0 :type (unsigned-byte 8))
  (sodb-tx-type 0 :type (unsigned-byte 32))
  (sodb-journal-mode 0 :type (unsigned-byte 32))
  (sodb-capture-enabled 0 :type (unsigned-byte 8))
  (sodb-app-desc 0 :type (unsigned-byte 64))
  (dred-breadcrumbs-enable 0 :type (unsigned-byte 32))
  (dred-pagefault-enable 0 :type (unsigned-byte 32))
  (dred-watson-enable 0 :type (unsigned-byte 32))
  (dred-context-enable 0 :type (unsigned-byte 32))
  (dred-markers-only 0 :type (unsigned-byte 8))
  (dump-driver-options 0 :type (unsigned-byte 32))
  (dump-retain 0 :type (unsigned-byte 8))
  (dump-blob-count 0 :type (unsigned-byte 32))
  (tools-instrumentation 0 :type (unsigned-byte 8))
  (tools-annotation-mode 0 :type (unsigned-byte 32))
  (tools-reserved-va-count 0 :type (unsigned-byte 32))
  (tools-driver-blob 0 :type (unsigned-byte 64))
  (sdk-version 614 :type (unsigned-byte 32))
  (factory-flags 0 :type (unsigned-byte 32))
  (experimental-feature-count 0 :type (unsigned-byte 32))
  (async-fallback-enabled 0 :type (unsigned-byte 8))
  (strict-validation-disabled 0 :type (unsigned-byte 8))
  (blob-ptr 0 :type (unsigned-byte 64))
  (blob-size 0 :type (unsigned-byte 64))
  (swapchain-sync-count 0 :type (unsigned-byte 32))
  (shared-handle-count 0 :type (unsigned-byte 32)))

;; The host model: the reference state of dx12-state plus the slots whose storage is host Lisp. Its accessors are
;; dx12-model-* for every slot (the included ones too), so no caller changes.
(defstruct (dx12-model (:include dx12-state) (:conc-name dx12-model-))
  (gfx (make-gfx) :type gfx)
  (arena (dx12a-init (make-dx12-arena)) :type dx12-arena)
  (pipes (make-array 256 :initial-element nil))
  (root-sigs (make-array 64 :initial-element nil))
  (views (make-hash-table :test 'eql)))

(defun dx12-bool (x)
  "normalize a C BOOL / uint8_t flag to 0 or 1"
  (if (zerop x) 0 1))

(defun dx12-alloc-handle (s tag)
  "allocate a tagged 64-bit COM object handle on S"
  (let ((id (dx12-state-next-handle s)))
    (setf (dx12-state-next-handle s) (1+ id))
    (logior (ash tag 32) id)))

(defun dx12-store-u64 (arena ptr val)
  "write a uint64_t VAL to arena address PTR when non-null"
  (when (/= ptr 0)
    (dx12a-put64 arena (dx12a-off arena ptr) val))
  val)

(defun dx12-store-u32 (arena ptr val)
  "write a uint32_t VAL to arena address PTR when non-null"
  (when (/= ptr 0)
    (dx12a-put32 arena (dx12a-off arena ptr) val))
  val)

(defun dx12-store-s32 (arena ptr val)
  "write an int32_t VAL to arena address PTR when non-null"
  (when (/= ptr 0)
    (dx12a-put32 arena (dx12a-off arena ptr) (ldb (byte 32 0) val)))
  val)

(defun dx12-resource-slot (handle)
  (logand handle 31))

(defun dx12-fence-slot (handle)
  (logand handle 31))

(defun dx12-heap-slot (handle)
  (logand handle 15))

(defun dx12-dheap-slot (handle)
  (logand handle 15))

(defun dx12-resource-byte-size (dim width height depth)
  "estimate aligned resource allocation size in bytes"
  (let* ((w (max 1 width))
         (h (max 1 height))
         (d (max 1 depth))
         (raw (if (= dim 1) w (* w h d 4))))
    (logand (+ raw 65535) (lognot 65535))))

(defun dx12-resource-size (s dim width height depth fmt)
  "the size in bytes of a resource of DIM: a buffer (1) as before; a texture (3) in the swizzle mode of S, from the
   surface layout (surf.lisp)"
  (if (= dim 1)
      (dx12-resource-byte-size dim width height depth)
      (values (dx12-surf-size width height fmt (dx12-state-texture-swizzle-mode s)))))

(defun dx12-resource-servable-p (s dim fmt mips depth samples)
  "true when the resource can be laid out and served: a buffer, or a single-level, single-slice, single-sample 2D texture
   of a format the surface table holds, in the swizzle mode S has set (1, 5 or 9). Anything else is refused."
  (cond ((= dim 1) t)
        ((/= dim 3) nil)
        (t (let ((mode (dx12-state-texture-swizzle-mode s)))
             (and (or (= mode 1) (= mode 5) (= mode 9))
                  (= mips 1) (= depth 1) (= samples 1)
                  (> (dx12-surf-bytes fmt) 0))))))

(defun dx12-register-resource (s dim width height depth mips fmt flags init-state
                               heap-type heap-flags castable-count)
  "register a newly created ID3D12Resource in S and return its tagged handle"
  (let* ((idx (logand (dx12-state-resource-count s) 31))
         (sz (dx12-resource-size s dim width height depth fmt))
         (va (if (/= (dx12-state-forced-next-va s) 0)
                 (prog1 (dx12-state-forced-next-va s)
                   (setf (dx12-state-forced-next-va s) 0))
                 (prog1 (dx12-state-next-gpu-va s)
                   (setf (dx12-state-next-gpu-va s) (+ (dx12-state-next-gpu-va s) sz)))))
         (h (logior (ash #x8E 32) idx)))
    (setf (dx12-state-resource-count s) (1+ (dx12-state-resource-count s))
          (dx12-state-active-resource s) idx
          (aref (dx12-state-resource-dim s) idx) dim
          (aref (dx12-state-resource-width s) idx) width
          (aref (dx12-state-resource-height s) idx) (max 1 height)
          (aref (dx12-state-resource-depth s) idx) (max 1 depth)
          (aref (dx12-state-resource-mips s) idx) (max 1 mips)
          (aref (dx12-state-resource-format s) idx) fmt
          (aref (dx12-state-resource-flags s) idx) flags
          (aref (dx12-state-resource-state s) idx) init-state
          (aref (dx12-state-resource-va s) idx) va
          (aref (dx12-state-resource-heap-type s) idx) heap-type
          (aref (dx12-state-resource-heap-flags s) idx) heap-flags
          (aref (dx12-state-resource-mapped s) idx) 0
          (aref (dx12-state-resource-castable-count s) idx) castable-count)
    h))

(defun dx12-register-heap (s size htype hflags)
  "register a newly created ID3D12Heap in S and return its tagged handle"
  (let* ((idx (logand (dx12-state-heap-count s) 15))
         (h (logior (ash #xAE 32) idx)))
    (setf (dx12-state-heap-count s) (1+ (dx12-state-heap-count s))
          (dx12-state-active-heap s) idx
          (aref (dx12-state-heap-size s) idx) size
          (aref (dx12-state-heap-type s) idx) htype
          (aref (dx12-state-heap-flags s) idx) hflags)
    h))

(defun dx12-register-dheap (s dtype num flags)
  "register a newly created ID3D12DescriptorHeap in S and return its tagged handle"
  (let* ((idx (logand (dx12-state-dheap-count s) 15))
         (h (logior (ash #xD0 32) idx)))
    (setf (dx12-state-dheap-count s) (1+ (dx12-state-dheap-count s))
          (dx12-state-active-dheap s) idx
          (aref (dx12-state-dheap-type s) idx) dtype
          (aref (dx12-state-dheap-num s) idx) num
          (aref (dx12-state-dheap-flags s) idx) flags)
    h))

(defun dx12-register-fence (s init-val flags)
  "register a newly created ID3D12Fence in S and return its tagged handle"
  (let* ((idx (logand (dx12-state-fence-count s) 31))
         (h (logior (ash #xFE 32) idx)))
    (setf (dx12-state-fence-count s) (1+ (dx12-state-fence-count s))
          (dx12-state-active-fence s) idx
          (aref (dx12-state-fence-value s) idx) init-val
          (aref (dx12-state-fence-flags s) idx) flags
          (aref (dx12-state-fence-event s) idx) 0)
    h))

;; ---- value-taking cores of the queue, command-list and fence commands ----
;; Each core takes decoded values (and the fence SLOT, not the global active fence) on a dx12-state, so a lowered
;; run-time can call it. The defdx12 wrappers decode the guest arguments and call these, with the same effects.

(defun dx12-queue-set-desc (s type priority flags)
  "the command queue's type, priority and flags from a decoded D3D12_COMMAND_QUEUE_DESC"
  (setf (dx12-state-queue-type s) type
        (dx12-state-queue-priority s) (logand priority #xFFFFFFFF)
        (dx12-state-queue-flags s) flags)
  nil)

(defun dx12-queue-execute (s num-command-lists)
  "count NUM-COMMAND-LISTS submitted lists and advance the GPU timestamp"
  (setf (dx12-state-queue-exec-count s) (+ (dx12-state-queue-exec-count s) num-command-lists)
        (dx12-state-gpu-timestamp s) (+ (dx12-state-gpu-timestamp s) (* (max 1 num-command-lists) 1000)))
  (dx12-state-gpu-timestamp s))

(defun dx12-queue-signal (s slot value)
  "set fence SLOT to VALUE from the queue, and make it the active fence"
  (setf (dx12-state-active-fence s) slot
        (aref (dx12-state-fence-value s) slot) value)
  0)

(defun dx12-queue-wait (s slot value)
  "make fence SLOT the active fence and raise its value to VALUE when it is lower"
  (setf (dx12-state-active-fence s) slot)
  (when (< (aref (dx12-state-fence-value s) slot) value)
    (setf (aref (dx12-state-fence-value s) slot) value))
  0)

(defun dx12-fence-completed (s slot)
  "the completed value of fence SLOT"
  (aref (dx12-state-fence-value s) slot))

(defun dx12-fence-set-event (s slot h-event)
  "register the event handle H-EVENT for fence SLOT"
  (setf (aref (dx12-state-fence-event s) slot) h-event)
  0)

(defun dx12-fence-set-value (s slot value)
  "set fence SLOT to VALUE from the CPU"
  (setf (aref (dx12-state-fence-value s) slot) value)
  0)

(defun dx12-cmdlist-open-as (s type)
  "the command list type TYPE, recording open"
  (setf (dx12-state-cmdlist-type s) type
        (dx12-state-cmdlist-open s) 1)
  nil)

(defun dx12-cmdlist-close (s)
  "close recording on the command list"
  (setf (dx12-state-cmdlist-open s) 0
        (dx12-state-cmdlist-close-count s) (1+ (dx12-state-cmdlist-close-count s)))
  0)

(defun dx12-cmdlist-reset (s)
  "reset the command list's recording state (the initial pipeline state is applied by the caller)"
  (setf (dx12-state-cmdlist-open s) 1
        (dx12-state-cmdlist-reset-count s) (1+ (dx12-state-cmdlist-reset-count s))
        (dx12-state-render-pass-active s) nil
        (dx12-state-rtv-count s) 0
        (dx12-state-dsv s) 0
        (dx12-state-graphics-root-sig s) 0
        (dx12-state-compute-root-sig s) 0
        (dx12-state-predication-buffer s) 0
        (dx12-state-predication-offset s) 0
        (dx12-state-predication-op s) 0)
  nil)

;; ---- value-taking cores of the pipeline state and root signature commands ----

(defun dx12-pipe-add (s root-sig)
  "the next pipeline slot, bound to ROOT-SIG and counted when the table has room (256 slots) -> the slot"
  (let ((id (dx12-state-pipe-count s)))
    (when (< id 256)
      (setf (dx12-state-pipe-count s) (1+ id)
            (aref (dx12-state-pipe-root-sigs s) id) root-sig))
    id))

(defun dx12-rootsig-add (s nparams nsamplers flags)
  "the next root signature slot, its counts and flags recorded in the static table (64 slots) -> the slot"
  (let ((k (dx12-state-root-sig-count s)))
    (when (< k 64)
      (setf (aref (dx12-state-root-sig-params s) k) nparams
            (aref (dx12-state-root-sig-samplers s) k) nsamplers
            (aref (dx12-state-root-sig-flags s) k) flags
            (dx12-state-root-sig-count s) (1+ k)))
    k))

;; ---- value-taking core of the descriptor view commands ----

(defun dx12-view-put (s dest kind res aux desc)
  "write a view of KIND (1 CBV, 2 SRV, 3 UAV, 4 RTV, 5 DSV) at the descriptor handle DEST -> its slot, or 256 when full"
  (let ((slot 256))
    (dotimes (i (dx12-state-view-count s))
      (when (and (= slot 256) (= (aref (dx12-state-view-keys s) i) dest))
        (setq slot i)))
    (when (= slot 256)
      (when (< (dx12-state-view-count s) 256)
        (setq slot (dx12-state-view-count s))
        (setf (dx12-state-view-count s) (1+ slot)
              (aref (dx12-state-view-keys s) slot) dest)))
    (when (< slot 256)
      (setf (aref (dx12-state-view-kinds s) slot) kind
            (aref (dx12-state-view-res s) slot) res
            (aref (dx12-state-view-aux s) slot) aux
            (aref (dx12-state-view-desc s) slot) desc))
    slot))

;; value-taking cores of the bridge's resource, heap and copy calls (round 5). Each takes decoded values.

(defun dx12-resource-create (s dim width height depth mips fmt flags init-state heap-type heap-flags samples)
  "a committed resource from decoded values: its handle when dx12-resource-servable-p allows it, else 0 (nothing registered)"
  (if (dx12-resource-servable-p s dim fmt mips depth samples)
      (dx12-register-resource s dim width height depth mips fmt flags init-state heap-type heap-flags 0)
      0))

(defun dx12-resource-room (s)
  "T when a resource slot is free (the reference state has 32)"
  (< (dx12-state-resource-count s) 32))

(defun dx12-dheap-room (s)
  "T when a descriptor heap slot is free (the reference state has 16)"
  (< (dx12-state-dheap-count s) 16))

(defun dx12-resource-gpu-va (s h)
  "the GPU virtual address of the resource with tagged handle H"
  (aref (dx12-state-resource-va s) (logand h 31)))

(defun dx12-dheap-cpu-start (slot)
  "the CPU descriptor handle of the start of descriptor heap SLOT (the reference's address)"
  (+ #x10000 (* (1+ slot) #x1000)))

(defun dx12-dheap-gpu-start (slot)
  "the GPU descriptor handle of the start of descriptor heap SLOT (the reference's address)"
  (+ #x20000000 (* (1+ slot) #x10000)))

(defun dx12-copy-range (s dst src n type)
  "copy N descriptor views from the range at SRC to the range at DST, the stride of descriptor heap TYPE, as
   CopyDescriptorsSimple does -> N"
  (let ((stride (dx12-desc-handle-increment type)))
    (dotimes (i n)
      (dx12-view-copy s (+ dst (* i stride)) (+ src (* i stride))))
    (setf (dx12-state-desc-copy-count s) (+ (dx12-state-desc-copy-count s) n))
    n))

;; the static view copy: the view at SRC (when there is one) is written at DST -> 1 when copied, 0 when there is none
(defun dx12-view-copy (s dst src)
  "copy the static view record of descriptor handle SRC to DST -> 1 when SRC holds a view, else 0"
  (let ((from 256))
    (dotimes (i (dx12-state-view-count s))
      (when (and (= from 256) (= (aref (dx12-state-view-keys s) i) src))
        (setq from i)))
    (if (= from 256)
        0
        (progn
          (dx12-view-put s dst (aref (dx12-state-view-kinds s) from)
                         (aref (dx12-state-view-res s) from)
                         (aref (dx12-state-view-aux s) from)
                         (aref (dx12-state-view-desc s) from))
          1))))

;; ---- canonical core:gfx <-> Direct3D 12 enum maps ----

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *dx12-enum-maps* (make-hash-table :test 'eq)
    "canonical gfx enum kind -> list of (gfx-code dx12-value gfx-sym dx12-name)")

  (defun dx12-resolve-enum-val (v)
    (if (integerp v) v (dx12-find-value v))))

(defmacro define-dx12-enum-map (kind &rest pairs)
  (let ((resolved
          (mapcar (lambda (p)
                    (let* ((gsym (intern (symbol-name (first p)) :core))
                           (gcode (eval `(gfx-code ,kind ,gsym)))
                           (dval (dx12-resolve-enum-val (second p))))
                      (list gcode dval gsym (second p))))
                  pairs)))
    `(eval-when (:compile-toplevel :load-toplevel :execute)
       (setf (gethash ',kind *dx12-enum-maps*) ',resolved))))

(defmacro dx12->gfx (kind expr &optional (default nil default-p))
  (let ((entries (or (gethash kind *dx12-enum-maps*)
                     (error "unknown DX12 enum map ~S" kind))))
    `(case ,expr
       ,@(mapcar (lambda (e) `(,(second e) ,(first e))) entries)
       (otherwise ,(if default-p
                       default
                       `(error "unsupported DX12 ~A value ~S (valid: ~S)"
                               ',kind ,expr ',(mapcar #'second entries)))))))

(defmacro gfx->dx12 (kind expr &optional (default 0))
  (let ((entries (or (gethash kind *dx12-enum-maps*)
                     (error "unknown DX12 enum map ~S" kind))))
    `(case ,expr
       ,@(mapcar (lambda (e) `(,(first e) ,(second e))) entries)
       (otherwise ,default))))

(define-dx12-enum-map topology
  (point-list     "D3D_PRIMITIVE_TOPOLOGY_POINTLIST")
  (line-list      "D3D_PRIMITIVE_TOPOLOGY_LINELIST")
  (line-strip     "D3D_PRIMITIVE_TOPOLOGY_LINESTRIP")
  (triangle-list  "D3D_PRIMITIVE_TOPOLOGY_TRIANGLELIST")
  (triangle-strip "D3D_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP"))

(define-dx12-enum-map polygon-mode
  (fill "D3D12_FILL_MODE_SOLID")
  (line "D3D12_FILL_MODE_WIREFRAME"))

(define-dx12-enum-map cull-mode
  (none  "D3D12_CULL_MODE_NONE")
  (front "D3D12_CULL_MODE_FRONT")
  (back  "D3D12_CULL_MODE_BACK"))

(define-dx12-enum-map front-face
  (counter-clockwise 1)
  (clockwise         0))

(define-dx12-enum-map compare-op
  (never            "D3D12_COMPARISON_FUNC_NEVER")
  (less             "D3D12_COMPARISON_FUNC_LESS")
  (equal            "D3D12_COMPARISON_FUNC_EQUAL")
  (less-or-equal    "D3D12_COMPARISON_FUNC_LESS_EQUAL")
  (greater          "D3D12_COMPARISON_FUNC_GREATER")
  (not-equal        "D3D12_COMPARISON_FUNC_NOT_EQUAL")
  (greater-or-equal "D3D12_COMPARISON_FUNC_GREATER_EQUAL")
  (always           "D3D12_COMPARISON_FUNC_ALWAYS"))

(define-dx12-enum-map stencil-op
  (keep                "D3D12_STENCIL_OP_KEEP")
  (zero                "D3D12_STENCIL_OP_ZERO")
  (replace             "D3D12_STENCIL_OP_REPLACE")
  (increment-and-clamp "D3D12_STENCIL_OP_INCR_SAT")
  (decrement-and-clamp "D3D12_STENCIL_OP_DECR_SAT")
  (invert              "D3D12_STENCIL_OP_INVERT")
  (increment-and-wrap  "D3D12_STENCIL_OP_INCR")
  (decrement-and-wrap  "D3D12_STENCIL_OP_DECR"))

(define-dx12-enum-map blend-factor
  (zero                     "D3D12_BLEND_ZERO")
  (one                      "D3D12_BLEND_ONE")
  (src-color                "D3D12_BLEND_SRC_COLOR")
  (one-minus-src-color      "D3D12_BLEND_INV_SRC_COLOR")
  (dst-color                "D3D12_BLEND_DEST_COLOR")
  (one-minus-dst-color      "D3D12_BLEND_INV_DEST_COLOR")
  (src-alpha                "D3D12_BLEND_SRC_ALPHA")
  (one-minus-src-alpha      "D3D12_BLEND_INV_SRC_ALPHA")
  (dst-alpha                "D3D12_BLEND_DEST_ALPHA")
  (one-minus-dst-alpha      "D3D12_BLEND_INV_DEST_ALPHA")
  (constant-color           "D3D12_BLEND_BLEND_FACTOR")
  (one-minus-constant-color "D3D12_BLEND_INV_BLEND_FACTOR")
  (constant-alpha           "D3D12_BLEND_ALPHA_FACTOR")
  (one-minus-constant-alpha "D3D12_BLEND_INV_ALPHA_FACTOR")
  (src-alpha-saturate       "D3D12_BLEND_SRC_ALPHA_SAT")
  (src1-color               "D3D12_BLEND_SRC1_COLOR")
  (one-minus-src1-color     "D3D12_BLEND_INV_SRC1_COLOR")
  (src1-alpha               "D3D12_BLEND_SRC1_ALPHA")
  (one-minus-src1-alpha     "D3D12_BLEND_INV_SRC1_ALPHA"))

(define-dx12-enum-map blend-op
  (add              "D3D12_BLEND_OP_ADD")
  (subtract         "D3D12_BLEND_OP_SUBTRACT")
  (reverse-subtract "D3D12_BLEND_OP_REV_SUBTRACT")
  (min              "D3D12_BLEND_OP_MIN")
  (max              "D3D12_BLEND_OP_MAX"))

(define-dx12-enum-map logic-op
  (clear         "D3D12_LOGIC_OP_CLEAR")
  (set           "D3D12_LOGIC_OP_SET")
  (copy          "D3D12_LOGIC_OP_COPY")
  (copy-inverted "D3D12_LOGIC_OP_COPY_INVERTED")
  (no-op         "D3D12_LOGIC_OP_NOOP")
  (invert        "D3D12_LOGIC_OP_INVERT")
  (and           "D3D12_LOGIC_OP_AND")
  (nand          "D3D12_LOGIC_OP_NAND")
  (or            "D3D12_LOGIC_OP_OR")
  (nor           "D3D12_LOGIC_OP_NOR")
  (xor           "D3D12_LOGIC_OP_XOR")
  (equivalent    "D3D12_LOGIC_OP_EQUIV")
  (and-reverse   "D3D12_LOGIC_OP_AND_REVERSE")
  (and-inverted  "D3D12_LOGIC_OP_AND_INVERTED")
  (or-reverse    "D3D12_LOGIC_OP_OR_REVERSE")
  (or-inverted   "D3D12_LOGIC_OP_OR_INVERTED"))

(define-dx12-enum-map index-type
  (uint16 "DXGI_FORMAT_R16_UINT")
  (uint32 "DXGI_FORMAT_R32_UINT")
  (uint8  "DXGI_FORMAT_R8_UINT"))

(define-dx12-enum-map input-rate
  (vertex   "D3D12_INPUT_CLASSIFICATION_PER_VERTEX_DATA")
  (instance "D3D12_INPUT_CLASSIFICATION_PER_INSTANCE_DATA"))

(define-dx12-enum-map address-mode
  (repeat               "D3D12_TEXTURE_ADDRESS_MODE_WRAP")
  (mirrored-repeat      "D3D12_TEXTURE_ADDRESS_MODE_MIRROR")
  (clamp-to-edge        "D3D12_TEXTURE_ADDRESS_MODE_CLAMP")
  (clamp-to-border      "D3D12_TEXTURE_ADDRESS_MODE_BORDER")
  (mirror-clamp-to-edge "D3D12_TEXTURE_ADDRESS_MODE_MIRROR_ONCE"))

(defun dx12-topology-type (gfx-topo)
  "canonical topology code -> D3D12_PRIMITIVE_TOPOLOGY_TYPE for PSO baking"
  (cond
    ((= gfx-topo (gfx-code topology point-list))
     (dx12-value "D3D12_PRIMITIVE_TOPOLOGY_TYPE_POINT"))
    ((or (= gfx-topo (gfx-code topology line-list))
         (= gfx-topo (gfx-code topology line-strip)))
     (dx12-value "D3D12_PRIMITIVE_TOPOLOGY_TYPE_LINE"))
    ((or (= gfx-topo (gfx-code topology triangle-list))
         (= gfx-topo (gfx-code topology triangle-strip)))
     (dx12-value "D3D12_PRIMITIVE_TOPOLOGY_TYPE_TRIANGLE"))
    (t (dx12-value "D3D12_PRIMITIVE_TOPOLOGY_TYPE_UNDEFINED"))))

;; ---- DEFDX12 semantics macro ----

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dx12-method-kebab (method)
    "CamelCase method name (e.g. RSSetViewports) -> RS-SET-VIEWPORTS"
    (let ((out nil)
          (n (length method)))
      (dotimes (i n)
        (let* ((c (char method i))
               (prev (and (> i 0) (char method (1- i))))
               (next (and (< (1+ i) n) (char method (1+ i)))))
          (when (and (> i 0)
                     (upper-case-p c)
                     (or (lower-case-p prev)
                         (and (upper-case-p prev) next (lower-case-p next))))
            (push #\- out))
          (push (char-upcase c) out)))
      (coerce (nreverse out) 'string)))

  (defun dx12-iface-short-kebab (iface)
    "strip ID3D12 / ID3D10 / ID3D prefix and convert to kebab-case"
    (let ((s (cond
               ((and (>= (length iface) 6) (string= (subseq iface 0 6) "ID3D12"))
                (subseq iface 6))
               ((and (>= (length iface) 6) (string= (subseq iface 0 6) "ID3D10"))
                (subseq iface 6))
               ((and (>= (length iface) 4) (string= (subseq iface 0 4) "ID3D"))
                (subseq iface 4))
               (t iface))))
      (dx12-method-kebab s)))

  (defun dx12-method-unique-p (method)
    (<= (count method *dx12-command-list* :key #'dx12c-name :test #'string=) 1))

  (defun dx12-rewrite-io (form arena-expr)
    (cond
      ((atom form) form)
      ((eq (car form) 'dx12-in)
       (destructuring-bind (type addr &optional path) (cdr form)
         `(dx12-read ,arena-expr ,type ,addr ,path)))
      ((eq (car form) 'dx12-out)
       (destructuring-bind (type addr &rest kvs) (cdr form)
         `(dx12-set ,arena-expr ,type ,addr ,@kvs)))
      ((eq (car form) 'quote) form)
      (t (cons (dx12-rewrite-io (car form) arena-expr)
               (dx12-rewrite-io (cdr form) arena-expr)))))

  (defun dx12-parse-sem-body (body)
    (let ((doc nil)
          (cost nil)
          (inputs nil)
          (extra-writes nil)
          (rest body))
      (when (stringp (car rest))
        (setq doc (pop rest)))
      (loop while (and (consp (car rest)) (keywordp (caar rest))) do
        (let ((tag (pop rest)))
          (case (car tag)
            (:cost (setq cost (second tag)))
            (:inputs (setq inputs (cdr tag)))
            (:writes (setq extra-writes (append extra-writes (cdr tag))))
            (t (error "unknown DEFDX12 metadata tag ~S (expected :cost, :inputs, :writes)"
                      (car tag))))))
      (values doc cost inputs extra-writes rest))))

(defmacro defdx12 ((iface method) params &body body)
  (let ((cmd (dx12-find-command iface method)))
    (multiple-value-bind (doc cost inputs extra-writes sem-body) (dx12-parse-sem-body body)
      (let* ((writes nil)
             (fn-name (intern (if (dx12-method-unique-p method)
                                  (format nil "DX12/~A" (dx12-method-kebab method))
                                  (format nil "DX12/~A/~A"
                                          (dx12-iface-short-kebab iface)
                                          (dx12-method-kebab method)))))
             (m-var (intern "M"))
             (a-var (intern "ARENA"))
             (gfx-var (intern "GFX" :core))
             (rewritten (dx12-rewrite-io sem-body a-var)))
        (dolist (w extra-writes)
          (pushnew w writes :test #'equal))
        (dolist (w (gfx-collect-writes sem-body))
          (pushnew w writes :test #'equal))
        (setq writes (nreverse writes))
        (setf (dx12c-sem cmd)
              (list :iface iface
                    :method method
                    :fn fn-name
                    :cost cost
                    :inputs inputs
                    :writes writes
                    :doc doc
                    :params params
                    :body sem-body))
        `(progn
           (eval-when (:compile-toplevel :load-toplevel :execute)
             (let ((c (dx12-find-command ,iface ,method)))
               (setf (dx12c-sem c)
                     ',(list :iface iface :method method :fn fn-name
                             :cost cost :inputs inputs :writes writes
                             :doc doc :params params :body sem-body))))
           (defun ,fn-name (,m-var ,@params)
             ,@(and doc (list doc))
             (declare (ignorable ,m-var ,@params))
             (let ((,gfx-var (dx12-model-gfx ,m-var))
                   (,a-var (dx12-model-arena ,m-var)))
               (declare (ignorable ,gfx-var ,a-var))
               ,@rewritten)))))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dx12-sem-cmds ()
    "every dx12-command with attached semantics, newest last"
    (remove-if-not #'dx12c-sem (reverse *dx12-command-list*)))

  (defun dx12-command-writes (iface method)
    (getf (dx12c-sem (dx12-find-command iface method)) :writes))

  (defun dx12-command-cost (iface method)
    (getf (dx12c-sem (dx12-find-command iface method)) :cost))

  (defun dx12-command-inputs (iface method)
    (getf (dx12c-sem (dx12-find-command iface method)) :inputs))

  (defun dx12-command-fn (iface method)
    (getf (dx12c-sem (dx12-find-command iface method)) :fn)))
