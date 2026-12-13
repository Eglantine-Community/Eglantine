;;;; kmd.lisp - the kernel's GPU devices as the description reaches them: msm DRM (Linux) and KGSL (Android), with no Vulkan between.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Everything a submission needs is described here, once for every platform: the argument structs
;;;; of the ioctls (their C layout, LP64), the ioctl numbers, the steps (open the device, check its chip
;;;; against the model's, make a context, allocate and map memory, submit a command stream, wait). The
;;;; resolute (tools/ctil/resolute/adreno) gives the system calls and no more, over a block of bytes
;;;; it owns, the argument block:
;;;;
;;;;   (host-adreno-open path n)         open PATH (PATH and N in decimal when N >= 0): an fd, or -errno
;;;;   (host-adreno-close fd)
;;;;   (host-adreno-ioctl fd request)    ioctl(FD, REQUEST, the block): 0, or -errno
;;;;   (host-adreno-arg-clear) (host-adreno-arg-set32 off v) (host-adreno-arg-set64 off v)
;;;;   (host-adreno-arg-get32 off) (host-adreno-arg-get64 off)
;;;;   (host-adreno-arg-addr off)        the block's address plus OFF (a pointer an argument struct holds)
;;;;   (host-adreno-arg-is off text)     1 when the bytes at OFF are TEXT's and a 0
;;;;   (host-adreno-map fd offset size)  mmap(FD, OFFSET, SIZE) read-write shared: a map number from 1, 0
;;;;                                     when it fails (HOST-ADRENO-ERRNO says why)
;;;;   (host-adreno-unmap map) (host-adreno-map-write32 map off v) (host-adreno-map-read32 map off)
;;;;   (host-adreno-errno) (host-adreno-say-errno e)   the last error, its text (strerror) printed
;;;;   (host-adreno-say-arg off n)       the N bytes at OFF printed as text (a driver's name)
;;;;   (host-adreno-now-ns)              CLOCK_MONOTONIC, for msm's absolute timeouts
;;;;
;;;; Sources ([MESAFD], MIT): include/drm-uapi/msm_drm.h and drm.h, the msm DRM's interface;
;;;; src/freedreno/vulkan/tu_knl_drm_msm.cc and tu_knl_kgsl.cc, the order turnip takes the steps in and
;;;; the flags it gives them. [QCKGSL] include/uapi/linux/msm_kgsl.h (GPL-2.0 WITH Linux-syscall-note):
;;;; KGSL's interface, its numbers and layouts taken as the interface they are. tests/isa/adreno/kmd.lisp
;;;; checks every layout and number against both headers (REGEN mode) and runs the steps against a
;;;; kernel described in Lisp (the defhosts' reference bodies below).

(in-package :isa.adreno)

;;; ---- argument structs (core's DEFKMD-STRUCT, src/core/kmd.lisp) ------------------------------------

;; msm DRM (include/drm-uapi/msm_drm.h; drm.h's drm_version and drm_gem_close are core's, src/core/kmd.lisp)
(defkmd-struct drm_msm_timespec (tv_sec :s64) (tv_nsec :s64))
(defkmd-struct drm_msm_param (pipe :u32) (param :u32) (value :u64) (len :u32) (pad :u32))
(defkmd-struct drm_msm_gem_new (size :u64) (flags :u32) (handle :u32))
(defkmd-struct drm_msm_gem_info (handle :u32) (info :u32) (value :u64) (len :u32) (pad :u32))
(defkmd-struct drm_msm_gem_submit_cmd (type :u32) (submit_idx :u32) (submit_offset :u32) (size :u32) (pad :u32)
  (nr_relocs :u32) (relocs :u64))
(defkmd-struct drm_msm_gem_submit_bo (flags :u32) (handle :u32) (presumed :u64))
(defkmd-struct drm_msm_gem_submit (flags :u32) (fence :u32) (nr_bos :u32) (nr_cmds :u32) (bos :u64) (cmds :u64)
  (fence_fd :s32) (queueid :u32) (in_syncobjs :u64) (out_syncobjs :u64) (nr_in_syncobjs :u32) (nr_out_syncobjs :u32)
  (syncobj_stride :u32) (pad :u32))
(defkmd-struct drm_msm_wait_fence (fence :u32) (flags :u32) (timeout drm_msm_timespec) (queueid :u32))
(defkmd-struct drm_msm_submitqueue (flags :u32) (prio :u32) (id :u32))

;; KGSL (include/uapi/linux/msm_kgsl.h)
(defkmd-struct kgsl_device_getproperty (type :uint) (value :ptr) (sizebytes :size))
(defkmd-struct kgsl_devinfo (device_id :uint) (chip_id :uint) (mmu_enabled :uint) (gmem_gpubaseaddr :ulong)
  (gpu_id :uint) (gmem_sizebytes :size))
(defkmd-struct kgsl_drawctxt_create (flags :uint) (drawctxt_id :uint))
(defkmd-struct kgsl_drawctxt_destroy (drawctxt_id :uint))
(defkmd-struct kgsl_gpumem_alloc_id (id :uint) (flags :uint) (size :size) (mmapsize :size) (gpuaddr :ulong)
  (__pad :ulong 2))
(defkmd-struct kgsl_gpumem_free_id (id :uint) (__pad :uint))
(defkmd-struct kgsl_command_object (offset :u64) (gpuaddr :u64) (size :u64) (flags :uint) (id :uint))
(defkmd-struct kgsl_gpu_command (flags :u64) (cmdlist :u64) (cmdsize :uint) (numcmds :uint) (objlist :u64)
  (objsize :uint) (numobjs :uint) (synclist :u64) (syncsize :uint) (numsyncs :uint) (context_id :uint)
  (timestamp :uint))
(defkmd-struct kgsl_device_waittimestamp_ctxtid (context_id :uint) (timestamp :uint) (timeout :uint))
;; a dma-buf imported (a scanout buffer of the window: an AHardwareBuffer's, a KMS dumb buffer's), and a
;; submission's timestamp as a sync file (the acquire fence of its show): turnip's tu_knl_kgsl.cc takes the same
(defkmd-struct kgsl_timestamp_event (type :int) (timestamp :uint) (context_id :uint) (priv :ptr) (len :size))
(defkmd-struct kgsl_timestamp_event_fence (fence_fd :int))
(defkmd-struct kgsl_gpuobj_info (gpuaddr :u64) (flags :u64) (size :u64) (va_len :u64) (va_addr :u64) (id :uint))
(defkmd-struct kgsl_gpuobj_import (priv :u64) (priv_len :u64) (flags :u64) (type :uint) (id :uint))
(defkmd-struct kgsl_gpuobj_import_dma_buf (fd :int))
(defkmd-struct kgsl_gpuobj_import_useraddr (virtaddr :u64))
(defkmd-struct kgsl_gpumem_sync_cache (gpuaddr :ulong) (id :uint) (op :uint) (offset :size) (length :size))
;; a submission that waits for a sync file first (the display's release fence of the buffer it writes)
(defkmd-struct kgsl_command_syncpoint (priv :u64) (size :u64) (type :uint))
(defkmd-struct kgsl_cmd_syncpoint_fence (fd :int))

;;; ---- ioctl numbers ----------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *kmd-ioctls*
    ;; (name dir type nr struct): drm.h's DRM_IOCTL_BASE 'd' (64h) and DRM_COMMAND_BASE 40h; msm_kgsl.h's
    ;; KGSL_IOC_TYPE 09h
    '(("DRM_IOCTL_VERSION" :rw #x64 #x00 "drm_version")
      ("DRM_IOCTL_GEM_CLOSE" :w #x64 #x09 "drm_gem_close")
      ("DRM_IOCTL_MSM_GET_PARAM" :rw #x64 #x40 "drm_msm_param")
      ("DRM_IOCTL_MSM_GEM_NEW" :rw #x64 #x42 "drm_msm_gem_new")
      ("DRM_IOCTL_MSM_GEM_INFO" :rw #x64 #x43 "drm_msm_gem_info")
      ("DRM_IOCTL_MSM_GEM_SUBMIT" :rw #x64 #x46 "drm_msm_gem_submit")
      ("DRM_IOCTL_MSM_WAIT_FENCE" :w #x64 #x47 "drm_msm_wait_fence")
      ("DRM_IOCTL_MSM_SUBMITQUEUE_NEW" :rw #x64 #x4A "drm_msm_submitqueue")
      ("IOCTL_KGSL_DEVICE_GETPROPERTY" :rw #x09 #x02 "kgsl_device_getproperty")
      ("IOCTL_KGSL_DEVICE_WAITTIMESTAMP_CTXTID" :w #x09 #x07 "kgsl_device_waittimestamp_ctxtid")
      ("IOCTL_KGSL_DRAWCTXT_CREATE" :rw #x09 #x13 "kgsl_drawctxt_create")
      ("IOCTL_KGSL_DRAWCTXT_DESTROY" :w #x09 #x14 "kgsl_drawctxt_destroy")
      ("IOCTL_KGSL_GPUMEM_ALLOC_ID" :rw #x09 #x34 "kgsl_gpumem_alloc_id")
      ("IOCTL_KGSL_GPUMEM_FREE_ID" :rw #x09 #x35 "kgsl_gpumem_free_id")
      ("IOCTL_KGSL_GPU_COMMAND" :rw #x09 #x4A "kgsl_gpu_command")
      ("IOCTL_KGSL_TIMESTAMP_EVENT" :rw #x09 #x33 "kgsl_timestamp_event")
      ("IOCTL_KGSL_GPUOBJ_INFO" :rw #x09 #x47 "kgsl_gpuobj_info")
      ("IOCTL_KGSL_GPUOBJ_IMPORT" :rw #x09 #x48 "kgsl_gpuobj_import")
      ("IOCTL_KGSL_GPUMEM_SYNC_CACHE" :w #x09 #x37 "kgsl_gpumem_sync_cache"))
    "the ioctls the steps take, as the headers define them")

  (defun kmd-ioctl-number (name)
    (let ((i (or (assoc name *kmd-ioctls* :test #'string=) (error "no ioctl ~A (kmd.lisp)" name))))
      (apply #'kmd-ioc (rest i))))

  (defparameter *kmd-constants*
    '(;; msm_drm.h
      ("MSM_PIPE_3D0" #x10) ("MSM_PARAM_GPU_ID" #x01) ("MSM_PARAM_GMEM_SIZE" #x02) ("MSM_PARAM_CHIP_ID" #x03)
      ("MSM_BO_CACHED" #x00010000) ("MSM_BO_WC" #x00020000) ("MSM_INFO_GET_OFFSET" #x00) ("MSM_INFO_GET_IOVA" #x01)
      ("MSM_SUBMIT_CMD_BUF" #x0001) ("MSM_SUBMIT_BO_READ" #x0001) ("MSM_SUBMIT_BO_WRITE" #x0002)
      ("MSM_SUBMIT_FENCE_FD_IN" #x40000000)
      ;; msm_kgsl.h
      ("KGSL_PROP_DEVICE_INFO" #x1) ("KGSL_CONTEXT_SAVE_GMEM" #x1) ("KGSL_CONTEXT_NO_GMEM_ALLOC" #x2)
      ("KGSL_CONTEXT_PREAMBLE" #x10) ("KGSL_CACHEMODE_WRITECOMBINE" 0) ("KGSL_CACHEMODE_SHIFT" 26)
      ("KGSL_CMDLIST_IB" #x1) ("KGSL_CMDBATCH_SUBMIT_IB_LIST" #x4)
      ("KGSL_TIMESTAMP_EVENT_FENCE" 2) ("KGSL_USER_MEM_TYPE_DMABUF" 3) ("KGSL_USER_MEM_TYPE_ADDR" 2) ("KGSL_CMD_SYNCPOINT_TYPE_FENCE" 1)
      ("KGSL_CACHEMODE_WRITEBACK" 3) ("KGSL_GPUMEM_CACHE_CLEAN" 1) ("KGSL_GPUMEM_CACHE_INV" 2))
    "the constants the steps take, as the headers define them")

  (defun kmd-constant (name)
    (or (second (assoc name *kmd-constants* :test #'string=)) (error "no constant ~A (kmd.lisp)" name))))

(defmacro kmd-ioctl (name) (kmd-ioctl-number name))
(defmacro kmd-const (name) (kmd-constant name))

;; the argument block: a struct at BASE (its byte offset in the block); VALUE's bytes of the field's width, as C stores
;; it (a signed field's -1 is all ones)
(defmacro kmd-put (base struct field value)
  (destructuring-bind (off bytes) (kmd-field struct field)
    (ecase bytes
      (4 `(host-adreno-arg-set32 (+ ,base ,off) (ldb (byte 32 0) ,value)))
      (8 `(host-adreno-arg-set64 (+ ,base ,off) (ldb (byte 64 0) ,value))))))

(defmacro kmd-get (base struct field)
  (destructuring-bind (off bytes) (kmd-field struct field)
    (ecase bytes
      (4 `(host-adreno-arg-get32 (+ ,base ,off)))
      (8 `(host-adreno-arg-get64 (+ ,base ,off))))))

;;; ---- the resolute's primitives, and the kernel in Lisp that answers them without one ---------------
;;;
;;; Lowered, these are the resolute's functions. Evaluated (ctil --eval), the bodies below answer as a
;;; kernel would, so the steps run and their every argument is seen: *KMD-KERNEL* says which kernel
;;; (:none: no device node at all; :msm; :kgsl), the block is *KMD-ARG*, each ioctl is printed with the
;;; struct it was given (KMD-TRACE-IOCTL) and answered with fixed handles, addresses and fences.

(defvar *kmd-kernel* :none "the kernel the reference bodies play: :none, :msm or :kgsl")
(defvar *kmd-arg* (make-array 4096 :element-type '(unsigned-byte 8) :initial-element 0) "the reference argument block")
(defvar *kmd-errno* 0)
(defvar *kmd-maps* nil "the reference's maps: ((number . byte-array) ...)")
(defvar *kmd-trace* t "print each reference ioctl")
(defvar *kmd-ref-sync-clean* 0 "reference count of KGSL_GPUMEM_CACHE_CLEAN ioctls")
(defvar *kmd-ref-sync-inv* 0 "reference count of KGSL_GPUMEM_CACHE_INV ioctls")
(defvar *kmd-ref-alloc-wb* 0 "reference count of WRITEBACK KGSL allocations")
(defvar *kmd-ref-alloc-wc* 0 "reference count of WRITECOMBINE KGSL allocations")
(defvar *kmd-ref-ts* 5 "monotonic KGSL reference timestamp returned by IOCTL_KGSL_GPU_COMMAND")
(defvar *kmd-ref-submits* 0 "reference count of GPU command submissions")
(defvar *kmd-ref-waits* 0 "reference count of GPU timestamp waits")
(defparameter +kmd-arg-base+ #x7f0000000000 "the reference block's address")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun kmd-ref-get (off bytes)
    (let ((v 0)) (dotimes (i bytes v) (setq v (logior v (ash (aref *kmd-arg* (+ off i)) (* 8 i)))))))
  (defun kmd-ref-set (off bytes v)
    ;; the lowered setter takes an unsigned value of its width and traps on any other: the reference refuses it too
    (unless (<= 0 v (1- (ash 1 (* 8 bytes))))
      (error "host-adreno-arg-set~D at ~D: ~D is outside 0 .. 2^~D - 1 (the lowered call traps)" (* 8 bytes) off v
             (* 8 bytes)))
    (dotimes (i bytes) (setf (aref *kmd-arg* (+ off i)) (ldb (byte 8 (* 8 i)) v))))
  (defun kmd-ioctl-named (request)
    (or (find request *kmd-ioctls* :key (lambda (i) (apply #'kmd-ioc (rest i))))
        (error "the reference kernel has no ioctl ~8,'0X" request)))
  (defun kmd-trace-struct (base struct)
    (format t "~{ ~{~A=~X~}~}" (mapcar (lambda (f) (list (first f) (kmd-ref-get (+ base (second f)) (min 8 (third f)))))
                                      (fourth (kmd-struct struct))))))

(defun kmd-ref-ioctl (fd request)
  "the reference kernel: the ioctl's struct at offset 0 of the block, printed; the answer written"
  (let* ((i (kmd-ioctl-named request)) (name (first i)) (struct (fifth i)))
    (when *kmd-trace*
      (format t "ioctl ~A (~8,'0X) on fd ~D:" name request fd)
      (kmd-trace-struct 0 struct)
      (terpri)
      ;; what a submission points at: its buffer and command (msm), its indirect buffer (KGSL)
      (cond ((string= name "DRM_IOCTL_MSM_GEM_SUBMIT")
             (format t "  bos[0]:") (kmd-trace-struct 256 "drm_msm_gem_submit_bo") (terpri)
             (format t "  cmds[0]:") (kmd-trace-struct 512 "drm_msm_gem_submit_cmd") (terpri))
            ((string= name "IOCTL_KGSL_GPU_COMMAND")
             (format t "  cmdlist[0]:") (kmd-trace-struct 256 "kgsl_command_object") (terpri))))
    (flet ((put (field v) (kmd-ref-set (first (kmd-field struct field)) (second (kmd-field struct field)) v)))
      (cond ((string= name "DRM_IOCTL_VERSION")
             (let ((at (- (kmd-ref-get (first (kmd-field struct "name")) 8) +kmd-arg-base+))
                   (driver (if (eq *kmd-kernel* :msm) "msm" "amdgpu")))
               (dotimes (k (length driver)) (setf (aref *kmd-arg* (+ at k)) (char-code (char driver k))))
               (setf (aref *kmd-arg* (+ at (length driver))) 0)
               (put "name_len" (length driver))))
            ((string= name "DRM_IOCTL_MSM_GET_PARAM") (put "value" (model-prop (adreno-model) :chip-id)))
            ((string= name "DRM_IOCTL_MSM_SUBMITQUEUE_NEW") (put "id" 1))
            ((string= name "DRM_IOCTL_MSM_GEM_NEW") (put "handle" (1+ (length *kmd-maps*))))
            ((string= name "DRM_IOCTL_MSM_GEM_INFO")
             (put "value" (if (= (kmd-ref-get 4 4) (kmd-const "MSM_INFO_GET_IOVA"))
                              (+ #x100000000 (* #x100000 (kmd-ref-get 0 4)))
                              (* #x1000 (kmd-ref-get 0 4)))))
            ((string= name "DRM_IOCTL_MSM_GEM_SUBMIT") (put "fence" 7))
            ((string= name "IOCTL_KGSL_DEVICE_GETPROPERTY")
             (let ((at (- (kmd-ref-get (first (kmd-field struct "value")) 8) +kmd-arg-base+)))
               (kmd-ref-set (+ at (first (kmd-field "kgsl_devinfo" "chip_id"))) 4 (model-prop (adreno-model) :chip-id))))
            ((string= name "IOCTL_KGSL_DRAWCTXT_CREATE") (put "drawctxt_id" 3))
            ((string= name "IOCTL_KGSL_GPUMEM_ALLOC_ID")
             (let ((id (1+ (length *kmd-maps*)))
                   (cm (ldb (byte 2 26) (kmd-ref-get (first (kmd-field struct "flags")) 4))))
               (if (= cm (kmd-const "KGSL_CACHEMODE_WRITEBACK"))
                   (incf *kmd-ref-alloc-wb*)
                   (incf *kmd-ref-alloc-wc*))
               (put "id" id) (put "mmapsize" (kmd-ref-get 8 8)) (put "gpuaddr" (+ #x100000000 (* #x100000 id)))))
            ((string= name "IOCTL_KGSL_GPUMEM_SYNC_CACHE")
             (let ((op (kmd-ref-get (first (kmd-field struct "op")) 4)))
               (cond ((= op (kmd-const "KGSL_GPUMEM_CACHE_CLEAN")) (incf *kmd-ref-sync-clean*))
                     ((= op (kmd-const "KGSL_GPUMEM_CACHE_INV")) (incf *kmd-ref-sync-inv*)))))
            ((string= name "IOCTL_KGSL_GPU_COMMAND")
             (incf *kmd-ref-submits*)
             (put "timestamp" *kmd-ref-ts*)
             (incf *kmd-ref-ts*))
            ((string= name "IOCTL_KGSL_DEVICE_WAITTIMESTAMP_CTXTID")
             (incf *kmd-ref-waits*))
            ((string= name "IOCTL_KGSL_GPUOBJ_IMPORT") (put "id" (+ 16 (length *kmd-maps*))))
            ((string= name "IOCTL_KGSL_GPUOBJ_INFO")
             (put "gpuaddr" (+ #x200000000 (* #x100000 (kmd-ref-get (first (kmd-field struct "id")) 4))))
             (put "size" #x7E9000))
            ((string= name "IOCTL_KGSL_TIMESTAMP_EVENT")
             ;; the fence: a sync file's fd written through priv
             (let ((at (- (kmd-ref-get (first (kmd-field struct "priv")) 8) +kmd-arg-base+)))
               (kmd-ref-set at 4 9)))))
    0))

(defhost host-adreno-open ((path string) (n s32)) s32
  (declare (ignore path n))
  (if (eq *kmd-kernel* :none) -2 (if (eq *kmd-kernel* :kgsl) 3 4)))
(defhost host-adreno-close ((fd s32)) nil (declare (ignore fd)) nil)
(defhost host-adreno-ioctl ((fd s32) (request u64)) s32 (kmd-ref-ioctl fd request))
(defhost host-adreno-arg-clear () nil (fill *kmd-arg* 0) nil)
(defhost host-adreno-arg-set32 ((off u32) (v u32)) nil (kmd-ref-set off 4 v) nil)
(defhost host-adreno-arg-set64 ((off u32) (v u64)) nil (kmd-ref-set off 8 v) nil)
(defhost host-adreno-arg-get32 ((off u32)) u32 (kmd-ref-get off 4))
(defhost host-adreno-arg-get64 ((off u32)) u64 (kmd-ref-get off 8))
(defhost host-adreno-arg-addr ((off u32)) u64 (+ +kmd-arg-base+ off))
;; guest EA's address in this process (the guest model's: a fixed base)
(defhost host-adreno-guest-addr ((ea u32)) u64 (+ #x700000000000 ea))
(defhost host-adreno-arg-is ((off u32) (text string)) u32
  (if (and (every (lambda (c k) (= (char-code c) (aref *kmd-arg* (+ off k)))) text
                  (loop for k from 0 below (length text) collect k))
           (= (aref *kmd-arg* (+ off (length text))) 0))
      1 0))
(defhost host-adreno-map ((fd s32) (offset u64) (size u64)) u32
  (declare (ignore fd))
  (when *kmd-trace* (format t "mmap at ~X, ~D bytes~%" offset size))
  (push (cons (1+ (length *kmd-maps*)) (make-array size :element-type '(unsigned-byte 8) :initial-element 0)) *kmd-maps*)
  (length *kmd-maps*))
(defhost host-adreno-unmap ((map u32)) nil (declare (ignore map)) nil)
(defhost host-adreno-map-write32 ((map u32) (off u64) (v u32)) nil
  (let ((m (cdr (assoc map *kmd-maps*)))) (dotimes (i 4) (setf (aref m (+ off i)) (ldb (byte 8 (* 8 i)) v)))) nil)
(defhost host-adreno-map-read32 ((map u32) (off u64)) u32
  (let ((m (cdr (assoc map *kmd-maps*))) (v 0)) (dotimes (i 4 v) (setq v (logior v (ash (aref m (+ off i)) (* 8 i)))))))
(defhost host-adreno-errno () s32 *kmd-errno*)
(defhost host-adreno-say-errno ((e s32)) nil
  (host-write-string (if (= e 2) "No such file or directory" "an error")) nil)
(defhost host-adreno-say-arg ((off u32) (n u32)) nil
  (dotimes (k n) (host-write-string (string (code-char (aref *kmd-arg* (+ off k)))))) nil)
(defhost host-adreno-now-ns () u64 1000000000)

;;; ---- the steps ------------------------------------------------------------------------------------

(defconstant +kmd-model-chip-id+ (model-prop (adreno-model) :chip-id)
  "the model's chip id (core, major, minor, patch: a byte each); its patch byte is not compared, as Mesa's
   GPUId(610) takes any patch level of 6.1.0")
(defconstant +kmd-msm+ 1)
(defconstant +kmd-kgsl+ 2)
(defconstant +kmd-bos+ 20 "a device's buffers: the rasterizer's 7, up to 3 scanout targets and 8 windows of guest memory in place (a8raster.lisp)")

(defun kmd-say-full ()
  (host-write-string "adreno: a buffer past the device's ") (host-write-udec +kmd-bos+) (host-write-string " is refused")
  (host-newline))

(defstruct (kmd (:conc-name kmd-))
  (kind 0 :type (unsigned-byte 8))                     ; +kmd-msm+, +kmd-kgsl+, 0 none
  (fd -1 :type (signed-byte 32))
  (queue 0 :type (unsigned-byte 32))                   ; msm's submitqueue, KGSL's context
  (chip 0 :type (unsigned-byte 64))                    ; the chip id the kernel reported
  (nbos 0 :type (unsigned-byte 8))
  (handle (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (20)))
  (iova (make-array 20 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (20)))
  (bytes (make-array 20 :element-type '(unsigned-byte 64) :initial-element 0) :type (simple-array (unsigned-byte 64) (20)))
  (map (make-array 20 :element-type '(unsigned-byte 32) :initial-element 0) :type (simple-array (unsigned-byte 32) (20)))
  (fence 0 :type (unsigned-byte 32)))

(defun kmd-say-failed (what e)
  "\"adreno: WHAT: <strerror> (errno E)\""
  (declare (type (signed-byte 32) e))
  (host-write-string "adreno: ")
  (host-write-string what)
  (host-write-string ": ")
  (host-adreno-say-errno e)
  (host-write-string " (errno ")
  (host-write-dec e)
  (host-write-string ")")
  (host-newline))

(defun kmd-open-kgsl (k)
  "open KGSL's node: 1, or 0 with the node named and why"
  (declare (type kmd k))
  (let ((fd (host-adreno-open "/dev/kgsl-3d0" -1)))
    (if (< fd 0)
        (progn (kmd-say-failed "/dev/kgsl-3d0" (- fd)) 0)
        (progn (setf (kmd-fd k) fd (kmd-kind k) +kmd-kgsl+) 1))))

(defun kmd-driver-is-msm (fd)
  "DRM_IOCTL_VERSION on FD: 1 when its driver is msm (the name read into the block at 256)"
  (declare (type (signed-byte 32) fd))
  (host-adreno-arg-clear)
  (kmd-put 0 "drm_version" "name_len" 64)
  (kmd-put 0 "drm_version" "name" (host-adreno-arg-addr 256))
  (if (and (= (host-adreno-ioctl fd (kmd-ioctl "DRM_IOCTL_VERSION")) 0) (= (host-adreno-arg-is 256 "msm") 1)) 1 0))

(defun kmd-open-msm (k)
  "the first render node (renderD128 to renderD191) whose driver is msm: 1, or 0 with what was tried"
  (declare (type kmd k))
  (let ((found 0))
    (dotimes (i 64)
      (when (= found 0)
        (let ((fd (host-adreno-open "/dev/dri/renderD" (+ 128 i))))
          (when (>= fd 0)
            (if (= (kmd-driver-is-msm fd) 1)
                (setf (kmd-fd k) fd (kmd-kind k) +kmd-msm+ found 1)
                (host-adreno-close fd))))))
    (when (= found 0)
      (host-write-string "adreno: no render node of the msm driver among /dev/dri/renderD128 to renderD191")
      (host-newline))
    found))

(defun kmd-check-chip (k)
  "the chip id the kernel reports against the model's, the patch byte and msm's ffff above bit 31 aside: 1
   when they agree, else 0 with both named"
  (declare (type kmd k))
  (host-adreno-arg-clear)
  (let ((rc 0))
    (declare (type (signed-byte 32) rc))
    (if (= (kmd-kind k) +kmd-msm+)
        (progn
          (kmd-put 0 "drm_msm_param" "pipe" (kmd-const "MSM_PIPE_3D0"))
          (kmd-put 0 "drm_msm_param" "param" (kmd-const "MSM_PARAM_CHIP_ID"))
          (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "DRM_IOCTL_MSM_GET_PARAM")))
          (setf (kmd-chip k) (kmd-get 0 "drm_msm_param" "value")))
        (progn
          (kmd-put 0 "kgsl_device_getproperty" "type" (kmd-const "KGSL_PROP_DEVICE_INFO"))
          (kmd-put 0 "kgsl_device_getproperty" "value" (host-adreno-arg-addr 256))
          (kmd-put 0 "kgsl_device_getproperty" "sizebytes" (kmd-sizeof "kgsl_devinfo"))
          (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_DEVICE_GETPROPERTY")))
          (setf (kmd-chip k) (kmd-get 256 "kgsl_devinfo" "chip_id"))))
    (cond ((< rc 0) (kmd-say-failed "the chip id" (- rc)) 0)
          ((/= (logand (kmd-chip k) #xFFFFFF00) (logand +kmd-model-chip-id+ #xFFFFFF00))
           (host-write-string "adreno: the GPU is chip ")
           (host-write-hex (kmd-chip k) 8)
           (host-write-string ", the build's model ")
           (host-write-hex +kmd-model-chip-id+ 8)
           (host-newline)
           0)
          (t 1))))

(defun kmd-context (k)
  "a submission queue (msm) or a draw context (KGSL, flags as turnip's): 1, or 0 and why"
  (declare (type kmd k))
  (host-adreno-arg-clear)
  (let ((rc 0))
    (declare (type (signed-byte 32) rc))
    (if (= (kmd-kind k) +kmd-msm+)
        (progn (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "DRM_IOCTL_MSM_SUBMITQUEUE_NEW")))
               (setf (kmd-queue k) (kmd-get 0 "drm_msm_submitqueue" "id")))
        (progn (kmd-put 0 "kgsl_drawctxt_create" "flags"
                        (logior (kmd-const "KGSL_CONTEXT_SAVE_GMEM") (kmd-const "KGSL_CONTEXT_NO_GMEM_ALLOC")
                                (kmd-const "KGSL_CONTEXT_PREAMBLE")))
               (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_DRAWCTXT_CREATE")))
               (setf (kmd-queue k) (kmd-get 0 "kgsl_drawctxt_create" "drawctxt_id"))))
    (if (< rc 0) (progn (kmd-say-failed "a context" (- rc)) 0) 1)))

(defun kmd-alloc-mode (k size wb)
  "GPU memory of SIZE bytes, write-combined (WB 0) or CPU-cached WRITEBACK (WB 1; requires KMD-SYNC-CACHE clean/inv
   on non-snooped SoCs), mapped: its number (from 0), or -1 and why"
  (declare (type kmd k) (type (unsigned-byte 64) size) (type (unsigned-byte 8) wb))
  (let ((i (kmd-nbos k)) (rc 0) (offset 0))
    (declare (type (signed-byte 32) rc) (type (unsigned-byte 64) offset))
    (if (>= i +kmd-bos+)
        (progn (kmd-say-full) -1)
        (progn
          (host-adreno-arg-clear)
          (if (= (kmd-kind k) +kmd-msm+)
              (progn
                (kmd-put 0 "drm_msm_gem_new" "size" size)
                (kmd-put 0 "drm_msm_gem_new" "flags"
                         (if (= wb 1) (kmd-const "MSM_BO_CACHED") (kmd-const "MSM_BO_WC")))
                (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "DRM_IOCTL_MSM_GEM_NEW")))
                (setf (aref (kmd-handle k) i) (kmd-get 0 "drm_msm_gem_new" "handle"))
                (when (= rc 0)
                  (host-adreno-arg-clear)
                  (kmd-put 0 "drm_msm_gem_info" "handle" (aref (kmd-handle k) i))
                  (kmd-put 0 "drm_msm_gem_info" "info" (kmd-const "MSM_INFO_GET_IOVA"))
                  (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "DRM_IOCTL_MSM_GEM_INFO")))
                  (setf (aref (kmd-iova k) i) (kmd-get 0 "drm_msm_gem_info" "value")))
                (when (= rc 0)
                  (host-adreno-arg-clear)
                  (kmd-put 0 "drm_msm_gem_info" "handle" (aref (kmd-handle k) i))
                  (kmd-put 0 "drm_msm_gem_info" "info" (kmd-const "MSM_INFO_GET_OFFSET"))
                  (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "DRM_IOCTL_MSM_GEM_INFO")))
                  (setq offset (kmd-get 0 "drm_msm_gem_info" "value"))))
              (progn
                (kmd-put 0 "kgsl_gpumem_alloc_id" "size" size)
                (kmd-put 0 "kgsl_gpumem_alloc_id" "flags"
                         (ash (if (= wb 1) (kmd-const "KGSL_CACHEMODE_WRITEBACK") (kmd-const "KGSL_CACHEMODE_WRITECOMBINE"))
                              (kmd-const "KGSL_CACHEMODE_SHIFT")))
                (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_GPUMEM_ALLOC_ID")))
                (setf (aref (kmd-handle k) i) (kmd-get 0 "kgsl_gpumem_alloc_id" "id")
                      (aref (kmd-iova k) i) (kmd-get 0 "kgsl_gpumem_alloc_id" "gpuaddr"))
                ;; KGSL maps an allocation at the offset of its id's page (turnip's kgsl_bo_map)
                (setq offset (ash (aref (kmd-handle k) i) 12))))
          (if (< rc 0)
              (progn (kmd-say-failed "GPU memory" (- rc)) -1)
              (let ((m (host-adreno-map (kmd-fd k) offset size)))
                (if (= m 0)
                    (progn (kmd-say-failed "its mapping" (host-adreno-errno)) -1)
                    (progn (setf (aref (kmd-bytes k) i) size (aref (kmd-map k) i) m (kmd-nbos k) (1+ i))
                           i))))))))

(defun kmd-alloc (k size)
  "GPU memory of SIZE bytes, write-combined, mapped: its number (from 0), or -1 and why"
  (declare (type kmd k) (type (unsigned-byte 64) size))
  (kmd-alloc-mode k size 0))

(defun kmd-alloc-wb (k size)
  "GPU memory of SIZE bytes, CPU-cached WRITEBACK (for CPU-readback buffers with KMD-SYNC-CACHE), mapped: its number (from 0), or -1"
  (declare (type kmd k) (type (unsigned-byte 64) size))
  (kmd-alloc-mode k size 1))

;; The command ISA (docs/hostisa.md) of a raw GPU's present: the scanout buffer's dma-buf imported once (issue,
;; no wait), the submission's timestamp turned into a sync file (issue, no wait), which the window's show takes
;; as its acquire fence: no CPU wait between the GPU's last write and the display's read (docs/android.md).

(defun kmd-import-dmabuf (k fd)
  "a dma-buf FD as GPU memory (not mapped: the GPU writes it, the display reads it): its number (from 0), or -1 and
why. KGSL only: msm's PRIME import is not described yet"
  (declare (type kmd k) (type (signed-byte 32) fd))
  (let ((i (kmd-nbos k)) (rc 0))
    (declare (type (signed-byte 32) rc))
    (cond ((>= i +kmd-bos+) (kmd-say-full) -1)
          ((/= (kmd-kind k) +kmd-kgsl+)
           (host-write-string "adreno: a dma-buf's import is KGSL's only for now") (host-newline) -1)
          (t
           (host-adreno-arg-clear)
           ;; the import's private block at 256: the dma-buf's fd
           (kmd-put 256 "kgsl_gpuobj_import_dma_buf" "fd" fd)
           (kmd-put 0 "kgsl_gpuobj_import" "priv" (host-adreno-arg-addr 256))
           (kmd-put 0 "kgsl_gpuobj_import" "priv_len" (kmd-sizeof "kgsl_gpuobj_import_dma_buf"))
           (kmd-put 0 "kgsl_gpuobj_import" "type" (kmd-const "KGSL_USER_MEM_TYPE_DMABUF"))
           (kmd-put 0 "kgsl_gpuobj_import" "flags"
                    (ash (kmd-const "KGSL_CACHEMODE_WRITECOMBINE") (kmd-const "KGSL_CACHEMODE_SHIFT")))
           (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_GPUOBJ_IMPORT")))
           (when (= rc 0)
             (setf (aref (kmd-handle k) i) (kmd-get 0 "kgsl_gpuobj_import" "id"))
             (host-adreno-arg-clear)
             (kmd-put 0 "kgsl_gpuobj_info" "id" (aref (kmd-handle k) i))
             (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_GPUOBJ_INFO"))))
           (if (< rc 0)
               (progn (kmd-say-failed "the dma-buf's import" (- rc)) -1)
               (progn (setf (aref (kmd-iova k) i) (kmd-get 0 "kgsl_gpuobj_info" "gpuaddr")
                            (aref (kmd-bytes k) i) (kmd-get 0 "kgsl_gpuobj_info" "size")
                            (aref (kmd-map k) i) 0
                            (kmd-nbos k) (1+ i))
                      i))))))

(defun kmd-import-useraddr (k addr size)
  "the process's own memory at ADDR, SIZE bytes (both page-aligned; KGSL pins every page of it), as GPU memory, the
CPU's pointer still its own: its number (from 0), or -1 and why (a kernel that takes no user address says so: the
caller copies instead). The CPU's pages are cached: the CPU's writes reach the GPU through KMD-SYNC-CACHE. KGSL only"
  (declare (type kmd k) (type (unsigned-byte 64) addr size))
  (let ((i (kmd-nbos k)) (rc 0))
    (declare (type (signed-byte 32) rc))
    (cond ((>= i +kmd-bos+) (kmd-say-full) -1)
          ((/= (kmd-kind k) +kmd-kgsl+)
           (host-write-string "adreno: a user address's import is KGSL's only") (host-newline) -1)
          ((or (/= (logand addr 4095) 0) (/= (logand size 4095) 0) (= size 0))
           (host-write-string "adreno: a user address's import at ") (host-write-hex addr 16)
           (host-write-string ", ") (host-write-udec size)
           (host-write-string " bytes, is refused: both page-aligned, the size not 0") (host-newline) -1)
          (t
           (host-adreno-arg-clear)
           ;; the import's private block at 256: the address; its length is the import's PRIV_LEN, as KGSL reads it
           ;; for a user address (kgsl.c, _gpuobj_map_useraddr)
           (kmd-put 256 "kgsl_gpuobj_import_useraddr" "virtaddr" addr)
           (kmd-put 0 "kgsl_gpuobj_import" "priv" (host-adreno-arg-addr 256))
           (kmd-put 0 "kgsl_gpuobj_import" "priv_len" size)
           (kmd-put 0 "kgsl_gpuobj_import" "type" (kmd-const "KGSL_USER_MEM_TYPE_ADDR"))
           ;; writeback, as the CPU maps its own pages: KGSL skips the cache's syncs on a write-combined buffer
           (kmd-put 0 "kgsl_gpuobj_import" "flags"
                    (ash (kmd-const "KGSL_CACHEMODE_WRITEBACK") (kmd-const "KGSL_CACHEMODE_SHIFT")))
           (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_GPUOBJ_IMPORT")))
           (when (= rc 0)
             (setf (aref (kmd-handle k) i) (kmd-get 0 "kgsl_gpuobj_import" "id"))
             (host-adreno-arg-clear)
             (kmd-put 0 "kgsl_gpuobj_info" "id" (aref (kmd-handle k) i))
             (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_GPUOBJ_INFO"))))
           (if (< rc 0)
               (progn (kmd-say-failed "the user address's import" (- rc)) -1)
               (progn (setf (aref (kmd-iova k) i) (kmd-get 0 "kgsl_gpuobj_info" "gpuaddr")
                            (aref (kmd-bytes k) i) (kmd-get 0 "kgsl_gpuobj_info" "size")
                            (aref (kmd-map k) i) 0
                            (kmd-nbos k) (1+ i))
                      i))))))

(defun kmd-sync-cache (k i offset length op)
  "buffer I's bytes OFFSET to OFFSET+LENGTH through the CPU's caches: OP 1 cleans them (the CPU's writes reach
memory, for the GPU to read), 2 invalidates them (the GPU's writes are what the CPU reads next). 1 when done, else
0 and why. KGSL only; a buffer of the process's own memory (kmd-import-useraddr)"
  (declare (type kmd k) (type (unsigned-byte 32) i offset length op))
  (host-adreno-arg-clear)
  (kmd-put 0 "kgsl_gpumem_sync_cache" "gpuaddr" (aref (kmd-iova k) i))
  (kmd-put 0 "kgsl_gpumem_sync_cache" "op" op)
  (kmd-put 0 "kgsl_gpumem_sync_cache" "offset" offset)
  (kmd-put 0 "kgsl_gpumem_sync_cache" "length" length)
  (let ((rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_GPUMEM_SYNC_CACHE"))))
    (declare (type (signed-byte 32) rc))
    (if (< rc 0) (progn (kmd-say-failed "the cache's sync" (- rc)) 0) 1)))

(defun kmd-free-from (k first)
  "the imported buffers from number FIRST on given back (KGSL's GPUMEM_FREE_ID by their ids), their numbers free
   again for the next imports -> 1, or 0 and why. Imports only: they are not mapped. KGSL only, as the import"
  (declare (type kmd k) (type (unsigned-byte 32) first))
  (when (/= (kmd-kind k) +kmd-kgsl+)
    (host-write-string "adreno: a buffer's free is KGSL's only for now") (host-newline)
    (return-from kmd-free-from 0))
  (let ((n (kmd-nbos k)))
    (declare (type (unsigned-byte 32) n))
    (when (< first n)
      (dotimes (j (- n first))
        (let ((i (+ first j)) (rc 0))
          (declare (type (unsigned-byte 32) i) (type (signed-byte 32) rc))
          (host-adreno-arg-clear)
          (kmd-put 0 "kgsl_gpumem_free_id" "id" (aref (kmd-handle k) i))
          (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_GPUMEM_FREE_ID")))
          (when (< rc 0)
            (kmd-say-failed "an imported buffer's free" (- rc))
            (return-from kmd-free-from 0))))
      (setf (kmd-nbos k) (ldb (byte 8 0) first))))
  1)

(defun kmd-fence-fd (k)
  "the last submission's timestamp as a sync file (KGSL_TIMESTAMP_EVENT_FENCE): its fd, or -1 and why"
  (declare (type kmd k))
  (if (/= (kmd-kind k) +kmd-kgsl+)
      (progn (host-write-string "adreno: a submission's sync file is KGSL's only for now") (host-newline) -1)
      (let ((rc 0))
        (declare (type (signed-byte 32) rc))
        (host-adreno-arg-clear)
        (kmd-put 256 "kgsl_timestamp_event_fence" "fence_fd" -1)
        (kmd-put 0 "kgsl_timestamp_event" "type" (kmd-const "KGSL_TIMESTAMP_EVENT_FENCE"))
        (kmd-put 0 "kgsl_timestamp_event" "timestamp" (kmd-fence k))
        (kmd-put 0 "kgsl_timestamp_event" "context_id" (kmd-queue k))
        (kmd-put 0 "kgsl_timestamp_event" "priv" (host-adreno-arg-addr 256))
        (kmd-put 0 "kgsl_timestamp_event" "len" (kmd-sizeof "kgsl_timestamp_event_fence"))
        (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_TIMESTAMP_EVENT")))
        (if (< rc 0)
            (progn (kmd-say-failed "the submission's sync file" (- rc)) -1)
            (let ((f (kmd-get 256 "kgsl_timestamp_event_fence" "fence_fd")))
              (if (>= f #x80000000) -1 f))))))

(defun kmd-submit (k bo dwords)
  "submit DWORDS of buffer BO at offset 0 as an indirect buffer: 1 (KMD-FENCE the fence or timestamp), or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 8) bo) (type (unsigned-byte 32) dwords))
  (kmd-submit-range k bo 0 dwords -1))

(defun kmd-submit-after (k bo dwords wait-fd)
  "submit DWORDS of buffer BO at offset 0 waiting on sync file WAIT-FD (-1: at once) -> 1, or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 8) bo) (type (unsigned-byte 32) dwords) (type (signed-byte 32) wait-fd))
  (kmd-submit-range k bo 0 dwords wait-fd))

(defun kmd-submit-range (k bo byte-offset dwords wait-fd)
  "submit DWORDS of buffer BO starting at BYTE-OFFSET as an indirect buffer the GPU runs once sync file WAIT-FD
   signals (-1: at once): 1 (KMD-FENCE the fence or timestamp), or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 8) bo) (type (unsigned-byte 32) byte-offset dwords)
           (type (signed-byte 32) wait-fd))
  (host-adreno-arg-clear)
  (let ((rc 0))
    (declare (type (signed-byte 32) rc))
    (if (= (kmd-kind k) +kmd-msm+)
        ;; the submit struct at 0, its one bo at 256, its one command at 512
        (progn
          (kmd-put 256 "drm_msm_gem_submit_bo" "flags" (kmd-const "MSM_SUBMIT_BO_READ"))
          (kmd-put 256 "drm_msm_gem_submit_bo" "handle" (aref (kmd-handle k) bo))
          (kmd-put 512 "drm_msm_gem_submit_cmd" "type" (kmd-const "MSM_SUBMIT_CMD_BUF"))
          (kmd-put 512 "drm_msm_gem_submit_cmd" "submit_idx" 0)
          (kmd-put 512 "drm_msm_gem_submit_cmd" "submit_offset" byte-offset)
          (kmd-put 512 "drm_msm_gem_submit_cmd" "size" (* 4 dwords))
          (kmd-put 0 "drm_msm_gem_submit" "flags"
                   (logior (kmd-const "MSM_PIPE_3D0") (if (>= wait-fd 0) (kmd-const "MSM_SUBMIT_FENCE_FD_IN") 0)))
          (when (>= wait-fd 0)
            (kmd-put 0 "drm_msm_gem_submit" "fence_fd" wait-fd))
          (kmd-put 0 "drm_msm_gem_submit" "nr_bos" 1)
          (kmd-put 0 "drm_msm_gem_submit" "nr_cmds" 1)
          (kmd-put 0 "drm_msm_gem_submit" "bos" (host-adreno-arg-addr 256))
          (kmd-put 0 "drm_msm_gem_submit" "cmds" (host-adreno-arg-addr 512))
          (kmd-put 0 "drm_msm_gem_submit" "queueid" (kmd-queue k))
          (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "DRM_IOCTL_MSM_GEM_SUBMIT")))
          (setf (kmd-fence k) (kmd-get 0 "drm_msm_gem_submit" "fence")))
        ;; the command at 0, its one IB at 256, its syncpoint at 512 and the syncpoint's fence at 768
        (progn
          (when (>= wait-fd 0)
            (kmd-put 768 "kgsl_cmd_syncpoint_fence" "fd" wait-fd)
            (kmd-put 512 "kgsl_command_syncpoint" "priv" (host-adreno-arg-addr 768))
            (kmd-put 512 "kgsl_command_syncpoint" "size" (kmd-sizeof "kgsl_cmd_syncpoint_fence"))
            (kmd-put 512 "kgsl_command_syncpoint" "type" (kmd-const "KGSL_CMD_SYNCPOINT_TYPE_FENCE"))
            (kmd-put 0 "kgsl_gpu_command" "synclist" (host-adreno-arg-addr 512))
            (kmd-put 0 "kgsl_gpu_command" "syncsize" (kmd-sizeof "kgsl_command_syncpoint"))
            (kmd-put 0 "kgsl_gpu_command" "numsyncs" 1))
          (kmd-put 256 "kgsl_command_object" "offset" byte-offset)
          (kmd-put 256 "kgsl_command_object" "gpuaddr" (+ (aref (kmd-iova k) bo) byte-offset))
          (kmd-put 256 "kgsl_command_object" "size" (* 4 dwords))
          (kmd-put 256 "kgsl_command_object" "flags" (kmd-const "KGSL_CMDLIST_IB"))
          (kmd-put 256 "kgsl_command_object" "id" (aref (kmd-handle k) bo))
          (kmd-put 0 "kgsl_gpu_command" "flags" (kmd-const "KGSL_CMDBATCH_SUBMIT_IB_LIST"))
          (kmd-put 0 "kgsl_gpu_command" "cmdlist" (host-adreno-arg-addr 256))
          (kmd-put 0 "kgsl_gpu_command" "cmdsize" (kmd-sizeof "kgsl_command_object"))
          (kmd-put 0 "kgsl_gpu_command" "numcmds" 1)
          (kmd-put 0 "kgsl_gpu_command" "context_id" (kmd-queue k))
          (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_GPU_COMMAND")))
          (setf (kmd-fence k) (kmd-get 0 "kgsl_gpu_command" "timestamp"))))
    (if (< rc 0) (progn (kmd-say-failed "the submission" (- rc)) 0) 1)))

(defun kmd-wait-ts (k ts ms)
  "wait for submission timestamp/fence TS, MS milliseconds at most: 1, or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 32) ts ms))
  (host-adreno-arg-clear)
  (let ((rc 0))
    (declare (type (signed-byte 32) rc))
    (if (= (kmd-kind k) +kmd-msm+)
        ;; msm's timeout is an absolute CLOCK_MONOTONIC time (Mesa's get_abs_timeout)
        (let ((t1 (+ (host-adreno-now-ns) (* ms 1000000))))
          (kmd-put 0 "drm_msm_wait_fence" "fence" ts)
          (kmd-put 0 "drm_msm_wait_fence" "queueid" (kmd-queue k))
          (host-adreno-arg-set64 (+ (kmd-off "drm_msm_wait_fence" "timeout") (kmd-off "drm_msm_timespec" "tv_sec"))
                                 (floor t1 1000000000))
          (host-adreno-arg-set64 (+ (kmd-off "drm_msm_wait_fence" "timeout") (kmd-off "drm_msm_timespec" "tv_nsec"))
                                 (mod t1 1000000000))
          (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "DRM_IOCTL_MSM_WAIT_FENCE"))))
        (progn
          (kmd-put 0 "kgsl_device_waittimestamp_ctxtid" "context_id" (kmd-queue k))
          (kmd-put 0 "kgsl_device_waittimestamp_ctxtid" "timestamp" ts)
          (kmd-put 0 "kgsl_device_waittimestamp_ctxtid" "timeout" ms)
          (setq rc (host-adreno-ioctl (kmd-fd k) (kmd-ioctl "IOCTL_KGSL_DEVICE_WAITTIMESTAMP_CTXTID")))))
    (if (< rc 0) (progn (kmd-say-failed "the wait" (- rc)) 0) 1)))

(defun kmd-wait (k ms)
  "wait for the last submission, MS milliseconds at most: 1, or 0 and why"
  (declare (type kmd k) (type (unsigned-byte 32) ms))
  (kmd-wait-ts k (kmd-fence k) ms))
