;;;; kmd.lisp - Qualcomm Hexagon FastRPC kernel interfaces (Linux mainline misc/fastrpc.c and Android adsprpc) and raw Hexagon ELF32 packaging, with no libcdsprpc/libadsprpc between.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Everything a direct submission to Qualcomm's Hexagon cDSP/aDSP/sDSP/mDSP kernel driver needs is
;;;; described here:
;;;;   1. Both kernel ABIs' ioctl argument structs (LP64 C layout via core's DEFKMD-STRUCT,
;;;;      src/core/kmd.lisp) and ioctl numbers (magic 'R' = #x52):
;;;;        - Linux mainline <uapi/misc/fastrpc.h> (/dev/fastrpc-cdsp, /dev/fastrpc-adsp,
;;;;          /dev/fastrpc-sdsp, /dev/fastrpc-mdsp, /dev/fastrpc-cdsp-secure);
;;;;        - Android / Qualcomm downstream adsprpc_shared.h (/dev/adsprpc-smd,
;;;;          /dev/adsprpc-smd-secure, /dev/cdsprpc-smd).
;;;;   2. FASTRPC_SCALARS bitfield encoding/decoding, domain/attribute/map constants, and
;;;;      Data-Oriented device/buffer/invoke operations (open/probe, capability query, DMA-buf
;;;;      alloc/mmap, DSP SMMU mem-map, unsigned PD init, argument marshaling, invoke, close).
;;;;   3. Minimal Hexagon ELF32 (EM_HEXAGON = 164) payload builder from assembled Hexagon/HVX
;;;;      packets (asm.lisp) for unsigned PD / direct kernel loading.
;;;;
;;;; The resolute (tools/ctil/resolute/fastrpc) supplies only the OS calls (open, close, ioctl,
;;;; mmap/munmap, clock) over an aligned 4 KiB argument block. Evaluated (ctil --eval), the Lisp
;;;; reference kernel below answers every ioctl and traces its struct fields.
;;;;
;;;; Sources: Linux kernel UAPI include/uapi/misc/fastrpc.h [LNXFASTRPC-UAPI] (GPL-2.0 WITH
;;;; Linux-syscall-note; checked directly against the host's <misc/fastrpc.h> by
;;;; tests/isa/hexagon/kmdlayout.lisp); Qualcomm downstream drivers/char/adsprpc_shared.h
;;;; [QCOM-ADSPRPC] (GPL-2.0-only).

(in-package :isa.hexagon)

;;; ---- argument structs (core's DEFKMD-STRUCT, LP64 Linux/Android C layout) ------------------------

;; Scalar u32 wrapper for ioctls whose C argument type is __u32 / uint32_t
(defkmd-struct fastrpc_u32_arg (val :u32))

;; Linux mainline include/uapi/misc/fastrpc.h
(defkmd-struct fastrpc_invoke_args (ptr :u64) (length :u64) (fd :s32) (attr :u32))
(defkmd-struct fastrpc_invoke (handle :u32) (sc :u32) (args :u64))
(defkmd-struct fastrpc_init_create (filelen :u32) (filefd :s32) (attrs :u32) (siglen :u32) (file :u64))
(defkmd-struct fastrpc_init_create_static (namelen :u32) (memlen :u32) (name :u64))
(defkmd-struct fastrpc_alloc_dma_buf (fd :s32) (flags :u32) (size :u64))
(defkmd-struct fastrpc_req_mmap (fd :s32) (flags :u32) (vaddrin :u64) (size :u64) (vaddrout :u64))
(defkmd-struct fastrpc_req_munmap (vaddrout :u64) (size :u64))
(defkmd-struct fastrpc_mem_map (version :s32) (fd :s32) (offset :s32) (flags :u32)
  (vaddrin :u64) (length :u64) (vaddrout :u64) (attrs :s32) (reserved :s32 4))
;; Note: mainline <uapi/misc/fastrpc.h> spells the first field "vesion".
(defkmd-struct fastrpc_mem_unmap (vesion :s32) (fd :s32) (vaddr :u64) (length :u64) (reserved :s32 5))
(defkmd-struct fastrpc_ioctl_capability (unused :u32) (attribute_id :u32) (capability :u32) (reserved :u32 4))
;; Mainline v2 extended invoke extension (nr 12; unverified outside Qualcomm mainline patch series)
(defkmd-struct fastrpc_invokev2 (inv fastrpc_invoke) (crc :u64) (perf_kernel :u64) (perf_dsp :u64)
  (poll_timeout :u32) (reserved :u32 3))

;; Android / Qualcomm downstream drivers/char/adsprpc_shared.h (LP64 aarch64)
;; union remote_arg { remote_buf_t buf; remote_handle h; remote_dma_handle_t dma; }: 16 bytes
(defkmd-struct adsprpc_remote_buf (pv :ptr) (len :size))
(defkmd-struct fastrpc_ioctl_invoke (handle :u32) (sc :u32) (pra :ptr))
(defkmd-struct fastrpc_ioctl_invoke_fd (inv fastrpc_ioctl_invoke) (fds :ptr))
(defkmd-struct fastrpc_ioctl_invoke_attrs (inv fastrpc_ioctl_invoke) (fds :ptr) (attrs :ptr))
(defkmd-struct fastrpc_ioctl_mmap (fd :s32) (flags :u32) (vaddrin :ulong) (size :size) (vaddrout :ulong))
(defkmd-struct fastrpc_ioctl_munmap (vaddrout :ulong) (size :size))
(defkmd-struct fastrpc_ioctl_init (flags :u32) (file :ulong) (filelen :u32) (filefd :s32)
  (mem :ulong) (memlen :u32) (memfd :s32))
(defkmd-struct fastrpc_ioctl_init_attrs (init fastrpc_ioctl_init) (attrs :s32) (siglen :u32))
(defkmd-struct fastrpc_ctrl_latency (enable :u32) (level :u32))
(defkmd-struct fastrpc_ioctl_control (req :u32) (lp fastrpc_ctrl_latency))

;;; ---- ioctl tables and constants ------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *fastrpc-struct-names*
    '("fastrpc_invoke_args" "fastrpc_invoke" "fastrpc_init_create" "fastrpc_init_create_static"
      "fastrpc_alloc_dma_buf" "fastrpc_req_mmap" "fastrpc_req_munmap" "fastrpc_mem_map"
      "fastrpc_mem_unmap" "fastrpc_ioctl_capability")
    "Linux mainline <uapi/misc/fastrpc.h> structs verified against the host header")

  (defparameter *adsprpc-struct-names*
    '("adsprpc_remote_buf" "fastrpc_ioctl_invoke" "fastrpc_ioctl_invoke_fd" "fastrpc_ioctl_invoke_attrs"
      "fastrpc_ioctl_mmap" "fastrpc_ioctl_munmap" "fastrpc_ioctl_init" "fastrpc_ioctl_init_attrs"
      "fastrpc_ctrl_latency" "fastrpc_ioctl_control")
    "Android / Qualcomm downstream adsprpc_shared.h structs (LP64)")

  ;; Linux mainline <uapi/misc/fastrpc.h>, magic 'R' (#x52)
  (defparameter *fastrpc-ioctls*
    '(("FASTRPC_IOCTL_ALLOC_DMA_BUFF"     :rw   #x52  1 "fastrpc_alloc_dma_buf")
      ("FASTRPC_IOCTL_FREE_DMA_BUFF"      :rw   #x52  2 "fastrpc_u32_arg")
      ("FASTRPC_IOCTL_INVOKE"             :rw   #x52  3 "fastrpc_invoke")
      ("FASTRPC_IOCTL_INIT_ATTACH"        :none #x52  4 nil)
      ("FASTRPC_IOCTL_INIT_CREATE"        :rw   #x52  5 "fastrpc_init_create")
      ("FASTRPC_IOCTL_MMAP"               :rw   #x52  6 "fastrpc_req_mmap")
      ("FASTRPC_IOCTL_MUNMAP"             :rw   #x52  7 "fastrpc_req_munmap")
      ("FASTRPC_IOCTL_INIT_ATTACH_SNS"    :none #x52  8 nil)
      ("FASTRPC_IOCTL_INIT_CREATE_STATIC" :rw   #x52  9 "fastrpc_init_create_static")
      ("FASTRPC_IOCTL_MEM_MAP"            :rw   #x52 10 "fastrpc_mem_map")
      ("FASTRPC_IOCTL_MEM_UNMAP"          :rw   #x52 11 "fastrpc_mem_unmap")
      ("FASTRPC_IOCTL_INVOKEV2"           :rw   #x52 12 "fastrpc_invokev2")
      ("FASTRPC_IOCTL_GET_DSP_INFO"       :rw   #x52 13 "fastrpc_ioctl_capability"))
    "(name dir type nr struct) for Linux mainline misc/fastrpc.c")

  ;; Android / Qualcomm downstream drivers/char/adsprpc_shared.h, magic 'R' (#x52)
  (defparameter *adsprpc-ioctls*
    '(("ADSPRPC_IOCTL_INVOKE"       :rw #x52  1 "fastrpc_ioctl_invoke")
      ("ADSPRPC_IOCTL_MMAP"         :rw #x52  2 "fastrpc_ioctl_mmap")
      ("ADSPRPC_IOCTL_MUNMAP"       :rw #x52  3 "fastrpc_ioctl_munmap")
      ("ADSPRPC_IOCTL_INVOKE_FD"    :rw #x52  4 "fastrpc_ioctl_invoke_fd")
      ("ADSPRPC_IOCTL_SETMODE"      :rw #x52  5 "fastrpc_u32_arg")
      ("ADSPRPC_IOCTL_INIT"         :rw #x52  6 "fastrpc_ioctl_init")
      ("ADSPRPC_IOCTL_INVOKE_ATTRS" :rw #x52  7 "fastrpc_ioctl_invoke_attrs")
      ("ADSPRPC_IOCTL_GETINFO"      :rw #x52  8 "fastrpc_u32_arg")
      ("ADSPRPC_IOCTL_INIT_ATTRS"   :rw #x52 10 "fastrpc_ioctl_init_attrs")
      ("ADSPRPC_IOCTL_CONTROL"      :rw #x52 12 "fastrpc_ioctl_control"))
    "(name dir type nr struct) for Android downstream adsprpc_shared.h (FASTRPC_IOCTL_*)")

  (defun fastrpc-ioctl-number (name)
    (let ((e (or (assoc name *fastrpc-ioctls* :test #'string=)
                 (error "fastrpc kmd: no mainline ioctl ~A" name))))
      (kmd-ioc (second e) (third e) (fourth e) (fifth e) :linux)))

  (defun adsprpc-ioctl-number (name)
    (let ((e (or (assoc name *adsprpc-ioctls* :test #'string=)
                 (error "fastrpc kmd: no adsprpc ioctl ~A" name))))
      (kmd-ioc (second e) (third e) (fourth e) (fifth e) :linux)))

  (defparameter *fastrpc-uapi-constants*
    '(;; enum fastrpc_map_flags
      ("FASTRPC_MAP_STATIC" 0)
      ("FASTRPC_MAP_RESERVED" 1)
      ("FASTRPC_MAP_FD" 2)
      ("FASTRPC_MAP_FD_DELAYED" 3)
      ("FASTRPC_MAP_FD_NOMAP" 16)
      ("FASTRPC_MAP_MAX" 17)
      ;; enum fastrpc_proc_attr
      ("FASTRPC_MODE_DEBUG" #x01)
      ("FASTRPC_MODE_PTRACE" #x02)
      ("FASTRPC_MODE_CRC" #x04)
      ("FASTRPC_MODE_UNSIGNED_MODULE" #x08)
      ("FASTRPC_MODE_ADAPTIVE_QOS" #x10)
      ("FASTRPC_MODE_SYSTEM_PROCESS" #x20)
      ("FASTRPC_MODE_PRIVILEGED" #x40)
      ;; memory protection attribute
      ("FASTRPC_ATTR_SECUREMAP" 1))
    "Constants present verbatim in Linux <uapi/misc/fastrpc.h>")

  (defparameter *fastrpc-constants*
    (append *fastrpc-uapi-constants*
            '(;; DSP domain IDs (Qualcomm remote.h / fastrpc.c)
              ("FASTRPC_DEV_ADSP" 0) ("ADSP_DOMAIN_ID" 0)
              ("FASTRPC_DEV_MDSP" 1) ("MDSP_DOMAIN_ID" 1)
              ("FASTRPC_DEV_SDSP" 2) ("SDSP_DOMAIN_ID" 2)
              ("FASTRPC_DEV_CDSP" 3) ("CDSP_DOMAIN_ID" 3)
              ;; Unsigned PD convenience alias
              ("FASTRPC_INIT_CREATE_UNSIGNED_PD" #x08)
              ;; DSP capability attribute IDs (GET_DSP_INFO / remote_dsp_attributes)
              ("FASTRPC_CAP_DOMAIN_SUPPORT" 0)
              ("FASTRPC_CAP_UNSIGNED_PD_SUPPORT" 1)
              ("FASTRPC_CAP_HVX_64B" 2)
              ("FASTRPC_CAP_HVX_128B" 3)
              ("FASTRPC_CAP_VTCM_PAGE" 4)
              ("FASTRPC_CAP_VTCM_COUNT" 5)
              ("FASTRPC_CAP_ARCH_VER" 6)
              ;; Android adsprpc_shared.h init flags
              ("FASTRPC_INIT_ATTACH" 0)
              ("FASTRPC_INIT_CREATE" 1)
              ("FASTRPC_INIT_CREATE_STATIC" 2)
              ("FASTRPC_INIT_ATTACH_SENSORS" 3)
              ;; Android adsprpc_shared.h buffer attributes
              ("FASTRPC_ATTR_NOVA" #x01)
              ("FASTRPC_ATTR_NON_COHERENT" #x02)
              ("FASTRPC_ATTR_FORCE_NOFLUSH" #x04)
              ("FASTRPC_ATTR_FORCE_NOINVALIDATE" #x08)
              ("FASTRPC_ATTR_KEEP_MAP" #x20)
              ;; Android adsprpc_shared.h modes & control requests
              ("FASTRPC_MODE_PARALLEL" 0)
              ("FASTRPC_MODE_SERIAL" 1)
              ("FASTRPC_MODE_PROFILE" 2)
              ("FASTRPC_CONTROL_LATENCY" 1)
              ("FASTRPC_CONTROL_SMMU" 2)
              ("FASTRPC_CONTROL_KALLOC" 3)))
    "All FastRPC mainline and downstream adsprpc constants")

  (defun fastrpc-constant (name)
    (or (second (assoc name *fastrpc-constants* :test #'string=))
        (error "fastrpc kmd: no constant ~A" name))))

(defmacro fastrpc-ioctl (name) (fastrpc-ioctl-number name))
(defmacro adsprpc-ioctl (name) (adsprpc-ioctl-number name))
(defmacro fastrpc-const (name) (fastrpc-constant name))

(defmacro fastrpc-put (base struct field value)
  (destructuring-bind (off bytes) (kmd-field struct field)
    (ecase bytes
      (4 `(host-fastrpc-arg-set32 (+ ,base ,off) (ldb (byte 32 0) ,value)))
      (8 `(host-fastrpc-arg-set64 (+ ,base ,off) (ldb (byte 64 0) ,value))))))

(defmacro fastrpc-get (base struct field)
  (destructuring-bind (off bytes) (kmd-field struct field)
    (ecase bytes
      (4 `(host-fastrpc-arg-get32 (+ ,base ,off)))
      (8 `(host-fastrpc-arg-get64 (+ ,base ,off))))))

;;; ---- FASTRPC_SCALARS encoding and decoding -------------------------------------------------------
;;;
;;;   bits [31:29] attr       (3 bits: method attributes)
;;;   bits [28:24] method     (5 bits: remote method index)
;;;   bits [23:16] in-bufs    (8 bits: input buffer count)
;;;   bits [15: 8] out-bufs   (8 bits: output buffer count)
;;;   bits [ 7: 4] in-handles (4 bits: input DMA/object handle count)
;;;   bits [ 3: 0] out-handles(4 bits: output DMA/object handle count)

(defun fastrpc-scalars-ex (attr method in-bufs out-bufs in-handles out-handles)
  "Pack a 32-bit FastRPC scalar descriptor (REMOTE_SCALARS_MAKEX / FASTRPC_BUILD_SCALARS)"
  (declare (type (unsigned-byte 32) attr method in-bufs out-bufs in-handles out-handles))
  (logior (ash (logand attr #x07) 29)
          (ash (logand method #x1F) 24)
          (ash (logand in-bufs #xFF) 16)
          (ash (logand out-bufs #xFF) 8)
          (ash (logand in-handles #x0F) 4)
          (logand out-handles #x0F)))

(defun fastrpc-scalars (method in-bufs out-bufs)
  "Pack a standard FastRPC scalar descriptor with zero attributes and zero remote handles"
  (declare (type (unsigned-byte 32) method in-bufs out-bufs))
  (fastrpc-scalars-ex 0 method in-bufs out-bufs 0 0))

(defun fastrpc-scalars-attr (sc)
  (declare (type (unsigned-byte 32) sc))
  (logand (ash sc -29) #x07))

(defun fastrpc-scalars-method (sc)
  (declare (type (unsigned-byte 32) sc))
  (logand (ash sc -24) #x1F))

(defun fastrpc-scalars-inbufs (sc)
  (declare (type (unsigned-byte 32) sc))
  (logand (ash sc -16) #xFF))

(defun fastrpc-scalars-outbufs (sc)
  (declare (type (unsigned-byte 32) sc))
  (logand (ash sc -8) #xFF))

(defun fastrpc-scalars-inhandles (sc)
  (declare (type (unsigned-byte 32) sc))
  (logand (ash sc -4) #x0F))

(defun fastrpc-scalars-outhandles (sc)
  (declare (type (unsigned-byte 32) sc))
  (logand sc #x0F))

(defun fastrpc-scalars-length (sc)
  "Total argument entries described by scalar SC (inbufs + outbufs + inhandles + outhandles)"
  (declare (type (unsigned-byte 32) sc))
  (+ (fastrpc-scalars-inbufs sc)
     (fastrpc-scalars-outbufs sc)
     (fastrpc-scalars-inhandles sc)
     (fastrpc-scalars-outhandles sc)))

;;; ---- the fastrpc resolute's primitives and Lisp reference kernel ---------------------------------

(defvar *fastrpc-ref-kernel* :none
  "Reference kernel mode for ctil --eval: :none, :mainline-cdsp, :mainline-adsp, :adsprpc-cdsp, :adsprpc-adsp")
(defvar *fastrpc-ref-arg* (make-array 4096 :element-type '(unsigned-byte 8) :initial-element 0))
(defvar *fastrpc-ref-errno* 0)
(defvar *fastrpc-ref-maps* nil "((map-id . byte-array) ...)")
(defvar *fastrpc-ref-next-dmabuf* 10)
(defvar *fastrpc-ref-next-va* #x80000000)
(defvar *fastrpc-ref-trace* t "Print each reference ioctl and its fields")
(defparameter +fastrpc-ref-arg-base+ #x7f0000000000)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun fastrpc-ref-get (off bytes)
    (let ((v 0))
      (dotimes (i bytes v)
        (setq v (logior v (ash (aref *fastrpc-ref-arg* (+ off i)) (* 8 i)))))))

  (defun fastrpc-ref-set (off bytes v)
    (unless (<= 0 v (1- (ash 1 (* 8 bytes))))
      (error "host-fastrpc-arg-set~D at ~D: ~D out of range" (* 8 bytes) off v))
    (dotimes (i bytes)
      (setf (aref *fastrpc-ref-arg* (+ off i)) (ldb (byte 8 (* 8 i)) v))))

  (defun fastrpc-ref-abi-is-adsprpc ()
    (member *fastrpc-ref-kernel* '(:adsprpc-cdsp :adsprpc-adsp)))

  (defun fastrpc-ref-is-cdsp ()
    (member *fastrpc-ref-kernel* '(:mainline-cdsp :adsprpc-cdsp)))

  (defun fastrpc-ref-ioctl-entry (request)
    (if (fastrpc-ref-abi-is-adsprpc)
        (or (find request *adsprpc-ioctls* :key (lambda (i) (adsprpc-ioctl-number (first i))))
            (error "fastrpc reference kernel (adsprpc): unknown ioctl ~8,'0X" request))
        (or (find request *fastrpc-ioctls* :key (lambda (i) (fastrpc-ioctl-number (first i))))
            (error "fastrpc reference kernel (mainline): unknown ioctl ~8,'0X" request))))

  (defun fastrpc-trace-struct (base struct)
    (when struct
      (format t "~{ ~{~A=~X~}~}"
              (mapcar (lambda (f)
                        (list (first f) (fastrpc-ref-get (+ base (second f)) (min 8 (third f)))))
                      (fourth (kmd-struct struct)))))))

(defun fastrpc-ref-cap-value (attr-id)
  "Deterministic DSP capability values for the reference kernel"
  (let ((cdsp (fastrpc-ref-is-cdsp)))
    (case attr-id
      (0 1)                           ; DOMAIN_SUPPORT
      (1 (if cdsp 1 0))               ; UNSIGNED_PD_SUPPORT
      (2 (if cdsp 4 0))               ; HVX_64B
      (3 (if cdsp 4 0))               ; HVX_128B
      (4 (if cdsp #x400000 0))        ; VTCM_PAGE (4 MiB on cDSP)
      (5 (if cdsp 1 0))               ; VTCM_COUNT
      (6 #x68)                        ; ARCH_VER (Hexagon v68)
      (otherwise 0))))

(defun fastrpc-ref-ioctl (fd request)
  (let* ((e (fastrpc-ref-ioctl-entry request))
         (name (first e))
         (struct (fifth e)))
    (when *fastrpc-ref-trace*
      (format t "ioctl ~A (~8,'0X) on fd ~D:" name request fd)
      (fastrpc-trace-struct 0 struct)
      (terpri)
      ;; Trace nested argument descriptors on invoke
      (cond
        ((string= name "FASTRPC_IOCTL_INVOKE")
         (let* ((sc (fastrpc-ref-get (first (kmd-field "fastrpc_invoke" "sc")) 4))
                (n (fastrpc-scalars-length sc))
                (args-ptr (fastrpc-ref-get (first (kmd-field "fastrpc_invoke" "args")) 8))
                (base (- args-ptr +fastrpc-ref-arg-base+)))
           (dotimes (k n)
             (format t "  args[~D]:" k)
             (fastrpc-trace-struct (+ base (* k (second (kmd-struct "fastrpc_invoke_args"))))
                                   "fastrpc_invoke_args")
             (terpri))))
        ((member name '("ADSPRPC_IOCTL_INVOKE" "ADSPRPC_IOCTL_INVOKE_FD" "ADSPRPC_IOCTL_INVOKE_ATTRS")
                 :test #'string=)
         (let* ((sc (fastrpc-ref-get (first (kmd-field "fastrpc_ioctl_invoke" "sc")) 4))
                (n (fastrpc-scalars-length sc))
                (pra-ptr (fastrpc-ref-get (first (kmd-field "fastrpc_ioctl_invoke" "pra")) 8))
                (base (- pra-ptr +fastrpc-ref-arg-base+)))
           (dotimes (k n)
             (format t "  pra[~D]:" k)
             (fastrpc-trace-struct (+ base (* k (second (kmd-struct "adsprpc_remote_buf"))))
                                   "adsprpc_remote_buf")
             (terpri))))))
    (flet ((put (s field v)
             (let ((f (kmd-field s field)))
               (fastrpc-ref-set (first f) (second f) v))))
      (cond
        ((string= name "FASTRPC_IOCTL_ALLOC_DMA_BUFF")
         (incf *fastrpc-ref-next-dmabuf*)
         (put "fastrpc_alloc_dma_buf" "fd" *fastrpc-ref-next-dmabuf*))
        ((string= name "FASTRPC_IOCTL_MMAP")
         (let ((sz (fastrpc-ref-get (first (kmd-field "fastrpc_req_mmap" "size")) 8))
               (va *fastrpc-ref-next-va*))
           (incf *fastrpc-ref-next-va* (* 4096 (max 1 (ceiling sz 4096))))
           (put "fastrpc_req_mmap" "vaddrout" va)))
        ((string= name "FASTRPC_IOCTL_MEM_MAP")
         (let ((sz (fastrpc-ref-get (first (kmd-field "fastrpc_mem_map" "length")) 8))
               (va *fastrpc-ref-next-va*))
           (incf *fastrpc-ref-next-va* (* 4096 (max 1 (ceiling sz 4096))))
           (put "fastrpc_mem_map" "vaddrout" va)))
        ((string= name "FASTRPC_IOCTL_GET_DSP_INFO")
         (let ((aid (fastrpc-ref-get (first (kmd-field "fastrpc_ioctl_capability" "attribute_id")) 4)))
           (put "fastrpc_ioctl_capability" "capability" (fastrpc-ref-cap-value aid))))
        ((string= name "ADSPRPC_IOCTL_MMAP")
         (let ((sz (fastrpc-ref-get (first (kmd-field "fastrpc_ioctl_mmap" "size")) 8))
               (va *fastrpc-ref-next-va*))
           (incf *fastrpc-ref-next-va* (* 4096 (max 1 (ceiling sz 4096))))
           (put "fastrpc_ioctl_mmap" "vaddrout" va)))
        ((string= name "ADSPRPC_IOCTL_GETINFO")
         (let ((aid (fastrpc-ref-get 0 4)))
           (fastrpc-ref-set 0 4 (fastrpc-ref-cap-value aid))))))
    0))

(defhost host-fastrpc-open ((path string)) s32
  (cond
    ((and (eq *fastrpc-ref-kernel* :mainline-cdsp) (string= path "/dev/fastrpc-cdsp")) 4)
    ((and (eq *fastrpc-ref-kernel* :mainline-adsp) (string= path "/dev/fastrpc-adsp")) 5)
    ((and (eq *fastrpc-ref-kernel* :adsprpc-cdsp) (string= path "/dev/adsprpc-smd")) 6)
    ((and (eq *fastrpc-ref-kernel* :adsprpc-adsp) (string= path "/dev/adsprpc-smd-secure")) 7)
    (t (setq *fastrpc-ref-errno* 2) -2)))
(defhost host-fastrpc-close ((fd s32)) nil (declare (ignore fd)) nil)
(defhost host-fastrpc-ioctl ((fd s32) (request u64)) s32 (fastrpc-ref-ioctl fd request))
(defhost host-fastrpc-arg-clear () nil (fill *fastrpc-ref-arg* 0) nil)
(defhost host-fastrpc-arg-set32 ((off u32) (v u32)) nil (fastrpc-ref-set off 4 v) nil)
(defhost host-fastrpc-arg-set64 ((off u32) (v u64)) nil (fastrpc-ref-set off 8 v) nil)
(defhost host-fastrpc-arg-get32 ((off u32)) u32 (fastrpc-ref-get off 4))
(defhost host-fastrpc-arg-get64 ((off u32)) u64 (fastrpc-ref-get off 8))
(defhost host-fastrpc-arg-addr ((off u32)) u64 (+ +fastrpc-ref-arg-base+ off))
(defhost host-fastrpc-arg-put-bytes ((off u32) (src (simple-array (unsigned-byte 8) (65536))) (n u32)) nil
  (dotimes (i n) (setf (aref *fastrpc-ref-arg* (+ off i)) (aref src i)))
  nil)
(defhost host-fastrpc-map ((fd s32) (offset u64) (size u64)) u32
  (declare (ignore fd))
  (when *fastrpc-ref-trace* (format t "mmap at ~X, ~D bytes~%" offset size))
  (let ((id (1+ (length *fastrpc-ref-maps*))))
    (push (cons id (make-array size :element-type '(unsigned-byte 8) :initial-element 0)) *fastrpc-ref-maps*)
    id))
(defhost host-fastrpc-unmap ((map u32)) nil (declare (ignore map)) nil)
(defhost host-fastrpc-map-addr ((map u32) (off u64)) u64 (+ #x7e0000000000 (ash map 24) off))
(defhost host-fastrpc-map-write32 ((map u32) (off u64) (v u32)) nil
  (let ((m (cdr (assoc map *fastrpc-ref-maps*))))
    (dotimes (i 4) (setf (aref m (+ off i)) (ldb (byte 8 (* 8 i)) v))))
  nil)
(defhost host-fastrpc-map-read32 ((map u32) (off u64)) u32
  (let ((m (cdr (assoc map *fastrpc-ref-maps*))) (v 0))
    (dotimes (i 4 v) (setq v (logior v (ash (aref m (+ off i)) (* 8 i)))))))
(defhost host-fastrpc-map-put-bytes ((map u32) (off u64) (src (simple-array (unsigned-byte 8) (65536))) (n u32)) nil
  (let ((m (cdr (assoc map *fastrpc-ref-maps*))))
    (dotimes (i n) (setf (aref m (+ off i)) (aref src i))))
  nil)
(defhost host-fastrpc-errno () s32 *fastrpc-ref-errno*)
(defhost host-fastrpc-say-errno ((e s32)) nil
  (host-write-string (if (= e 2) "No such file or directory" "error")) nil)
(defhost host-fastrpc-now-ns () u64 1000000000)

;;; ---- raw Hexagon ELF32 payload builder (EM_HEXAGON = 164) ----------------------------------------
;;;
;;; Builds a minimal valid 32-bit little-endian ELF (ET_DYN or ET_EXEC, EM_HEXAGON = 164) from
;;; assembled Hexagon/HVX 32-bit instruction words (asm.lisp), with:
;;;   - 52-byte Elf32_Ehdr (e_flags = EF_HEXAGON_MACH_Vxx, e.g. #x68 for v68, #x73 for v73)
;;;   - 32-byte Elf32_Phdr (PT_LOAD, PF_R | PF_X, aligned .text at offset 128)
;;;   - .text section (the instruction words, little-endian)
;;;   - .shstrtab ("\0.text\0.shstrtab\0")
;;;   - 3x 40-byte Elf32_Shdr (SHT_NULL, .text SHT_PROGBITS, .shstrtab SHT_STRTAB)

(defconstant +hex-elf-capacity+ 65536 "Maximum Hexagon ELF32 payload buffer size in bytes")
(defconstant +hex-elf-max-words+ 14336 "Maximum 32-bit instruction words in one minimal ELF32 payload")
(defconstant +hex-elf-em-hexagon+ 164 "ELF e_machine for Qualcomm Hexagon (EM_HEXAGON)")
(defconstant +hex-elf-et-exec+ 2)
(defconstant +hex-elf-et-dyn+ 3)
(defconstant +hex-elf-why-room+ 1)
(defconstant +hex-elf-why-value+ 2)

(defun hex-elf-mach-flags (version)
  "EF_HEXAGON_MACH_Vxx for Hexagon architecture version VERSION (5..85, matching LLVM BinaryFormat/ELF.h)"
  (declare (type (unsigned-byte 32) version))
  (case version
    (5  #x04)
    (55 #x05)
    (60 #x60)
    (62 #x62)
    (65 #x65)
    (66 #x66)
    (67 #x67)
    (68 #x68)
    (69 #x69)
    (71 #x71)
    (73 #x73)
    (75 #x75)
    (79 #x79)
    (81 #x81)
    (83 #x83)
    (85 #x85)
    (otherwise 0)))

(defstruct (hex-elf (:conc-name hex-elf-))
  (bytes (make-array 65536 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (65536)))
  (size 0 :type (unsigned-byte 32))
  (text-off 0 :type (unsigned-byte 32))
  (text-size 0 :type (unsigned-byte 32))
  (why 0 :type (unsigned-byte 8)))

(defun hex-elf-le16 (e at v)
  (declare (type hex-elf e) (type (unsigned-byte 32) at v))
  (let ((b (hex-elf-bytes e)))
    (setf (aref b at) (ldb (byte 8 0) v)
          (aref b (+ at 1)) (ldb (byte 8 8) v)))
  (+ at 2))

(defun hex-elf-le32 (e at v)
  (declare (type hex-elf e) (type (unsigned-byte 32) at v))
  (let ((b (hex-elf-bytes e)))
    (setf (aref b at) (ldb (byte 8 0) v)
          (aref b (+ at 1)) (ldb (byte 8 8) v)
          (aref b (+ at 2)) (ldb (byte 8 16) v)
          (aref b (+ at 3)) (ldb (byte 8 24) v)))
  (+ at 4))

(defun hex-elf-write (e words nwords version load-addr elf-type)
  "Write a minimal valid Hexagon ELF32 payload into E from NWORDS 32-bit instruction words in WORDS.
   Returns byte length on success, or 0 with HEX-ELF-WHY set."
  (declare (type hex-elf e)
           (type (simple-array (unsigned-byte 32) (14336)) words)
           (type (unsigned-byte 32) nwords version load-addr elf-type))
  (let ((flags (hex-elf-mach-flags version)))
    (declare (type (unsigned-byte 32) flags))
    (setf (hex-elf-size e) 0 (hex-elf-text-off e) 0 (hex-elf-text-size e) 0 (hex-elf-why e) 0)
    (when (or (= nwords 0) (= flags 0)
              (and (/= elf-type +hex-elf-et-exec+) (/= elf-type +hex-elf-et-dyn+)))
      (setf (hex-elf-why e) +hex-elf-why-value+)
      (return-from hex-elf-write 0))
    (when (> nwords +hex-elf-max-words+)
      (setf (hex-elf-why e) +hex-elf-why-room+)
      (return-from hex-elf-write 0))
    (let* ((ehdr-size 52)
           (phdr-off 52)
           (phdr-size 32)
           (text-off 128)
           (text-size (* nwords 4))
           ;; .shstrtab: "\0.text\0.shstrtab\0" = 17 bytes
           (shstr-off (+ text-off text-size))
           (shstr-size 17)
           ;; 4-byte align section header table
           (shoff (logand (+ shstr-off shstr-size 3) #xFFFFFFFC))
           (total (+ shoff (* 3 40)))
           (b (hex-elf-bytes e)))
      (declare (type (unsigned-byte 32) ehdr-size phdr-off phdr-size text-off text-size
                     shstr-off shstr-size shoff total))
      (when (> total +hex-elf-capacity+)
        (setf (hex-elf-why e) +hex-elf-why-room+)
        (return-from hex-elf-write 0))
      (dotimes (i total) (setf (aref b i) 0))
      ;; e_ident: 0x7F 'E' 'L' 'F', ELFCLASS32(1), ELFDATA2LSB(1), EV_CURRENT(1)
      (setf (aref b 0) #x7F (aref b 1) #x45 (aref b 2) #x4C (aref b 3) #x46
            (aref b 4) 1 (aref b 5) 1 (aref b 6) 1)
      ;; Elf32_Ehdr fields
      (hex-elf-le16 e 16 elf-type)                 ; e_type
      (hex-elf-le16 e 18 +hex-elf-em-hexagon+)     ; e_machine = EM_HEXAGON (164)
      (hex-elf-le32 e 20 1)                        ; e_version = EV_CURRENT
      (hex-elf-le32 e 24 load-addr)                ; e_entry
      (hex-elf-le32 e 28 phdr-off)                 ; e_phoff
      (hex-elf-le32 e 32 shoff)                    ; e_shoff
      (hex-elf-le32 e 36 flags)                    ; e_flags = EF_HEXAGON_MACH_Vxx
      (hex-elf-le16 e 40 ehdr-size)                ; e_ehsize
      (hex-elf-le16 e 42 phdr-size)                ; e_phentsize
      (hex-elf-le16 e 44 1)                        ; e_phnum
      (hex-elf-le16 e 46 40)                       ; e_shentsize
      (hex-elf-le16 e 48 3)                        ; e_shnum (NULL, .text, .shstrtab)
      (hex-elf-le16 e 50 2)                        ; e_shstrndx
      ;; Elf32_Phdr[0]: PT_LOAD (1), PF_R|PF_X (5)
      (hex-elf-le32 e (+ phdr-off 0) 1)            ; p_type = PT_LOAD
      (hex-elf-le32 e (+ phdr-off 4) text-off)     ; p_offset
      (hex-elf-le32 e (+ phdr-off 8) load-addr)    ; p_vaddr
      (hex-elf-le32 e (+ phdr-off 12) load-addr)   ; p_paddr
      (hex-elf-le32 e (+ phdr-off 16) text-size)   ; p_filesz
      (hex-elf-le32 e (+ phdr-off 20) text-size)   ; p_memsz
      (hex-elf-le32 e (+ phdr-off 24) 5)           ; p_flags = PF_R | PF_X
      (hex-elf-le32 e (+ phdr-off 28) 64)          ; p_align
      ;; .text words
      (dotimes (i nwords)
        (hex-elf-le32 e (+ text-off (* i 4)) (aref words i)))
      ;; .shstrtab: 0, ".text", 0, ".shstrtab", 0
      (setf (aref b (+ shstr-off 0)) 0
            (aref b (+ shstr-off 1)) #x2E (aref b (+ shstr-off 2)) #x74 (aref b (+ shstr-off 3)) #x65
            (aref b (+ shstr-off 4)) #x78 (aref b (+ shstr-off 5)) #x74 (aref b (+ shstr-off 6)) 0
            (aref b (+ shstr-off 7)) #x2E (aref b (+ shstr-off 8)) #x73 (aref b (+ shstr-off 9)) #x68
            (aref b (+ shstr-off 10)) #x73 (aref b (+ shstr-off 11)) #x74 (aref b (+ shstr-off 12)) #x72
            (aref b (+ shstr-off 13)) #x74 (aref b (+ shstr-off 14)) #x61 (aref b (+ shstr-off 15)) #x62
            (aref b (+ shstr-off 16)) 0)
      ;; Elf32_Shdr[1]: .text (sh_name=1, SHT_PROGBITS=1, SHF_ALLOC|SHF_EXECINSTR=6)
      (let ((s1 (+ shoff 40)))
        (declare (type (unsigned-byte 32) s1))
        (hex-elf-le32 e (+ s1 0) 1)                ; sh_name = ".text"
        (hex-elf-le32 e (+ s1 4) 1)                ; sh_type = SHT_PROGBITS
        (hex-elf-le32 e (+ s1 8) 6)                ; sh_flags = SHF_ALLOC | SHF_EXECINSTR
        (hex-elf-le32 e (+ s1 12) load-addr)       ; sh_addr
        (hex-elf-le32 e (+ s1 16) text-off)        ; sh_offset
        (hex-elf-le32 e (+ s1 20) text-size)       ; sh_size
        (hex-elf-le32 e (+ s1 32) 16))             ; sh_addralign
      ;; Elf32_Shdr[2]: .shstrtab (sh_name=7, SHT_STRTAB=3)
      (let ((s2 (+ shoff 80)))
        (declare (type (unsigned-byte 32) s2))
        (hex-elf-le32 e (+ s2 0) 7)                ; sh_name = ".shstrtab"
        (hex-elf-le32 e (+ s2 4) 3)                ; sh_type = SHT_STRTAB
        (hex-elf-le32 e (+ s2 16) shstr-off)       ; sh_offset
        (hex-elf-le32 e (+ s2 20) shstr-size)      ; sh_size
        (hex-elf-le32 e (+ s2 32) 1))              ; sh_addralign
      (setf (hex-elf-size e) total
            (hex-elf-text-off e) text-off
            (hex-elf-text-size e) text-size)
      total)))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun hex-elf-pack-packets (model packets &key (load-addr #x1000) (elf-type +hex-elf-et-dyn+))
    "Assemble Hexagon PACKETS (hex-assemble) for MODEL (keyword, e.g. :v73) and package into a HEX-ELF"
    (let* ((ver (model-prop model :version))
           (wlist (hex-assemble model packets load-addr))
           (n (length wlist))
           (arr (make-array +hex-elf-max-words+ :element-type '(unsigned-byte 32) :initial-element 0))
           (elf (make-hex-elf)))
      (when (> n +hex-elf-max-words+)
        (error "hex-elf-pack-packets: ~D words exceeds +HEX-ELF-MAX-WORDS+ (~D)" n +hex-elf-max-words+))
      (loop for w in wlist for i from 0 do (setf (aref arr i) w))
      (let ((sz (hex-elf-write elf arr n ver load-addr elf-type)))
        (when (= sz 0)
          (error "hex-elf-pack-packets: ELF packaging refused (why ~D)" (hex-elf-why elf)))
        elf))))

;;; ---- Data-Oriented FastRPC device state and submission steps -------------------------------------
;;;
;;; 0 = invalid/empty for ABI, buffer map handles, and PD state; u32 indices; explicit upper bounds
;;; (+fastrpc-max-bufs+ = 16, +fastrpc-max-args+ = 16).

(defconstant +fastrpc-abi-none+ 0)
(defconstant +fastrpc-abi-mainline+ 1 "Linux mainline /dev/fastrpc-* (misc/fastrpc.c)")
(defconstant +fastrpc-abi-adsprpc+ 2 "Android Qualcomm downstream /dev/adsprpc-smd* (adsprpc.c)")
(defconstant +fastrpc-max-bufs+ 16)
(defconstant +fastrpc-max-args+ 16)

;; Argument block partitioning (4 KiB):
;;   0..127    top-level ioctl struct (at most 64 bytes)
;;   128..639  invoke argument array (mainline: 16 * 24 = 384 B; adsprpc: 16 * 16 = 256 B)
;;   640..767  adsprpc fds[16] (64 B) + attrs[16] (64 B)
;;   768..1023 small inline strings / static PD names
(defconstant +fastrpc-arg-inv-off+ 128)
(defconstant +fastrpc-arg-fds-off+ 640)
(defconstant +fastrpc-arg-attrs-off+ 704)

(defstruct (fastrpc-dev (:conc-name fastrpc-))
  (abi 0 :type (unsigned-byte 8))                      ; 0 none, 1 mainline, 2 adsprpc
  (domain 3 :type (unsigned-byte 8))                   ; 0 ADSP, 1 MDSP, 2 SDSP, 3 CDSP
  (fd -1 :type (signed-byte 32))
  (pd-ready 0 :type (unsigned-byte 8))                 ; 0 none, 1 attached, 2 unsigned PD created
  (arch-ver 0 :type (unsigned-byte 32))
  (hvx-128b 0 :type (unsigned-byte 32))
  (vtcm-page 0 :type (unsigned-byte 32))
  (unsigned-pd-ok 0 :type (unsigned-byte 32))
  ;; DMA-buf / mapped buffer table (0 = empty slot in buf-alive)
  (nbufs 0 :type (unsigned-byte 8))
  (buf-alive (make-array 16 :element-type '(unsigned-byte 8) :initial-element 0)
   :type (simple-array (unsigned-byte 8) (16)))
  (buf-fd (make-array 16 :element-type '(signed-byte 32) :initial-element -1)
   :type (simple-array (signed-byte 32) (16)))
  (buf-map (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16)))
  (buf-size (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (16)))
  (buf-dsp-va (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (16)))
  ;; Staged invoke argument list (up to 16 entries)
  (nargs 0 :type (unsigned-byte 32))
  (arg-ptr (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (16)))
  (arg-len (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (16)))
  (arg-fd (make-array 16 :element-type '(signed-byte 32) :initial-element -1)
   :type (simple-array (signed-byte 32) (16)))
  (arg-attr (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (16))))

(defun fastrpc-say-failed (what e)
  (declare (type (signed-byte 32) e))
  (host-write-string "fastrpc: ")
  (host-write-string what)
  (host-write-string ": ")
  (host-fastrpc-say-errno e)
  (host-write-string " (errno ")
  (host-write-dec e)
  (host-write-string ")")
  (host-newline))

(defun fastrpc-open-node (d path abi domain)
  "Open a specific FastRPC device node PATH with ABI and DOMAIN -> 1 on success, 0 on failure"
  (declare (type fastrpc-dev d) (type (unsigned-byte 8) abi domain))
  (let ((fd (host-fastrpc-open path)))
    (declare (type (signed-byte 32) fd))
    (if (< fd 0)
        0
        (progn
          (setf (fastrpc-fd d) fd
                (fastrpc-abi d) abi
                (fastrpc-domain d) domain
                (fastrpc-pd-ready d) 0)
          1))))

(defun fastrpc-open (d)
  "Probe Qualcomm DSP device nodes in priority order:
     1. /dev/fastrpc-cdsp        (mainline Linux cDSP)
     2. /dev/fastrpc-adsp        (mainline Linux aDSP)
     3. /dev/adsprpc-smd         (Android downstream non-secure cDSP/aDSP)
     4. /dev/adsprpc-smd-secure  (Android downstream secure cDSP/aDSP)
   Returns 1 on success, or 0 with a diagnostic naming the nodes tried."
  (declare (type fastrpc-dev d))
  (cond
    ((= (fastrpc-open-node d "/dev/fastrpc-cdsp" +fastrpc-abi-mainline+ (fastrpc-const "FASTRPC_DEV_CDSP")) 1) 1)
    ((= (fastrpc-open-node d "/dev/fastrpc-adsp" +fastrpc-abi-mainline+ (fastrpc-const "FASTRPC_DEV_ADSP")) 1) 1)
    ((= (fastrpc-open-node d "/dev/adsprpc-smd" +fastrpc-abi-adsprpc+ (fastrpc-const "FASTRPC_DEV_CDSP")) 1) 1)
    ((= (fastrpc-open-node d "/dev/adsprpc-smd-secure" +fastrpc-abi-adsprpc+ (fastrpc-const "FASTRPC_DEV_ADSP")) 1) 1)
    (t
     (host-write-string "fastrpc: no Qualcomm DSP device (/dev/fastrpc-cdsp, /dev/fastrpc-adsp, /dev/adsprpc-smd, /dev/adsprpc-smd-secure): ")
     (host-fastrpc-say-errno (host-fastrpc-errno))
     (host-write-string " (errno ")
     (host-write-dec (host-fastrpc-errno))
     (host-write-string ")")
     (host-newline)
     0)))

(defun fastrpc-query-cap (d attr-id)
  "Query DSP capability attribute ATTR-ID -> capability value, or 0 on error"
  (declare (type fastrpc-dev d) (type (unsigned-byte 32) attr-id))
  (host-fastrpc-arg-clear)
  (let ((rc 0))
    (declare (type (signed-byte 32) rc))
    (if (= (fastrpc-abi d) +fastrpc-abi-mainline+)
        (progn
          (fastrpc-put 0 "fastrpc_ioctl_capability" "unused" (fastrpc-domain d))
          (fastrpc-put 0 "fastrpc_ioctl_capability" "attribute_id" attr-id)
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (fastrpc-ioctl "FASTRPC_IOCTL_GET_DSP_INFO")))
          (if (< rc 0)
              (progn (fastrpc-say-failed "GET_DSP_INFO" (- rc)) 0)
              (fastrpc-get 0 "fastrpc_ioctl_capability" "capability")))
        (progn
          (fastrpc-put 0 "fastrpc_u32_arg" "val" attr-id)
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (adsprpc-ioctl "ADSPRPC_IOCTL_GETINFO")))
          (if (< rc 0)
              (progn (fastrpc-say-failed "GETINFO" (- rc)) 0)
              (fastrpc-get 0 "fastrpc_u32_arg" "val"))))))

(defun fastrpc-probe-caps (d)
  "Populate arch-ver, hvx-128b, vtcm-page, and unsigned-pd-ok on D -> 1"
  (declare (type fastrpc-dev d))
  (setf (fastrpc-unsigned-pd-ok d) (fastrpc-query-cap d (fastrpc-const "FASTRPC_CAP_UNSIGNED_PD_SUPPORT"))
        (fastrpc-hvx-128b d)       (fastrpc-query-cap d (fastrpc-const "FASTRPC_CAP_HVX_128B"))
        (fastrpc-vtcm-page d)      (fastrpc-query-cap d (fastrpc-const "FASTRPC_CAP_VTCM_PAGE"))
        (fastrpc-arch-ver d)       (fastrpc-query-cap d (fastrpc-const "FASTRPC_CAP_ARCH_VER")))
  1)

(defun fastrpc-alloc-dmabuf (d size flags)
  "Allocate a FastRPC DMA-buf of SIZE bytes (mainline FASTRPC_IOCTL_ALLOC_DMA_BUFF) and mmap it
   for CPU access -> buffer slot (0..15), or -1 on error."
  (declare (type fastrpc-dev d) (type (unsigned-byte 64) size) (type (unsigned-byte 32) flags))
  (let ((slot -1) (rc 0) (bfd -1) (m 0))
    (declare (type (signed-byte 32) slot rc bfd) (type (unsigned-byte 32) m))
    (dotimes (i +fastrpc-max-bufs+)
      (when (and (< slot 0) (= (aref (fastrpc-buf-alive d) i) 0))
        (setq slot i)))
    (cond
      ((< slot 0)
       (host-write-string "fastrpc: more than 16 active buffers") (host-newline) -1)
      ((/= (fastrpc-abi d) +fastrpc-abi-mainline+)
       (host-write-string "fastrpc: ALLOC_DMA_BUFF is Linux mainline only; use ION/dmabuf heap import on adsprpc")
       (host-newline) -1)
      (t
       (host-fastrpc-arg-clear)
       (fastrpc-put 0 "fastrpc_alloc_dma_buf" "flags" flags)
       (fastrpc-put 0 "fastrpc_alloc_dma_buf" "size" size)
       (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (fastrpc-ioctl "FASTRPC_IOCTL_ALLOC_DMA_BUFF")))
       (if (< rc 0)
           (progn (fastrpc-say-failed "ALLOC_DMA_BUFF" (- rc)) -1)
           (progn
             (setq bfd (fastrpc-get 0 "fastrpc_alloc_dma_buf" "fd"))
             (setq m (host-fastrpc-map bfd 0 size))
             (if (= m 0)
                 (progn
                   (host-fastrpc-close bfd)
                   (fastrpc-say-failed "dmabuf mmap" (host-fastrpc-errno))
                   -1)
                 (progn
                   (setf (aref (fastrpc-buf-alive d) slot) 1
                         (aref (fastrpc-buf-fd d) slot) bfd
                         (aref (fastrpc-buf-map d) slot) m
                         (aref (fastrpc-buf-size d) slot) size
                         (aref (fastrpc-buf-dsp-va d) slot) 0)
                   (when (>= slot (fastrpc-nbufs d))
                     (setf (fastrpc-nbufs d) (ldb (byte 8 0) (+ slot 1))))
                   slot))))))))

(defun fastrpc-register-dmabuf (d dmabuf-fd size)
  "Register an externally allocated DMA-buf / ION FD (for Android adsprpc or shared buffers) and
   mmap it -> buffer slot (0..15), or -1 on error."
  (declare (type fastrpc-dev d) (type (signed-byte 32) dmabuf-fd) (type (unsigned-byte 64) size))
  (let ((slot -1) (m 0))
    (declare (type (signed-byte 32) slot) (type (unsigned-byte 32) m))
    (dotimes (i +fastrpc-max-bufs+)
      (when (and (< slot 0) (= (aref (fastrpc-buf-alive d) i) 0))
        (setq slot i)))
    (if (< slot 0)
        (progn (host-write-string "fastrpc: more than 16 active buffers") (host-newline) -1)
        (progn
          (setq m (host-fastrpc-map dmabuf-fd 0 size))
          (if (= m 0)
              (progn (fastrpc-say-failed "external dmabuf mmap" (host-fastrpc-errno)) -1)
              (progn
                (setf (aref (fastrpc-buf-alive d) slot) 1
                      (aref (fastrpc-buf-fd d) slot) dmabuf-fd
                      (aref (fastrpc-buf-map d) slot) m
                      (aref (fastrpc-buf-size d) slot) size
                      (aref (fastrpc-buf-dsp-va d) slot) 0)
                (when (>= slot (fastrpc-nbufs d))
                  (setf (fastrpc-nbufs d) (ldb (byte 8 0) (+ slot 1))))
                slot))))))

(defun fastrpc-mem-map (d slot flags)
  "Map buffer SLOT into the DSP SMMU virtual address space -> 1 on success (buf-dsp-va updated), 0 on failure"
  (declare (type fastrpc-dev d) (type (signed-byte 32) slot) (type (unsigned-byte 32) flags))
  (when (or (< slot 0) (>= slot +fastrpc-max-bufs+) (= (aref (fastrpc-buf-alive d) slot) 0))
    (return-from fastrpc-mem-map 0))
  (let ((bfd (aref (fastrpc-buf-fd d) slot))
        (sz (aref (fastrpc-buf-size d) slot))
        (va (host-fastrpc-map-addr (aref (fastrpc-buf-map d) slot) 0))
        (rc 0))
    (declare (type (signed-byte 32) bfd rc) (type (unsigned-byte 64) sz va))
    (host-fastrpc-arg-clear)
    (if (= (fastrpc-abi d) +fastrpc-abi-mainline+)
        (progn
          (fastrpc-put 0 "fastrpc_mem_map" "version" 0)
          (fastrpc-put 0 "fastrpc_mem_map" "fd" bfd)
          (fastrpc-put 0 "fastrpc_mem_map" "offset" 0)
          (fastrpc-put 0 "fastrpc_mem_map" "flags" flags)
          (fastrpc-put 0 "fastrpc_mem_map" "vaddrin" va)
          (fastrpc-put 0 "fastrpc_mem_map" "length" sz)
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (fastrpc-ioctl "FASTRPC_IOCTL_MEM_MAP")))
          (when (= rc 0)
            (setf (aref (fastrpc-buf-dsp-va d) slot) (fastrpc-get 0 "fastrpc_mem_map" "vaddrout"))))
        (progn
          (fastrpc-put 0 "fastrpc_ioctl_mmap" "fd" bfd)
          (fastrpc-put 0 "fastrpc_ioctl_mmap" "flags" flags)
          (fastrpc-put 0 "fastrpc_ioctl_mmap" "vaddrin" va)
          (fastrpc-put 0 "fastrpc_ioctl_mmap" "size" sz)
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (adsprpc-ioctl "ADSPRPC_IOCTL_MMAP")))
          (when (= rc 0)
            (setf (aref (fastrpc-buf-dsp-va d) slot) (fastrpc-get 0 "fastrpc_ioctl_mmap" "vaddrout")))))
    (if (< rc 0) (progn (fastrpc-say-failed "MEM_MAP" (- rc)) 0) 1)))

(defun fastrpc-mem-unmap (d slot)
  "Unmap buffer SLOT from the DSP SMMU virtual address space -> 1 on success, 0 on failure"
  (declare (type fastrpc-dev d) (type (signed-byte 32) slot))
  (when (or (< slot 0) (>= slot +fastrpc-max-bufs+) (= (aref (fastrpc-buf-alive d) slot) 0)
            (= (aref (fastrpc-buf-dsp-va d) slot) 0))
    (return-from fastrpc-mem-unmap 1))
  (let ((bfd (aref (fastrpc-buf-fd d) slot))
        (sz (aref (fastrpc-buf-size d) slot))
        (va (aref (fastrpc-buf-dsp-va d) slot))
        (rc 0))
    (declare (type (signed-byte 32) bfd rc) (type (unsigned-byte 64) sz va))
    (host-fastrpc-arg-clear)
    (if (= (fastrpc-abi d) +fastrpc-abi-mainline+)
        (progn
          (fastrpc-put 0 "fastrpc_mem_unmap" "vesion" 0)
          (fastrpc-put 0 "fastrpc_mem_unmap" "fd" bfd)
          (fastrpc-put 0 "fastrpc_mem_unmap" "vaddr" va)
          (fastrpc-put 0 "fastrpc_mem_unmap" "length" sz)
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (fastrpc-ioctl "FASTRPC_IOCTL_MEM_UNMAP"))))
        (progn
          (fastrpc-put 0 "fastrpc_ioctl_munmap" "vaddrout" va)
          (fastrpc-put 0 "fastrpc_ioctl_munmap" "size" sz)
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (adsprpc-ioctl "ADSPRPC_IOCTL_MUNMAP")))))
    (setf (aref (fastrpc-buf-dsp-va d) slot) 0)
    (if (< rc 0) (progn (fastrpc-say-failed "MEM_UNMAP" (- rc)) 0) 1)))

(defun fastrpc-free-buf (d slot)
  "Unmap DSP VA, unmap CPU mapping, and free/close buffer SLOT"
  (declare (type fastrpc-dev d) (type (signed-byte 32) slot))
  (when (and (>= slot 0) (< slot +fastrpc-max-bufs+) (= (aref (fastrpc-buf-alive d) slot) 1))
    (fastrpc-mem-unmap d slot)
    (let ((m (aref (fastrpc-buf-map d) slot))
          (bfd (aref (fastrpc-buf-fd d) slot)))
      (declare (type (unsigned-byte 32) m) (type (signed-byte 32) bfd))
      (when (/= m 0) (host-fastrpc-unmap m))
      (when (>= bfd 0)
        (when (= (fastrpc-abi d) +fastrpc-abi-mainline+)
          (host-fastrpc-arg-clear)
          (fastrpc-put 0 "fastrpc_u32_arg" "val" bfd)
          (host-fastrpc-ioctl (fastrpc-fd d) (fastrpc-ioctl "FASTRPC_IOCTL_FREE_DMA_BUFF")))
        (host-fastrpc-close bfd))
      (setf (aref (fastrpc-buf-alive d) slot) 0
            (aref (fastrpc-buf-fd d) slot) -1
            (aref (fastrpc-buf-map d) slot) 0
            (aref (fastrpc-buf-size d) slot) 0
            (aref (fastrpc-buf-dsp-va d) slot) 0)))
  nil)

(defun fastrpc-init-attach (d)
  "Attach to the DSP's root/guest OS protection domain -> 1 on success, 0 on failure"
  (declare (type fastrpc-dev d))
  (host-fastrpc-arg-clear)
  (let ((rc 0))
    (declare (type (signed-byte 32) rc))
    (if (= (fastrpc-abi d) +fastrpc-abi-mainline+)
        (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (fastrpc-ioctl "FASTRPC_IOCTL_INIT_ATTACH")))
        (progn
          (fastrpc-put 0 "fastrpc_ioctl_init" "flags" (fastrpc-const "FASTRPC_INIT_ATTACH"))
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (adsprpc-ioctl "ADSPRPC_IOCTL_INIT")))))
    (if (< rc 0)
        (progn (fastrpc-say-failed "INIT_ATTACH" (- rc)) 0)
        (progn (setf (fastrpc-pd-ready d) 1) 1))))

(defun fastrpc-init-unsigned-pd (d elf-slot elf-len)
  "Create an unsigned Protection Domain (FASTRPC_MODE_UNSIGNED_MODULE) from the Hexagon ELF32
   payload stored in buffer slot ELF-SLOT (ELF-LEN bytes) -> 1 on success, 0 on failure."
  (declare (type fastrpc-dev d) (type (signed-byte 32) elf-slot) (type (unsigned-byte 32) elf-len))
  (when (or (< elf-slot 0) (>= elf-slot +fastrpc-max-bufs+) (= (aref (fastrpc-buf-alive d) elf-slot) 0))
    (return-from fastrpc-init-unsigned-pd 0))
  (let ((bfd (aref (fastrpc-buf-fd d) elf-slot))
        (ptr (host-fastrpc-map-addr (aref (fastrpc-buf-map d) elf-slot) 0))
        (rc 0))
    (declare (type (signed-byte 32) bfd rc) (type (unsigned-byte 64) ptr))
    (host-fastrpc-arg-clear)
    (if (= (fastrpc-abi d) +fastrpc-abi-mainline+)
        (progn
          (fastrpc-put 0 "fastrpc_init_create" "filelen" elf-len)
          (fastrpc-put 0 "fastrpc_init_create" "filefd" bfd)
          (fastrpc-put 0 "fastrpc_init_create" "attrs" (fastrpc-const "FASTRPC_MODE_UNSIGNED_MODULE"))
          (fastrpc-put 0 "fastrpc_init_create" "siglen" 0)
          (fastrpc-put 0 "fastrpc_init_create" "file" ptr)
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (fastrpc-ioctl "FASTRPC_IOCTL_INIT_CREATE"))))
        (progn
          (fastrpc-put 0 "fastrpc_ioctl_init" "flags" (fastrpc-const "FASTRPC_INIT_CREATE"))
          (fastrpc-put 0 "fastrpc_ioctl_init" "file" ptr)
          (fastrpc-put 0 "fastrpc_ioctl_init" "filelen" elf-len)
          (fastrpc-put 0 "fastrpc_ioctl_init" "filefd" bfd)
          (fastrpc-put 0 "fastrpc_ioctl_init_attrs" "attrs" (fastrpc-const "FASTRPC_MODE_UNSIGNED_MODULE"))
          (fastrpc-put 0 "fastrpc_ioctl_init_attrs" "siglen" 0)
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (adsprpc-ioctl "ADSPRPC_IOCTL_INIT_ATTRS")))))
    (if (< rc 0)
        (progn (fastrpc-say-failed "INIT_UNSIGNED_PD" (- rc)) 0)
        (progn (setf (fastrpc-pd-ready d) 2) 1))))

(defun fastrpc-set-latency (d enable level)
  "Configure downstream adsprpc latency QoS control (ADSPRPC_IOCTL_CONTROL) -> 1 or 0"
  (declare (type fastrpc-dev d) (type (unsigned-byte 32) enable level))
  (if (/= (fastrpc-abi d) +fastrpc-abi-adsprpc+)
      1
      (progn
        (host-fastrpc-arg-clear)
        (fastrpc-put 0 "fastrpc_ioctl_control" "req" (fastrpc-const "FASTRPC_CONTROL_LATENCY"))
        (host-fastrpc-arg-set32 (+ (kmd-off "fastrpc_ioctl_control" "lp") (kmd-off "fastrpc_ctrl_latency" "enable"))
                                enable)
        (host-fastrpc-arg-set32 (+ (kmd-off "fastrpc_ioctl_control" "lp") (kmd-off "fastrpc_ctrl_latency" "level"))
                                level)
        (let ((rc (host-fastrpc-ioctl (fastrpc-fd d) (adsprpc-ioctl "ADSPRPC_IOCTL_CONTROL"))))
          (declare (type (signed-byte 32) rc))
          (if (< rc 0) (progn (fastrpc-say-failed "CONTROL(LATENCY)" (- rc)) 0) 1)))))

(defun fastrpc-invoke-reset (d)
  "Clear staged invoke arguments on D"
  (declare (type fastrpc-dev d))
  (setf (fastrpc-nargs d) 0)
  nil)

(defun fastrpc-invoke-add-arg (d ptr len fd attr)
  "Append one argument buffer (with optional DMA-buf FD, -1 if none, and buffer ATTR) -> index or -1"
  (declare (type fastrpc-dev d) (type (unsigned-byte 64) ptr len)
           (type (signed-byte 32) fd) (type (unsigned-byte 32) attr))
  (let ((i (fastrpc-nargs d)))
    (declare (type (unsigned-byte 32) i))
    (if (>= i +fastrpc-max-args+)
        -1
        (progn
          (setf (aref (fastrpc-arg-ptr d) i) ptr
                (aref (fastrpc-arg-len d) i) len
                (aref (fastrpc-arg-fd d) i) fd
                (aref (fastrpc-arg-attr d) i) attr
                (fastrpc-nargs d) (+ i 1))
          i))))

(defun fastrpc-invoke-add-buf (d slot off len attr)
  "Append buffer SLOT at byte offset OFF, length LEN, with DMA-buf FD attachment -> index or -1"
  (declare (type fastrpc-dev d) (type (signed-byte 32) slot)
           (type (unsigned-byte 64) off len) (type (unsigned-byte 32) attr))
  (when (or (< slot 0) (>= slot +fastrpc-max-bufs+) (= (aref (fastrpc-buf-alive d) slot) 0))
    (return-from fastrpc-invoke-add-buf -1))
  (fastrpc-invoke-add-arg d
                          (host-fastrpc-map-addr (aref (fastrpc-buf-map d) slot) off)
                          len
                          (aref (fastrpc-buf-fd d) slot)
                          attr))

(defun fastrpc-invoke-call (d handle method in-bufs out-bufs in-handles out-handles)
  "Marshal staged arguments into the 4 KiB argument block and issue FASTRPC_IOCTL_INVOKE (mainline)
   or ADSPRPC_IOCTL_INVOKE_ATTRS (downstream) -> 1 on success, 0 on failure."
  (declare (type fastrpc-dev d)
           (type (unsigned-byte 32) handle method in-bufs out-bufs in-handles out-handles))
  (let* ((sc (fastrpc-scalars-ex 0 method in-bufs out-bufs in-handles out-handles))
         (total (fastrpc-scalars-length sc))
         (rc 0))
    (declare (type (unsigned-byte 32) sc total) (type (signed-byte 32) rc))
    (when (/= total (fastrpc-nargs d))
      (host-write-string "fastrpc: invoke scalar count does not match staged arguments")
      (host-newline)
      (return-from fastrpc-invoke-call 0))
    (host-fastrpc-arg-clear)
    (if (= (fastrpc-abi d) +fastrpc-abi-mainline+)
        (progn
          (dotimes (i total)
            (let ((at (+ +fastrpc-arg-inv-off+ (* i (kmd-sizeof "fastrpc_invoke_args")))))
              (declare (type (unsigned-byte 32) at))
              (fastrpc-put at "fastrpc_invoke_args" "ptr" (aref (fastrpc-arg-ptr d) i))
              (fastrpc-put at "fastrpc_invoke_args" "length" (aref (fastrpc-arg-len d) i))
              (fastrpc-put at "fastrpc_invoke_args" "fd" (aref (fastrpc-arg-fd d) i))
              (fastrpc-put at "fastrpc_invoke_args" "attr" (aref (fastrpc-arg-attr d) i))))
          (fastrpc-put 0 "fastrpc_invoke" "handle" handle)
          (fastrpc-put 0 "fastrpc_invoke" "sc" sc)
          (fastrpc-put 0 "fastrpc_invoke" "args" (host-fastrpc-arg-addr +fastrpc-arg-inv-off+))
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (fastrpc-ioctl "FASTRPC_IOCTL_INVOKE"))))
        (progn
          (dotimes (i total)
            (let ((at (+ +fastrpc-arg-inv-off+ (* i (kmd-sizeof "adsprpc_remote_buf")))))
              (declare (type (unsigned-byte 32) at))
              (fastrpc-put at "adsprpc_remote_buf" "pv" (aref (fastrpc-arg-ptr d) i))
              (fastrpc-put at "adsprpc_remote_buf" "len" (aref (fastrpc-arg-len d) i))
              (host-fastrpc-arg-set32 (+ +fastrpc-arg-fds-off+ (* i 4)) (ldb (byte 32 0) (aref (fastrpc-arg-fd d) i)))
              (host-fastrpc-arg-set32 (+ +fastrpc-arg-attrs-off+ (* i 4)) (aref (fastrpc-arg-attr d) i))))
          (fastrpc-put 0 "fastrpc_ioctl_invoke" "handle" handle)
          (fastrpc-put 0 "fastrpc_ioctl_invoke" "sc" sc)
          (fastrpc-put 0 "fastrpc_ioctl_invoke" "pra" (host-fastrpc-arg-addr +fastrpc-arg-inv-off+))
          (fastrpc-put 0 "fastrpc_ioctl_invoke_attrs" "fds" (host-fastrpc-arg-addr +fastrpc-arg-fds-off+))
          (fastrpc-put 0 "fastrpc_ioctl_invoke_attrs" "attrs" (host-fastrpc-arg-addr +fastrpc-arg-attrs-off+))
          (setq rc (host-fastrpc-ioctl (fastrpc-fd d) (adsprpc-ioctl "ADSPRPC_IOCTL_INVOKE_ATTRS")))))
    (if (< rc 0) (progn (fastrpc-say-failed "INVOKE" (- rc)) 0) 1)))

(defun fastrpc-close (d)
  "Release all active buffers and close the FastRPC device descriptor"
  (declare (type fastrpc-dev d))
  (dotimes (i +fastrpc-max-bufs+)
    (when (= (aref (fastrpc-buf-alive d) i) 1)
      (fastrpc-free-buf d i)))
  (when (>= (fastrpc-fd d) 0)
    (host-fastrpc-close (fastrpc-fd d))
    (setf (fastrpc-fd d) -1))
  (setf (fastrpc-abi d) +fastrpc-abi-none+
        (fastrpc-pd-ready d) 0
        (fastrpc-nbufs d) 0
        (fastrpc-nargs d) 0)
  nil)
