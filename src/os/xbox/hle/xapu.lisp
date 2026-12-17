;;;; xapu.lisp - AcpHal's APU heap: a device address window with first-fit blocks (AcpHal.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (acphal_shim.cpp): the APU heap is a window of device addresses from 10000000h to 2^32,
;;;; capacity 64 MiB until ApuCreateHeap (cached + non-cached size, the sum cut to the window; 0: 64 MiB). Create frees
;;;; every block and clears the byte counts. ApuAlloc: a null out pointer or a size of 0 is E_INVALIDARG; the alignment
;;;; is 64 at least, 65536 at most and rounded up to a power of two (0: 64); a request that takes the allocated bytes
;;;; over the capacity, or has no free block, is E_OUTOFMEMORY; the block is the lowest aligned address of a free gap,
;;;; zeroed; the out values are the virtual address and the device address (the latter may be null). ApuFree of null is
;;;; S_OK, of an address that is no block's start E_INVALIDARG. ApuHeapGetState (null: E_INVALIDARG) gives
;;;; {bytesFree, bytesAllocated, bytesLost = capacity - allocated - free, maximumBlockSizeAvailable, allocationCount}.
;;;; ApuIsVirtualAddressValid: 1 when the range lies in one block. ApuMapApuAddress: the virtual address inside the
;;;; block or null. ApuMapVirtualAddress: the device address or 0.
;;;;
;;;; Ours: 64 blocks at most (more are E_OUTOFMEMORY). AcpHalCreate, the shape contexts, the command queue and the XMA
;;;; decoder stay TODO.

(in-package :os.xbox)

(defconstant +apu-base+ #x10000000)
(defconstant +apu-end+ #x100000000)
(defconstant +apu-max+ 64)

(declaim (type (simple-array u64 (64)) *apu-dev* *apu-va* *apu-raw*) (type (simple-array u32 (64)) *apu-size*)
         (type u64 *apu-cap* *apu-used*) (type u32 *apu-n*))
(defparameter *apu-dev* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *apu-va* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *apu-raw* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *apu-size* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *apu-cap* #x4000000)
(defparameter *apu-used* 0)
(defparameter *apu-n* 0)

(defun apu-clear ()
  (dotimes (i *apu-n*) (heap-free (aref *apu-raw* i)))
  (setq *apu-n* 0 *apu-used* 0)
  nil)

(defun apuhal-reset ()
  (setq *apu-n* 0 *apu-used* 0 *apu-cap* #x4000000)
  nil)

(defun apu-find-dev (dev)
  "the block that holds device address DEV -> its index, -1 when none"
  (declare (type u64 dev))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i *apu-n*)
      (when (and (>= dev (aref *apu-dev* i)) (< dev (+ (aref *apu-dev* i) (aref *apu-size* i)))) (setq r i)))
    r))

(defun apu-fits (start size)
  "1 when [START, START+SIZE) is inside the window and clear of every block"
  (declare (type u64 start size))
  (let ((ok (if (<= (+ start size) (+ +apu-base+ *apu-cap*)) 1 0)))
    (declare (type u32 ok))
    (dotimes (i *apu-n*)
      (when (and (< start (+ (aref *apu-dev* i) (aref *apu-size* i))) (< (aref *apu-dev* i) (+ start size))) (setq ok 0)))
    ok))

(defun apu-free-bytes ()
  (- *apu-cap* *apu-used*))

(defun apu-largest ()
  "the largest free gap of the window"
  (let ((best 0) (cur +apu-base+) (lim (+ +apu-base+ *apu-cap*)))
    (declare (type u64 best cur lim))
    ;; walk the blocks in address order by repeatedly taking the lowest one at or above CUR
    (loop
      (let ((nxt lim) (nend 0))
        (declare (type u64 nxt nend))
        (dotimes (i *apu-n*)
          (when (and (>= (aref *apu-dev* i) cur) (< (aref *apu-dev* i) nxt))
            (setq nxt (aref *apu-dev* i) nend (+ (aref *apu-dev* i) (aref *apu-size* i)))))
        (when (> (- nxt cur) best) (setq best (- nxt cur)))
        (when (>= nxt lim) (return))
        (setq cur nend)))
    best))

(defxhle "AcpHal.dll" "ApuCreateHeap"
  (let ((total (+ cached-size-in-bytes non-cached-size-in-bytes)))
    (declare (type u64 total))
    (apu-clear)
    (setq *apu-cap* (cond ((= total 0) #x4000000) ((> total (- +apu-end+ +apu-base+)) (- +apu-end+ +apu-base+)) (t total)))
    0))

(defxhle "AcpHal.dll" "ApuAlloc"
  (if (or (= virtual-address 0) (= size-in-bytes 0))
      +e-invalidarg+
      (let ((align (if (= alignment-in-bytes 0) 64 alignment-in-bytes)) (pow 64) (start 0) (found 0))
        (declare (type u64 align pow start found))
        (when (< align 64) (setq align 64))
        (when (> align 65536) (setq align 65536))
        (loop while (< pow align) do (setq pow (* pow 2)))
        (cond ((> (+ *apu-used* size-in-bytes) *apu-cap*) +e-outofmemory+)
              ((>= *apu-n* +apu-max+) +e-outofmemory+)
              (t
               ;; the lowest aligned start that fits: the window's base or the end of a block
               (let ((best +apu-end+))
                 (declare (type u64 best))
                 (dotimes (k (+ *apu-n* 1))
                   (let* ((from (if (= k 0) +apu-base+ (+ (aref *apu-dev* (- k 1)) (aref *apu-size* (- k 1)))))
                          (s (* (floor (+ from (- pow 1)) pow) pow)))
                     (declare (type u64 from s))
                     (when (and (< s best) (= (apu-fits s size-in-bytes) 1)) (setq best s found 1))))
                 (setq start best))
               (if (= found 0)
                   +e-outofmemory+
                   (let ((raw (heap-alloc (+ size-in-bytes pow))))
                     (declare (type u64 raw))
                     (if (= raw 0)
                         +e-outofmemory+
                         (let ((va (* (floor (+ raw (- pow 1)) pow) pow)) (i *apu-n*))
                           (declare (type u64 va) (type u32 i))
                           (setf (aref *apu-dev* i) start (aref *apu-va* i) va (aref *apu-raw* i) raw
                                 (aref *apu-size* i) size-in-bytes)
                           (setq *apu-n* (+ *apu-n* 1) *apu-used* (+ *apu-used* size-in-bytes))
                           (mem-write 64 virtual-address va :le)
                           (unless (= physical-address 0) (mem-write 32 physical-address start :le))
                           0)))))))))

(defxhle "AcpHal.dll" "ApuFree"
  (if (= virtual-address 0)
      0
      (let ((at -1))
        (declare (type (signed-byte 32) at))
        (dotimes (i *apu-n*) (when (= (aref *apu-va* i) virtual-address) (setq at i)))
        (if (< at 0)
            +e-invalidarg+
            (progn
              (heap-free (aref *apu-raw* at))
              (setq *apu-used* (- *apu-used* (aref *apu-size* at)))
              (setq *apu-n* (- *apu-n* 1))
              (when (< at *apu-n*)
                (setf (aref *apu-dev* at) (aref *apu-dev* *apu-n*) (aref *apu-va* at) (aref *apu-va* *apu-n*)
                      (aref *apu-raw* at) (aref *apu-raw* *apu-n*) (aref *apu-size* at) (aref *apu-size* *apu-n*)))
              0)))))

(defxhle "AcpHal.dll" "ApuHeapGetState"
  (if (= apu-heap-state 0)
      +e-invalidarg+
      (let ((free (apu-free-bytes)))
        (declare (type u64 free))
        (mem-write 32 apu-heap-state free :le)
        (mem-write 32 (+ apu-heap-state 4) *apu-used* :le)
        (mem-write 32 (+ apu-heap-state 8) 0 :le)
        (mem-write 32 (+ apu-heap-state 12) (apu-largest) :le)
        (mem-write 32 (+ apu-heap-state 16) *apu-n* :le)
        0)))

(defxhle "AcpHal.dll" "ApuIsVirtualAddressValid"
  (let ((r 0))
    (declare (type u32 r))
    (unless (= virtual-address 0)
      (dotimes (i *apu-n*)
        (when (and (>= virtual-address (aref *apu-va* i))
                   (<= (+ virtual-address size-in-bytes) (+ (aref *apu-va* i) (aref *apu-size* i))))
          (setq r 1))))
    r))

(defxhle "AcpHal.dll" "ApuMapApuAddress"
  (let ((i (apu-find-dev apu-physical-address)))
    (declare (type (signed-byte 32) i))
    (if (< i 0) 0 (+ (aref *apu-va* i) (- apu-physical-address (aref *apu-dev* i))))))

(defxhle "AcpHal.dll" "ApuMapVirtualAddress"
  (let ((r 0))
    (declare (type u64 r))
    (unless (= virtual-address 0)
      (dotimes (i *apu-n*)
        (when (and (>= virtual-address (aref *apu-va* i)) (< virtual-address (+ (aref *apu-va* i) (aref *apu-size* i))))
          (setq r (+ (aref *apu-dev* i) (- virtual-address (aref *apu-va* i)))))))
    r))
