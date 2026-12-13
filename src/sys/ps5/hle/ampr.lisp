;;;; ampr.lisp - the PS5's asynchronous file reads: libSceAmpr's command buffers and the kernel's APR.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A PS5 game reads its data through command buffers: it names its files by id
;;;; (sceKernelAprResolveFilepathsToIdsAndFileSizes), writes read commands into a buffer
;;;; (sceAmprAprCommandBufferReadFile) and submits it (sceKernelAprSubmitCommandBufferAndGetResult),
;;;; then waits (sceKernelAprWaitCommandBuffer). Both ends are the HLE's, so the commands are kept
;;;; here, a table of (buffer, file, destination, length, file offset), as [KYTYPS5]
;;;; src/libs/libAmpr.cpp keeps them host-side; the guest buffer only shows the console's sizes. A
;;;; submission runs at once, in order: its reads are done when the call returns.
;;;;
;;;; The command buffer object ([KYTYPS5]): its type u32 at 0, the write offset u32 at 4, the
;;;; number of commands u32 at 8, the buffer's size u32 at #xC and address u64 at #x10, #x18 bytes;
;;;; an APR buffer's two words of state follow at #x18 and #x20. A read command's record is #x14
;;;; bytes, #x18 when the file offset has more than 32 bits; its first byte #x17, the rest zero
;;;; (*unverified*: the console's encoding is not known, only the sizes). The result buffer: the
;;;; result s32, the error's offset u32. The names are [SHADPS4]'s src/core/aerolib/aerolib.inl
;;;; (their NIDs computed from them); the arguments and errors [KYTYPS5]'s. The kernel's calls answer
;;;; as a system call does: -1 and errno.
;;;;
;;;; A file id is the path's index + 1 in *APR-PATH* (ids are never given back, a path resolved
;;;; again gets its id again); a read opens the file, reads and closes it (the kernel has 64
;;;; descriptors, a game resolves hundreds of files).

(in-package :os.orbis)                  ; the kernel's descriptors and errors (src/os/orbis/hle)

(defconstant +apr-files+ 1024)
(defconstant +apr-path-max+ 256)
(defconstant +apr-cmds+ 4096)
(declaim (type (simple-array u8 (262144)) *apr-path*) (type (simple-array u32 (1024)) *apr-plen*)
         (type u32 *apr-count* *apr-submit*))
(defparameter *apr-path* (make-array 262144 :element-type 'u8 :initial-element 0))
(defparameter *apr-plen* (make-array 1024 :element-type 'u32 :initial-element 0))
(defparameter *apr-count* 0)
(defparameter *apr-submit* 0)
(declaim (type u64 *apr-size*))
(defparameter *apr-size* 0)

(declaim (type (simple-array u64 (4096)) *ac-cb* *ac-dst* *ac-len* *ac-off*)
         (type (simple-array u32 (4096)) *ac-id* *ac-at* *ac-kind*) (type u32 *ac-count*))
(defparameter *ac-cb* (make-array 4096 :element-type 'u64 :initial-element 0))
(defparameter *ac-dst* (make-array 4096 :element-type 'u64 :initial-element 0))
(defparameter *ac-len* (make-array 4096 :element-type 'u64 :initial-element 0))
(defparameter *ac-off* (make-array 4096 :element-type 'u64 :initial-element 0))
(defparameter *ac-id* (make-array 4096 :element-type 'u32 :initial-element 0))
(defparameter *ac-at* (make-array 4096 :element-type 'u32 :initial-element 0))
;; a command's kind: a read (its file, destination, length, offset), a write of LEN to the address DST,
;; a kernel event (queue DST, id ID, data LEN), a wait on an address (not waited: a submission runs
;; when nothing else does)
(defconstant +ac-read+ 0)
(defconstant +ac-write+ 1)
(defconstant +ac-event+ 2)
(defconstant +ac-wait+ 3)
;; counters (128 of them, 32 bits) and the writes from them: a counter's value set (ID the counter,
;; LEN the value); the time counter written to DST; counter ID, or the pair ID and ID + 1 (the low
;; and high words, *unverified*), written to DST
(defconstant +ac-counter+ 4)
(defconstant +ac-write-time+ 5)
(defconstant +ac-write-counter+ 6)
(defconstant +ac-write-pair+ 7)
(declaim (type (simple-array u32 (256)) *apr-counter*))
(defparameter *apr-counter* (make-array 256 :element-type 'u32 :initial-element 0))
(defconstant +evfilt-ampr+ #xFFE7)                     ; EVFILT_AMPR, -25 ([KYTYPS5] eventQueue.h)
(defparameter *ac-kind* (make-array 4096 :element-type 'u32 :initial-element 0))
(defparameter *ac-count* 0)

;;; The gather/scatter state of an APR command buffer ([KYTYPS5]): after a read, the file, the
;;; destination past it and the file offset past it, which the gather (the next destination), scatter
;;; (the next file offset) and gather-scatter (the file) reads go on from; the type word's bit #x10000
;;; says it is valid, #x20000 that a map is open (MapBegin .. MapEnd). Kept by buffer, as KytyPS5
;;; keeps it host-side.
(defconstant +apr-sgs+ 64)
(defconstant +apr-type-sg-valid+ #x10000)
(defconstant +apr-type-map-active+ #x20000)
(declaim (type (simple-array u64 (64)) *sg-cb* *sg-dst* *sg-off*) (type (simple-array u32 (64)) *sg-id*))
(defparameter *sg-cb* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *sg-dst* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *sg-off* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *sg-id* (make-array 64 :element-type 'u32 :initial-element 0))

(defun apr-sg (cb)
  "CB's gather/scatter slot -> 0..63, 64 when it has none"
  (declare (type u64 cb))
  (let ((s +apr-sgs+))
    (dotimes (i +apr-sgs+) (when (and (= s +apr-sgs+) (/= cb 0) (= (aref *sg-cb* i) cb)) (setq s i)))
    s))
(defun apr-sg-clear (cb)
  (declare (type u64 cb))
  (let ((s (apr-sg cb))) (when (< s +apr-sgs+) (setf (aref *sg-cb* s) 0)))
  (when (/= cb 0) (mem-write 32 cb (logand (mem-read 32 cb :le) (lognot +apr-type-sg-valid+)) :le))
  nil)
(defun apr-sg-set (cb id dst off)
  "CB's state after a read of file ID ending at DST and OFF"
  (declare (type u64 cb id dst off))
  (let ((s (apr-sg cb)))
    (when (= s +apr-sgs+) (dotimes (i +apr-sgs+) (when (and (= s +apr-sgs+) (= (aref *sg-cb* i) 0)) (setq s i))))
    (when (= s +apr-sgs+) (setq s 0))          ; full: the first slot's buffer loses its state
    (setf (aref *sg-cb* s) cb (aref *sg-id* s) (wrap 32 id) (aref *sg-dst* s) dst (aref *sg-off* s) off)
    (mem-write 32 cb (logior (mem-read 32 cb :le) +apr-type-sg-valid+) :le)
    nil))

(defun apr-forget (cb)
  "the commands kept for command buffer CB dropped"
  (declare (type u64 cb))
  (let ((k 0))
    (declare (type u32 k))
    (dotimes (i *ac-count*)
      (when (/= (aref *ac-cb* i) cb)
        (setf (aref *ac-cb* k) (aref *ac-cb* i) (aref *ac-dst* k) (aref *ac-dst* i) (aref *ac-len* k) (aref *ac-len* i)
              (aref *ac-off* k) (aref *ac-off* i) (aref *ac-id* k) (aref *ac-id* i) (aref *ac-at* k) (aref *ac-at* i)
              (aref *ac-kind* k) (aref *ac-kind* i))
        (setq k (+ k 1))))
    (setq *ac-count* k)
    (apr-sg-clear cb)))

;;; ---- libSceAmpr: the command buffers ----------------------------------------------------------

(defhle "libSceAmpr" "sceAmprCommandBufferConstructor" :ret :i32 :args ((cb :addr))
  (when (/= cb 0)
    (dotimes (i 3) (mem-write 64 (+ cb (* 8 i)) 0 :le))
    (apr-forget cb))
  0)
(defhle "libSceAmpr" "sceAmprCommandBufferDestructor" :ret :i32 :args ((cb :addr)) (apr-forget cb) 0)
;; (cb state0 state1): the APR state's two words, at #x18 and #x20 when not given
(defhle "libSceAmpr" "sceAmprAprCommandBufferConstructor" :ret :i32 :args ((cb :addr) (s0 :addr) (s1 :addr))
  (when (/= cb 0)
    (mem-write 64 (if (= s0 0) (+ cb #x18) s0) 0 :le)
    (mem-write 64 (if (= s1 0) (+ cb #x20) s1) 0 :le))
  0)
(defhle "libSceAmpr" "sceAmprAprCommandBufferDestructor" :ret :i32 :args ((cb :addr) (gather-state :addr) (scatter-state :addr)) 0)
;; (cb buffer size): EINVAL for a buffer not 4-aligned or a size not a multiple of 4 or past 64 MiB;
;; EBUSY when the object has a buffer already
(defhle "libSceAmpr" "sceAmprCommandBufferSetBuffer" :ret :i32 :args ((cb :addr) (buf :addr) (size :u32))
  (cond ((= cb 0) #x80020016)
        ((or (= buf 0) (/= (logand buf 3) 0) (= size 0) (> size #x4000000) (/= (logand size 3) 0)) #x80020016)
        ((/= (mem-read 64 (+ cb #x10) :le) 0) #x80020010)
        (t (mem-write 64 (+ cb #x10) buf :le)
           (mem-write 32 (+ cb #xC) size :le)
           (mem-write 32 (+ cb 4) 0 :le)
           (mem-write 32 (+ cb 8) 0 :le)
           (apr-forget cb)
           0)))
;; the buffer emptied (EPERM without one)
(defhle "libSceAmpr" "sceAmprCommandBufferReset" :ret :i32 :args ((cb :addr))
  (if (or (= cb 0) (= (mem-read 64 (+ cb #x10) :le) 0))
      #x80020001
      (progn (mem-write 32 (+ cb 4) 0 :le)
             (mem-write 32 (+ cb 8) 0 :le)
             (apr-forget cb)
             0)))

(defun apr-record (cb size)
  "room for a record of SIZE bytes in CB's buffer: its offset written, the header advanced -> the
   record's offset, or an error (EPERM no buffer, EBUSY full)"
  (declare (type u64 cb size))
  (let ((buf (mem-read 64 (+ cb #x10) :le)) (at (mem-read 32 (+ cb 4) :le)) (cap (mem-read 32 (+ cb #xC) :le)))
    (cond ((= buf 0) #x80020001)
          ((> (+ at size) cap) #x80020010)
          (t (dotimes (i size) (mem-write 8 (+ buf at i) 0))
             (mem-write 32 (+ cb 4) (+ at size) :le)
             (mem-write 32 (+ cb 8) (+ (mem-read 32 (+ cb 8) :le) 1) :le)
             at))))

(defun apr-read-ok (dst size)
  "a read's destination range valid: a size of 1 byte to 4 GiB, below the application's top"
  (declare (type u64 dst size))
  (and (/= size 0) (<= size #x100000000) (<= dst #xF00000000000) (>= (- #xF00000000000 dst) size)))

(defun apr-add-read (cb op id dst size off rs)
  "a read command (first byte OP, RS bytes) of SIZE bytes of file ID at OFF to DST -> 0, or the error"
  (declare (type u64 cb op id dst size off rs))
  (if (>= *ac-count* +apr-cmds+)
      #x80020010
      (let ((at (apr-record cb rs)))
        (if (>= at #x80000000)
            at
            (let ((k *ac-count*))
              (mem-write 8 (+ (mem-read 64 (+ cb #x10) :le) at) op)
              (setf (aref *ac-cb* k) cb (aref *ac-id* k) (wrap 32 id) (aref *ac-dst* k) dst
                    (aref *ac-len* k) size (aref *ac-off* k) off (aref *ac-at* k) (wrap 32 at)
                    (aref *ac-kind* k) +ac-read+)
              (setq *ac-count* (+ k 1))
              (apr-sg-set cb id (+ dst size) (+ off size))
              0)))))

;; (cb state0 state1 id destination size file-offset): a read of SIZE bytes of file ID at the offset
(defhle "libSceAmpr" "sceAmprAprCommandBufferReadFile" :ret :i32 :args ((cb :addr) (s0 :addr) (s1 :addr) (id :u32) (dst :addr) (size :u64) (offset :u64))
  (let* ((off (stack-arg 0)) (rs (if (= (ash off -32) 0) #x14 #x18)))
    (cond ((or (= cb 0) (= dst 0) (> size #x100000000) (>= off #x10000000000)) #x80020016)
          (t (apr-add-read cb #x17 id dst size off rs)))))

;; (cb state0 state1 size file-offset): a read of the same file to where the last read ended
(defhle "libSceAmpr" "sceAmprAprCommandBufferReadFileGather" :ret :i32 :args ((cb :addr) (s0 :addr) (s1 :addr) (size :u64) (off :u64))
  (let ((s (apr-sg cb)))
    (cond ((or (= cb 0) (= size 0) (> size #x100000000) (>= off #x10000000000)) #x80020016)
          ((or (= s +apr-sgs+) (not (apr-read-ok (aref *sg-dst* s) size))) #x80020016)
          (t (apr-add-read cb #x18 (aref *sg-id* s) (aref *sg-dst* s) size off (if (> off #x3FFFF) #xC 8))))))
;; (cb state0 state1 destination size): a read of the same file from where the last read ended
(defhle "libSceAmpr" "sceAmprAprCommandBufferReadFileScatter" :ret :i32 :args ((cb :addr) (s0 :addr) (s1 :addr) (dst :addr) (size :u64))
  (let ((s (apr-sg cb)))
    (cond ((or (= cb 0) (not (apr-read-ok dst size))) #x80020016)
          ((or (= s +apr-sgs+) (>= (aref *sg-off* s) #x10000000000)) #x80020016)
          (t (apr-add-read cb #x19 (aref *sg-id* s) dst size (aref *sg-off* s) #xC)))))
;; (cb state0 state1 destination size file-offset): a read of the same file
(defhle "libSceAmpr" "sceAmprAprCommandBufferReadFileGatherScatter" :ret :i32 :args ((cb :addr) (s0 :addr) (s1 :addr) (dst :addr) (size :u64) (off :u64))
  (let ((s (apr-sg cb)))
    (cond ((or (= cb 0) (not (apr-read-ok dst size)) (>= off #x10000000000)) #x80020016)
          ((= s +apr-sgs+) #x80020016)
          (t (apr-add-read cb #x1A (aref *sg-id* s) dst size off (if (= (ash off -32) 0) #x10 #x14))))))

;; The rest of the command set, as [KYTYPS5] src/libs/libAmpr.cpp has it (its record sizes; the
;; records' bytes zero but for a kernel event's: type 2, the queue at 8, the id at #x10, the data at
;; #x18). Errors as a kernel call's (EINVAL #x80020016). The _04_00 names are the NIDs CRI's
;; middleware imports.
(defun apr-add (cb size kind dst len id)
  "a command of KIND in a record of SIZE bytes -> 0, or the error"
  (declare (type u64 cb size kind dst len id))
  (cond ((= cb 0) #x80020016)
        ((>= *ac-count* +apr-cmds+) #x80020010)
        (t (let ((at (apr-record cb size)))
             (if (>= at #x80000000)
                 at
                 (let ((k *ac-count*))
                   (setf (aref *ac-cb* k) cb (aref *ac-id* k) (wrap 32 id) (aref *ac-dst* k) dst
                         (aref *ac-len* k) len (aref *ac-off* k) 0 (aref *ac-at* k) (wrap 32 at)
                         (aref *ac-kind* k) (wrap 32 kind))
                   (setq *ac-count* (+ k 1))
                   0))))))

(defun apr-write-size (v)
  (declare (type u64 v))
  (cond ((<= v 3) 8) ((< v #x400000000) 12) (t 16)))
(defun apr-wait-size (addr v cmp flush)
  (declare (type u64 addr v cmp flush))
  (cond ((or (= addr 0) (/= (logand addr 7) 0) (> (logand cmp #xFF) 6) (> (logand flush #xFF) 1)) #x80020016)
        ((= v 0) 8)
        ((<= v #xFFFFFFFF) 12)
        (t 16)))

(defun apr-skip (cb size)
  "SIZE bytes of CB's buffer taken by a command with nothing to run -> 0, or the error"
  (declare (type u64 cb size))
  (if (= cb 0)
      #x80020016
      (let ((at (apr-record cb size))) (if (>= at #x80000000) at 0))))
(defun apr-marker-size (msg head)
  "a marker's record: HEAD bytes and its C string, to 4 bytes"
  (declare (type u64 msg head))
  (logand (+ head (if (= msg 0) 0 (+ (cstr-len (wrap 32 msg) 1023) 1)) 3) (lognot 3)))

;; (_, destination, size, file offset) -> the read's record size
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeReadFile" :ret :u32 :args ((x :u32) (dst :addr) (size :u64) (off :u64))
  (if (or (= size 0) (> size #x100000000) (>= off #x10000000000)) #x80020016 (if (= (ash off -32) 0) #x14 #x18)))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteAddress_04_00" :ret :u32 :args ((addr :u64) (v :u64)) (apr-write-size v))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteKernelEventQueue_04_00" :ret :u64 :args ((eq :u64) (id :i32) (data :u64)) #x20)
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWaitOnAddress_04_00" :ret :u64 :args ((addr :addr) (v :u64) (cmp :u8) (flush :u8)) (apr-wait-size addr v cmp flush))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeNop" :ret :u64 :args ((n :u32)) (if (= (logand n #xFFFFFFFF) 0) 4 (* 4 (logand n #xFFFFFFFF))))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeNopWithData" :ret :u64 :args ((n :u32) (data :u64)) (* 4 (+ (logand n #xFFFFFFFF) 1)))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizePopMarker" :ret :u64 :args () 4)

;; (cb, u64 *address, value, _): VALUE written to the address when the submission reaches it
(defhle "libSceAmpr" "sceAmprCommandBufferWriteAddress_04_00" :ret :i32 :args ((cb :addr) (addr :addr) (v :u64) (flags :u32))
  (apr-add cb (apr-write-size v) +ac-write+ addr v 0))
;; (cb, queue, id, data, _, _): the queue's AMPR event ID triggered with DATA
(defhle "libSceAmpr" "sceAmprCommandBufferWriteKernelEventQueue_04_00" :ret :i32 :args ((cb :addr) (eq :u64) (id :i32) (data :u64) (at-start :u64))
  (let ((r (apr-add cb #x20 +ac-event+ eq data id)))
    (when (= r 0)
      (let ((p (+ (mem-read 64 (+ cb #x10) :le) (aref *ac-at* (- *ac-count* 1)))))
        (mem-write 32 p 2 :le) (mem-write 64 (+ p 8) eq :le) (mem-write 32 (+ p #x10) id :le)
        (mem-write 64 (+ p #x18) data :le)))
    r))
;; (cb, u64 *address, value, compare, flush)
(defhle "libSceAmpr" "sceAmprCommandBufferWaitOnAddress_04_00" :ret :i32 :args ((cb :addr) (addr :addr) (v :u64) (cmp :u8) (flush :u8))
  (let ((n (apr-wait-size addr v cmp flush)))
    (if (>= n #x80000000) n (apr-add cb n +ac-wait+ addr v cmp))))
;; NOPs and markers: their room only
(defhle "libSceAmpr" "sceAmprCommandBufferNop" :ret :i32 :args ((cb :addr) (n :u32))
  (if (or (= (logand n #xFFFFFFFF) 0) (> (logand n #xFFFFFFFF) 16)) #x80020016 (apr-skip cb (* 4 (logand n #xFFFFFFFF)))))
(defhle "libSceAmpr" "sceAmprCommandBufferNopWithData" :ret :i32 :args ((cb :addr) (n :u32) (data :addr))
  (if (> (logand n #xFFFFFFFF) 15) #x80020016 (apr-skip cb (* 4 (+ (logand n #xFFFFFFFF) 1)))))
(defhle "libSceAmpr" "sceAmprCommandBufferSetMarker" :ret :i32 :args ((cb :addr) (msg :addr)) (apr-skip cb (apr-marker-size msg 4)))
(defhle "libSceAmpr" "sceAmprCommandBufferPushMarker" :ret :i32 :args ((cb :addr) (msg :addr)) (apr-skip cb (apr-marker-size msg 4)))
(defhle "libSceAmpr" "sceAmprCommandBufferPopMarker" :ret :i32 :args ((cb :addr)) (apr-skip cb 4))
;; with a colour (u32): 8 bytes before the string
(defhle "libSceAmpr" "sceAmprCommandBufferSetMarkerWithColor" :ret :i32 :args ((cb :addr) (msg :addr) (color :addr)) (apr-skip cb (apr-marker-size msg 8)))
(defhle "libSceAmpr" "sceAmprCommandBufferPushMarkerWithColor" :ret :i32 :args ((cb :addr) (msg :addr) (color :u32)) (apr-skip cb (apr-marker-size msg 8)))
;; (cb, _, msg, *colour): a marker, with a colour when one is given
(defhle "libSceAmpr" "sceAmprCommandBufferConstructMarker" :ret :i32 :args ((cb :addr) (x :u32) (msg :addr) (color :addr))
  (apr-skip cb (apr-marker-size msg (if (= color 0) 4 8))))
;; (cb, _, data, bytes, _): a NOP carrying BYTES of data
(defhle "libSceAmpr" "sceAmprCommandBufferConstructNop" :ret :i32 :args ((cb :addr) (x :i16) (data :addr) (bytes :u32) (word :addr))
  (apr-skip cb (logand (+ 4 (wrap 32 bytes) 3) (lognot 3))))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeSetMarker" :ret :u64 :args ((msg :addr)) (apr-marker-size msg 4))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizePushMarker" :ret :u64 :args ((msg :addr)) (apr-marker-size msg 4))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeSetMarkerWithColor" :ret :u64 :args ((msg :addr) (color :u32)) (apr-marker-size msg 8))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizePushMarkerWithColor" :ret :u64 :args ((msg :addr) (color :u32)) (apr-marker-size msg 8))

;;; counters: 128 of 32 bits a submission sets and waits on. An access of 1 is the counter's
;;; 32 bits; operation 0 sets it (the others, add and the like, are refused: not known); a wait is
;;; not waited, as the waits on an address (a submission runs when nothing else does)

(defun apr-counter-wait-size (access value compare mask-op mask flush)
  (declare (type u64 access value compare mask-op mask flush))
  (cond ((or (> access 7) (> compare 6) (> mask-op 1) (> flush 1)) #x80020016)
        ((/= mask-op 0) (let ((o (logior value mask))) (cond ((<= o #xFFFF) 8) ((<= o #xFFFFFFFF) 12) (t 20))))
        ((and (= access 1) (<= value #xFF)) 4)
        ((<= value #xFFFFFFFF) 8)
        (t 12)))
(defun apr-counter-write-size (index access value op)
  (declare (type u64 index access value op))
  (cond ((or (>= index 128) (> access 7) (> op 4)) #x80020016)
        ((and (= access 1) (= op 0) (< (logand value #xFFFFFFFF) #x1000)) 4)
        ((and (= access 0) (> value #xFFFFFFFF)) 12)
        (t 8)))

;; (index access value compare mask-op mask flush): FLUSH the seventh argument
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWaitOnCounter_04_00" :ret :u64 :args ((index :u8) (access :u8) (value :u64) (compare :u8) (mask-op :u8) (mask :u64) (flush :u8))
  (apr-counter-wait-size (wrap 8 access) value (wrap 8 compare) (wrap 8 mask-op) mask (wrap 8 (stack-arg 0))))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteCounter_04_00" :ret :u64 :args ((index :u8) (access :u8) (value :u64) (op :u8) (mode :u64))
  (apr-counter-write-size (wrap 8 index) (wrap 8 access) value (wrap 8 op)))
;; (cb index access value compare mask-op mask flush): MASK and FLUSH on the stack
(defhle "libSceAmpr" "sceAmprCommandBufferWaitOnCounter_04_00" :ret :i32 :args ((cb :addr) (index :u8) (access :u8) (value :u64) (compare :u8) (mask-op :u8) (mask :u64) (flush :u8))
  (let ((n (apr-counter-wait-size (wrap 8 access) value (wrap 8 compare) (wrap 8 mask-op) (stack-arg 0)
                                  (wrap 8 (stack-arg 1)))))
    (if (or (= cb 0) (>= n #x80000000)) #x80020016 (apr-add cb n +ac-wait+ 0 value (wrap 8 index)))))
;; (cb index access value operation mode)
(defhle "libSceAmpr" "sceAmprCommandBufferWriteCounter_04_00" :ret :i32 :args ((cb :addr) (index :u8) (access :u8) (value :u64) (op :u8) (mode :u8))
  (let ((n (apr-counter-write-size (wrap 8 index) (wrap 8 access) value (wrap 8 op))))
    (cond ((or (= cb 0) (>= n #x80000000) (> (wrap 32 mode) 1)) #x80020016)
          ((/= (logand (mem-read 32 cb :le) +apr-type-map-active+) 0) #x80020001)          ; EPERM
          ((/= (wrap 8 op) 0) (say 1 "ampr: a counter operation other than a set refused") #x80020016)
          (t (apr-add cb n +ac-counter+ 0 (if (= (wrap 8 access) 1) (wrap 32 value) value) (wrap 8 index))))))

;; writes of a counter to an address: 32-byte records; the address 8-aligned
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteAddressFromTimeCounter_04_00" :ret :u64 :args ((addr :addr) (x :u64)) #x20)
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteAddressFromCounter_04_00" :ret :u64 :args ((addr :addr) (index :u8) (x :u64)) #x20)
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeWriteAddressFromCounterPair_04_00" :ret :u64 :args ((addr :addr) (index :u8) (x :u64)) #x20)
(defun apr-add-counter-write (cb addr kind index)
  (declare (type u64 cb addr kind index))
  (if (or (= cb 0) (= addr 0) (/= (logand addr 7) 0)) #x80020016 (apr-add cb #x20 kind addr 0 index)))
;; (cb, u64 *address, _): the time counter (the guest's, sceKernelGetProcessTimeCounter's)
(defhle "libSceAmpr" "sceAmprCommandBufferWriteAddressFromTimeCounter_04_00" :ret :i32 :args ((cb :addr) (addr :addr) (x :u64))
  (apr-add-counter-write cb addr +ac-write-time+ 0))
;; (cb, u64 *address, index, _)
(defhle "libSceAmpr" "sceAmprCommandBufferWriteAddressFromCounter_04_00" :ret :i32 :args ((cb :addr) (addr :addr) (index :u8) (x :u64))
  (apr-add-counter-write cb addr +ac-write-counter+ (wrap 8 index)))
(defhle "libSceAmpr" "sceAmprCommandBufferWriteAddressFromCounterPair_04_00" :ret :i32 :args ((cb :addr) (addr :addr) (index :u8) (x :u64))
  (apr-add-counter-write cb addr +ac-write-pair+ (wrap 8 index)))

;;; the gather/scatter reads' sizes, the state's reset, the map brackets. A map (MapBegin .. MapEnd)
;;; maps nothing here: the reads between write where the game's address points, as [KYTYPS5] treats
;;; it (a record of its size and the type's map bit only)

(defhle "libSceAmpr" "sceAmprMeasureCommandSizeReadFileGather" :ret :u64 :args ((size :u64) (off :u64))
  (if (or (= size 0) (> size #x100000000) (>= off #x10000000000)) #x80020016 (if (> off #x3FFFF) #xC 8)))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeReadFileScatter" :ret :u64 :args ((dst :addr) (size :u64))
  (if (apr-read-ok dst size) #xC #x80020016))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeReadFileGatherScatter" :ret :u64 :args ((dst :addr) (size :u64) (off :u64))
  (if (and (apr-read-ok dst size) (< off #x10000000000)) (if (= (ash off -32) 0) #x10 #x14) #x80020016))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeResetGatherScatterState" :ret :u64 :args () 4)
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeMapEnd" :ret :u64 :args () 4)

;; (cb state0 state1)
(defhle "libSceAmpr" "sceAmprAprCommandBufferResetGatherScatterState" :ret :i32 :args ((cb :addr) (s0 :u64) (s1 :u64))
  (if (= cb 0)
      #x80020016
      (let ((r (apr-skip cb 4))) (when (= r 0) (apr-sg-clear cb)) r)))

(defun apr-map-ok (va size)
  "a map's range: 16 KiB pages, not empty"
  (declare (type u64 va size))
  (and (/= va 0) (/= size 0) (= (logand va #x3FFF) 0) (= (logand size #x3FFF) 0) (>= (wrap 64 (+ va size)) va)))
(defun apr-map-begin (cb size)
  (declare (type u64 cb size))
  (let ((r (apr-skip cb size)))
    (when (= r 0) (mem-write 32 cb (logior (mem-read 32 cb :le) +apr-type-map-active+) :le))
    r))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeMapBegin" :ret :u64 :args ((va :u64) (size :u64) (type :u32) (protection :u32)) (if (apr-map-ok va size) #xC #x80020016))
(defhle "libSceAmpr" "sceAmprMeasureCommandSizeMapDirectBegin" :ret :u64 :args ((va :u64) (dmem :u64) (size :u64) (type :u32) (protection :u32))
  (if (and (apr-map-ok va size) (= (logand dmem #x3FFF) 0)) #x10 #x80020016))
;; (cb va size type protection)
(defhle "libSceAmpr" "sceAmprAprCommandBufferMapBegin" :ret :i32 :args ((cb :addr) (va :u64) (size :u64) (type :i32) (protection :i32))
  (if (or (= cb 0) (not (apr-map-ok va size))) #x80020016 (apr-map-begin cb #xC)))
;; (cb va direct-memory-offset size type protection)
(defhle "libSceAmpr" "sceAmprAprCommandBufferMapDirectBegin" :ret :i32 :args ((cb :addr) (va :u64) (dmem :u64) (size :u64) (type :i32) (protection :i32))
  (if (or (= cb 0) (not (apr-map-ok va size)) (/= (logand dmem #x3FFF) 0)) #x80020016 (apr-map-begin cb #x10)))
;; EPERM with no map open
(defhle "libSceAmpr" "sceAmprAprCommandBufferMapEnd" :ret :i32 :args ((cb :addr))
  (if (or (= cb 0) (= (logand (mem-read 32 cb :le) +apr-type-map-active+) 0))
      #x80020001
      (let ((r (apr-skip cb 4)))
        (when (= r 0) (mem-write 32 cb (logand (mem-read 32 cb :le) (lognot +apr-type-map-active+)) :le))
        r)))

;; the object's fields
(defhle "libSceAmpr" "sceAmprCommandBufferGetType" :ret :u32 :args ((cb :addr)) (if (= cb 0) 0 (mem-read 32 cb :le)))
(defhle "libSceAmpr" "sceAmprCommandBufferGetSize" :ret :u32 :args ((cb :addr)) (if (= cb 0) 0 (mem-read 32 (+ cb #xC) :le)))
(defhle "libSceAmpr" "sceAmprCommandBufferGetCurrentOffset" :ret :u32 :args ((cb :addr)) (if (= cb 0) 0 (mem-read 32 (+ cb 4) :le)))
(defhle "libSceAmpr" "sceAmprCommandBufferGetNumCommands" :ret :u32 :args ((cb :addr)) (if (= cb 0) 0 (mem-read 32 (+ cb 8) :le)))
(defhle "libSceAmpr" "sceAmprCommandBufferGetBufferBaseAddress" :ret :addr :args ((cb :addr)) (if (= cb 0) 0 (mem-read 64 (+ cb #x10) :le)))
;; the buffer taken back: none set, the commands dropped -> the old buffer
(defhle "libSceAmpr" "sceAmprCommandBufferClearBuffer" :ret :addr :args ((cb :addr))
  (if (= cb 0)
      0
      (let ((b (mem-read 64 (+ cb #x10) :le)))
        (mem-write 64 (+ cb #x10) 0 :le) (mem-write 32 (+ cb #xC) 0 :le)
        (mem-write 32 (+ cb 4) 0 :le) (mem-write 32 (+ cb 8) 0 :le)
        (apr-forget cb)
        b)))

;;; ---- libkernel: the files' ids, the submissions -----------------------------------------------

(defun apr-path-to (id ea)
  "file ID's guest path, NUL-terminated, at EA"
  (declare (type u32 id) (type u64 ea))
  (let ((n (aref *apr-plen* (- id 1))) (b (* (- id 1) +apr-path-max+)))
    (dotimes (i n) (mem-write 8 (+ ea i) (aref *apr-path* (+ b i))))
    (mem-write 8 (+ ea n) 0)))

(defun apr-resolve (path)
  "the id of guest path PATH, resolved (the same id for a path resolved before) -> the id, or a
   negative errno; *APR-SIZE* the file's size"
  (declare (type u64 path))
  (let ((n (cstr-len (wrap 32 path) +apr-path-max+)) (r 0))
    (declare (type u32 n r))
    (dotimes (j *apr-count*)
      (when (and (= r 0) (= (aref *apr-plen* j) n))
        (let ((same 1))
          (declare (type u32 same))
          (dotimes (i n) (when (/= (aref *apr-path* (+ (* j +apr-path-max+) i)) (mem-read 8 (+ path i))) (setq same 0)))
          (when (= same 1) (setq r (+ j 1))))))
    (let ((fd (file-open path 0)))
      (cond ((< fd 0) fd)
            ((and (= r 0) (or (>= n +apr-path-max+) (>= *apr-count* +apr-files+))) (fd-close fd) -12)   ; ENOMEM
            (t (setq *apr-size* (fd-size fd))
               (fd-close fd)
               (when (= r 0)
                 (let ((j *apr-count*))
                   (dotimes (i n) (setf (aref *apr-path* (+ (* j +apr-path-max+) i)) (mem-read 8 (+ path i))))
                   (setf (aref *apr-plen* j) n)
                   (setq *apr-count* (+ j 1) r (+ j 1))))
               r)))))

;; (paths* count *ids *sizes *error-index): each path's id and size; at the first that fails, its
;; index, its id #xFFFFFFFF, and the error
(defun apr-resolve-list (list count ids sizes err)
  (declare (type u64 list count ids sizes err))
  (if (or (= list 0) (= count 0) (> count 1024) (and (= ids 0) (= sizes 0)))
      (kerr -22)
      (let ((r 0))
        (declare (type u64 r))
        (dotimes (i count)
          (when (= r 0)
            (let ((id (apr-resolve (mem-read 64 (+ list (* 8 i)) :le))))
              (if (< id 0)
                  (progn (when (/= ids 0) (mem-write 32 (+ ids (* 4 i)) #xFFFFFFFF :le))
                         (when (/= sizes 0) (mem-write 64 (+ sizes (* 8 i)) 0 :le))
                         (when (/= err 0) (mem-write 32 err i :le))
                         (setq r (kerr id)))
                  (progn (when (/= ids 0) (mem-write 32 (+ ids (* 4 i)) id :le))
                         (when (/= sizes 0) (mem-write 64 (+ sizes (* 8 i)) *apr-size* :le)))))))
        r)))
(defposix ("sceKernelAprResolveFilepathsToIdsAndFileSizes") (list count ids sizes err)
  (apr-resolve-list list count ids sizes err))
(defposix ("sceKernelAprResolveFilepathsToIds") (list count ids err)
  (apr-resolve-list list count ids 0 err))
(defposix ("sceKernelAprGetFileSize") (id out)
  (if (or (= id 0) (> id *apr-count*) (= out 0))
      (kerr -2)
      (let* ((top *stage-top*) (p (stage-alloc (+ +apr-path-max+ 1))))
        (apr-path-to (wrap 32 id) p)
        (let ((fd (file-open p 0)))
          (setq *stage-top* top)
          (if (< fd 0) (kerr fd) (progn (mem-write 64 out (fd-size fd) :le) (fd-close fd) 0))))))

(defun apr-run (cb result out-id)
  "run the read commands of command buffer CB, in order; the result buffer and the submission id
   written -> 0, or a kernel error"
  (declare (type u64 cb result out-id))
  (if (= cb 0)
      (kerr -22)
      (let ((err 0) (at 0) (end (mem-read 32 (+ cb 4) :le)) (top *stage-top*) (p (stage-alloc (+ +apr-path-max+ 1))))
        (declare (type u32 err at))
        (dotimes (k *ac-count*)
          (when (and (= (aref *ac-cb* k) cb) (< (aref *ac-at* k) end) (= err 0) (/= (aref *ac-kind* k) +ac-read+))
            (case (aref *ac-kind* k)
              (1 (mem-write 64 (aref *ac-dst* k) (aref *ac-len* k) :le))
              (2 (equeue-trigger (aref *ac-id* k) +evfilt-ampr+ (aref *ac-len* k)))
              (4 (setf (aref *apr-counter* (logand (aref *ac-id* k) 255)) (wrap 32 (aref *ac-len* k))))
              (5 (mem-write 64 (aref *ac-dst* k) *cpu-insns* :le))
              (6 (mem-write 64 (aref *ac-dst* k) (aref *apr-counter* (logand (aref *ac-id* k) 255)) :le))
              (7 (mem-write 64 (aref *ac-dst* k)
                            (logior (aref *apr-counter* (logand (aref *ac-id* k) 255))
                                    (ash (aref *apr-counter* (logand (+ (aref *ac-id* k) 1) 255)) 32)) :le))
              (otherwise nil)))
          (when (and (= (aref *ac-cb* k) cb) (< (aref *ac-at* k) end) (= err 0) (= (aref *ac-kind* k) +ac-read+))
            (let ((id (aref *ac-id* k)))
              (if (or (= id 0) (> id *apr-count*))
                  (setq err #x80020002 at (aref *ac-at* k))
                  (progn
                    (apr-path-to id p)
                    (let ((fd (file-open p 0)))
                      (if (< fd 0)
                          (setq err (kerr fd) at (aref *ac-at* k))
                          (let ((got (file-read fd (aref *ac-dst* k) (aref *ac-len* k) (aref *ac-off* k))))
                            (say 2 "apr: read " (udec got) " of file " (udec id) " at " (hex (aref *ac-off* k) 1)
                                 " to " (hex (aref *ac-dst* k) 8))
                            (fd-close fd)))))))))
        (setq *stage-top* top)
        (setq *apr-submit* (wrap 32 (max 1 (+ *apr-submit* 1))))
        (when (/= result 0)
          (mem-write 32 result err :le)
          (mem-write 32 (+ result 4) at :le))
        (when (/= out-id 0) (mem-write 32 out-id *apr-submit* :le))
        0)))
;; (cb priority *result *id); (cb priority); (cb priority *id): priorities 0 to 6
(defposix ("sceKernelAprSubmitCommandBufferAndGetResult") (cb prio result out-id)
  (if (> prio 6) (kerr -22) (apr-run cb result out-id)))
(defposix ("sceKernelAprSubmitCommandBuffer") (cb prio)
  (if (> prio 6) (kerr -22) (apr-run cb 0 0)))
(defposix ("sceKernelAprSubmitCommandBufferAndGetId") (cb prio out-id)
  (if (or (> prio 6) (= out-id 0)) (kerr -22) (apr-run cb 0 out-id)))
;; (queue, id, udata): the AMPR event ID (filter -25) a command buffer's WriteKernelEventQueue triggers
(defhle "libkernel" "sceKernelAddAmprEvent" :ret :i32 :args ((eq :i64) (id :i32) (udata :addr)) (equeue-add eq id +evfilt-ampr+ #x21 udata))
;; the submission is done when it returns
(defposix ("sceKernelAprWaitCommandBuffer") (id) 0)
