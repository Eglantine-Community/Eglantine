;;;; xmemid.lisp - XMem's physical allocations by id: XMemAllocatePhysical, XMemMapVirtual and their statistics (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The second physical-memory interface of XMem. XMemAllocatePhysicalPages (xmem.lisp) gives page numbers
;;;; the program maps itself; this one gives an id for one run of physical memory, and XMemMapVirtual maps a
;;;; range of that run at an address of the console's range, which XMemUnmapVirtual takes back. Facts from
;;;; [BLACKWALL2] (xgameruntime_abi.h and xgameruntime_shim.cpp's XMem calls): a size of 0, a null out
;;;; pointer, an id of 0 or an id that is not live give E_INVALIDARG; a page size of 4 KiB, 64 KiB, 2 MiB or
;;;; 4 MiB is kept, any other means 64 KiB; the statistics are four 64-bit words each; the title's memory is
;;;; 13.5 GiB. The id's value (here the slot + 1) and what a range of pages that is not a whole number of
;;;; 64 KiB granules does are not in the source: here the run is whole granules, and an offset or a size that
;;;; is not a multiple of 64 KiB is E_INVALIDARG *(not stated by [BLACKWALL2])*.
;;;;
;;;; The run is taken from the physical store (the same 64 KiB pages as XMemAllocatePhysicalPages), the
;;;; mapping is granules of the virtual range aliased onto them (vg-map), so a store the title writes
;;;; through one address reads back through the other.

(in-package :os.xbox)

(defconstant +pa-max+ 256)
(defconstant +pm-max+ 256)
(defconstant +title-memory+ #x360000000)      ; 13.5 GiB, [BLACKWALL2]

(declaim (type (simple-array u32 (256)) *pa-first* *pa-pages* *pa-size* *pm-pages* *pm-id* *pm-page*)
         (type (simple-array u64 (256)) *pm-va*))
(defparameter *pa-first* (make-array 256 :element-type 'u32 :initial-element 0))   ; the run's first page
(defparameter *pa-pages* (make-array 256 :element-type 'u32 :initial-element 0))   ; its pages (64 KiB each), 0: free
(defparameter *pa-size* (make-array 256 :element-type 'u32 :initial-element 0))    ; the page size asked
(defparameter *pm-pages* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *pm-id* (make-array 256 :element-type 'u32 :initial-element 0))      ; the run's slot + 1, 0: free
(defparameter *pm-page* (make-array 256 :element-type 'u32 :initial-element 0))    ; the store's page mapped first
(defparameter *pm-va* (make-array 256 :element-type 'u64 :initial-element 0))

(defun xmemid-reset ()
  (dotimes (i +pa-max+) (setf (aref *pa-first* i) 0 (aref *pa-pages* i) 0 (aref *pa-size* i) 0))
  (dotimes (i +pm-max+) (setf (aref *pm-pages* i) 0 (aref *pm-id* i) 0 (aref *pm-va* i) 0 (aref *pm-page* i) 0))
  nil)

(defun vg-map-page (g page)
  "the store's page PAGE (an index, whatever allocation it is in) mapped at granule G (reserved, or mapped); the
   granule keeps no page number (vg-pfn 0): this file's tables say what is mapped"
  (declare (type u32 g page))
  (vg-unmap g)
  (host-fmem-alias (+ +virt-base+ (ash g 16)) (page-addr page) +granule+)
  (setf (aref *vg-state* g) +vg-mapped+ (aref *vg-pfn* g) 0 (aref *vg-protect* g) +page-readwrite+)
  nil)

(defun xmemid-loaded ()
  "after a state load: every mapping's aliases made again"
  (dotimes (m +pm-max+)
    (when (/= (aref *pm-id* m) 0)
      (dotimes (k (aref *pm-pages* m))
        (host-fmem-alias (wrap 32 (+ (aref *pm-va* m) (* k +granule+))) (page-addr (+ (aref *pm-page* m) k)) +granule+))))
  nil)

(defun pa-live (id)
  "the slot of the live physical allocation ID, -1 when it is not"
  (declare (type u64 id))
  (if (and (>= id 1) (<= id +pa-max+) (/= (aref *pa-pages* (- id 1)) 0)) (- id 1) -1))

(defun pa-mapped (slot)
  "how many mappings the physical allocation SLOT has"
  (declare (type u32 slot))
  (let ((n 0))
    (declare (type u32 n))
    (dotimes (m +pm-max+) (when (= (aref *pm-id* m) (+ slot 1)) (setq n (+ n 1))))
    n))

(defun xmem-page-enum (size)
  "the page size XMemAllocatePhysical keeps for SIZE: 4 KiB, 64 KiB, 2 MiB or 4 MiB, else 64 KiB"
  (declare (type u64 size))
  (cond ((= size #x1000) #x1000) ((= size #x10000) #x10000) ((= size #x200000) #x200000)
        ((= size #x400000) #x400000) (t #x10000)))

(defxhle "xgameruntime.dll" "XMemAllocatePhysical"
  (if (or (= dw-size 0) (= p-out-phys-id 0))
      +e-invalidarg+
      (let ((slot -1) (n (ash (+ dw-size #xFFFF) -16)))
        (declare (type (signed-byte 32) slot) (type u64 n))
        (dotimes (i +pa-max+) (when (and (< slot 0) (= (aref *pa-pages* i) 0)) (setq slot i)))
        (if (or (< slot 0) (> n +phys-pages+))
            +e-fail+
            (let ((a (arena-alloc *phys-arena* (wrap 32 (* n +granule+)) +granule+)))
              (if (= a 0)
                  (progn (say 1 "xmem: XMemAllocatePhysical of " (hex dw-size 1) " bytes: no room") +e-fail+)
                  (progn
                    (guest-zero a (wrap 32 (* n +granule+)))
                    (setf (aref *pa-first* slot) (wrap 32 (ash (- a +phys-base+) -16)) (aref *pa-pages* slot) (wrap 32 n)
                          (aref *pa-size* slot) (wrap 32 (xmem-page-enum ull-page-size)))
                    (mem-write 64 p-out-phys-id (+ slot 1) :le)
                    0)))))))

(defxhle "xgameruntime.dll" "XMemFreePhysical"
  (let ((slot (pa-live ull-phys-id)))
    (cond ((< slot 0) +e-invalidarg+)
          ((> (pa-mapped (wrap 32 slot)) 0)
           (say 1 "xmem: XMemFreePhysical of an allocation still mapped: refused")
           +e-invalidarg+)
          (t (arena-free *phys-arena* (wrap 32 (page-addr (aref *pa-first* slot))))
             (setf (aref *pa-pages* slot) 0 (aref *pa-first* slot) 0 (aref *pa-size* slot) 0)
             0))))

(defxhle "xgameruntime.dll" "XMemMapVirtual"
  (let ((slot (pa-live ull-phys-id)))
    (cond ((or (= pp-out-virtual 0) (= ull-phys-id 0) (= dw-size 0) (< slot 0)
               (/= (logand ull-phys-offset #xFFFF) 0) (/= (logand dw-size #xFFFF) 0)
               (> (+ ull-phys-offset dw-size) (* (aref *pa-pages* slot) +granule+)))
           +e-invalidarg+)
          (t
           (let ((m -1) (n (ash dw-size -16)))
             (declare (type (signed-byte 32) m) (type u64 n))
             (dotimes (i +pm-max+) (when (and (< m 0) (= (aref *pm-id* i) 0)) (setq m i)))
             (if (< m 0)
                 +e-fail+
                 (let ((a (arena-alloc *virt-arena* (wrap 32 dw-size) +granule+)))
                   (if (= a 0)
                       (progn (say 1 "xmem: XMemMapVirtual of " (hex dw-size 1) " bytes: no room in the range") +e-fail+)
                       (let ((g0 (vg-of a)) (p0 (+ (aref *pa-first* slot) (ash ull-phys-offset -16))))
                         (declare (type u32 g0) (type u64 p0))
                         (setf (aref *vg-aprot* g0) +page-readwrite+)
                         (dotimes (k n)
                           (setf (aref *vg-state* (+ g0 k)) +vg-reserved+ (aref *vg-protect* (+ g0 k)) 0)
                           (vg-map-page (wrap 32 (+ g0 k)) (wrap 32 (+ p0 k))))
                         (setf (aref *pm-id* m) (+ slot 1) (aref *pm-pages* m) (wrap 32 n) (aref *pm-va* m) a
                               (aref *pm-page* m) (wrap 32 p0))
                         (mem-write 64 pp-out-virtual a :le)
                         0)))))))))

(defxhle "xgameruntime.dll" "XMemUnmapVirtual"
  (let ((m -1))
    (declare (type (signed-byte 32) m))
    (dotimes (i +pm-max+) (when (and (< m 0) (/= (aref *pm-id* i) 0) (= (aref *pm-va* i) lp-address)) (setq m i)))
    (if (< m 0)
        +e-invalidarg+
        (progn (virtual-free lp-address 0 +mem-release+)
               (setf (aref *pm-id* m) 0 (aref *pm-pages* m) 0 (aref *pm-va* m) 0 (aref *pm-page* m) 0)
               0))))

(defun xmem-physical-bytes ()
  (let ((b 0))
    (declare (type u64 b))
    (dotimes (i +pa-max+) (setq b (+ b (* (aref *pa-pages* i) +granule+))))
    b))

(defun xmem-mapped-bytes ()
  (let ((b 0))
    (declare (type u64 b))
    (dotimes (m +pm-max+) (when (/= (aref *pm-id* m) 0) (setq b (+ b (* (aref *pm-pages* m) +granule+)))))
    b))

(defxhle "xgameruntime.dll" "XMemGetPhysicalMemoryStats"
  (if (= p-out-stats 0)
      +e-pointer+
      (let ((live 0) (maps 0))
        (declare (type u32 live maps))
        (dotimes (i +pa-max+) (when (/= (aref *pa-pages* i) 0) (setq live (+ live 1))))
        (dotimes (m +pm-max+) (when (/= (aref *pm-id* m) 0) (setq maps (+ maps 1))))
        (mem-write 64 p-out-stats (xmem-physical-bytes) :le)
        (mem-write 64 (+ p-out-stats 8) live :le)
        (mem-write 64 (+ p-out-stats 16) (xmem-mapped-bytes) :le)
        (mem-write 64 (+ p-out-stats 24) maps :le)
        0)))

(defxhle "xgameruntime.dll" "XMemGetTitleMemoryInfo"
  (if (= p-out-info 0)
      +e-pointer+
      (let ((phys (xmem-physical-bytes)))
        (declare (type u64 phys))
        (mem-write 64 p-out-info +title-memory+ :le)
        (mem-write 64 (+ p-out-info 8) phys :le)
        (mem-write 64 (+ p-out-info 16) (xmem-mapped-bytes) :le)
        (mem-write 64 (+ p-out-info 24) (if (> phys +title-memory+) 0 (- +title-memory+ phys)) :le)
        0)))
