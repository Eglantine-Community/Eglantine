;;;; xdstor.lisp - DStorage: factories, queues, requests, signals, status arrays and error records (dstorage.dll, dstorage_xs.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3): src/shims/dstorage_shim.cpp (the handle table, the queue's order and
;;;; auto-submit, the error record, the status arrays, the stats, the compression entry points), src/shims/
;;;; dstorage_guest.cpp (the layouts a title builds: DSTORAGE_QUEUE_DESC 18h bytes, DSTORAGE_REQUEST 48h bytes with the
;;;; option bits, DSTORAGE_ERROR_RECORD 80 bytes; queue capacity 80h to 2000h, source type 0 or 1), and
;;;; include/blackwall/io/dstorage_abi.h (the configuration, the stats, the streaming and page-fault records).
;;;;
;;;; Facts used, in short:
;;;; - Handles (factory, queue, status array) are u64 values from one counter from 1. An unknown handle is E_HANDLE
;;;;   (80070006h), a null pointer or a zero size E_INVALIDARG (80070057h).
;;;; - A factory has a streaming budget: 512 resident pages, 2 read-ahead pages until set. Destroy removes the handle.
;;;; - A queue keeps its entries in order. Request, signal and status entries run in that order. A request's failure
;;;;   sets the error record (the first failure only: its HRESULT, command type 1 and the name) and the queue's batch
;;;;   HRESULT, which the next status entry takes and clears. A cancelled request retires as a success, with no bytes.
;;;;   A queue submits its staged entries when they reach half its capacity, rounded up. Destroy drops the staged entries.
;;;; - A request's destination and size must be non-null and non-zero. A memory source is copied when the destination
;;;;   holds it (else E_DSTORAGE_BUFFER_TOO_SMALL, 8007007Ah). A file source needs an open file.
;;;; - A signal writes the value to its fence pointer when one is given and calls the callback (value, context).
;;;; - A status array has up to its capacity entries: done flag and HRESULT. Index past the end: IsComplete 0,
;;;;   GetHResult E_INVALIDARG.
;;;; - The error record is read and then cleared. The stats are the sums over the factory's queues.
;;;; - CompressBuffer and DecompressBuffer with format NONE copy the bytes. The other formats are the codecs of
;;;;   blackwall/io (BCPack, GDeflate, zlib) and Blackwall's own packet codec (SXCR, LZ-RLE framing).
;;;;
;;;; Ours:
;;;; - The layouts are the title's (dstorage_guest.cpp): a request's options word carries the compression, the swizzle
;;;;   and the physical bits. dstorage_abi.h (the shim's own flat ABI) has another request layout. It is not built here.
;;;;   *(unverified: which layout a console's flat dstorage.dll uses; the lead decides)*
;;;; - A zlib source (option bit 0, memory source only) is inflated by lib's zlib-inflate (RFC 1950, Adler-32 checked)
;;;;   into the staging area and copied to the destination only when the whole stream decodes, as the shim does.
;;;;   A source under 6 bytes is E_FAIL; a source of 0 bytes is S_OK with no bytes, as the guest shim answers.
;;;;   A stream that inflates past the destination is E_DSTORAGE_BUFFER_TOO_SMALL (the same answer as a memory copy
;;;;   that does not fit). *(conflict: the guest shim, dstorage_guest.cpp RunRequest, answers E_INVALIDARG for a
;;;;   memory copy that does not fit; the handle-based shim answers BUFFER_TOO_SMALL. The lead decides which one a
;;;;   title sees: this file uses BUFFER_TOO_SMALL for both.)*
;;;; - The copies are synchronous. A queue runs its staged entries at Submit or at the auto-submit point, on the caller's
;;;;   thread. WaitForIdle is therefore always S_OK, and busy is set only while a queue runs.
;;;; - The state holds 4 factories, 8 queues of 256 staged entries each (a queue holding 256 runs them first, so a
;;;;   cancel after that point misses them), and 8 status arrays of 256 entries. More is E_OUTOFMEMORY.
;;;; - Not implemented, each counted in *DS-REFUSED* by its reason:
;;;;   0 retired: a zlib request is decoded (above).
;;;;   1 retired: a GDeflate request is decoded by lib's gdeflate-decode (src/lib/gdeflate.lisp, ported from
;;;;   [GDEFLATE] and [LIBDEFLATE-GDEFLATE], both read verbatim). Its tile table is read as the Microsoft wrapper reads
;;;;   it (entry 0: the last tile's size; entries 1.. the tile starts). Blackwall [BLACKWALL2] reads every entry as an
;;;;   end offset, which the verbatim source does not do, so that reading is not followed. tileSizeIdx is not read
;;;;   (the reference ignores it; the header comment says it must be 1). The stream is decoded into the staging area
;;;;   and copied only when all of it decodes. *(unverified: no GDeflate stream from a console or a reference tool
;;;;   has been decoded here; the tests build their streams from the reader's own schedule)*
;;;;   2 BCPack stream and BCPack decompress: Blackwall's bcpack.h says the packed stream has no header (the caller gives
;;;;   the format and the block count), and its 12 or 16 rANS lanes, 128 models and tables are Blackwall's own model
;;;;   with no console source ([BLACKWALL2]). Blackwall's ROADMAP lists a real BCPack
;;;;   vector as a gap. Refused and counted.
;;;;   3 swizzled destination: the XG layout tables are not described yet.
;;;;   4 physical destination and 5 physical source: the physical page views are not connected to xmem.lisp.
;;;;   6 overlapping memory copy: the shim reads the source first; a copy in place is not described.
;;;;   7 retired: a file source reads the title's file (xfile.lisp, DStorageOpenFile); see the file notes of this header.
;;;;   8 DStorageOpenXvdFile: the XVD container is not described (Blackwall's xvd_container.cpp is a host reader).
;;;;   9 the LZ-RLE and BCPack-container (BCPK) forms and DStorageCompressBuffer's GDeflate and LZ-RLE: Blackwall's own
;;;;   framing (SXCR, BCPK), not the console's.
;;;;   10 a zlib stream whose output does not fit the staging area (256 MiB): refused, not truncated.
;;;;   The streaming and page-fault counters stay 0: they count XVD streams, and no stream can open (reason 8).
;;;;
;;;; Files: nothing in src/os/xbox opens a guest file. src/lib/xdvdfs.lisp reads an XDVDFS (XISO) image by path
;;;; (xdvd-attach, xdvd-lookup, xdvd-read), but no machine attaches one (src/sys/xsx has no disc option) and no
;;;; guest handle table exists (no CreateFile or ReadFile). The package VFS of Blackwall (src/loader/package_vfs.cpp)
;;;; is a host mount table with no guest handles either. So DStorageOpenFile, GetFileSize, CloseFile and the file
;;;; source stay refused (reason 7) until a machine attaches an image and a guest file table exists.

(in-package :os.xbox)

(defconstant +ds-e-handle+ #x80070006)
(defconstant +ds-e-invalidarg+ #x80070057)
(defconstant +ds-e-fail+ #x80004005)
(defconstant +ds-e-notimpl+ #x80004001)
(defconstant +ds-e-outofmemory+ #x8007000E)
(defconstant +ds-e-buffer-small+ #x8007007A)
(defconstant +ds-e-file-not-found+ #x80070002)

(defconstant +ds-max-fac+ 4)
(defconstant +ds-max-q+ 8)
(defconstant +ds-max-staged+ 256)
(defconstant +ds-max-st+ 8)
(defconstant +ds-max-st-cap+ 256)
(defconstant +ds-name-len+ 64)

;; the DSTORAGE_REQUEST option bits the title sets (dstorage_guest.cpp)
(defconstant +ds-opt-zlib+ 1)
(defconstant +ds-opt-swizzle-mask+ #x1FFFE0)
(defconstant +ds-opt-phys-dst+ (ash 1 21))
(defconstant +ds-opt-src-mem+ (ash 1 22))
(defconstant +ds-opt-phys-src+ (ash 1 23))
(defconstant +ds-opt-gdeflate+ (ash 1 24))
(defconstant +ds-opt-bcpack+ (ash 1 25))
(defconstant +ds-opt-compress-mask+ (logior 1 (ash 1 24) (ash 1 25)))

(declaim (type (simple-array u64 (4)) *ds-fac-h*) (type (simple-array u32 (4)) *ds-fac-res* *ds-fac-ra*)
         (type (simple-array u32 (7)) *ds-config*) (type (simple-array u32 (30)) *ds-refused*)
         (type u64 *ds-next* *ds-bytes*))
(defparameter *ds-fac-h* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *ds-fac-res* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *ds-fac-ra* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *ds-config* (make-array 7 :element-type 'u32 :initial-element 0))
(defparameter *ds-refused* (make-array 30 :element-type 'u32 :initial-element 0))
(defparameter *ds-next* 1)
(defparameter *ds-bytes* 0)

;; queues
(declaim (type (simple-array u64 (8)) *dq-h* *dq-fac* *dq-src* *dq-bytes* *dq-reqs* *dq-fail*)
         (type (simple-array u32 (8)) *dq-cap* *dq-n* *dq-busy* *dq-fcount* *dq-first* *dq-cmd* *dq-lasthr*)
         (type (simple-array s32 (8)) *dq-pri*)
         (type (simple-array u8 (512)) *dq-name* *dq-err-name*))
(defparameter *dq-h* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *dq-fac* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *dq-src* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *dq-cap* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *dq-pri* (make-array 8 :element-type 's32 :initial-element 0))
(defparameter *dq-n* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *dq-busy* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *dq-bytes* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *dq-reqs* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *dq-fail* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *dq-fcount* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *dq-first* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *dq-cmd* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *dq-lasthr* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *dq-name* (make-array 512 :element-type 'u8 :initial-element 0))
(defparameter *dq-err-name* (make-array 512 :element-type 'u8 :initial-element 0))

;; staged entries: queue Q's entry I is index Q*256+I
(declaim (type (simple-array u8 (2048)) *de-kind* *de-cancel*)
         (type (simple-array u8 (131072)) *de-name*)
         (type (simple-array u64 (2048)) *de-opt* *de-dst* *de-src* *de-off* *de-tag* *de-fence* *de-fval* *de-cb*
                                          *de-ctx* *de-st*)
         (type (simple-array u32 (2048)) *de-dsz* *de-ssz* *de-index*))
(defparameter *de-kind* (make-array 2048 :element-type 'u8 :initial-element 0))
(defparameter *de-cancel* (make-array 2048 :element-type 'u8 :initial-element 0))
(defparameter *de-name* (make-array 131072 :element-type 'u8 :initial-element 0))
(defparameter *de-opt* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-dst* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-dsz* (make-array 2048 :element-type 'u32 :initial-element 0))
(defparameter *de-src* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-off* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-ssz* (make-array 2048 :element-type 'u32 :initial-element 0))
(defparameter *de-tag* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-fence* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-fval* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-cb* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-ctx* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-st* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *de-index* (make-array 2048 :element-type 'u32 :initial-element 0))

;; status arrays
(declaim (type (simple-array u64 (8)) *ds-st-h*) (type (simple-array u32 (8)) *ds-st-cap*)
         (type (simple-array u8 (2048)) *ds-st-done*) (type (simple-array u32 (2048)) *ds-st-hr*))
(defparameter *ds-st-h* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *ds-st-cap* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *ds-st-done* (make-array 2048 :element-type 'u8 :initial-element 0))
(defparameter *ds-st-hr* (make-array 2048 :element-type 'u32 :initial-element 0))

(defun xdstor-reset ()
  (setq *ds-next* 1 *ds-bytes* 0)
  (dotimes (i +ds-max-fac+) (setf (aref *ds-fac-h* i) 0))
  (dotimes (i +ds-max-q+)
    (setf (aref *dq-h* i) 0 (aref *dq-n* i) 0 (aref *dq-busy* i) 0 (aref *dq-fcount* i) 0))
  (dotimes (i +ds-max-st+) (setf (aref *ds-st-h* i) 0))
  (dotimes (i 7) (setf (aref *ds-config* i) 0))
  (dotimes (i 30) (setf (aref *ds-refused* i) 0))
  nil)

(defun ds-fac-find (h)
  "the factory slot of handle H, -1 when there is none"
  (declare (type u64 h))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (when (/= h 0) (dotimes (i +ds-max-fac+) (when (= (aref *ds-fac-h* i) h) (setq r i))))
    r))

(defun ds-q-find (h)
  "the queue slot of handle H, -1 when there is none"
  (declare (type u64 h))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (when (/= h 0) (dotimes (i +ds-max-q+) (when (= (aref *dq-h* i) h) (setq r i))))
    r))

(defun ds-st-find (h)
  "the status array slot of handle H, -1 when there is none"
  (declare (type u64 h))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (when (/= h 0) (dotimes (i +ds-max-st+) (when (= (aref *ds-st-h* i) h) (setq r i))))
    r))

(defun ds-free-slot (arr n)
  "the first slot of the handle array ARR (N slots) that holds 0, -1 when none"
  (declare (type u32 n))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i n) (when (and (< r 0) (= (aref arr i) 0)) (setq r i)))
    r))

(defun ds-refuse (code)
  "count one refusal of reason CODE (see the header)"
  (declare (type u32 code))
  (setf (aref *ds-refused* code) (+ (aref *ds-refused* code) 1))
  +ds-e-notimpl+)

(defun ds-name-put (arr base src)
  "copy the NUL-terminated guest string at SRC (at most 63 bytes) into ARR at BASE, NUL terminated"
  (declare (type u64 src) (type u32 base))
  (let ((n 0))
    (declare (type u32 n))
    (dotimes (i +ds-name-len+) (setf (aref arr (+ base i)) 0))
    (unless (= src 0)
      (loop while (< n 63)
            do (let ((c (mem-read 8 (+ src n) :le)))
                 (declare (type u8 c))
                 (when (= c 0) (return))
                 (setf (aref arr (+ base n)) c)
                 (setq n (+ n 1)))))
    nil))

(defun ds-copy-bytes (dst src n)
  "N bytes from SRC to DST, one at a time, in order"
  (declare (type u64 dst src) (type u32 n))
  (dotimes (i n) (mem-write 8 (+ dst i) (mem-read 8 (+ src i) :le) :le))
  nil)

(defun ds-overlap-p (a na b nb)
  "1 when the ranges [A, A+NA) and [B, B+NB) share a byte"
  (declare (type u64 a b) (type u32 na nb))
  (if (and (< a (+ b nb)) (< b (+ a na))) 1 0))

(defun ds-failed-p (hr)
  "1 when HR is a failure (its high bit set)"
  (declare (type u32 hr))
  (if (>= hr #x80000000) 1 0))

(defun ds-zlib (dst dsz src ssz)
  "the RFC 1950 stream of SSZ bytes at SRC, inflated into DSZ bytes at DST -> its HRESULT; *DS-BYTES* the source bytes.
   The output is built in the staging area first, so a stream that fails leaves DST as it was."
  (declare (type u64 dst src) (type u32 dsz ssz))
  (setq *ds-bytes* ssz)
  (cond ((= ssz 0) 0)
        ((< ssz 6) +ds-e-fail+)
        (t
         (let* ((mark *stage-top*)
                (buf (if (> dsz stage-size) 0 (stage-alloc dsz))))
           (declare (type u32 mark buf))
           (if (= buf 0)
               (ds-refuse 10)
               (let ((r (zlib-inflate src ssz buf dsz)))
                 (declare (type (signed-byte 32) r))
                 (prog1 (cond ((= r fmt-e-space) +ds-e-buffer-small+)
                              ((< r 0) +ds-e-fail+)
                              (t (ds-copy-bytes dst buf r) 0))
                   (setq *stage-top* mark))))))))

(defun ds-gdeflate (dst dsz src ssz)
  "the GDeflate tile stream of SSZ bytes at SRC (lib's gdeflate-decode, [GDEFLATE], [LIBDEFLATE-GDEFLATE]) decoded into
   the staging area, copied to DST only when the whole stream decodes -> its HRESULT; *DS-BYTES* the source bytes"
  (declare (type u64 dst src) (type u32 dsz ssz))
  (setq *ds-bytes* ssz)
  (cond ((< ssz 8) +ds-e-fail+)
        (t
         (let* ((mark *stage-top*)
                (buf (if (> dsz stage-size) 0 (stage-alloc dsz))))
           (declare (type u32 mark buf))
           (if (= buf 0)
               (ds-refuse 10)
               (let ((r (lib::gdeflate-decode src ssz buf dsz)))
                 (declare (type (signed-byte 32) r))
                 (prog1 (cond ((= r fmt-e-space) +ds-e-buffer-small+)
                              ((< r 0) +ds-e-fail+)
                              (t (ds-copy-bytes dst buf r) 0))
                   (setq *stage-top* mark))))))))

(defun ds-exec (k)
  "the request of entry K carried out -> its HRESULT; *DS-BYTES* holds the source bytes it read"
  (declare (type u32 k))
  (let ((opt (aref *de-opt* k)) (dst (aref *de-dst* k)) (dsz (aref *de-dsz* k))
        (src (aref *de-src* k)) (ssz (aref *de-ssz* k)) (off (aref *de-off* k)))
    (declare (type u64 opt dst src off) (type u32 dsz ssz))
    (setq *ds-bytes* 0)
    (cond ((or (= dst 0) (= dsz 0)) +ds-e-invalidarg+)
          ((logtest opt +ds-opt-src-mem+)
           (cond ((= src 0) +ds-e-invalidarg+)
                 ((logtest opt +ds-opt-phys-src+) (ds-refuse 5))
                 ((logtest opt +ds-opt-phys-dst+) (ds-refuse 4))
                 ((logtest opt +ds-opt-swizzle-mask+) (ds-refuse 3))
                 ((logtest opt +ds-opt-compress-mask+)
                  (cond ((logtest opt +ds-opt-bcpack+) (ds-refuse 2))
                        ((logtest opt +ds-opt-gdeflate+) (ds-gdeflate dst dsz src ssz))
                        (t (ds-zlib dst dsz src ssz))))
                 ((> ssz dsz) +ds-e-buffer-small+)
                 ((= (ds-overlap-p dst dsz src ssz) 1) (ds-refuse 6))
                 (t (ds-copy-bytes dst src ssz)
                    (setq *ds-bytes* ssz)
                    0)))
          ;; a file source: the handle of DStorageOpenFile, read at the request's offset (the same refusals as memory)
          (t (cond ((logtest opt +ds-opt-phys-src+) (ds-refuse 5))
                   ((logtest opt +ds-opt-phys-dst+) (ds-refuse 4))
                   ((logtest opt +ds-opt-swizzle-mask+) (ds-refuse 3))
                   ((logtest opt +ds-opt-compress-mask+)
                    (cond ((logtest opt +ds-opt-bcpack+) (ds-refuse 2))
                          ((logtest opt +ds-opt-gdeflate+) (ds-refuse 1))
                          (t (ds-refuse 0))))
                   ((> ssz dsz) +ds-e-buffer-small+)
                   (t (let ((got (xfile-read-at src off dst ssz)))
                        (declare (type s64 got))
                        (cond ((< got 0) +ds-e-handle+)
                              ((< got ssz) +ds-e-fail+)
                              (t (setq *ds-bytes* ssz)
                                 0)))))))))

(defun ds-put-error (qi hr k)
  "a failed request of queue QI: the first failure's record, the batch HRESULT"
  (declare (type u32 qi hr k))
  (when (= (aref *dq-fcount* qi) 0)
    (setf (aref *dq-first* qi) hr (aref *dq-cmd* qi) 1)
    (dotimes (i +ds-name-len+)
      (setf (aref *dq-err-name* (+ (* qi +ds-name-len+) i)) (aref *de-name* (+ (* k +ds-name-len+) i)))))
  (setf (aref *dq-fcount* qi) (+ (aref *dq-fcount* qi) 1)
        (aref *dq-lasthr* qi) hr)
  (setf (aref *dq-fail* qi) (+ (aref *dq-fail* qi) 1))
  nil)

(defun ds-exec-entry (qi k)
  "run entry K of queue QI"
  (declare (type u32 qi k))
  (case (aref *de-kind* k)
    (0 ;; a request: a cancelled one retires as a success with no bytes
     (let ((hr (if (= (aref *de-cancel* k) 1) (progn (setq *ds-bytes* 0) 0) (ds-exec k))))
       (declare (type u32 hr))
       (if (= (ds-failed-p hr) 1)
           (ds-put-error qi hr k)
           (progn (setf (aref *dq-reqs* qi) (+ (aref *dq-reqs* qi) 1)
                        (aref *dq-bytes* qi) (+ (aref *dq-bytes* qi) *ds-bytes*))))))
    (1 ;; a signal: the fence value, then the callback (value, context)
     (when (/= (aref *de-fence* k) 0) (mem-write 64 (aref *de-fence* k) (aref *de-fval* k) :le))
     (when (/= (aref *de-cb* k) 0) (guest-call (aref *de-cb* k) (aref *de-fval* k) (aref *de-ctx* k) 0 0)))
    (2 ;; a status entry: the batch HRESULT (taken and cleared) into the array's entry
     (let ((hr (aref *dq-lasthr* qi)) (s (ds-st-find (aref *de-st* k))))
       (declare (type u32 hr) (type (signed-byte 32) s))
       (setf (aref *dq-lasthr* qi) 0)
       (when (and (>= s 0) (< (aref *de-index* k) (aref *ds-st-cap* s)))
         (setf (aref *ds-st-done* (+ (* s 256) (aref *de-index* k))) 1
               (aref *ds-st-hr* (+ (* s 256) (aref *de-index* k))) hr)))))
  nil)

(defun ds-run (qi)
  "run the staged entries of queue QI in order (an entry's callback may stage more: they run too)"
  (declare (type u32 qi))
  (when (= (aref *dq-busy* qi) 0)
    (setf (aref *dq-busy* qi) 1)
    (let ((head 0))
      (declare (type u32 head))
      (loop while (< head (aref *dq-n* qi))
            do (ds-exec-entry qi (+ (* qi 256) head))
               (setq head (+ head 1))))
    (setf (aref *dq-n* qi) 0 (aref *dq-busy* qi) 0))
  nil)

(defun ds-push (qi)
  "a new staged entry of queue QI -> its index; -1 when a running queue has no room"
  (declare (type u32 qi))
  (when (and (>= (aref *dq-n* qi) +ds-max-staged+) (= (aref *dq-busy* qi) 0))
    (ds-run qi))
  (if (>= (aref *dq-n* qi) +ds-max-staged+)
      -1
      (let ((k (+ (* qi 256) (aref *dq-n* qi))))
        (declare (type u32 k))
        (setf (aref *dq-n* qi) (+ (aref *dq-n* qi) 1))
        (setf (aref *de-cancel* k) 0)
        k)))

(defun ds-after-enqueue (qi)
  "the auto-submit point: staged entries reach half the capacity, rounded up"
  (declare (type u32 qi))
  (let ((cap (aref *dq-cap* qi)))
    (declare (type u32 cap))
    (when (and (/= cap 0) (>= (aref *dq-n* qi) (floor (+ cap 1) 2)))
      (ds-run qi)))
  nil)

;;; ---- the factory ----------------------------------------------------------------------------

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageSetConfiguration"
  (if (= config 0)
      +ds-e-invalidarg+
      (progn (dotimes (i 7) (setf (aref *ds-config* i) (mem-read 32 (+ config (* 4 i)) :le)))
             0)))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageGetConfiguration"
  (if (= out-config 0)
      +ds-e-invalidarg+
      (progn (dotimes (i 7) (mem-write 32 (+ out-config (* 4 i)) (aref *ds-config* i) :le))
             0)))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageGetFactory"
  (let ((s (ds-free-slot *ds-fac-h* +ds-max-fac+)))
    (declare (type (signed-byte 32) s))
    (cond ((= out-factory 0) +ds-e-invalidarg+)
          ((< s 0) +ds-e-outofmemory+)
          (t (setf (aref *ds-fac-h* s) *ds-next*
                   (aref *ds-fac-res* s) 512
                   (aref *ds-fac-ra* s) 2)
             (mem-write 64 out-factory *ds-next* :le)
             (setq *ds-next* (+ *ds-next* 1))
             0))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageDestroyFactory"
  (let ((s (ds-fac-find factory)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        +ds-e-handle+
        (progn (setf (aref *ds-fac-h* s) 0) 0))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageOpenFile"
  ;; the title's file on G: (xfile.lisp), read only; PATH is UTF-16 (IDStorageFactory::OpenFile takes a WCHAR*); a missing name is E_DSTORAGE_FILE_NOT_FOUND
  (cond ((or (= path 0) (= out-file 0)) +ds-e-invalidarg+)
        ((< (ds-fac-find factory) 0) +ds-e-handle+)
        (t (let ((h (xf-open path 1 #x80000000 3)))
             (declare (type u64 h))
             (if (= h +xf-invalid+)
                 (let ((err (xf-last-error)))
                   (declare (type u32 err))
                   (if (or (= err 2) (= err 3)) +ds-e-file-not-found+ +ds-e-fail+))
                 (progn (mem-write 64 out-file h :le) 0))))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageOpenXvdFile"
  (cond ((or (= xvd-path 0) (= out-file 0)) +ds-e-invalidarg+)
        ((< (ds-fac-find factory) 0) +ds-e-handle+)
        (t (ds-refuse 8))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageCloseFile"
  (if (= (xfile-close-handle file) 1) 0 +ds-e-handle+))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageGetFileSize"
  (cond ((= out-size 0) +ds-e-invalidarg+)
        (t (let ((n (xfile-size file)))
             (declare (type s64 n))
             (if (< n 0)
                 +ds-e-handle+
                 (progn (mem-write 64 out-size n :le) 0))))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageSetStreamingConfiguration"
  (let ((s (ds-fac-find factory)))
    (declare (type (signed-byte 32) s))
    (cond ((= config 0) +ds-e-invalidarg+)
          ((< s 0) +ds-e-handle+)
          (t (setf (aref *ds-fac-res* s) (mem-read 32 config :le)
                   (aref *ds-fac-ra* s) (mem-read 32 (+ config 4) :le))
             0))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageGetPageFaultStats"
  (cond ((= out-stats 0) +ds-e-invalidarg+)
        ((< (ds-fac-find factory) 0) +ds-e-handle+)
        (t ;; nine u64 counters, all 0: no XVD stream can open (reason 8)
         (dotimes (i 72) (mem-write 8 (+ out-stats i) 0 :le))
         0)))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageGetStats"
  (let ((s (ds-fac-find factory)) (bytes 0) (done 0) (failed 0) (busy 0))
    (declare (type (signed-byte 32) s) (type u64 bytes done failed) (type u32 busy))
    (cond ((= out-stats 0) +ds-e-invalidarg+)
          ((< s 0) +ds-e-handle+)
          (t (dotimes (q +ds-max-q+)
               (when (and (/= (aref *dq-h* q) 0) (= (aref *dq-fac* q) factory))
                 (setq bytes (+ bytes (aref *dq-bytes* q))
                       done (+ done (aref *dq-reqs* q))
                       failed (+ failed (aref *dq-fail* q)))
                 (when (/= (aref *dq-busy* q) 0) (setq busy (+ busy 1)))))
             (mem-write 64 out-stats bytes :le)
             (mem-write 64 (+ out-stats 8) done :le)
             (mem-write 64 (+ out-stats 16) failed :le)
             (mem-write 32 (+ out-stats 24) busy :le)
             (mem-write 32 (+ out-stats 28) 0 :le)
             0))))

;;; ---- queues ---------------------------------------------------------------------------------

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageCreateQueue"
  (cond ((or (= desc 0) (= out-queue 0)) +ds-e-invalidarg+)
        ((< (ds-fac-find factory) 0) +ds-e-handle+)
        ((> (mem-read 64 desc :le) 1) +ds-e-invalidarg+)
        ((or (< (mem-read 16 (+ desc 8) :le) #x80) (> (mem-read 16 (+ desc 8) :le) #x2000)) +ds-e-invalidarg+)
        (t
         (let ((q (ds-free-slot *dq-h* +ds-max-q+)))
           (declare (type (signed-byte 32) q))
           (if (< q 0)
               +ds-e-outofmemory+
               (progn
                 (setf (aref *dq-h* q) *ds-next*
                       (aref *dq-fac* q) factory
                       (aref *dq-src* q) (mem-read 64 desc :le)
                       (aref *dq-cap* q) (mem-read 16 (+ desc 8) :le)
                       (aref *dq-pri* q) (let ((p (mem-read 8 (+ desc 10) :le))) (if (>= p 128) (- p 256) p))
                       (aref *dq-n* q) 0 (aref *dq-busy* q) 0
                       (aref *dq-bytes* q) 0 (aref *dq-reqs* q) 0 (aref *dq-fail* q) 0
                       (aref *dq-fcount* q) 0 (aref *dq-first* q) 0 (aref *dq-cmd* q) 0 (aref *dq-lasthr* q) 0)
                 (ds-name-put *dq-name* (* q +ds-name-len+) (mem-read 64 (+ desc 16) :le))
                 (mem-write 64 out-queue *ds-next* :le)
                 (setq *ds-next* (+ *ds-next* 1))
                 0))))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageDestroyQueue"
  (let ((q (ds-q-find queue)))
    (declare (type (signed-byte 32) q))
    (if (< q 0)
        +ds-e-handle+
        ;; staged entries are dropped, as the shim's worker does
        (progn (setf (aref *dq-h* q) 0 (aref *dq-n* q) 0) 0))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageEnqueueRequest"
  (let ((q (ds-q-find queue)))
    (declare (type (signed-byte 32) q))
    (cond ((= request 0) +ds-e-invalidarg+)
          ((< q 0) +ds-e-handle+)
          (t (let ((k (ds-push q)))
               (declare (type (signed-byte 32) k))
               (if (< k 0)
                   +ds-e-fail+
                   (progn
                     (setf (aref *de-kind* k) 0
                           (aref *de-opt* k) (mem-read 64 request :le)
                           (aref *de-dst* k) (mem-read 64 (+ request 8) :le)
                           (aref *de-dsz* k) (mem-read 32 (+ request 24) :le)
                           (aref *de-src* k) (mem-read 64 (+ request 32) :le)
                           (aref *de-off* k) (mem-read 64 (+ request 40) :le)
                           (aref *de-ssz* k) (mem-read 32 (+ request 48) :le)
                           (aref *de-tag* k) (mem-read 64 (+ request 56) :le))
                     (ds-name-put *de-name* (* k +ds-name-len+) (mem-read 64 (+ request 64) :le))
                     (ds-after-enqueue q)
                     0)))))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageEnqueueSignal"
  (let ((q (ds-q-find queue)))
    (declare (type (signed-byte 32) q))
    (if (< q 0)
        +ds-e-handle+
        (let ((k (ds-push q)))
          (declare (type (signed-byte 32) k))
          (if (< k 0)
              +ds-e-fail+
              (progn
                (setf (aref *de-kind* k) 1
                      (aref *de-fence* k) fence-value-ptr
                      (aref *de-fval* k) value
                      (aref *de-cb* k) callback
                      (aref *de-ctx* k) context)
                (ds-after-enqueue q)
                0))))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageEnqueueStatus"
  (let ((q (ds-q-find queue)))
    (declare (type (signed-byte 32) q))
    (cond ((< q 0) +ds-e-handle+)
          ((< (ds-st-find status-array) 0) +ds-e-handle+)
          (t (let ((k (ds-push q)))
               (declare (type (signed-byte 32) k))
               (if (< k 0)
                   +ds-e-fail+
                   (progn
                     (setf (aref *de-kind* k) 2
                           (aref *de-st* k) status-array
                           (aref *de-index* k) index)
                     (ds-after-enqueue q)
                     0)))))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageSubmit"
  (let ((q (ds-q-find queue)))
    (declare (type (signed-byte 32) q))
    (if (< q 0)
        +ds-e-handle+
        (progn (ds-run q) 0))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageWaitForIdle"
  ;; the queue's entries ran at their submit: nothing is left to wait for
  (if (< (ds-q-find queue) 0) +ds-e-handle+ 0))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageCancelRequestsWithTag"
  (let ((q (ds-q-find queue)))
    (declare (type (signed-byte 32) q))
    (if (< q 0)
        +ds-e-handle+
        (progn
          (dotimes (i (aref *dq-n* q))
            (let ((k (+ (* q 256) i)))
              (when (and (= (aref *de-kind* k) 0) (= (logand (aref *de-tag* k) mask) value))
                (setf (aref *de-cancel* k) 1))))
          0))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageRetrieveErrorRecord"
  (let ((q (ds-q-find queue)))
    (declare (type (signed-byte 32) q))
    (cond ((= out-record 0) +ds-e-invalidarg+)
          ((< q 0) +ds-e-handle+)
          (t (mem-write 32 out-record (aref *dq-fcount* q) :le)
             (mem-write 32 (+ out-record 4) (aref *dq-first* q) :le)
             (mem-write 32 (+ out-record 8) (aref *dq-cmd* q) :le)
             (mem-write 32 (+ out-record 12) 0 :le)
             (dotimes (i +ds-name-len+)
               (mem-write 8 (+ out-record 16 i) (aref *dq-err-name* (+ (* q +ds-name-len+) i)) :le))
             (setf (aref *dq-fcount* q) 0 (aref *dq-first* q) 0 (aref *dq-cmd* q) 0)
             (dotimes (i +ds-name-len+) (setf (aref *dq-err-name* (+ (* q +ds-name-len+) i)) 0))
             0))))

;;; ---- status arrays --------------------------------------------------------------------------

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageCreateStatusArray"
  (let ((s (ds-free-slot *ds-st-h* +ds-max-st+)))
    (declare (type (signed-byte 32) s))
    (cond ((or (= capacity 0) (= out-status-array 0)) +ds-e-invalidarg+)
          ((< (ds-fac-find factory) 0) +ds-e-handle+)
          ((> capacity +ds-max-st-cap+) +ds-e-outofmemory+)
          ((< s 0) +ds-e-outofmemory+)
          (t (setf (aref *ds-st-h* s) *ds-next* (aref *ds-st-cap* s) capacity)
             (dotimes (i +ds-max-st-cap+)
               (setf (aref *ds-st-done* (+ (* s 256) i)) 0 (aref *ds-st-hr* (+ (* s 256) i)) 0))
             (mem-write 64 out-status-array *ds-next* :le)
             (setq *ds-next* (+ *ds-next* 1))
             0))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageDestroyStatusArray"
  (let ((s (ds-st-find status-array)))
    (declare (type (signed-byte 32) s))
    (if (< s 0) +ds-e-handle+ (progn (setf (aref *ds-st-h* s) 0) 0))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageIsStatusComplete"
  (let ((s (ds-st-find status-array)))
    (declare (type (signed-byte 32) s))
    (if (or (< s 0) (>= index (aref *ds-st-cap* s)))
        0
        (aref *ds-st-done* (+ (* s 256) index)))))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageGetStatusHResult"
  (let ((s (ds-st-find status-array)))
    (declare (type (signed-byte 32) s))
    (cond ((< s 0) +ds-e-handle+)
          ((>= index (aref *ds-st-cap* s)) +ds-e-invalidarg+)
          (t (aref *ds-st-hr* (+ (* s 256) index))))))

;;; ---- buffers: the NONE format is a copy; the others are the codecs' (refused, see the header) ----

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageCompressBuffer"
  (cond ((= format 0)
         (cond ((= out-compressed-size 0) +ds-e-invalidarg+)
               (t (mem-write 32 out-compressed-size src-size :le)
                  (cond ((or (= dst 0) (< dst-capacity src-size)) +ds-e-buffer-small+)
                        ((or (= src-size 0) (= src 0)) 0)
                        ((= (ds-overlap-p dst dst-capacity src src-size) 1) (ds-refuse 6))
                        (t (ds-copy-bytes dst src src-size) 0)))))
        ((= format 2) (ds-refuse 9))
        ((or (= format 1) (= format #x80)) (ds-refuse 9))
        (t +ds-e-notimpl+)))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageDecompressBuffer"
  (cond ((= format 0)
         (cond ((= out-decompressed-size 0) +ds-e-invalidarg+)
               (t (mem-write 32 out-decompressed-size src-size :le)
                  (cond ((or (= dst 0) (< dst-capacity src-size)) +ds-e-buffer-small+)
                        ((or (= src-size 0) (= src 0)) 0)
                        ((= (ds-overlap-p dst dst-capacity src src-size) 1) (ds-refuse 6))
                        (t (ds-copy-bytes dst src src-size) 0)))))
        ((= format 1) (ds-refuse 1))
        ((= format 2) (ds-refuse 2))
        ((= format #x80) (ds-refuse 9))
        (t +ds-e-notimpl+)))

(defxhle ("dstorage.dll" "dstorage_xs.dll") "DStorageDecompressBcPack"
  (cond ((or (= src 0) (= out-decompressed-size 0)) +ds-e-invalidarg+)
        (t (ds-refuse 2))))
