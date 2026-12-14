;;;; svc_extra.lisp - additional Horizon SVCs (unsafe physical/insecure memory, QueryProcessMemory, interrupt events, sleep/reg).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; svcReadWriteRegister and svcSleepSystem remain UNVERIFIED; other handlers tested by horizon_kern_fs_ldr_batch.

(in-package :os.horizon.kernel)

(defconstant +rwreg-max+ 64)
(defconstant +irq-ev-max+ 32)

(declaim (type (unsigned-byte 64) *unsafe-limit* *phys-unsafe-mapped*)
         (type (unsigned-byte 32) *rwreg-n*)
         (type (simple-array (unsigned-byte 64) (64)) *rwreg-addr*)
         (type (simple-array (unsigned-byte 32) (64)) *rwreg-val*)
         (type (simple-array (signed-byte 32) (32)) *irq-ev-id*)
         (type (simple-array (unsigned-byte 32) (32)) *irq-ev-slot*))
(defparameter *unsafe-limit* 0)
(defparameter *phys-unsafe-mapped* 0)
(defparameter *rwreg-n* 0)
(defparameter *rwreg-addr* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *rwreg-val* (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *irq-ev-id* (make-array 32 :element-type '(signed-byte 32) :initial-element -1))
(defparameter *irq-ev-slot* (make-array 32 :element-type '(unsigned-byte 32) :initial-element event-max))

(defun svc-extra-reset ()
  "reset unsafe physical memory, shadow register, and interrupt event tracking at boot (called from info-reset)"
  (setq *unsafe-limit* 0 *phys-unsafe-mapped* 0 *rwreg-n* 0)
  (dotimes (i +rwreg-max+) (setf (aref *rwreg-addr* i) 0 (aref *rwreg-val* i) 0))
  (dotimes (i +irq-ev-max+) (setf (aref *irq-ev-id* i) -1 (aref *irq-ev-slot* i) event-max))
  nil)

(defun vm-check-unsafe (address size)
  "check page alignment, size, non-wrap, and ASLR region bounds for unsafe/insecure mappings -> Result"
  (declare (type (unsigned-byte 64) address size))
  (cond ((/= (logand address +page-mask+) 0) rc-invalid-address)
        ((or (= size 0) (/= (logand size +page-mask+) 0)) rc-invalid-size)
        ((or (<= (wrap 64 (+ address size)) address) (not (vm-in-space address size))) rc-invalid-current-memory)
        ((or (not (vm-in-region address size +aslr-region-base+ (- +as-end+ +aslr-region-base+)))
             (vm-overlaps address size +heap-region-base+ +heap-region-size+)
             (vm-overlaps address size +alias-region-base+ +alias-region-size+))
         rc-invalid-memory-region)
        (t rc-ok)))

;; svcSetUnsafeLimit (0x4A)
(defsvc set-unsafe-limit
  (cond ((/= (logand limit +page-mask+) 0) rc-invalid-size)
        (t (setq *unsafe-limit* limit) rc-ok)))

;; svcMapPhysicalMemoryUnsafe (0x48)
(defsvc map-physical-memory-unsafe
  (let ((r (vm-check-unsafe address size)))
    (declare (type (unsigned-byte 32) r))
    (cond ((/= r rc-ok) r)
          ((or (> size *unsafe-limit*) (> *phys-unsafe-mapped* (- *unsafe-limit* size))) rc-limit-reached)
          ((not (vm-range-ok address size ms-free 0 perm-any 0 0)) rc-invalid-current-memory)
          ((= (vm-change address size 7 ms-normal perm-rw ma-all 0) 0) rc-out-of-resource)
          (t (setq *phys-unsafe-mapped* (+ *phys-unsafe-mapped* size)) rc-ok))))

;; svcUnmapPhysicalMemoryUnsafe (0x49)
(defsvc unmap-physical-memory-unsafe
  (let ((r (vm-check-unsafe address size)))
    (declare (type (unsigned-byte 32) r))
    (cond ((/= r rc-ok) r)
          ((not (vm-range-ok address size ms-normal 0 perm-rw ma-all 0)) rc-invalid-current-memory)
          ((= (vm-change address size 7 ms-free perm-none ma-all 0) 0) rc-out-of-resource)
          (t (host-wmem-zero address size)
             (setq *phys-unsafe-mapped* (if (>= *phys-unsafe-mapped* size) (- *phys-unsafe-mapped* size) 0))
             rc-ok))))

;; svcMapInsecureMemory (0x90)
(defsvc map-insecure-memory
  (let ((r (vm-check-unsafe address size)))
    (declare (type (unsigned-byte 32) r))
    (cond ((/= r rc-ok) r)
          ((not (vm-range-ok address size ms-free 0 perm-any 0 0)) rc-invalid-current-memory)
          ((= (vm-change address size 7 ms-normal perm-rw ma-all 0) 0) rc-out-of-resource)
          (t rc-ok))))

;; svcUnmapInsecureMemory (0x91)
(defsvc unmap-insecure-memory
  (let ((r (vm-check-unsafe address size)))
    (declare (type (unsigned-byte 32) r))
    (cond ((/= r rc-ok) r)
          ((not (vm-range-ok address size ms-normal 0 perm-rw ma-all 0)) rc-invalid-current-memory)
          ((= (vm-change address size 7 ms-free perm-none ma-all 0) 0) rc-out-of-resource)
          (t (host-wmem-zero address size) rc-ok))))

;; svcQueryProcessMemory (0x76)
(defsvc query-process-memory
  (cond ((not (info-process-handle-p process-handle)) rc-invalid-handle)
        ((not (vm-writable out-memory-info #x28)) rc-invalid-pointer)
        (t
         (let ((p out-memory-info))
           (declare (type (unsigned-byte 64) p))
           (if (>= address +as-end+)
               (progn (ww64 p +as-end+) (ww64 (+ p 8) (wrap 64 (- 0 +as-end+)))
                      (ww32 (+ p 16) ms-inaccessible) (ww32 (+ p 20) 0) (ww32 (+ p 24) 0))
               (let ((i (vm-index address)))
                 (declare (type (unsigned-byte 32) i))
                 (ww64 p (aref *vm-addr* i))
                 (ww64 (+ p 8) (- (vm-end i) (aref *vm-addr* i)))
                 (ww32 (+ p 16) (logand (aref *vm-state* i) #xFF))
                 (ww32 (+ p 20) (aref *vm-attr* i))
                 (ww32 (+ p 24) (aref *vm-perm* i))))
           (ww32 (+ p 28) 0) (ww32 (+ p 32) 0) (ww32 (+ p 36) 0)
           (setq out-page-info 0)
           rc-ok))))

(defun irq-event-reclaim ()
  "drop interrupt-event entries whose readable event slot has no live references"
  (dotimes (i +irq-ev-max+)
    (let ((s (aref *irq-ev-slot* i)))
      (declare (type (unsigned-byte 32) s))
      (when (and (< s event-max) (= (aref *ev-refs* s) 0))
        (setf (aref *irq-ev-id* i) -1 (aref *irq-ev-slot* i) event-max))))
  nil)

(defun irq-event-signal (interrupt-id)
  "signal the event registered for INTERRUPT-ID if active -> 1 if signaled, else 0 (UNVERIFIED)"
  (declare (type (signed-byte 32) interrupt-id))
  (irq-event-reclaim)
  (dotimes (i +irq-ev-max+ 0)
    (when (and (= (aref *irq-ev-id* i) interrupt-id) (< (aref *irq-ev-slot* i) event-max))
      (event-signal (aref *irq-ev-slot* i))
      (return 1))))

;; svcCreateInterruptEvent (0x53, UNVERIFIED active-ID uniqueness tracking)
(defsvc create-interrupt-event
  (cond ((< interrupt-id 0) rc-invalid-enum-value)
        ((> interrupt-type 1) rc-invalid-enum-value)
        (t
         (irq-event-reclaim)
         (let ((dup 0) (free +irq-ev-max+))
           (declare (type (unsigned-byte 32) dup free))
           (dotimes (i +irq-ev-max+)
             (cond ((= (aref *irq-ev-id* i) interrupt-id) (setq dup 1))
                   ((and (= free +irq-ev-max+) (= (aref *irq-ev-id* i) -1)) (setq free i))))
           (cond ((= dup 1) rc-busy)
                 ((= free +irq-ev-max+) rc-out-of-resource)
                 (t (let ((e (event-new 0)))
                      (declare (type (unsigned-byte 32) e))
                      (if (= e event-max)
                          rc-out-of-resource
                          (let ((h (event-new-handle e)))
                            (declare (type (unsigned-byte 32) h))
                            (event-unref e)
                            (if (= h 0)
                                rc-out-of-handles
                                (progn (setf (aref *irq-ev-id* free) interrupt-id (aref *irq-ev-slot* free) e)
                                       (setq out-read-handle h)
                                       rc-ok)))))))))))

;; svcQueryIoMapping (0x55, UNVERIFIED Switch 1 T210 IRAM/MMIO aperture mapping)
(defsvc query-io-mapping
  (cond ((/= (logand physical-address +page-mask+) 0) rc-invalid-address)
        ((or (= size 0) (/= (logand size +page-mask+) 0)) rc-invalid-size)
        ((<= (wrap 64 (+ physical-address size)) physical-address) rc-invalid-memory-region)
        ((and (>= physical-address #x40000000) (<= (+ physical-address size) #x40040000))
         (setq out-address (+ +kern-region-base+ #x04000000 (- physical-address #x40000000))
               out-size size)
         rc-ok)
        ((and (>= physical-address #x50000000) (<= (+ physical-address size) #x80000000))
         (setq out-address (+ +kern-region-base+ #x08000000 (- physical-address #x50000000))
               out-size size)
         rc-ok)
        (t rc-not-found)))

;; svcReadWriteRegister (0x4E, UNVERIFIED shadow MMIO RMW)
(defsvc read-write-register
  (cond ((/= (logand address 3) 0) rc-invalid-address)
        (t
         (let ((found +rwreg-max+))
           (declare (type (unsigned-byte 32) found))
           (dotimes (i *rwreg-n*)
             (when (= (aref *rwreg-addr* i) address)
               (setq found i)
               (return)))
           (if (< found +rwreg-max+)
               (let* ((old (aref *rwreg-val* found))
                      (new (logior (logand old (wrap 32 (lognot mask))) (logand value mask))))
                 (declare (type (unsigned-byte 32) old new))
                 (setf (aref *rwreg-val* found) new)
                 (setq out-value old)
                 rc-ok)
               (if (>= *rwreg-n* +rwreg-max+)
                   rc-out-of-resource
                   (let ((idx *rwreg-n*))
                     (declare (type (unsigned-byte 32) idx))
                     (setf (aref *rwreg-addr* idx) address
                           (aref *rwreg-val* idx) (logand value mask)
                           *rwreg-n* (+ idx 1))
                     (setq out-value 0)
                     rc-ok)))))))

;; svcSleepSystem (0x4D) [UNVERIFIED]
(defsvc sleep-system
  nil)
