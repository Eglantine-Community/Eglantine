;;;; xmem.lisp - XMem: the title's allocator, virtual memory, physical pages (xgameruntime.dll, xmem.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL] (xgameruntime_abi.h's XMem.h: the prototypes and
;;;; the structures XMEM_MEMORY_BASIC_INFORMATION and
;;;; XMEM_WORKING_SET_STATISTICS; docs/XMEM_MAPPING.md; the behaviour as its
;;;; xgameruntime shim gives it):
;;;; - XMemAllocDefault(size, attributes): zeroed memory, a size of 0 taken as
;;;;   16; XMemFreeDefault(address, attributes) gives it back. XMemAlloc and
;;;;   XMemFree call the title's hooks when it set them, else the defaults.
;;;;   XMemSetAllocationHooks(alloc, free): both or neither, else
;;;;   E_INVALIDARG (80070057h); XMemGetAllocationHooks(&alloc, &free):
;;;;   E_POINTER (80004003h) for a null pointer; the hooks, else the defaults.
;;;; - XMemVirtualAlloc(address, size, type, xmem-flags, protect) is
;;;;   VirtualAlloc with the XMem flags before the protection. In TYPE,
;;;;   20400000h set whole selects 64 KiB pages, 20000000h (MEM_LARGE_PAGES)
;;;;   2 MiB pages, 10000000h (MEM_GRAPHICS) GPU-visible memory; those bits
;;;;   are not the allocation's; no type left is MEM_RESERVE|MEM_COMMIT, a
;;;;   commit with no address reserves too; no protection is
;;;;   PAGE_READWRITE. XMemVirtualFree(address, size, type): false for a
;;;;   null address, a type of 0 is MEM_RELEASE.
;;;; - XMemGetPageSize(flags): 4 MiB for 40000000h, 64 KiB for 20000000h,
;;;;   else 4 KiB.
;;;; - The physical pages are 64 KiB. A page's number (PFN) counts 4 KiB
;;;;   frames: the pages are multiples of 16 from 16, 0 is no page.
;;;;   XMemAllocatePhysicalPages(flags, &count, pages): 0 for a null
;;;;   pointer, 1 (with nothing done) for a count of 0, else the pages'
;;;;   numbers in PAGES and 1. XMemFreePhysicalPages(count, pages): 0 for a
;;;;   null array, else 1. XMemMapPhysicalPages(address, count, pages): NULL
;;;;   for a null address; a null array unmaps; a count of 0 does nothing;
;;;;   an unknown page is NULL; else ADDRESS. XMemMapPhysicalPagesScatter
;;;;   (addresses, count, pages): each page at its own address, a page 0
;;;;   unmapping it; 0 for a null array or address, else 1.
;;;;   XMemUnmapPhysicalPages(address, count): 0 for a null address.
;;;; - XMemVirtualQuery(process, address, info): 0 for a null INFO; the
;;;;   region (MEMORY_BASIC_INFORMATION's 48 bytes, then XMemFlags at 30h: 3
;;;;   for committed memory, 0 else; TagCode at 38h, Tag at 3Ch: 0) -> 1.
;;;; - XMemGetWorkingSetStatistics(which, stats): 0 for a null pointer; the
;;;;   structure (80 bytes) zeroed, TitleLimit (0) 10 GiB of GPU-optimal
;;;;   memory and 3.5 GiB of standard memory less what was transferred,
;;;;   TitleUsed (8) the physical pages' bytes and the other memory in use,
;;;;   PhysicalPages (24h, u32) their count, GpuOptimalLimit (28h) 10 GiB -> 1.
;;;; - XMemTransferMemory(kind, size): a size of 0 is 1; only kind 0 (title
;;;;   to system), the size in 2 MiB steps, at most 3.5 GiB in all -> 1, else 0.
;;;;   XMemIsToolsMemAvailable(): 0 (a retail console).
;;;; Windows's constants ([WIN32MEM] *(unverified: from memory)*):
;;;; MEM_COMMIT 1000h, MEM_RESERVE 2000h, MEM_DECOMMIT 4000h, MEM_RELEASE
;;;; 8000h, MEM_FREE 10000h, MEM_PRIVATE 20000h; PAGE_NOACCESS 1,
;;;; PAGE_READWRITE 4.
;;;;
;;;; Here (layout.lisp):
;;;; - The default allocator's heap is an arena of 4 KiB granules
;;;;   (src/lib/arena.lisp). A block has a 16-byte header (its class, its
;;;;   size). One of at most 2032 bytes is of a class of 32 to 2048 bytes
;;;;   with its header, cut from the arena's pages and kept on its class's
;;;;   free list when freed; a larger one is an allocation of the arena of
;;;;   its own, given back when freed. The attributes' alignment and memory
;;;;   type are not read: their layout is in no reference we may read (the
;;;;   GDK's XMem.h is under NDA), so a block is 16-byte aligned.
;;;; - XMemVirtualAlloc's range is an arena of 64 KiB granules; a
;;;;   reservation is one allocation of it, each granule reserved, committed
;;;;   or a physical page's mapping. A commit or a decommit is of whole
;;;;   granules (a 4 KiB page's state is its granule's). Memory a commit
;;;;   makes is zeroed.
;;;; - The physical pages are an arena of 64 KiB granules, the store, zeroed
;;;;   when allocated. A page is mapped as an alias of its store page (the
;;;;   core's HOST-FMEM-ALIAS, src/core/mem.lisp: a write at either shows at
;;;;   both), into a reserved granule; a page may be mapped at several
;;;;   addresses. Nothing is copied on a map or an unmap; an unmapped
;;;;   granule is reserved again, its bytes zero. A mapped page is not freed
;;;;   (said, and the call gives 0). The store is one shared range of the
;;;;   host's (HOST-FMEM-SHARE) from the boot; a state load makes the aliases
;;;;   again from the granules' table (HLE-LOADED).
;;;;
;;;; A hook is guest code: it is called with GUEST-CALL (src/sys/x64), as
;;;; the console's xgameruntime calls it.

(in-package :os.xbox)

(defconstant +e-invalidarg+ #x80070057)
(defconstant +e-pointer+ #x80004003)

(defconstant +mem-commit+ #x1000)
(defconstant +mem-reserve+ #x2000)
(defconstant +mem-decommit+ #x4000)
(defconstant +mem-release+ #x8000)
(defconstant +mem-free+ #x10000)
(defconstant +mem-private+ #x20000)
(defconstant +page-noaccess+ 1)
(defconstant +page-readwrite+ 4)

(defconstant +granule+ #x10000)
(defconstant +virt-granules+ (ash (- +virt-end+ +virt-base+) -16))
(defconstant +phys-pages+ (ash (- +phys-end+ +phys-base+) -16))
(defconstant +xmem-gpu-optimal+ +xbox-gpu-optimal+)
(defconstant +xmem-standard+ +xbox-standard+)

;; a virtual granule's state
(defconstant +vg-free+ 0)
(defconstant +vg-reserved+ 1)
(defconstant +vg-committed+ 2)
(defconstant +vg-mapped+ 3)

(declaim (type arena *heap-arena* *virt-arena* *phys-arena*)
         (type (simple-array u64 (8)) *heap-classes*)
         (type (simple-array u8 (28672)) *vg-state*)
         (type (simple-array u32 (28672)) *vg-protect* *vg-aprot* *vg-pfn*)
         (type (simple-array u16 (12288)) *pp-maps*)
         (type u64 *mem-alloc-hook* *mem-free-hook* *xmem-transferred*) (type u32 *heap-full-said*))
(defparameter *heap-arena* (make-arena :base +heap-base+ :shift 12 :count (ash (- +heap-end+ +heap-base+) -12)))
(defparameter *virt-arena* (make-arena :base +virt-base+ :shift 16 :count +virt-granules+))
(defparameter *phys-arena* (make-arena :base +phys-base+ :shift 16 :count +phys-pages+))
(defparameter *heap-classes* (make-array 8 :element-type 'u64 :initial-element 0))  ; class C's free list, C 1-7
(defparameter *vg-state* (make-array 28672 :element-type 'u8 :initial-element 0))
(defparameter *vg-protect* (make-array 28672 :element-type 'u32 :initial-element 0))
(defparameter *vg-aprot* (make-array 28672 :element-type 'u32 :initial-element 0))   ; at a reservation's start
(defparameter *vg-pfn* (make-array 28672 :element-type 'u32 :initial-element 0))
(defparameter *pp-maps* (make-array 12288 :element-type 'u16 :initial-element 0))   ; a page's mappings
(defparameter *mem-alloc-hook* 0)
(defparameter *mem-free-hook* 0)
(defparameter *xmem-transferred* 0)
(defparameter *heap-full-said* 0)

(defun xmem-reset ()
  (arena-reset *heap-arena*)
  (arena-reset *virt-arena*)
  (arena-reset *phys-arena*)
  (dotimes (i 8) (setf (aref *heap-classes* i) 0))
  (dotimes (i +virt-granules+)
    (setf (aref *vg-state* i) 0 (aref *vg-protect* i) 0 (aref *vg-aprot* i) 0 (aref *vg-pfn* i) 0))
  (dotimes (i +phys-pages+) (setf (aref *pp-maps* i) 0))
  (setq *mem-alloc-hook* 0 *mem-free-hook* 0 *xmem-transferred* 0 *heap-full-said* 0)
  (host-fmem-share +phys-base+ (- +phys-end+ +phys-base+))
  nil)

;;; ---- the default allocator's heap ----------------------------------------------------------

(defun heap-full (size)
  (declare (type u64 size))
  (when (= *heap-full-said* 0)
    (setq *heap-full-said* 1)
    (say 0 "xmem: the heap (" (hex (- +heap-end+ +heap-base+) 1) " bytes) has no room for " (udec size)
         " bytes: NULL"))
  0)

(defun heap-class (size)
  "the class (1: 32 bytes ... 7: 2048) of a block of SIZE bytes and its header, 0 for a larger one"
  (declare (type u64 size))
  (let ((c 1) (r 0))
    (declare (type u32 c r))
    (loop while (and (= r 0) (<= c 7))
          do (if (<= (+ size 16) (ash 16 c)) (setq r c) (setq c (+ c 1))))
    r))

(defun heap-alloc (size)
  "a zeroed block of SIZE bytes (0: 16) from the heap -> its address, 0 when the heap is full"
  (declare (type u64 size))
  (let* ((n (if (= size 0) 16 size)) (c (heap-class n)))
    (declare (type u64 n) (type u32 c))
    (cond ((> n #x10000000) (heap-full n))
          ((= c 0)
           (let ((b (arena-alloc *heap-arena* (wrap 32 (+ n 16)) 4096)))
             (if (= b 0)
                 (heap-full n)
                 (progn (mem-write 64 b 0 :le) (mem-write 64 (+ b 8) n :le)
                        (guest-zero (wrap 32 (+ b 16)) (wrap 32 n))
                        (+ b 16)))))
          (t
           ;; a page of the class's blocks when its list is empty
           (when (= (aref *heap-classes* c) 0)
             (let ((p (arena-alloc *heap-arena* 4096 4096)) (bs (ash 16 c)))
               (declare (type u32 p bs))
               (unless (= p 0)
                 (dotimes (k (floor 4096 bs))
                   (let ((b (+ p (* (- (floor 4096 bs) 1 k) bs))))
                     (mem-write 64 b c :le)
                     (mem-write 64 (+ b 16) (aref *heap-classes* c) :le)
                     (setf (aref *heap-classes* c) b))))))
           (let ((b (aref *heap-classes* c)))
             (if (= b 0)
                 (heap-full n)
                 (progn (setf (aref *heap-classes* c) (mem-read 64 (+ b 16) :le))
                        (mem-write 64 (+ b 8) n :le)
                        (guest-zero (wrap 32 (+ b 16)) (wrap 32 (- (ash 16 c) 16)))
                        (+ b 16))))))))

(defun heap-free (a)
  "give back the block at A (0, or an address that is not a block's: nothing)"
  (declare (type u64 a))
  (when (and (>= a (+ +heap-base+ 16)) (< a +heap-end+) (= (logand a 15) 0))
    (let* ((b (- a 16)) (c (mem-read 64 b :le)))
      (cond ((and (= c 0) (arena-owns *heap-arena* (wrap 32 b))) (arena-free *heap-arena* (wrap 32 b)))
            ((and (>= c 1) (<= c 7) (arena-holds *heap-arena* (wrap 32 b)))
             (mem-write 64 a (aref *heap-classes* c) :le)
             (setf (aref *heap-classes* c) b))
            (t (say 1 "xmem: a free of " (hex a 8) ", not a block of the heap")))))
  nil)

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemAllocDefault"
  (heap-alloc dw-size))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemFreeDefault"
  (heap-free lp-address))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemAlloc"
  (if (= *mem-alloc-hook* 0)
      (heap-alloc dw-size)
      (guest-call *mem-alloc-hook* dw-size dw-attributes 0 0)))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemFree"
  (if (= *mem-free-hook* 0)
      (heap-free lp-address)
      (guest-call *mem-free-hook* lp-address dw-attributes 0 0))
  0)

(defxhle "xgameruntime.dll" "XMemSetAllocationHooks"
  (if (/= (if (= alloc-func 0) 0 1) (if (= free-func 0) 0 1))
      +e-invalidarg+
      (progn (setq *mem-alloc-hook* alloc-func *mem-free-hook* free-func) 0)))

(defmacro hle-thunk-of (dll name)
  "the thunk address of the HLE function NAME of DLL, as an import of it binds"
  `(+ +thunk-base+ (* 16 (hle-resolve ,(import-key-of dll name)))))

(defxhle "xgameruntime.dll" "XMemGetAllocationHooks"
  (if (or (= alloc-func 0) (= free-func 0))
      +e-pointer+
      (progn
        (mem-write 64 alloc-func (if (= *mem-alloc-hook* 0) (hle-thunk-of "xgameruntime.dll" "XMemAllocDefault") *mem-alloc-hook*) :le)
        (mem-write 64 free-func (if (= *mem-free-hook* 0) (hle-thunk-of "xgameruntime.dll" "XMemFreeDefault") *mem-free-hook*) :le)
        0)))

;;; ---- the physical pages --------------------------------------------------------------------

(defun pfn-page (pfn)
  "the store's page index of the page numbered PFN, -1 when it is not an allocated page"
  (declare (type u64 pfn))
  (if (or (< pfn 16) (/= (logand pfn 15) 0) (>= (- (ash pfn -4) 1) +phys-pages+)
          (not (arena-owns *phys-arena* (wrap 32 (+ +phys-base+ (ash (- (ash pfn -4) 1) 16))))))
      -1
      (- (ash pfn -4) 1)))

(defun page-addr (page) (declare (type u32 page)) (+ +phys-base+ (ash page 16)))

(defun vg-of (addr) (declare (type u64 addr)) (wrap 32 (ash (- addr +virt-base+) -16)))

(defun virt-p (addr) (declare (type u64 addr)) (and (>= addr +virt-base+) (< addr +virt-end+)))

(defun vg-unmap (g)
  "granule G's physical page unmapped: G reserved again, its own bytes zero"
  (declare (type u32 g))
  (when (= (aref *vg-state* g) +vg-mapped+)
    (host-fmem-unalias (+ +virt-base+ (ash g 16)) +granule+)
    (let ((p (pfn-page (aref *vg-pfn* g))))
      (when (and (>= p 0) (> (aref *pp-maps* p) 0)) (setf (aref *pp-maps* p) (- (aref *pp-maps* p) 1))))
    (setf (aref *vg-state* g) +vg-reserved+ (aref *vg-pfn* g) 0))
  nil)

(defun vg-map (g pfn)
  "the page PFN (allocated) mapped at granule G (reserved, or mapped: unmapped first)"
  (declare (type u32 g) (type u64 pfn))
  (vg-unmap g)
  (let ((p (pfn-page pfn)))
    (host-fmem-alias (+ +virt-base+ (ash g 16)) (page-addr p) +granule+)
    (setf (aref *pp-maps* p) (+ (aref *pp-maps* p) 1))
    (setf (aref *vg-state* g) +vg-mapped+ (aref *vg-pfn* g) (wrap 32 pfn) (aref *vg-protect* g) +page-readwrite+))
  nil)

(defun vg-mappable-p (addr)
  "ADDR is a granule's start, reserved or mapped, where a physical page may be mapped"
  (declare (type u64 addr))
  (and (virt-p addr) (= (logand addr #xFFFF) 0)
       (let ((s (aref *vg-state* (vg-of addr)))) (or (= s +vg-reserved+) (= s +vg-mapped+)))))

(defun xmem-loaded ()
  "after a state load: the store shared again and every mapped granule's alias made again"
  (host-fmem-share +phys-base+ (- +phys-end+ +phys-base+))
  (dotimes (g +virt-granules+)
    (when (and (= (aref *vg-state* g) +vg-mapped+) (>= (pfn-page (aref *vg-pfn* g)) 0))
      (host-fmem-alias (+ +virt-base+ (ash g 16)) (page-addr (pfn-page (aref *vg-pfn* g))) +granule+)))
  nil)

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemAllocatePhysicalPages"
  (if (or (= p-number-of-pages 0) (= p-page-array 0))
      0
      (let ((n (mem-read 64 p-number-of-pages :le)) (got 0) (ok 1))
        (declare (type u64 n got) (type u8 ok))
        (loop while (and (= ok 1) (< got n))
              do (let ((a (arena-alloc *phys-arena* +granule+ +granule+)))
                   (if (= a 0)
                       (setq ok 0)
                       (progn (guest-zero a +granule+)
                              (mem-write 64 (+ p-page-array (* 8 got)) (* 16 (+ 1 (ash (- a +phys-base+) -16))) :le)
                              (setq got (+ got 1))))))
        (when (= ok 0)
          (say 1 "xmem: no room for " (udec n) " physical pages (" (udec +phys-pages+) " in all)")
          (dotimes (k got)
            (arena-free *phys-arena* (wrap 32 (page-addr (wrap 32 (pfn-page (mem-read 64 (+ p-page-array (* 8 k)) :le))))))))
        ok)))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemFreePhysicalPages"
  (if (= p-page-array 0)
      0
      (let ((ok 1))
        (declare (type u8 ok))
        (dotimes (k number-of-pages)
          (let ((p (pfn-page (mem-read 64 (+ p-page-array (* 8 k)) :le))))
            (when (and (>= p 0) (> (aref *pp-maps* p) 0)) (setq ok 0))))
        (if (= ok 0)
            (progn (say 1 "xmem: XMemFreePhysicalPages of a page still mapped: refused") 0)
            (progn
              (dotimes (k number-of-pages)
                (let ((p (pfn-page (mem-read 64 (+ p-page-array (* 8 k)) :le))))
                  (when (>= p 0) (arena-free *phys-arena* (wrap 32 (page-addr (wrap 32 p)))))))
              1)))))

(defun map-pages (addr n array)
  "N pages of ARRAY mapped from ADDR on, or ARRAY 0: N granules unmapped -> ADDR, 0 when refused"
  (declare (type u64 addr n array))
  (cond ((= addr 0) 0)
        ((= array 0)
         (dotimes (k n)
           (let ((a (+ addr (* k +granule+))))
             (when (virt-p a) (vg-unmap (vg-of a)))))
         addr)
        (t
         (let ((ok 1))
           (declare (type u8 ok))
           (dotimes (k n)
             (unless (and (vg-mappable-p (+ addr (* k +granule+)))
                          (>= (pfn-page (mem-read 64 (+ array (* 8 k)) :le)) 0))
               (setq ok 0)))
           (if (= ok 0)
               (progn (say 1 "xmem: XMemMapPhysicalPages at " (hex addr 8) " of " (udec n)
                           " pages: a granule not reserved, or a page not allocated: NULL")
                      0)
               (progn (dotimes (k n) (vg-map (vg-of (+ addr (* k +granule+))) (mem-read 64 (+ array (* 8 k)) :le)))
                      addr))))))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemMapPhysicalPages"
  (map-pages lp-address number-of-pages p-page-array))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemMapPhysicalPagesScatter"
  (if (or (= lp-addresses 0) (= p-page-array 0))
      0
      (let ((ok 1) (k 0))
        (declare (type u8 ok) (type u64 k))
        (loop while (and (= ok 1) (< k number-of-pages))
              do (let ((a (mem-read 64 (+ lp-addresses (* 8 k)) :le)) (pfn (mem-read 64 (+ p-page-array (* 8 k)) :le)))
                   (cond ((= a 0) (setq ok 0))
                         ((= pfn 0) (map-pages a 1 0))
                         ((= (map-pages a 1 (+ p-page-array (* 8 k))) 0) (setq ok 0))))
                 (setq k (+ k 1)))
        ok)))

(defxhle "xgameruntime.dll" "XMemUnmapPhysicalPages"
  (if (= lp-virtual-address 0) 0 (progn (map-pages lp-virtual-address number-of-pages 0) 1)))

;;; ---- the virtual range ---------------------------------------------------------------------

(defun xmem-page-size (flags)
  (declare (type u64 flags))
  (cond ((/= (logand flags #x40000000) 0) #x400000)
        ((/= (logand flags #x20000000) 0) #x10000)
        (t #x1000)))

(defxhle "xgameruntime.dll" "XMemGetPageSize"
  (xmem-page-size dw-x-mem-flags))

(defun vg-commit (g protect)
  "granule G committed with PROTECT, zeroed when it was not committed"
  (declare (type u32 g protect))
  (when (= (aref *vg-state* g) +vg-reserved+)
    (guest-zero (wrap 32 (+ +virt-base+ (ash g 16))) +granule+)
    (setf (aref *vg-state* g) +vg-committed+))
  (setf (aref *vg-protect* g) protect)
  nil)

(defun vg-reservation (g)
  "the first granule of the reservation granule G lies in, -1 when G is free"
  (declare (type u32 g))
  (if (= (aref *vg-state* g) +vg-free+)
      -1
      (vg-of (arena-start *virt-arena* (wrap 32 (+ +virt-base+ (ash g 16)))))))

(defun virtual-alloc (addr size type xflags protect)
  (declare (type u64 addr size type xflags) (type u32 protect))
  (let* ((page (cond ((= (logand type #x20400000) #x20400000) #x10000)
                     ((/= (logand type #x20000000) 0) #x200000)
                     (t (xmem-page-size xflags))))
         (t0 (logand type (lognot #x30400000)))
         (t1 (if (= t0 0) (logior +mem-reserve+ +mem-commit+) t0))
         (kind (if (and (= addr 0) (/= (logand t1 +mem-commit+) 0)) (logior t1 +mem-reserve+) t1))
         (prot (if (= protect 0) +page-readwrite+ protect))
         (align (max page +granule+)))
    (declare (type u64 page kind align) (type u32 prot))
    (cond
      ((or (= size 0) (> size (- +virt-end+ +virt-base+))) 0)
      ((/= (logand kind +mem-reserve+) 0)
       (let* ((base (logand addr (lognot (- align 1))))
              (len (logand (+ size (- addr base) (- page 1)) (lognot (- page 1))))
              (a (cond ((= addr 0) (arena-alloc *virt-arena* (wrap 32 len) (wrap 32 align)))
                       ((and (virt-p base) (<= (+ base len) +virt-end+)) (arena-take *virt-arena* (wrap 32 base) (wrap 32 len)))
                       (t 0))))
         (declare (type u64 base len a))
         (if (= a 0)
             (progn (say 1 "xmem: XMemVirtualAlloc of " (hex size 1) " bytes at " (hex addr 8) ": no room: NULL") 0)
             (let ((g0 (vg-of a)))
               (setf (aref *vg-aprot* g0) prot)
               (dotimes (k (ash (+ len #xFFFF) -16))
                 (setf (aref *vg-state* (+ g0 k)) +vg-reserved+ (aref *vg-protect* (+ g0 k)) 0)
                 (when (/= (logand kind +mem-commit+) 0) (vg-commit (wrap 32 (+ g0 k)) prot)))
               a))))
      ((/= (logand kind +mem-commit+) 0)
       ;; a commit inside one reservation
       (if (not (virt-p addr))
           0
           (let* ((start (logand addr (lognot #xFFFF)))
                  (n (ash (+ (- (+ addr size) start) #xFFFF) -16))
                  (r (vg-reservation (vg-of start))) (ok 1))
             (declare (type u64 start n) (type u8 ok))
             (dotimes (k n)
               (let ((g (+ (vg-of start) k)))
                 (when (or (>= g +virt-granules+) (/= (vg-reservation (wrap 32 g)) r) (= (aref *vg-state* g) +vg-mapped+))
                   (setq ok 0))))
             (if (or (< r 0) (= ok 0))
                 (progn (say 1 "xmem: XMemVirtualAlloc's commit at " (hex addr 8) " of " (hex size 1)
                             " bytes is not inside one reservation: NULL")
                        0)
                 (progn (dotimes (k n) (vg-commit (wrap 32 (+ (vg-of start) k)) prot))
                        (logand addr (lognot (- page 1))))))))
      (t (say 1 "xmem: XMemVirtualAlloc of type " (hex type 8) ": not done: NULL") 0))))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemVirtualAlloc"
  (virtual-alloc lp-address dw-size fl-allocation-type dw-x-mem-flags (wrap 32 fl-protect)))

(defun vg-reservation-bytes (r)
  "the bytes of the reservation whose first granule is R"
  (declare (type u32 r))
  (ash (aref (arena-len *virt-arena*) r) 16))

(defun virtual-free (addr size type)
  (declare (type u64 addr size type))
  (let ((kind (if (= type 0) +mem-release+ type)))
    (declare (type u64 kind))
    (cond
      ((or (= addr 0) (not (virt-p addr))) nil)
      ((= kind +mem-release+)
       (if (not (arena-owns *virt-arena* (wrap 32 addr)))
           nil
           (let ((g0 (vg-of addr)) (n (ash (arena-free *virt-arena* (wrap 32 addr)) -16)))
             (dotimes (k n)
               (vg-unmap (wrap 32 (+ g0 k)))
               (setf (aref *vg-state* (+ g0 k)) +vg-free+ (aref *vg-protect* (+ g0 k)) 0))
             (setf (aref *vg-aprot* g0) 0)
             t)))
      ((= kind +mem-decommit+)
       (let* ((g0 (vg-of addr)) (r (vg-reservation g0)))
         (if (< r 0)
             nil
             (let ((n (if (= size 0)
                          (- (+ r (ash (vg-reservation-bytes r) -16)) g0)
                          (ash (+ (- (+ addr size) (logand addr (lognot #xFFFF))) #xFFFF) -16))))
               (dotimes (k n)
                 (let ((g (+ g0 k)))
                   (when (and (< g +virt-granules+) (= (vg-reservation (wrap 32 g)) r)
                              (= (aref *vg-state* g) +vg-committed+))
                     (setf (aref *vg-state* g) +vg-reserved+ (aref *vg-protect* g) 0))))
               t))))
      (t nil))))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemVirtualFree"
  (if (virtual-free address size free-type) 1 0))

(defun vg-region-end (g)
  "the granule after the run from G of G's state and protection, inside G's reservation (or of free granules)"
  (declare (type u32 g))
  (let ((r (vg-reservation g)) (e (+ g 1)))
    (declare (type u32 e))
    (loop while (and (< e +virt-granules+)
                     (= (aref *vg-state* e) (aref *vg-state* g)) (= (aref *vg-protect* e) (aref *vg-protect* g))
                     (= (vg-reservation e) r))
          do (setq e (+ e 1)))
    e))

(defun virtual-query (lp-address lp-buffer)
  "the region of LP-ADDRESS into the 48-byte MEMORY_BASIC_INFORMATION at LP-BUFFER -> 1, 0 for a null buffer"
  (declare (type u64 lp-address lp-buffer))
  (if (= lp-buffer 0)
      0
      (progn
        (guest-zero (wrap 32 lp-buffer) 64)
        (if (not (virt-p lp-address))
            ;; outside the range XMem gives (images, stacks, the heap): committed read-write memory
            (let ((p (logand lp-address (lognot #xFFF))))
              (mem-write 64 lp-buffer p :le) (mem-write 64 (+ lp-buffer 8) p :le)
              (mem-write 32 (+ lp-buffer 16) +page-readwrite+ :le)
              (mem-write 64 (+ lp-buffer 24) #x1000 :le)
              (mem-write 32 (+ lp-buffer 32) +mem-commit+ :le) (mem-write 32 (+ lp-buffer 36) +page-readwrite+ :le)
              (mem-write 32 (+ lp-buffer 40) +mem-private+ :le) (mem-write 64 (+ lp-buffer 48) 3 :le))
            (let* ((g (vg-of lp-address)) (s (aref *vg-state* g)) (e (vg-region-end g))
                   (r (vg-reservation g)))
              (mem-write 64 lp-buffer (+ +virt-base+ (ash g 16)) :le)
              (mem-write 64 (+ lp-buffer 24) (ash (- e g) 16) :le)
              (if (= s +vg-free+)
                  (progn (mem-write 32 (+ lp-buffer 32) +mem-free+ :le)
                         (mem-write 32 (+ lp-buffer 36) +page-noaccess+ :le))
                  (progn (mem-write 64 (+ lp-buffer 8) (+ +virt-base+ (ash r 16)) :le)
                         (mem-write 32 (+ lp-buffer 16) (aref *vg-aprot* r) :le)
                         (mem-write 32 (+ lp-buffer 32) (if (= s +vg-reserved+) +mem-reserve+ +mem-commit+) :le)
                         (mem-write 32 (+ lp-buffer 36) (aref *vg-protect* g) :le)
                         (mem-write 32 (+ lp-buffer 40) +mem-private+ :le)
                         (mem-write 64 (+ lp-buffer 48) (if (= s +vg-reserved+) 0 3) :le)))))
        1)))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemVirtualQuery"
  (virtual-query lp-address lp-buffer))

;;; ---- the statistics, the transfer ----------------------------------------------------------

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemGetWorkingSetStatistics"
  (if (= lp-stats 0)
      0
      (let ((committed 0))
        (declare (type u64 committed))
        (dotimes (g +virt-granules+) (when (= (aref *vg-state* g) +vg-committed+) (setq committed (+ committed +granule+))))
        (guest-zero (wrap 32 lp-stats) 80)
        (mem-write 64 lp-stats (- (+ +xmem-gpu-optimal+ +xmem-standard+) *xmem-transferred*) :le)
        (mem-write 64 (+ lp-stats 8) (+ (arena-used-bytes *phys-arena*) committed (arena-used-bytes *heap-arena*)) :le)
        (mem-write 32 (+ lp-stats #x24) (ash (arena-used-bytes *phys-arena*) -16) :le)
        (mem-write 64 (+ lp-stats #x28) +xmem-gpu-optimal+ :le)
        1)))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemTransferMemory"
  (cond ((= dw-size 0) 1)
        ((or (/= dw-kind 0) (> dw-size +xmem-standard+)) 0)
        (t (let ((n (* #x200000 (floor (+ dw-size #x1FFFFF) #x200000))))
             (declare (type u64 n))
             (if (> (+ *xmem-transferred* n) +xmem-standard+)
                 0
                 (progn (setq *xmem-transferred* (+ *xmem-transferred* n)) 1))))))

(defxhle ("xgameruntime.dll" "xmem.dll") "XMemIsToolsMemAvailable"
  0)

;;; ---- kernel32's VirtualAlloc, VirtualProtect, VirtualFree, VirtualQuery ---------------------
;;; The same granules as XMem's calls. Facts from [BLACKWALL-MEM]: the console's type bits (10000000h
;;; graphics, 00400000h 64 KB, 20000000h 2 MB) are stripped before the host call, and a release
;;; with a size is a placeholder split that leaves the pages reserved (hle_api.cpp HleVirtualAlloc,
;;; HleVirtualFree; console_alloc.cpp). Blackwall does not override VirtualQuery: the answer here is
;;; XMemVirtualQuery's, because the granules are the title's memory (the host would answer for the
;;; host's). The protection is kept per granule (*vg-protect*), so a change covers whole granules only.
;;; Refused and counted (said once per kind): a range outside the XMem range (images, stacks) and a
;;; range that is not whole 64 KB granules.
;;; Decided by the maintainer: a release with a size is TRUE and changes nothing (Blackwall's shape);
;;; the protection is recorded but not enforced (a write to PAGE_READONLY succeeds), said once.

(defparameter *virt-said* (make-array 3 :element-type 'u8 :initial-element 0))
(declaim (type (simple-array u8 (3)) *virt-said*))

(defun virt-refuse (kind)
  "a VirtualProtect not done (said once per KIND) -> 0 (FALSE)"
  (declare (type u32 kind))
  (when (= (aref *virt-said* kind) 0)
    (setf (aref *virt-said* kind) 1)
    (cond ((= kind 0) (say 0 "xmem: VirtualProtect of a range outside the XMem range (images, stacks): not done: FALSE"))
          (t (say 0 "xmem: VirtualProtect of a part of a 64 KB granule: not done: FALSE"))))
  0)

(defun virtual-protect (addr size new old)
  "VirtualProtect over whole committed granules: the old protection to OLD (a null pointer: FALSE) -> 1, else 0"
  (declare (type u64 addr size old) (type u32 new))
  (cond ((or (= old 0) (= size 0)) 0)
        ((or (not (virt-p addr)) (not (virt-p (- (+ addr size) 1)))) (virt-refuse 0))
        ((or (/= (logand addr #xFFFF) 0) (/= (logand size #xFFFF) 0)) (virt-refuse 1))
        (t (let* ((g0 (vg-of addr)) (n (ash size -16)) (ok 1))
             (declare (type u32 g0) (type u64 n) (type u8 ok))
             (dotimes (k n)
               (let ((g (+ g0 k)))
                 (when (or (>= g +virt-granules+) (< (aref *vg-state* g) +vg-committed+))
                   (setq ok 0))))
             (if (= ok 0)
                 0
                 (progn (mem-write 32 old (aref *vg-protect* g0) :le)
                        (dotimes (k n) (setf (aref *vg-protect* (+ g0 k)) new))
                        (when (= (aref *virt-said* 2) 0)
                          (setf (aref *virt-said* 2) 1)
                          (say 0 "xmem: VirtualProtect records the protection; no access is checked (not enforced)"))
                        1))))))

(defxhle "kernel32.dll" "VirtualAlloc"
  :ret :addr :args ((lp-address :addr) (dw-size :usize) (fl-allocation-type :u32) (fl-protect :u32))
  (virtual-alloc lp-address dw-size fl-allocation-type 0 (wrap 32 fl-protect)))

(defxhle "kernel32.dll" "VirtualProtect"
  :ret :i32 :args ((lp-address :addr) (dw-size :usize) (fl-new-protect :u32) (lpfl-old-protect :addr))
  (virtual-protect lp-address dw-size (wrap 32 fl-new-protect) lpfl-old-protect))

(defxhle "kernel32.dll" "VirtualFree"
  :ret :i32 :args ((lp-address :addr) (dw-size :usize) (dw-free-type :u32))
  ;; a release with a size is a placeholder split (BLACKWALL-MEM): TRUE, the pages stay reserved
  (cond ((and (/= dw-size 0) (/= (logand dw-free-type +mem-release+) 0)) 1)
        ((virtual-free lp-address dw-size dw-free-type) 1)
        (t 0)))

(defxhle "kernel32.dll" "VirtualQuery"
  :ret :usize :args ((lp-address :addr) (lp-buffer :addr) (dw-length :usize))
  (if (< dw-length 48)
      0
      (if (= (virtual-query lp-address lp-buffer) 1) 48 0)))
