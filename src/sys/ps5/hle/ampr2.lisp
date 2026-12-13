;;;; ampr2.lisp - libSceAmpr's AMM command buffers (memory maps a submission makes), its
;;;; OnCompletion commands and the C library functions it exports.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts (names, arguments, checks, errors, record sizes, the usage statistics' values) are
;;;; [KYTYPS5] src/libs/libAmpr.cpp and src/kernel/memory.{h,cpp}, and [ANYPS5]
;;;; core/libs/prx/libSceAmpr/Export.cpp, core/libs/prx/libkernel/Apr/include/AprCommandBuffer.hpp
;;;; and core/libs/prx/libc/include/SonyCrt.hpp; no code of theirs is taken.
;;;;
;;;; AMM ("address memory manager") buffers are the command buffer objects of ampr.lisp (the same
;;;; header: write offset at 4, count at 8, size at #xC, address at #x10). A command is a record in
;;;; the guest buffer: a header (opcode u32, bytes u32), then its fields, the sizes [ANYPS5]'s
;;;; structures have (map #x28, unmap #x18, remap #x28, protect #x28; [KYTYPS5] gives a map #x20 and a
;;;; direct map #x30: the sources differ, *unverified*). The opcodes are ours. A submission
;;;; (sceAmprAmmSubmitCommandBuffer, the buffer's address and its bytes) walks the records and runs
;;;; them at once, so a wait for its completion returns at once.
;;;;
;;;; The console's AMM range is 512 GiB at #x80000000000 ([KYTYPS5] memory.h); the guest memory here
;;;; is 4 GiB, so the range is a window of +AMM-WINDOW+ bytes the kernel's allocator gives
;;;; (sceAmprAmmGetVirtualAddressRanges reports it; the multimap range is empty). A map in it is a
;;;; range of the kernel's table (sceKernelVirtualQuery sees it), the memory always there; an unmap
;;;; forgets the range, the bytes stay; a remap copies the bytes; a multimap is a range of its own,
;;;; not an alias (two addresses of one memory are not modelled); a protection change sets the
;;;; ranges' protection. A command outside the window is logged and skipped.

(in-package :os.orbis)

(defconstant +amm-window+ #x10000000)                  ; 256 MiB
(defparameter *amm-base* 0)
(defparameter *amm-submit* 0)

(defun amm-base ()
  "the window's address, taken at the first use (0 when the allocator has no room)"
  (when (= *amm-base* 0)
    (setq *amm-base* (kmem-alloc +amm-window+ #x200000))
    (say 2 "amm: window at " (hex *amm-base* 8)))
  *amm-base*)

(defun amm-range-ok (va size)
  "16 KiB pages, not empty, not wrapping"
  (declare (type u64 va size))
  (and (/= va 0) (/= size 0) (= (logand (logior va size) #x3FFF) 0) (> (wrap 64 (+ va size)) va)))
(defun amm-prot-ok (prot)
  (declare (type u64 prot))
  (= (logand prot #xFFFFFC0C) 0))

;;; ---- recording ---------------------------------------------------------------------------------

(defun amm-put (cb op size a b c)
  "a record of SIZE bytes, opcode OP, the u64s A B C after its header -> its address, or the error
   (EINVAL no object, EPERM no buffer, EBUSY full) with bit 63 set"
  (declare (type u64 cb op size a b c))
  (cond ((= cb 0) (logior (ash 1 63) #x80020016))
        ((= (mem-read 64 (+ cb #x10) :le) 0) (logior (ash 1 63) #x80020001))
        (t (let ((at (apr-record cb size)))
             (if (>= at #x80000000)
                 (logior (ash 1 63) at)
                 (let ((p (+ (mem-read 64 (+ cb #x10) :le) at)))
                   (mem-write 32 p op :le) (mem-write 32 (+ p 4) size :le)
                   (mem-write 64 (+ p 8) a :le) (mem-write 64 (+ p 16) b :le)
                   (when (> size #x18) (mem-write 64 (+ p 24) c :le))
                   p))))))
(defun amm-ret (p)
  (declare (type u64 p))
  (if (logbitp 63 p) (logand p #xFFFFFFFF) 0))

(defconstant +amm-map+ 1)
(defconstant +amm-map-direct+ 2)
(defconstant +amm-unmap+ 3)
(defconstant +amm-remap+ 4)
(defconstant +amm-multimap+ 5)
(defconstant +amm-protect+ 6)
(defconstant +amm-mtype+ 7)
(defconstant +amm-map-prt+ 8)
(defconstant +amm-unmap-prt+ 9)
(defconstant +amm-pa-prt+ 10)
(defconstant +amm-remap-prt+ 11)

(defun amm-map (cb op va off size type prot)
  "a map record: address, direct-memory offset, size, type s32, protection s32"
  (declare (type u64 cb op va off size type prot))
  (cond ((= cb 0) #x80020016)
        ((= (mem-read 64 (+ cb #x10) :le) 0) #x80020001)
        ((or (not (amm-range-ok va size)) (/= (logand off #x3FFF) 0) (not (amm-prot-ok (wrap 32 prot)))) #x80020016)
        (t (let ((p (amm-put cb op #x28 va off size)))
             (unless (logbitp 63 p)
               (mem-write 32 (+ p 32) type :le) (mem-write 32 (+ p 36) prot :le))
             (amm-ret p)))))
(defun amm-unmap (cb op va size)
  (declare (type u64 cb op va size))
  (cond ((= cb 0) #x80020016)
        ((= (mem-read 64 (+ cb #x10) :le) 0) #x80020001)
        ((not (amm-range-ok va size)) #x80020016)
        (t (amm-ret (amm-put cb op #x18 va size 0)))))
(defun amm-remap (cb op va src size prot)
  "a remap record: address, source, size, protection s32"
  (declare (type u64 cb op va src size prot))
  (cond ((= cb 0) #x80020016)
        ((= (mem-read 64 (+ cb #x10) :le) 0) #x80020001)
        ((or (not (amm-range-ok va size)) (not (amm-range-ok src size)) (not (amm-prot-ok (wrap 32 prot)))) #x80020016)
        (t (let ((p (amm-put cb op #x28 va src size)))
             (unless (logbitp 63 p) (mem-write 32 (+ p 32) prot :le))
             (amm-ret p)))))
(defun amm-protect (cb op va size type prot mask)
  "a protection record: address, size, type s32, protection s32, mask s32"
  (declare (type u64 cb op va size type prot mask))
  (cond ((= cb 0) #x80020016)
        ((= (mem-read 64 (+ cb #x10) :le) 0) #x80020001)
        ((or (not (amm-range-ok va size)) (not (amm-prot-ok (wrap 32 prot))) (not (amm-prot-ok (wrap 32 mask)))) #x80020016)
        (t (let ((p (amm-put cb op #x28 va size 0)))
             (unless (logbitp 63 p)
               (mem-write 32 (+ p 24) type :le) (mem-write 32 (+ p 28) prot :le) (mem-write 32 (+ p 32) mask :le))
             (amm-ret p)))))

(defhle "libSceAmpr" "sceAmprAmmCommandBufferConstructor" :ret :i32 :args ((cb :addr))
  (if (= cb 0)
      #x80020016
      (progn (dotimes (i 3) (mem-write 64 (+ cb (* 8 i)) 0 :le)) (apr-forget cb) 0)))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferDestructor" :ret :i32 :args ((cb :addr)) (when (/= cb 0) (apr-forget cb)) 0)
;; (cb va size type prot [gpu-mask-id])
(defhle "libSceAmpr" "sceAmprAmmCommandBufferMap" :ret :i32 :args ((cb :addr) (va :u64) (size :u64) (type :i32) (prot :i32)) (amm-map cb +amm-map+ va 0 size type prot))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferMapWithGpuMaskId" :ret :i32 :args ((cb :addr) (va :u64) (size :u64) (type :i32) (prot :i32) (gpu-mask-id :u8))
  (amm-map cb +amm-map+ va 0 size type prot))
;; (cb va direct-offset size type prot [gpu-mask-id])
(defhle "libSceAmpr" "sceAmprAmmCommandBufferMapDirect" :ret :i32 :args ((cb :addr) (va :u64) (off :u64) (size :u64) (type :i32) (prot :i32))
  (amm-map cb +amm-map-direct+ va off size type prot))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferMapDirectWithGpuMaskId" :ret :i32 :args ((cb :addr) (va :u64) (off :u64) (size :u64) (type :i32) (prot :i32) (gpu-mask-id :u8))
  (amm-map cb +amm-map-direct+ va off size type prot))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferUnmap" :ret :i32 :args ((cb :addr) (va :u64) (size :u64)) (amm-unmap cb +amm-unmap+ va size))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferUnmapToPrt" :ret :i32 :args ((cb :addr) (va :u64) (size :u64)) (amm-unmap cb +amm-unmap-prt+ va size))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferMapAsPrt" :ret :i32 :args ((cb :addr) (va :u64) (size :u64)) (amm-unmap cb +amm-map-prt+ va size))
;; (cb va size type prot): the type 11 to 20 ([KYTYPS5]), the protection's other bits than #x3F3 zero
(defhle "libSceAmpr" "sceAmprAmmCommandBufferAllocatePaForPrt" :ret :i32 :args ((cb :addr) (va :u64) (size :u64) (type :i32) (prot :i32))
  (if (or (< (wrap 32 type) 11) (> (wrap 32 type) 20) (/= (logand prot (lognot #x3F3) #xFFFFFFFF) 0))
      #x80020016
      (amm-protect cb +amm-pa-prt+ va size type prot 0)))
;; (cb va source size prot [gpu-mask-id])
(defhle "libSceAmpr" "sceAmprAmmCommandBufferRemap" :ret :i32 :args ((cb :addr) (va :u64) (src :u64) (size :u64) (prot :i32)) (amm-remap cb +amm-remap+ va src size prot))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferRemapWithGpuMaskId" :ret :i32 :args ((cb :addr) (va :u64) (src :u64) (size :u64) (prot :i32) (gpu-mask-id :u8))
  (amm-remap cb +amm-remap+ va src size prot))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferRemapIntoPrt" :ret :i32 :args ((cb :addr) (va :u64) (src :u64) (size :u64) (prot :i32) (opcode :u32))
  (amm-remap cb +amm-remap-prt+ va src size prot))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferMultiMap" :ret :i32 :args ((cb :addr) (va :u64) (alias :u64) (size :u64) (prot :i32))
  (amm-remap cb +amm-multimap+ va alias size prot))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferMultiMapWithGpuMaskId" :ret :i32 :args ((cb :addr) (va :u64) (alias :u64) (size :u64) (prot :i32) (gpu-mask-id :u8))
  (amm-remap cb +amm-multimap+ va alias size prot))
;; (cb va size prot mask [gpu-mask-id]); (cb va size type prot mask [gpu-mask-id])
(defhle "libSceAmpr" "sceAmprAmmCommandBufferModifyProtect" :ret :i32 :args ((cb :addr) (va :u64) (size :u64) (prot :i32) (mask :i32))
  (amm-protect cb +amm-protect+ va size 0 prot mask))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferModifyProtectWithGpuMaskId" :ret :i32 :args ((cb :addr) (va :u64) (size :u64) (prot :i32) (mask :i32) (gpu-mask-id :u8))
  (amm-protect cb +amm-protect+ va size 0 prot mask))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferModifyMtypeProtect" :ret :i32 :args ((cb :addr) (va :u64) (size :u64) (type :i32) (prot :i32) (mask :i32))
  (amm-protect cb +amm-mtype+ va size type prot mask))
(defhle "libSceAmpr" "sceAmprAmmCommandBufferModifyMtypeProtectWithGpuMaskId" :ret :i32 :args ((cb :addr) (va :u64) (size :u64) (type :i32) (prot :i32) (mask :i32) (gpu-mask-id :u8))
  (amm-protect cb +amm-mtype+ va size type prot mask))

;;; the measures: the record's size, or EINVAL for arguments a record would refuse
(defun amm-msize (ok size) (declare (type u64 size)) (if ok size #x80020016))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeMap" :ret :i64 :args ((va :u64) (size :u64) (type :i32) (prot :i32))
  (amm-msize (and (amm-range-ok va size) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeMapWithGpuMaskId" :ret :i64 :args ((va :u64) (size :u64) (type :i32) (prot :i32) (gpu-mask-id :u8))
  (amm-msize (and (amm-range-ok va size) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeMapDirect" :ret :i64 :args ((va :u64) (off :u64) (size :u64) (type :i32) (prot :i32))
  (amm-msize (and (amm-range-ok va size) (= (logand off #x3FFF) 0) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeMapDirectWithGpuMaskId" :ret :i64 :args ((va :u64) (off :u64) (size :u64) (type :i32) (prot :i32) (gpu-mask-id :u8))
  (amm-msize (and (amm-range-ok va size) (= (logand off #x3FFF) 0) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeUnmap" :ret :i64 :args ((va :u64) (size :u64)) (amm-msize (amm-range-ok va size) #x18))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeMapAsPrt" :ret :i64 :args ((va :u64) (size :u64)) (amm-msize (amm-range-ok va size) #x18))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeAllocatePaForPrt" :ret :i64 :args ((va :u64) (size :u64) (type :i32) (prot :i32))
  (amm-msize (and (amm-range-ok va size) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeRemap" :ret :i64 :args ((va :u64) (src :u64) (size :u64) (prot :i32))
  (amm-msize (and (amm-range-ok va size) (amm-range-ok src size) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeRemapWithGpuMaskId" :ret :i64 :args ((va :u64) (src :u64) (size :u64) (prot :i32) (gpu-mask-id :u8))
  (amm-msize (and (amm-range-ok va size) (amm-range-ok src size) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeMultiMap" :ret :i64 :args ((va :u64) (src :u64) (size :u64) (prot :i32))
  (amm-msize (and (amm-range-ok va size) (amm-range-ok src size) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeMultiMapWithGpuMaskId" :ret :i64 :args ((va :u64) (src :u64) (size :u64) (prot :i32) (gpu-mask-id :u8))
  (amm-msize (and (amm-range-ok va size) (amm-range-ok src size) (amm-prot-ok (wrap 32 prot))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeModifyProtect" :ret :i64 :args ((va :u64) (size :u64) (prot :i32) (mask :i32))
  (amm-msize (and (amm-range-ok va size) (amm-prot-ok (wrap 32 prot)) (amm-prot-ok (wrap 32 mask))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeModifyProtectWithGpuMaskId" :ret :i64 :args ((va :u64) (size :u64) (prot :i32) (mask :i32) (gpu-mask-id :u8))
  (amm-msize (and (amm-range-ok va size) (amm-prot-ok (wrap 32 prot)) (amm-prot-ok (wrap 32 mask))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeModifyMtypeProtect" :ret :i64 :args ((va :u64) (size :u64) (type :i32) (prot :i32) (mask :i32))
  (amm-msize (and (amm-range-ok va size) (amm-prot-ok (wrap 32 prot)) (amm-prot-ok (wrap 32 mask))) #x28))
(defhle "libSceAmpr" "sceAmprAmmMeasureAmmCommandSizeModifyMtypeProtectWithGpuMaskId" :ret :i64 :args ((va :u64) (size :u64) (type :i32) (prot :i32) (mask :i32) (gpu-mask-id :u8))
  (amm-msize (and (amm-range-ok va size) (amm-prot-ok (wrap 32 prot)) (amm-prot-ok (wrap 32 mask))) #x28))

;;; ---- running -------------------------------------------------------------------------------------

(defun amm-in (va size)
  "the range in the window"
  (declare (type u64 va size))
  (let ((b (amm-base)))
    (and (/= b 0) (>= va b) (<= (+ va size) (+ b +amm-window+)))))
(defun amm-forget (va size)
  "the kernel's ranges starting in VA..VA+SIZE forgotten"
  (declare (type u64 va size))
  (let ((i 0))
    (declare (type u32 i))
    (loop while (< i *vr-count*) do
      (if (and (>= (aref *vr-start* i) va) (< (aref *vr-start* i) (+ va size)))
          (let ((n (- *vr-count* 1)))
            (setf (aref *vr-start* i) (aref *vr-start* n) (aref *vr-end* i) (aref *vr-end* n)
                  (aref *vr-offset* i) (aref *vr-offset* n) (aref *vr-name* i) (aref *vr-name* n)
                  (aref *vr-prot* i) (aref *vr-prot* n) (aref *vr-kind* i) (aref *vr-kind* n))
            (setq *vr-count* n))
          (setq i (+ i 1)))))
  nil)
(defun amm-protect-ranges (va size prot)
  (declare (type u64 va size prot))
  (dotimes (i *vr-count*)
    (when (and (>= (aref *vr-start* i) va) (< (aref *vr-start* i) (+ va size)))
      (setf (aref *vr-prot* i) (wrap 32 prot))))
  nil)
(defun amm-copy (dst src size)
  (declare (type u64 dst src size))
  (dotimes (k (ash size -3)) (mem-write 64 (+ dst (* 8 k)) (mem-read 64 (+ src (* 8 k)) :le) :le))
  nil)

(defun amm-exec (p)
  "the record at P run"
  (declare (type u64 p))
  (let ((op (mem-read 32 p :le)) (a (mem-read 64 (+ p 8) :le)) (b (mem-read 64 (+ p 16) :le))
        (c (mem-read 64 (+ p 24) :le)))
    (declare (type u64 op a b c))
    (cond ((or (= op +amm-map+) (= op +amm-map-direct+))
           (if (amm-in a c)
               (progn (amm-forget a c)
                      (vrange-add a c b (mem-read 32 (+ p 36) :le) (if (= op +amm-map+) +vr-flexible+ +vr-direct+) 0))
               (say 1 "amm: a map at " (hex a 8) " outside the window, skipped")))
          ((or (= op +amm-unmap+) (= op +amm-unmap-prt+) (= op +amm-map-prt+))
           (if (amm-in a b) (amm-forget a b) (say 1 "amm: an unmap at " (hex a 8) " outside the window, skipped")))
          ((or (= op +amm-remap+) (= op +amm-remap-prt+))
           (if (and (amm-in a c) (amm-in b c))
               (progn (amm-copy a b c) (amm-forget b c) (amm-forget a c)
                      (vrange-add a c 0 (mem-read 32 (+ p 32) :le) +vr-direct+ 0))
               (say 1 "amm: a remap to " (hex a 8) " outside the window, skipped")))
          ((= op +amm-multimap+)
           (if (amm-in a c)
               (progn (say 1 "amm: a multimap at " (hex a 8) " of " (hex b 8) ": an alias is not modelled")
                      (amm-forget a c)
                      (vrange-add a c 0 (mem-read 32 (+ p 32) :le) +vr-direct+ 0))
               (say 1 "amm: a multimap at " (hex a 8) " outside the window, skipped")))
          ((or (= op +amm-protect+) (= op +amm-mtype+))
           (amm-protect-ranges a b (mem-read 32 (+ p 28) :le)))
          ((= op +amm-pa-prt+)
           (if (amm-in a b)
               (progn (amm-forget a b) (vrange-add a b 0 (mem-read 32 (+ p 28) :le) +vr-direct+ 0))
               (say 1 "amm: a PRT allocation at " (hex a 8) " outside the window, skipped")))
          (t (say 1 "amm: opcode " (udec op) " unknown, skipped")))
    nil))

(defun amm-submit (base bytes prio)
  "the records in BYTES bytes at BASE run -> the submission's id, or an error with bit 63 set"
  (declare (type u64 base bytes prio))
  (cond ((> (wrap 32 prio) 2) (logior (ash 1 63) #x80020016))
        ((= base 0) (logior (ash 1 63) #x80020001))
        (t (let ((at 0) (end (wrap 32 bytes)))
             (declare (type u64 at end))
             (loop while (< (+ at 8) end) do
               (let ((n (mem-read 32 (+ base at 4) :le)))
                 (if (or (< n 8) (> (+ at n) end))
                     (progn (say 1 "amm: a record of " (udec n) " bytes at " (udec at) ", the rest skipped")
                            (setq at end))
                     (progn (amm-exec (+ base at)) (setq at (+ at n))))))
             (setq *amm-submit* (wrap 32 (max 1 (+ *amm-submit* 1))))
             *amm-submit*))))
;; (base, bytes, priority 0..2)
(defhle "libSceAmpr" "sceAmprAmmSubmitCommandBuffer" :ret :i32 :args ((base :addr) (bytes :u32) (prio :u32))
  (let ((r (amm-submit base bytes prio))) (if (logbitp 63 r) (logand r #xFFFFFFFF) 0)))
;; (base, bytes, priority, *result {s32 result, u32 offset}, *id)
(defhle "libSceAmpr" "sceAmprAmmSubmitCommandBuffer2" :ret :i32 :args ((base :addr) (bytes :u32) (prio :u32) (result :addr) (out-id :addr))
  (let ((r (amm-submit base bytes prio)))
    (if (logbitp 63 r)
        (logand r #xFFFFFFFF)
        (progn (when (/= result 0) (mem-write 64 result 0 :le))
               (when (/= out-id 0) (mem-write 32 out-id r :le))
               0))))
;; (base, bytes, priority, *id): the id needed
(defhle "libSceAmpr" "sceAmprAmmSubmitCommandBuffer3" :ret :i32 :args ((base :addr) (bytes :u32) (prio :u32) (out-id :addr))
  (if (= out-id 0)
      #x80020016
      (let ((r (amm-submit base bytes prio)))
        (if (logbitp 63 r) (logand r #xFFFFFFFF) (progn (mem-write 32 out-id r :le) 0)))))
;; ESRCH for an id never given
(defhle "libSceAmpr" "sceAmprAmmWaitCommandBufferCompletion" :ret :i32 :args ((id :u32))
  (if (or (= (wrap 32 id) 0) (> (wrap 32 id) *amm-submit*)) #x80020003 0))
(defhle "libSceAmpr" "sceAmprAmmSetPageTablePoolOccupancyNotificationThreshold" :ret :i32 :args ((n :i32)) 0)

;; (*stats): its size u64 in, at most #x18; the page table pool's 512 entries, none taken, the
;; rings idle (flags 7)
(defhle "libSceAmpr" "sceAmprAmmGetUsageStatsData" :ret :i32 :args ((stats :addr))
  (let ((n (if (= stats 0) 0 (mem-read 64 stats :le))))
    (cond ((or (= stats 0) (> n #x18)) #x80020016)
          (t (dotimes (i n) (mem-write 8 (+ stats i) 0))
             (when (>= n 8) (mem-write 64 stats n :le))
             (when (>= n 10) (mem-write 16 (+ stats 8) 512 :le))
             (when (>= n 20) (mem-write 32 (+ stats 16) 7 :le))
             0))))
;; (*start *end *multimap-start *multimap-end): the window; no multimap range
(defhle "libSceAmpr" "sceAmprAmmGetVirtualAddressRanges" :ret :i32 :args ((s :addr) (e :addr) (ms :addr) (me :addr))
  (let* ((b (amm-base)) (end (if (= b 0) 0 (+ b +amm-window+))))
    (when (/= s 0) (mem-write 64 s b :le))
    (when (/= e 0) (mem-write 64 e end :le))
    (when (/= ms 0) (mem-write 64 ms end :le))
    (when (/= me 0) (mem-write 64 me end :le))
    0))
;; (search-start search-end size align usage *offset): 2 MiB blocks, usage 0 (direct) or 1 (auto)
(defhle "libSceAmpr" "sceAmprAmmGiveDirectMemory" :ret :i32 :args ((s :i64) (e :i64) (size :usize) (align :usize) (usage :i32) (out :addr))
  (if (or (= out 0) (= size 0) (/= (logand size #x1FFFFF) 0) (/= (logand align #x1FFFFF) 0) (> (wrap 32 usage) 1))
      #x80020016
      (direct-alloc size (if (= align 0) #x200000 align) 0 out)))

;;; ---- the OnCompletion commands: ampr.lisp's _04_00 ones -----------------------------------------

(defhle-as "libSceAmpr" "sceAmprCommandBufferWaitOnAddress" hle/sceamprcommandbufferwaitonaddress_04_00)
(defhle-as "libSceAmpr" "sceAmprMeasureCommandSizeWaitOnAddress" hle/sceamprmeasurecommandsizewaitonaddress_04_00)
(defhle-as "libSceAmpr" "sceAmprCommandBufferWriteKernelEventQueueOnCompletion"
           hle/sceamprcommandbufferwritekerneleventqueue_04_00)
(defhle-as "libSceAmpr" "sceAmprMeasureCommandSizeWriteKernelEventQueueOnCompletion"
           hle/sceamprmeasurecommandsizewritekerneleventqueue_04_00)
(defhle-as "libSceAmpr" "sceAmprCommandBufferWriteAddressFromTimeCounterOnCompletion"
           hle/sceamprcommandbufferwriteaddressfromtimecounter_04_00)
(defhle-as "libSceAmpr" "sceAmprCommandBufferWriteAddressFromCounterOnCompletion"
           hle/sceamprcommandbufferwriteaddressfromcounter_04_00)
(defhle-as "libSceAmpr" "sceAmprCommandBufferWriteAddressFromCounterPairOnCompletion"
           hle/sceamprcommandbufferwriteaddressfromcounterpair_04_00)
;; (cb, u64 *address, value): EPERM inside a map
(defhle "libSceAmpr" "sceAmprCommandBufferWriteAddressOnCompletion" :ret :i32 :args ((cb :addr) (addr :addr) (v :u64))
  (cond ((or (= addr 0) (/= (logand addr 7) 0)) #x80020016)
        ((and (/= cb 0) (/= (logand (mem-read 32 cb :le) +apr-type-map-active+) 0)) #x80020001)
        (t (apr-add cb (apr-write-size v) +ac-write+ addr v 0))))
;; (cb, counter, value u32): a set of the counter's 32 bits
(defhle "libSceAmpr" "sceAmprCommandBufferWriteCounterOnCompletion" :ret :i32 :args ((cb :addr) (index :u8) (v :u32))
  (let ((n (apr-counter-write-size (wrap 8 index) 1 (wrap 32 v) 0)))
    (cond ((or (= cb 0) (>= n #x80000000)) #x80020016)
          ((/= (logand (mem-read 32 cb :le) +apr-type-map-active+) 0) #x80020001)
          (t (apr-add cb n +ac-counter+ 0 (wrap 32 v) (wrap 8 index))))))
;; (cb, counter, reference u32, compare 0..3, flush): its 32 bits; not waited (ampr.lisp)
(defhle "libSceAmpr" "sceAmprCommandBufferWaitOnCounter" :ret :i32 :args ((cb :addr) (index :u8) (v :u32) (cmp :u8) (flush :u8))
  (let ((n (apr-counter-wait-size 1 (wrap 32 v) (wrap 8 cmp) 0 0 (wrap 8 flush))))
    (if (or (= cb 0) (>= (wrap 8 index) 128) (> (wrap 8 cmp) 3) (>= n #x80000000))
        #x80020016
        (apr-add cb n +ac-wait+ 0 (wrap 32 v) (wrap 8 index)))))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWaitOnCounter" :ret :u64 :args ((index :u64) (v :u64) (cmp :u64) (flush :u64))
  (if (or (>= (wrap 8 index) 128) (> (wrap 8 cmp) 3))
      #x80020016
      (apr-counter-wait-size 1 (wrap 32 v) (wrap 8 cmp) 0 0 (wrap 8 flush))))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteAddressOnCompletion" :ret :u64 :args ((addr :u64) (v :u64)) (apr-write-size v))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteCounterOnCompletion" :ret :u64 :args ((index :u64) (v :u64))
  (apr-counter-write-size (wrap 8 index) 1 (wrap 32 v) 0))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteAddressFromTimeCounterOnCompletion" :ret :u64 :args ((addr :addr))
  (if (or (= addr 0) (/= (logand addr 7) 0)) #x80020016 #x20))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteAddressFromCounterOnCompletion" :ret :u64 :args ((addr :addr) (index :u8))
  (if (or (= addr 0) (/= (logand addr 7) 0)) #x80020016 #x20))
;; a pair: an even counter ([ANYPS5])
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteAddressFromCounterPairOnCompletion" :ret :u64 :args ((addr :addr) (index :u8))
  (if (or (= addr 0) (/= (logand addr 7) 0) (logbitp 0 index)) #x80020016 #x20))

;;; ---- the C library's functions the library exports ----------------------------------------------
;;; libSceAmpr exports libc's functions under libc's own NIDs ([ANYPS5] Export.cpp: localeconv,
;;; __udivti3, _Sinh, strtok_s, ctime_s, wcscpy_s, set_constraint_handler_s, _Fltrounds,
;;; ignore_handler_s, wcstombs_s, mbstowcs, asctime_s, __fpclassifyd). A NID is one function here
;;; (hle-resolve matches the NID alone), so libc's forms (orbis/hle/libcs.lisp, math.lisp) serve the
;;; imports of both libraries: one handler, one lconv object.

;;; no source has these two (the C++ library's time_get): logged
(defhle-todo "libSceAmpr" "#Bu6ZdQrSG2o" "#wvFdEwBfpQI")
