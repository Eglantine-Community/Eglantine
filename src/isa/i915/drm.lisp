;;;; drm.lisp - the freebsd-drm host: the kernel's Intel GPU driver, i915 or xe, reached through the unix resolute's open, ioctl and mmap.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The GPU with no Mesa and no Vulkan between: these steps open the driver's render node, check its chip
;;;; against the build's model, make a context, allocate and map buffers, submit a batch buffer and wait.
;;;; They use core's device primitives (HOST-DEV-*, src/core/kmd.lisp; tools/ctil/resolute/unix) and the
;;;; structs, numbers and constants of kmd.lisp. The request numbers are Linux's (KMD-IOC's), fixed when the
;;;; description is lowered; on FreeBSD the unix resolute re-encodes each as sys/ioccom.h makes it ([FBSDIOC]:
;;;; the direction bits swapped, no argument as IOC_VOID; tools/ctil/resolute/unix/devioc.h).
;;;;
;;;; The driver is picked by its name (DRM_IOCTL_VERSION): the first render node whose driver is i915 or xe.
;;;; The steps are the same for both; each takes the driver's own ioctls:
;;;;
;;;;   (i915-drm-open d)           the first render node (renderD128 to renderD191) whose driver is i915 or xe:
;;;;                               1, or 0 (DRM-DRIVER: +DRM-I915+ or +DRM-XE+)
;;;;   (i915-drm-check-chip d)     the device id (i915: I915_PARAM_CHIPSET_ID; xe: DEVICE_QUERY's CONFIG) against
;;;;                               the model's :device-id: 1, or 0 with both named
;;;;   (i915-drm-context d)        i915: a context (GEM_CONTEXT_CREATE_EXT, no extension), not recoverable
;;;;                               and bannable (CONTEXT_SETPARAM: a hang resets and bans it alone); xe: a VM, the system
;;;;                               memory's placement (DEVICE_QUERY's MEM_REGIONS), a queue on the render engine
;;;;                               (EXEC_QUEUE_CREATE) and a syncobj: 1, or 0
;;;;   (i915-drm-alloc d size)     a buffer (GEM_CREATE), mapped write-combined (GEM_MMAP_OFFSET, mmap), at a
;;;;                               GPU address of its own (xe: VM_BIND there, the model's :pat-wc, waited for):
;;;;                               its number from 0, or -1
;;;;   (i915-drm-exec d bo dwords engine)  the DWORDS of buffer BO, checked (bcheck.lisp), run as a batch on ENGINE (i915:
;;;;                               I915_EXEC_RENDER, _BLT; xe: the queue's, the render engine), every buffer
;;;;                               given to it (xe: all bound in the VM), written: 1, or 0
;;;;   (i915-drm-wait d bo)        i915: GEM_WAIT on BO; xe: SYNCOBJ_WAIT on the batch's syncobj; one second at
;;;;                               most: 1, or 0
;;;;   (i915-drm-close d)
;;;;
;;;; Every buffer is pinned at the address the steps give it (EXEC_OBJECT_PINNED, "softpin": buffer i at
;;;; (i + 1) MiB... each buffer's slot 16 MiB, below 4 GiB), so a batch names its addresses itself and no
;;;; relocation is made (I915_EXEC_NO_RELOC). The batch is the first object (I915_EXEC_BATCH_FIRST).
;;;; Sources ([MESAINTEL], MIT): include/drm-uapi/i915_drm.h (the structs, the flags; the context id in
;;;; execbuffer2's rsvd1, i915_execbuffer2_set_context_id), xe_drm.h (a batch ends at its
;;;; MI_BATCH_BUFFER_END, DRM_XE_EXEC names its address alone; a syncobj signalled when it is done), drm.h.
;;;;
;;;; Evaluated (ctil --eval), the reference kernel at the end of this file answers: it prints each ioctl with
;;;; the struct it was given and runs a batch's MI_STORE_DATA_IMM and MI_BATCH_BUFFER_END on the maps.

(in-package :isa.i915)

(defconstant +drm-device-id+ (model-prop (i915-model) :device-id) "the model's PCI device id")
(defconstant +drm-pat-wc+ (getf (find-model (i915-model)) :pat-wc #xFFFF)
  "the model's write-combined PAT index for xe's VM_BIND (FFFFh: the model has none, xe is refused)")
(defconstant +drm-i915+ 1 "DRM-DRIVER of the i915 driver")
(defconstant +drm-xe+ 2 "DRM-DRIVER of the xe driver")
(defconstant +drm-aux+ 1024 "the argument block's second struct (an xe query's data, an engine, a sync)")
(defconstant +drm-bos+ 8)
(defconstant +drm-slot+ #x1000000 "the GPU address space of one buffer: buffer i at (i + 1) * 16 MiB")

(defmacro drm-ioctl (name) (i915-ioctl-number name :linux))

;; a struct at BASE (its byte offset in the argument block)
(defmacro drm-put (base struct field value)
  (destructuring-bind (off bytes) (kmd-field struct field)
    (ecase bytes
      ;; a 16-bit field: its dword read, the half replaced
      (2 `(let ((at (logand (+ ,base ,off) #xFFFFFFFC)) (sh (* 8 (logand (+ ,base ,off) 2))))
            (host-dev-arg-set32 at (logior (logand (host-dev-arg-get32 at) (lognot (ash #xFFFF sh)))
                                           (ash (logand ,value #xFFFF) sh)))))
      (4 `(host-dev-arg-set32 (+ ,base ,off) ,value))
      (8 `(host-dev-arg-set64 (+ ,base ,off) ,value)))))

(defmacro drm-get (base struct field)
  (destructuring-bind (off bytes) (kmd-field struct field)
    (ecase bytes
      (2 `(ldb (byte 16 (* 8 (logand (+ ,base ,off) 2))) (host-dev-arg-get32 (logand (+ ,base ,off) #xFFFFFFFC))))
      (4 `(host-dev-arg-get32 (+ ,base ,off)))
      (8 `(host-dev-arg-get64 (+ ,base ,off))))))

(defstruct (i915-drm (:conc-name drm-))
  (fd -1 :type (signed-byte 32))
  (driver 0 :type (unsigned-byte 8))
  (ctx 0 :type (unsigned-byte 32))
  (vm 0 :type (unsigned-byte 32))
  (queue 0 :type (unsigned-byte 32))
  (sync 0 :type (unsigned-byte 32))
  (placement 0 :type (unsigned-byte 32))
  (chip 0 :type (unsigned-byte 32))
  (nbos 0 :type (unsigned-byte 8))
  (handle (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (8)))
  (gpu (make-array 8 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (8)))
  (bytes (make-array 8 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (8)))
  (map (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (8))))

(defun drm-say-failed (what e)
  "\"i915: WHAT: <strerror> (errno E)\""
  (declare (type (signed-byte 32) e))
  (host-write-string "i915: ")
  (host-write-string what)
  (host-write-string ": ")
  (host-dev-say-errno e)
  (host-write-string " (errno ")
  (host-write-dec e)
  (host-write-string ")")
  (host-newline))

(defun drm-driver-of (fd)
  "DRM_IOCTL_VERSION on FD: +DRM-I915+ or +DRM-XE+ when its driver is one (the name read into the block at
   256), else 0"
  (declare (type (signed-byte 32) fd))
  (host-dev-arg-clear)
  (drm-put 0 "drm_version" "name_len" 64)
  (drm-put 0 "drm_version" "name" (host-dev-arg-addr 256))
  (cond ((/= (host-dev-ioctl fd (drm-ioctl "DRM_IOCTL_VERSION")) 0) 0)
        ((= (host-dev-arg-is 256 "i915") 1) +drm-i915+)
        ((= (host-dev-arg-is 256 "xe") 1) +drm-xe+)
        (t 0)))

(defun i915-drm-open (d)
  "the first render node whose driver is i915 or xe: 1, or 0 with what was tried (the first refusal's error)"
  (declare (type i915-drm d))
  (let ((found 0) (first-error 0))
    (declare (type (signed-byte 32) first-error))
    (dotimes (i 64)
      (when (= found 0)
        (let ((fd (host-dev-open "/dev/dri/renderD" (+ 128 i))))
          (if (>= fd 0)
              (let ((k (drm-driver-of fd)))
                (if (/= k 0)
                    (setf (drm-fd d) fd (drm-driver d) k found 1)
                    (host-dev-close fd)))
              (when (and (= first-error 0) (/= fd -2)) (setq first-error (- fd)))))))
    (when (= found 0)
      (if (/= first-error 0)
          (drm-say-failed "no render node of the i915 or xe driver among /dev/dri/renderD128 to renderD191" first-error)
          (progn (host-write-string "i915: no render node of the i915 or xe driver among /dev/dri/renderD128 to renderD191")
                 (host-newline))))
    (when (and (= found 1) (= (drm-driver d) +drm-xe+) (= +drm-pat-wc+ #xFFFF))
      (host-write-string "i915: the driver is xe, and the build's model has no PAT index for it (:pat-wc)")
      (host-newline)
      (host-dev-close (drm-fd d))
      (setf (drm-fd d) -1 found 0))
    found))

(defun drm-xe-query (d query)
  "xe's DEVICE_QUERY of QUERY, its data at +DRM-AUX+ of the block (3 KiB at most): its size, or 0 and why"
  (declare (type i915-drm d) (type (unsigned-byte 32) query))
  (host-dev-arg-clear)
  (drm-put 0 "drm_xe_device_query" "query" query)
  (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_DEVICE_QUERY"))) (size 0))
    (declare (type (signed-byte 32) rc) (type (unsigned-byte 32) size))
    (setq size (drm-get 0 "drm_xe_device_query" "size"))
    (cond ((< rc 0) (drm-say-failed "a device query" (- rc)) 0)
          ((or (= size 0) (> size 3072)) (host-write-string "i915: a device query of no size or over 3 KiB") (host-newline) 0)
          (t
           (drm-put 0 "drm_xe_device_query" "data" (host-dev-arg-addr +drm-aux+))
           (setq rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_DEVICE_QUERY")))
           (if (< rc 0) (progn (drm-say-failed "a device query" (- rc)) 0) size)))))

(defun drm-chip-id (d)
  "the device id the driver reports (i915: I915_PARAM_CHIPSET_ID; xe: the low 16 bits of CONFIG's
   REV_AND_DEVICE_ID) in DRM-CHIP: 1, or 0 and why"
  (declare (type i915-drm d))
  (if (= (drm-driver d) +drm-xe+)
      (if (< (drm-xe-query d (i915-kmd-const "DRM_XE_DEVICE_QUERY_CONFIG")) 16)
          0
          (progn (setf (drm-chip d) (logand (host-dev-arg-get32 (+ +drm-aux+ (kmd-sizeof "drm_xe_query_config")
                                                                     (* 8 (i915-kmd-const "DRM_XE_QUERY_CONFIG_REV_AND_DEVICE_ID"))))
                                            #xFFFF))
                 1))
      (progn
        (host-dev-arg-clear)
        (drm-put 0 "drm_i915_getparam" "param" (i915-kmd-const "I915_PARAM_CHIPSET_ID"))
        (drm-put 0 "drm_i915_getparam" "value" (host-dev-arg-addr 256))
        (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_I915_GETPARAM"))))
          (declare (type (signed-byte 32) rc))
          (setf (drm-chip d) (host-dev-arg-get32 256))
          (if (< rc 0) (progn (drm-say-failed "I915_PARAM_CHIPSET_ID" (- rc)) 0) 1)))))

(defun i915-drm-check-chip (d)
  "the device id the driver reports against the model's: 1 when they agree, else 0 with both named"
  (declare (type i915-drm d))
  (let ((ok (drm-chip-id d)))
    (declare (type (unsigned-byte 32) ok))
    (cond ((= ok 0) 0)
          ((/= (drm-chip d) +drm-device-id+)
           (host-write-string "i915: the GPU is device ")
           (host-write-hex (drm-chip d) 4)
           (host-write-string ", the build's model ")
           (host-write-hex +drm-device-id+ 4)
           (host-newline)
           0)
          (t 1))))

(defun drm-xe-sysmem (d)
  "the placement bit of the system memory (MEM_REGIONS' first region of class SYSMEM) in DRM-PLACEMENT: 1, or
   0 and why"
  (declare (type i915-drm d))
  (when (= (drm-xe-query d (i915-kmd-const "DRM_XE_DEVICE_QUERY_MEM_REGIONS")) 0)
    (return-from drm-xe-sysmem 0))
  (let ((n (min 32 (drm-get +drm-aux+ "drm_xe_query_mem_regions" "num_mem_regions"))) (found 0))
    (declare (type (unsigned-byte 32) n found))
    (dotimes (k n)
      (let ((at (+ +drm-aux+ (kmd-sizeof "drm_xe_query_mem_regions") (* k (kmd-sizeof "drm_xe_mem_region")))))
        (when (and (= found 0) (= (drm-get at "drm_xe_mem_region" "mem_class") (i915-kmd-const "DRM_XE_MEM_REGION_CLASS_SYSMEM"))
                   (< (drm-get at "drm_xe_mem_region" "instance") 32))
          (setf (drm-placement d) (ash 1 (drm-get at "drm_xe_mem_region" "instance")) found 1))))
    (when (= found 0) (host-write-string "i915: xe reports no system memory region") (host-newline))
    found))

(defun drm-xe-context (d)
  "xe: a VM, the system memory's placement, a queue on render engine 0 of GT 0, a syncobj: 1, or 0 and why"
  (declare (type i915-drm d))
  (let ((rc 0))
    (declare (type (signed-byte 32) rc))
    (host-dev-arg-clear)
    (setq rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_VM_CREATE")))
    (setf (drm-vm d) (drm-get 0 "drm_xe_vm_create" "vm_id"))
    (when (< rc 0) (drm-say-failed "a VM" (- rc)) (return-from drm-xe-context 0))
    (when (= (drm-xe-sysmem d) 0) (return-from drm-xe-context 0))
    (host-dev-arg-clear)
    (drm-put +drm-aux+ "drm_xe_engine_class_instance" "engine_class" (i915-kmd-const "DRM_XE_ENGINE_CLASS_RENDER"))
    (drm-put 0 "drm_xe_exec_queue_create" "width" 1)
    (drm-put 0 "drm_xe_exec_queue_create" "num_placements" 1)
    (drm-put 0 "drm_xe_exec_queue_create" "vm_id" (drm-vm d))
    (drm-put 0 "drm_xe_exec_queue_create" "instances" (host-dev-arg-addr +drm-aux+))
    (setq rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_EXEC_QUEUE_CREATE")))
    (setf (drm-queue d) (drm-get 0 "drm_xe_exec_queue_create" "exec_queue_id"))
    (when (< rc 0) (drm-say-failed "a queue" (- rc)) (return-from drm-xe-context 0))
    (host-dev-arg-clear)
    (setq rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_SYNCOBJ_CREATE")))
    (setf (drm-sync d) (drm-get 0 "drm_syncobj_create" "handle"))
    (setf (drm-ctx d) (drm-queue d))
    (if (< rc 0) (progn (drm-say-failed "a syncobj" (- rc)) 0) 1)))

(defun drm-ctx-param (d param value)
  "i915: the context's PARAM set to VALUE (GEM_CONTEXT_SETPARAM): 1, or 0 and why"
  (declare (type i915-drm d) (type (unsigned-byte 64) param value))
  (host-dev-arg-clear)
  (drm-put 0 "drm_i915_gem_context_param" "ctx_id" (drm-ctx d))
  (drm-put 0 "drm_i915_gem_context_param" "param" param)
  (drm-put 0 "drm_i915_gem_context_param" "value" value)
  (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_I915_GEM_CONTEXT_SETPARAM"))))
    (declare (type (signed-byte 32) rc))
    (if (< rc 0) (progn (drm-say-failed "a context parameter" (- rc)) 0) 1)))

(defun i915-drm-context (d)
  "a context of its own (xe: a VM and a queue): 1, or 0 and why"
  (declare (type i915-drm d))
  (if (= (drm-driver d) +drm-xe+)
      (drm-xe-context d)
      (progn
        (host-dev-arg-clear)
        (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_I915_GEM_CONTEXT_CREATE_EXT"))))
          (declare (type (signed-byte 32) rc))
          (setf (drm-ctx d) (drm-get 0 "drm_i915_gem_context_create_ext" "ctx_id"))
          (cond ((< rc 0) (drm-say-failed "a context" (- rc)) 0)
                ;; a hang of a batch of ours resets this context only, which is then banned and not run again
                ((= (drm-ctx-param d (i915-kmd-const "I915_CONTEXT_PARAM_RECOVERABLE") 0) 0) 0)
                ((= (drm-ctx-param d (i915-kmd-const "I915_CONTEXT_PARAM_BANNABLE") 1) 0) 0)
                (t 1))))))

(defun drm-xe-sync-wait (d what)
  "xe: SYNCOBJ_WAIT on the syncobj, one second at most from now: 1, or 0 and why (WHAT waited for)"
  (declare (type i915-drm d) (type string what))
  (host-dev-arg-clear)
  (host-dev-arg-set32 +drm-aux+ (drm-sync d))
  (drm-put 0 "drm_syncobj_wait" "handles" (host-dev-arg-addr +drm-aux+))
  (drm-put 0 "drm_syncobj_wait" "count_handles" 1)
  (drm-put 0 "drm_syncobj_wait" "flags" (logior (i915-kmd-const "DRM_SYNCOBJ_WAIT_FLAGS_WAIT_ALL")
                                                (i915-kmd-const "DRM_SYNCOBJ_WAIT_FLAGS_WAIT_FOR_SUBMIT")))
  (drm-put 0 "drm_syncobj_wait" "timeout_nsec" (+ (host-dev-now-ns) 1000000000))
  (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_SYNCOBJ_WAIT"))))
    (declare (type (signed-byte 32) rc))
    (if (< rc 0) (progn (drm-say-failed what (- rc)) 0) 1)))

(defun drm-xe-sync-at (at)
  "the block's drm_xe_sync at AT: the syncobj, signalled"
  (declare (type (unsigned-byte 32) at))
  (drm-put at "drm_xe_sync" "type" (i915-kmd-const "DRM_XE_SYNC_TYPE_SYNCOBJ"))
  (drm-put at "drm_xe_sync" "flags" (i915-kmd-const "DRM_XE_SYNC_FLAG_SIGNAL")))

(defun drm-xe-bind (d i)
  "xe: buffer I bound in the VM at its address, write-combined (the model's PAT index), waited for: 1, or 0"
  (declare (type i915-drm d) (type (unsigned-byte 8) i))
  (host-dev-arg-clear)
  (drm-put +drm-aux+ "drm_xe_sync" "addr" (drm-sync d))
  (drm-xe-sync-at +drm-aux+)
  (drm-put 0 "drm_xe_vm_bind" "vm_id" (drm-vm d))
  (drm-put 0 "drm_xe_vm_bind" "num_binds" 1)
  (let ((b (kmd-off "drm_xe_vm_bind" "bind")))
    (drm-put b "drm_xe_vm_bind_op" "obj" (aref (drm-handle d) i))
    (drm-put b "drm_xe_vm_bind_op" "pat_index" +drm-pat-wc+)
    (drm-put b "drm_xe_vm_bind_op" "range" (aref (drm-bytes d) i))
    (drm-put b "drm_xe_vm_bind_op" "addr" (aref (drm-gpu d) i))
    (drm-put b "drm_xe_vm_bind_op" "op" (i915-kmd-const "DRM_XE_VM_BIND_OP_MAP")))
  (drm-put 0 "drm_xe_vm_bind" "num_syncs" 1)
  (drm-put 0 "drm_xe_vm_bind" "syncs" (host-dev-arg-addr +drm-aux+))
  (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_VM_BIND"))))
    (declare (type (signed-byte 32) rc))
    (if (< rc 0) (progn (drm-say-failed "a bind" (- rc)) 0) (drm-xe-sync-wait d "the bind"))))

(defun i915-drm-alloc-mode (d size wb)
  "a buffer of SIZE bytes (a multiple of 4096), mapped write-combined (WB 0) or CPU-cached WRITEBACK (WB 1;
   use I915-DRM-SYNC-CACHE on non-LLC hosts): its number (from 0), or -1 and why"
  (declare (type i915-drm d) (type (unsigned-byte 64) size) (type (unsigned-byte 8) wb))
  (let ((i (drm-nbos d)) (rc 0) (offset 0))
    (declare (type (signed-byte 32) rc) (type (unsigned-byte 64) offset))
    (cond ((>= i +drm-bos+) (host-write-string "i915: more than 8 buffers") (host-newline) -1)
          ((> size +drm-slot+) (host-write-string "i915: a buffer over 16 MiB") (host-newline) -1)
          (t
           (host-dev-arg-clear)
           (if (= (drm-driver d) +drm-xe+)
               (progn
                 ;; not private to the VM (vm_id 0): bound below
                 (drm-put 0 "drm_xe_gem_create" "size" size)
                 (drm-put 0 "drm_xe_gem_create" "placement" (drm-placement d))
                 (drm-put 0 "drm_xe_gem_create" "cpu_caching"
                          (if (= wb 1) (i915-kmd-const "DRM_XE_GEM_CPU_CACHING_WB")
                              (i915-kmd-const "DRM_XE_GEM_CPU_CACHING_WC")))
                 (setq rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_GEM_CREATE")))
                 (setf (aref (drm-handle d) i) (drm-get 0 "drm_xe_gem_create" "handle"))
                 (when (= rc 0)
                   (host-dev-arg-clear)
                   (drm-put 0 "drm_xe_gem_mmap_offset" "handle" (aref (drm-handle d) i))
                   (setq rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_GEM_MMAP_OFFSET")))
                   (setq offset (drm-get 0 "drm_xe_gem_mmap_offset" "offset"))))
               (progn
                 (drm-put 0 "drm_i915_gem_create" "size" size)
                 (setq rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_I915_GEM_CREATE")))
                 (setf (aref (drm-handle d) i) (drm-get 0 "drm_i915_gem_create" "handle"))
                 (when (= rc 0)
                   (host-dev-arg-clear)
                   (drm-put 0 "drm_i915_gem_mmap_offset" "handle" (aref (drm-handle d) i))
                   (drm-put 0 "drm_i915_gem_mmap_offset" "flags"
                            (if (= wb 1) (i915-kmd-const "I915_MMAP_OFFSET_WB")
                                (i915-kmd-const "I915_MMAP_OFFSET_WC")))
                   (setq rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_I915_GEM_MMAP_OFFSET")))
                   (setq offset (drm-get 0 "drm_i915_gem_mmap_offset" "offset")))))
           (if (< rc 0)
               (progn (drm-say-failed "a buffer" (- rc)) -1)
               (let ((m (host-dev-map (drm-fd d) offset size)))
                 (if (= m 0)
                     (progn (drm-say-failed "its mapping" (host-dev-errno)) -1)
                     (progn (setf (aref (drm-bytes d) i) size (aref (drm-map d) i) m
                                  (aref (drm-gpu d) i) (* (1+ i) +drm-slot+) (drm-nbos d) (1+ i))
                            (if (and (= (drm-driver d) +drm-xe+) (= (drm-xe-bind d i) 0)) -1 i)))))))))

(defun i915-drm-alloc (d size)
  "a buffer of SIZE bytes (a multiple of 4096), mapped write-combined: its number (from 0), or -1 and why"
  (declare (type i915-drm d) (type (unsigned-byte 64) size))
  (i915-drm-alloc-mode d size 0))

(defun i915-drm-alloc-wb (d size)
  "a buffer of SIZE bytes (a multiple of 4096), mapped CPU-cached WRITEBACK: its number (from 0), or -1"
  (declare (type i915-drm d) (type (unsigned-byte 64) size))
  (i915-drm-alloc-mode d size 1))

(defun i915-drm-sync-cache (d bo op)
  "PR 9 non-coherent cache maintenance on buffer BO: OP 1 clean (CPU writes -> GPU via GEM_SET_DOMAIN GTT),
   OP 2 invalidate (GPU writes -> CPU via GEM_SET_DOMAIN CPU). No-op on xe (VM_BIND coherent) -> 1 or 0"
  (declare (type i915-drm d) (type (unsigned-byte 8) bo op))
  (when (= (drm-driver d) +drm-xe+)
    (return-from i915-drm-sync-cache 1))
  (host-dev-arg-clear)
  (drm-put 0 "drm_i915_gem_set_domain" "handle" (aref (drm-handle d) bo))
  (if (= op 1)
      (progn
        (drm-put 0 "drm_i915_gem_set_domain" "read_domains" (i915-kmd-const "I915_GEM_DOMAIN_GTT"))
        (drm-put 0 "drm_i915_gem_set_domain" "write_domain" 0))
      (progn
        (drm-put 0 "drm_i915_gem_set_domain" "read_domains" (i915-kmd-const "I915_GEM_DOMAIN_CPU"))
        (drm-put 0 "drm_i915_gem_set_domain" "write_domain" 0)))
  (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_I915_GEM_SET_DOMAIN"))))
    (declare (type (signed-byte 32) rc))
    (if (< rc 0) (progn (drm-say-failed "cache domain sync" (- rc)) 0) 1)))

(defun drm-object (d i k flags)
  "object K of the block's list at 256 (56 bytes each): buffer I, pinned at its address, with FLAGS"
  (declare (type i915-drm d) (type (unsigned-byte 8) i) (type (unsigned-byte 32) k) (type (unsigned-byte 64) flags))
  (let ((at (+ 256 (* k (kmd-sizeof "drm_i915_gem_exec_object2")))))
    (drm-put at "drm_i915_gem_exec_object2" "handle" (aref (drm-handle d) i))
    (drm-put at "drm_i915_gem_exec_object2" "offset" (aref (drm-gpu d) i))
    (drm-put at "drm_i915_gem_exec_object2" "flags" (logior (i915-kmd-const "EXEC_OBJECT_PINNED") flags))))

(defun drm-xe-exec (d bo)
  "xe: buffer BO's batch run on the queue (it ends at its MI_BATCH_BUFFER_END), the syncobj signalled when
   done: 1, or 0 and why"
  (declare (type i915-drm d) (type (unsigned-byte 8) bo))
  (host-dev-arg-clear)
  (drm-put +drm-aux+ "drm_xe_sync" "addr" (drm-sync d))
  (drm-xe-sync-at +drm-aux+)
  (drm-put 0 "drm_xe_exec" "exec_queue_id" (drm-queue d))
  (drm-put 0 "drm_xe_exec" "num_syncs" 1)
  (drm-put 0 "drm_xe_exec" "syncs" (host-dev-arg-addr +drm-aux+))
  (drm-put 0 "drm_xe_exec" "address" (aref (drm-gpu d) bo))
  (drm-put 0 "drm_xe_exec" "num_batch_buffer" 1)
  (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_EXEC"))))
    (declare (type (signed-byte 32) rc))
    (if (< rc 0) (progn (drm-say-failed "the batch" (- rc)) 0) 1)))

(defun i915-drm-exec (d bo dwords engine)
  "DWORDS of buffer BO run as a batch on ENGINE, every buffer pinned and written: 1, or 0 and why. The
   objects at 256 of the block (56 bytes each), BO first; execbuffer2 at 0. On xe, the queue's engine"
  (declare (type i915-drm d) (type (unsigned-byte 8) bo) (type (unsigned-byte 32) dwords engine))
  ;; no batch reaches the driver unchecked (bcheck.lisp)
  (when (= (i915-batch-check d bo dwords) 0)
    (return-from i915-drm-exec 0))
  (when (= (drm-driver d) +drm-xe+)
    (return-from i915-drm-exec (drm-xe-exec d bo)))
  (host-dev-arg-clear)
  (drm-object d bo 0 0)
  (let ((k 1))
    (declare (type (unsigned-byte 32) k))
    (dotimes (i (drm-nbos d))
      (when (/= i bo)
        (drm-object d i k (i915-kmd-const "EXEC_OBJECT_WRITE"))
        (setq k (1+ k))))
    (drm-put 0 "drm_i915_gem_execbuffer2" "buffers_ptr" (host-dev-arg-addr 256))
    (drm-put 0 "drm_i915_gem_execbuffer2" "buffer_count" k)
    (drm-put 0 "drm_i915_gem_execbuffer2" "batch_len" (* 4 dwords))
    (drm-put 0 "drm_i915_gem_execbuffer2" "flags"
             (logior engine (i915-kmd-const "I915_EXEC_NO_RELOC") (i915-kmd-const "I915_EXEC_BATCH_FIRST")))
    (drm-put 0 "drm_i915_gem_execbuffer2" "rsvd1" (drm-ctx d)))
  (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_I915_GEM_EXECBUFFER2"))))
    (declare (type (signed-byte 32) rc))
    (if (< rc 0) (progn (drm-say-failed "the batch" (- rc)) 0) 1)))

(defun i915-drm-wait (d bo)
  "wait for buffer BO's work, at most one second: 1, or 0 and why"
  (declare (type i915-drm d) (type (unsigned-byte 8) bo))
  (when (= (drm-driver d) +drm-xe+)
    (return-from i915-drm-wait (drm-xe-sync-wait d "the wait")))
  (host-dev-arg-clear)
  (drm-put 0 "drm_i915_gem_wait" "bo_handle" (aref (drm-handle d) bo))
  (drm-put 0 "drm_i915_gem_wait" "timeout_ns" 1000000000)
  (let ((rc (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_I915_GEM_WAIT"))))
    (declare (type (signed-byte 32) rc))
    (if (< rc 0) (progn (drm-say-failed "the wait" (- rc)) 0) 1)))

(defun i915-drm-close (d)
  "every map unmapped, every buffer closed, the node closed"
  (declare (type i915-drm d))
  (dotimes (i (drm-nbos d))
    (host-dev-unmap (aref (drm-map d) i))
    (host-dev-arg-clear)
    (drm-put 0 "drm_gem_close" "handle" (aref (drm-handle d) i))
    (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_GEM_CLOSE")))
  (setf (drm-nbos d) 0)
  (when (and (= (drm-driver d) +drm-xe+) (>= (drm-fd d) 0))
    (host-dev-arg-clear)
    (drm-put 0 "drm_syncobj_destroy" "handle" (drm-sync d))
    (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_SYNCOBJ_DESTROY"))
    (host-dev-arg-clear)
    (drm-put 0 "drm_xe_exec_queue_destroy" "exec_queue_id" (drm-queue d))
    (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_EXEC_QUEUE_DESTROY"))
    (host-dev-arg-clear)
    (drm-put 0 "drm_xe_vm_destroy" "vm_id" (drm-vm d))
    (host-dev-ioctl (drm-fd d) (drm-ioctl "DRM_IOCTL_XE_VM_DESTROY")))
  (when (>= (drm-fd d) 0) (host-dev-close (drm-fd d)) (setf (drm-fd d) -1))
  nil)

;;; ---- the reference kernel (ctil --eval) ---------------------------------------------------------------
;;;
;;; core's DEV-REF-OPEN and DEV-REF-IOCTL defined again: renderD128 is the node of *DRM-REF-DRIVER* ("i915" or
;;; "xe") on the model's device (or *DRM-REF-CHIP*'s), the others absent; each ioctl is printed with its struct and answered with
;;; fixed handles; a buffer's mmap offset is its handle times 1 MiB; a batch runs MI_STORE_DATA_IMM (to a
;;; pinned or bound buffer) and ends at MI_BATCH_BUFFER_END; the commands of *DRM-REF-STATE* are printed and
;;; kept, and GPGPU_WALKER's threads run on the EU guest where the model has one (euexec.lisp, gen 9); any
;;; other command refused. On xe a bind's PAT
;;; index must be the model's, a wait's absolute timeout later than the clock.

(defvar *drm-trace* t "print each reference ioctl")
(defvar *drm-ref-handles* 0)
(defvar *drm-ref-sync-clean* 0 "reference count of GEM_SET_DOMAIN clean (GTT) ioctls")
(defvar *drm-ref-sync-inv* 0 "reference count of GEM_SET_DOMAIN invalidate (CPU) ioctls")
(defvar *drm-ref-alloc-wb* 0 "reference count of WB mmap_offset allocations")
(defvar *drm-ref-alloc-wc* 0 "reference count of WC mmap_offset allocations")
(defvar *drm-ref-driver* "i915" "the reference node's driver")
(defvar *drm-ref-chip* 0 "the device id the reference node reports: 0 the model's own, else another device's")
(defvar *drm-ref-binds* nil "xe: ((address . handle) ...), the VM's binds")
(defvar *drm-ref-state* '("PIPE_CONTROL" "PIPELINE_SELECT" "STATE_BASE_ADDRESS" "MEDIA_VFE_STATE" "MEDIA_CURBE_LOAD"
                          "MEDIA_INTERFACE_DESCRIPTOR_LOAD" "GPGPU_WALKER" "MEDIA_STATE_FLUSH")
  "the commands the reference reads (printed, their length checked): state and dispatches")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun drm-ioctl-named (request)
    (or (find request *i915-ioctls* :key (lambda (i) (i915-ioctl-number (first i) :linux)))
        (error "the reference kernel has no ioctl ~8,'0X" request)))
  (defun drm-trace-struct (base struct)
    (format t "~{ ~{~A=~X~}~}" (mapcar (lambda (f) (list (first f) (dev-ref-get (+ base (second f)) (min 8 (third f)))))
                                      (fourth (kmd-struct struct)))))
  (defun drm-ref-chip ()
    "the device id the reference node reports (*DRM-REF-CHIP*, 0 the model's)"
    (if (= *drm-ref-chip* 0) (model-prop (i915-model) :device-id) *drm-ref-chip*))
  (defun drm-ref-map-of (handle)
    "the reference map of the buffer HANDLE (its mmap offset handle * 1 MiB)"
    (or (find (* handle #x100000) *dev-maps* :key #'second) (error "buffer ~D is not mapped" handle)))
  (defun drm-ref-run (batch objects)
    "run BATCH's bytes as a batch buffer; OBJECTS ((gpu . bytes) ...) the pinned buffers"
    (let ((at 0) (state nil))
      (labels ((dw (n) (let ((v 0)) (dotimes (i 4 v) (setq v (logior v (ash (aref batch (+ at (* 4 n) i)) (* 8 i)))))))
               (store (addr v)
                 (let ((o (find-if (lambda (o) (and (>= addr (car o)) (< addr (+ (car o) (length (cdr o)))))) objects)))
                   (unless o (error "MI_STORE_DATA_IMM to ~X, in no buffer given" addr))
                   (dotimes (i 4) (setf (aref (cdr o) (+ (- addr (car o)) i)) (ldb (byte 8 (* 8 i)) v))))))
        (loop
          (let* ((w (dw 0)) (names (i915-cmd-of w "render")))
            (cond ((member "MI_BATCH_BUFFER_END" names :test #'string=)
                   (when *drm-trace* (format t "  MI_BATCH_BUFFER_END~%"))
                   (return))
                  ((member "MI_NOOP" names :test #'string=) (incf at 4))
                  ((member "MI_STORE_DATA_IMM" names :test #'string=)
                   ;; "Store Qword" (bit 21): the "Immediate Data" whole, a qword at an 8-aligned address
                   (let ((addr (logior (logand (dw 1) #xFFFFFFFC) (ash (logand (dw 2) #xFFFF) 32)))
                         (qword (ldb (byte 1 21) w)) (len (+ 2 (ldb (byte 10 0) w))))
                     (unless (= len (+ 4 qword))
                       (error "MI_STORE_DATA_IMM of ~D dwords with Store Qword ~D" len qword))
                     (when (and (= qword 1) (/= (logand addr 7) 0))
                       (error "MI_STORE_DATA_IMM of a qword at ~X, not 8-aligned" addr))
                     (when *drm-trace*
                       (format t "  MI_STORE_DATA_IMM ~X <- ~8,'0X~:[~;~:* ~8,'0X~]~%" addr (dw 3) (and (= qword 1) (dw 4))))
                     (store addr (dw 3))
                     (when (= qword 1) (store (+ addr 4) (dw 4)))
                     (incf at (* 4 len))))
                  ((intersection names *drm-ref-state* :test #'string=)
                   ;; a command of state or a dispatch: its length read, printed, not run (no EU here)
                   (let* ((name (first (intersection names *drm-ref-state* :test #'string=)))
                          (spec (i915-cmd-spec name))
                          (f (find "DWord Length" (i915-spec-fields spec) :key #'first :test #'string=))
                          (len (if f (+ (ldb (byte (1+ (- (third f) (second f))) (second f)) w) (getf (second spec) :bias))
                                   (getf (second spec) :length))))
                     (when *drm-trace*
                       (format t "  ~A (~D dwords)~:[~;~:*: ~{~8,'0X~^ ~}~]~%" name len
                               (and (string= name "GPGPU_WALKER") (loop for k from 1 below len collect (dw k)))))
                     ;; the state a dispatch reads kept; a dispatch run by the EU guest where the model has one
                     ;; (euexec.lisp's DRM-REF-WALK)
                     (let ((words (loop for k below len collect (dw k))))
                       (setq state (cons (cons name words) (remove name state :key #'car :test #'string=)))
                       (when (and (string= name "GPGPU_WALKER") (fboundp 'drm-ref-walk))
                         (funcall 'drm-ref-walk state objects)))
                     (incf at (* 4 len))))
                  (t (error "the reference runs no command ~8,'0X (~{~A~^ ~})" w names)))))))))

(defun dev-ref-open (path n)
  (cond ((and (string= path "/dev/dri/renderD") (= n 128)) (format t "open ~A~D: fd 3~%" path n) 3)
        (t (setq *dev-errno* 2) -2)))

(defun dev-ref-ioctl (fd request)
  (let* ((i (drm-ioctl-named request)) (name (first i)) (struct (fifth i)))
    (when *drm-trace*
      (format t "ioctl ~A (~8,'0X) on fd ~D:" name request fd)
      (drm-trace-struct 0 struct)
      (terpri))
    (flet ((put (field v) (dev-ref-set (first (kmd-field struct field)) (second (kmd-field struct field)) v)))
      (cond ((string= name "DRM_IOCTL_VERSION")
             (let ((at (- (dev-ref-get (first (kmd-field struct "name")) 8) +dev-arg-base+)) (n (length *drm-ref-driver*)))
               (dotimes (k n) (setf (aref *dev-arg* (+ at k)) (char-code (char *drm-ref-driver* k))))
               (setf (aref *dev-arg* (+ at n)) 0)
               (put "name_len" n)))
            ((string= name "DRM_IOCTL_I915_GETPARAM")
             (dev-ref-set (- (dev-ref-get 8 8) +dev-arg-base+) 4 (drm-ref-chip)))
            ((string= name "DRM_IOCTL_I915_GEM_CONTEXT_CREATE_EXT") (put "ctx_id" 1))
            ((string= name "DRM_IOCTL_I915_GEM_CREATE") (put "handle" (incf *drm-ref-handles*)))
            ((string= name "DRM_IOCTL_I915_GEM_MMAP_OFFSET")
             (if (= (dev-ref-get (first (kmd-field struct "flags")) 8) (i915-kmd-constant "I915_MMAP_OFFSET_WB"))
                 (incf *drm-ref-alloc-wb*)
                 (incf *drm-ref-alloc-wc*))
             (put "offset" (* (dev-ref-get 0 4) #x100000)))
            ((string= name "DRM_IOCTL_I915_GEM_SET_DOMAIN")
             (let ((rd (dev-ref-get (first (kmd-field struct "read_domains")) 4)))
               (cond ((= rd (i915-kmd-constant "I915_GEM_DOMAIN_GTT")) (incf *drm-ref-sync-clean*))
                     ((= rd (i915-kmd-constant "I915_GEM_DOMAIN_CPU")) (incf *drm-ref-sync-inv*)))))
            ((string= name "DRM_IOCTL_I915_GEM_EXECBUFFER2")
             (let* ((n (dev-ref-get 8 4)) (base (- (dev-ref-get 0 8) +dev-arg-base+))
                    (objs (loop for k below n
                                collect (let ((at (+ base (* k (kmd-sizeof "drm_i915_gem_exec_object2")))))
                                          (when *drm-trace*
                                            (format t "  object ~D:" k)
                                            (drm-trace-struct at "drm_i915_gem_exec_object2")
                                            (terpri))
                                          (cons (dev-ref-get (+ at 24) 8)
                                                (cddr (drm-ref-map-of (dev-ref-get at 4))))))))
               (drm-ref-run (cdr (first objs)) objs)))
            ((string= name "DRM_IOCTL_XE_DEVICE_QUERY")
             (let* ((q (dev-ref-get 8 4)) (data (dev-ref-get 16 8))
                    (size (cond ((= q (i915-kmd-constant "DRM_XE_DEVICE_QUERY_CONFIG")) (+ 8 (* 5 8)))
                                ((= q (i915-kmd-constant "DRM_XE_DEVICE_QUERY_MEM_REGIONS"))
                                 (+ 8 (second (kmd-struct "drm_xe_mem_region"))))
                                (t (error "the reference answers no query ~D" q)))))
               (put "size" size)
               (unless (= data 0)
                 (let ((at (- data +dev-arg-base+)))
                   (if (= q (i915-kmd-constant "DRM_XE_DEVICE_QUERY_CONFIG"))
                       (progn (dev-ref-set at 4 5) (dev-ref-set (+ at 8) 8 (drm-ref-chip)))
                       ;; one region: system memory, instance 0
                       (progn (dev-ref-set at 4 1) (dev-ref-set (+ at 8) 2 0) (dev-ref-set (+ at 10) 2 0)))))))
            ((string= name "DRM_IOCTL_XE_VM_CREATE") (put "vm_id" 1))
            ((string= name "DRM_IOCTL_XE_EXEC_QUEUE_CREATE")
             (let ((inst (- (dev-ref-get (first (kmd-field struct "instances")) 8) +dev-arg-base+)))
               (unless (= (dev-ref-get inst 2) (i915-kmd-constant "DRM_XE_ENGINE_CLASS_RENDER"))
                 (error "a queue on engine class ~D" (dev-ref-get inst 2)))
               (put "exec_queue_id" 1)))
            ((string= name "DRM_IOCTL_SYNCOBJ_CREATE") (put "handle" 7))
            ((string= name "DRM_IOCTL_XE_GEM_CREATE") (put "handle" (incf *drm-ref-handles*)))
            ((string= name "DRM_IOCTL_XE_GEM_MMAP_OFFSET") (put "offset" (* (dev-ref-get 8 4) #x100000)))
            ((string= name "DRM_IOCTL_XE_VM_BIND")
             (let ((b (first (kmd-field struct "bind"))))
               (flet ((op (f) (dev-ref-get (+ b (first (kmd-field "drm_xe_vm_bind_op" f))) (second (kmd-field "drm_xe_vm_bind_op" f)))))
                 (unless (= (op "pat_index") (model-prop (i915-model) :pat-wc))
                   (error "a bind of PAT index ~D, the model's ~D" (op "pat_index") (model-prop (i915-model) :pat-wc)))
                 (when *drm-trace* (format t "  bind ~X: buffer ~D, ~X bytes~%" (op "addr") (op "obj") (op "range")))
                 (push (cons (op "addr") (op "obj")) *drm-ref-binds*))))
            ((string= name "DRM_IOCTL_XE_EXEC")
             (let* ((addr (dev-ref-get (first (kmd-field struct "address")) 8))
                    (objs (mapcar (lambda (b) (cons (car b) (cddr (drm-ref-map-of (cdr b))))) *drm-ref-binds*))
                    (batch (find addr objs :key #'car)))
               (unless batch (error "a batch at ~X, bound nowhere" addr))
               (drm-ref-run (cdr batch) objs)))
            ((string= name "DRM_IOCTL_SYNCOBJ_WAIT")
             (unless (> (dev-ref-get 8 8) *dev-now-ns*) (error "a wait with no time left")))))
    0))
