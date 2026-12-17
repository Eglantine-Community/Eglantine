;;;; xsave.lisp - XGameSave: providers, containers, blobs and updates, in memory (xgameruntime.dll, and the API area).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (xgameruntime_shim.cpp's XGameSave calls, xgr_api_tables.cpp's table 704C3F58):
;;;; - A name (a configuration id, a container, a blob) is a C string that is not null, not empty and not only dots,
;;;;   else E_INVALIDARG. It is kept in its sanitised form: a letter, a digit, '_', '-' and '.' stay, every other
;;;;   byte is '_'. A provider is a configuration id's store: its containers are the same for each provider of one
;;;;   configuration id. The quota is 256 MiB (268435456 bytes) less the sizes of the provider's blobs; it is never
;;;;   enforced on a write.
;;;; - CreateContainer: S_OK, also for one that exists. DeleteContainer: S_OK, also for none. A container's info:
;;;;   name and display name the sanitised name, the number of blobs, the sum of their sizes, a last modified time 0
;;;;   and needsSync false (struct: name @0, displayName @8, blobCount u32 @16, totalSize u64 @24, lastModifiedTime
;;;;   i64 @32, needsSync u8 @40; 48 bytes). The enumeration calls its callback (bool: false stops) for each
;;;;   container of the provider; ByName takes the containers whose name starts with the prefix as it is; the flat
;;;;   GetContainerInfo takes the name as it is and is E_GS_CONTAINER_NOT_IN_SYNC (80830002h) when there is none,
;;;;   the table's slot 13 and its ByName slots compare the sanitised name and say S_OK with no call.
;;;; - An update keeps its writes and deletes until it is submitted: the last write of a name wins; a delete takes a
;;;;   pending write of the name away; the submit applies the deletes, then the writes; nothing is kept before it.
;;;; - Blob data: N records of 24 bytes (name @0, size u32 @8, data @16) then, for each blob, its name with the NUL
;;;;   and its bytes; a buffer smaller than that is E_GS_PROVIDED_BUFFER_TOO_SMALL (80830007h), a blob that is not
;;;;   there E_GS_BLOB_NOT_FOUND (80830008h). The blob info: name @0, size u32 @8 (16 bytes).
;;;; - The calls with Async finish through the async engine.
;;;;
;;;; Ours, not the console's: the store is in memory, with room for 8 configurations, 64 containers, 256 blobs and a
;;;; name of 127 characters at most (a longer name is E_INVALIDARG); it is not kept after the run (Blackwall keeps it
;;;; in a folder of its host: our machine has no folder to give). XGameSaveFilesGetFolderWithUiAsync has no folder to
;;;; name: E_NOT_SUPPORTED. The state is part of a saved state. *(the in-memory store: a named limit)*

(in-package :os.xbox)

(defconstant +gs-quota+ 268435456)
(defconstant +e-gs-not-in-sync+ #x80830002)
(defconstant +e-gs-buffer-small+ #x80830007)
(defconstant +e-gs-blob-not-found+ #x80830008)
(defconstant +gs-name+ 128)
(defconstant +gs-roots+ 8)
(defconstant +gs-conts+ 64)
(defconstant +gs-blobs+ 256)
(defconstant +gs-provs+ 8)
(defconstant +gs-ctxs+ 16)
(defconstant +gs-upds+ 8)
(defconstant +gs-pend+ 16)
(defconstant +gs-hbase+ (+ +hobj-base+ #x4000))     ; provider I: +16 I, container context J: +200h +16 J, update K: +400h +16 K
(defconstant +hle-op-gs-init+ 6)
(defconstant +hle-op-gs-quota+ 7)
(defconstant +hle-op-gs-delete+ 8)
(defconstant +hle-op-gs-read+ 9)
(defconstant +hle-op-gs-submit+ 10)
(defconstant +hle-op-gs-folder+ 11)
(defconstant +hle-op-mount+ 12)                   ; xpack.lisp's MountWithUiAsync

(declaim (notinline package-mount xb-list-work))

(declaim (type (simple-array u8 (1024)) *gs-rname*) (type (simple-array u32 (8)) *gs-rlen* *gs-pref* *gs-proot*)
         (type (simple-array u8 (8192)) *gs-cname*) (type (simple-array u32 (64)) *gs-clen* *gs-croot*)
         (type (simple-array u8 (64)) *gs-cused*)
         (type (simple-array u8 (32768)) *gs-bname*) (type (simple-array u32 (256)) *gs-blen* *gs-bsize* *gs-bcont*)
         (type (simple-array u64 (256)) *gs-bdata*)
         (type (simple-array u32 (16)) *gs-xref* *gs-xcont* *gs-xprov*)
         (type (simple-array u32 (8)) *gs-uref* *gs-ucx* *gs-uwn* *gs-udn*)
         (type (simple-array u8 (16384)) *gs-wname* *gs-dname*)
         (type (simple-array u32 (128)) *gs-wlen* *gs-wsize* *gs-dlen*) (type (simple-array u64 (128)) *gs-wdata*)
         (type (simple-array u8 (128)) *gs-tmp* *gs-pre*) (type u32 *gs-tl* *gs-pl* *gs-said*)
         (type (simple-array u64 (64)) *gs-a0* *gs-a1* *gs-a2*) (type u64 *gs-info*))
(defparameter *gs-rname* (make-array 1024 :element-type 'u8 :initial-element 0))
(defparameter *gs-rlen* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *gs-pref* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *gs-proot* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *gs-cname* (make-array 8192 :element-type 'u8 :initial-element 0))
(defparameter *gs-clen* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *gs-croot* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *gs-cused* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *gs-bname* (make-array 32768 :element-type 'u8 :initial-element 0))
(defparameter *gs-blen* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *gs-bsize* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *gs-bcont* (make-array 256 :element-type 'u32 :initial-element 0))   ; the container + 1, 0: free
(defparameter *gs-bdata* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *gs-xref* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *gs-xcont* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *gs-xprov* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *gs-uref* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *gs-ucx* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *gs-uwn* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *gs-udn* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *gs-wname* (make-array 16384 :element-type 'u8 :initial-element 0))
(defparameter *gs-dname* (make-array 16384 :element-type 'u8 :initial-element 0))
(defparameter *gs-wlen* (make-array 128 :element-type 'u32 :initial-element 0))
(defparameter *gs-wsize* (make-array 128 :element-type 'u32 :initial-element 0))
(defparameter *gs-dlen* (make-array 128 :element-type 'u32 :initial-element 0))
(defparameter *gs-wdata* (make-array 128 :element-type 'u64 :initial-element 0))
(defparameter *gs-tmp* (make-array 128 :element-type 'u8 :initial-element 0))
(defparameter *gs-pre* (make-array 128 :element-type 'u8 :initial-element 0))
(defparameter *gs-tl* 0)
(defparameter *gs-pl* 0)
(defparameter *gs-said* 0)
(defparameter *gs-a0* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *gs-a1* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *gs-a2* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *gs-info* 0)

(defun xsave-reset ()
  (dotimes (i 8) (setf (aref *gs-rlen* i) 0 (aref *gs-pref* i) 0 (aref *gs-proot* i) 0 (aref *gs-uref* i) 0
                       (aref *gs-ucx* i) 0 (aref *gs-uwn* i) 0 (aref *gs-udn* i) 0))
  (dotimes (i 64) (setf (aref *gs-cused* i) 0 (aref *gs-clen* i) 0 (aref *gs-croot* i) 0))
  (dotimes (i 256) (setf (aref *gs-bcont* i) 0 (aref *gs-bsize* i) 0 (aref *gs-bdata* i) 0 (aref *gs-blen* i) 0))
  (dotimes (i 16) (setf (aref *gs-xref* i) 0 (aref *gs-xcont* i) 0 (aref *gs-xprov* i) 0))
  (dotimes (i 128) (setf (aref *gs-wlen* i) 0 (aref *gs-wdata* i) 0 (aref *gs-wsize* i) 0 (aref *gs-dlen* i) 0))
  (setq *gs-tl* 0 *gs-pl* 0 *gs-said* 0 *gs-info* 0)
  nil)

(defun gs-said ()
  "the store's limit, said once"
  (when (= *gs-said* 0)
    (setq *gs-said* 1)
    (say 1 "xgamesave: the saves are kept in memory for this run only, and a name holds 127 characters at most"))
  nil)

;;; ---- names ------------------------------------------------------------------------------------

(defun gs-sanitize (ea buf)
  "the name at EA, sanitised into the 128-byte BUF (*GS-TL* its length) -> 1; 0 for a name that is null, empty, only
   dots or longer than 127"
  (declare (type u64 ea) (type (simple-array u8 (128)) buf))
  (let ((n 0) (dots 0) (ok 1))
    (declare (type u32 n dots ok))
    (if (= ea 0)
        (setq ok 0)
        (progn
          (loop while (and (= ok 1) (/= (mem-read 8 (+ ea n)) 0))
                do (if (>= n 127)
                       (progn (gs-said) (setq ok 0))
                       (let ((c (mem-read 8 (+ ea n))))
                         (declare (type u32 c))
                         (when (= c 46) (setq dots (+ dots 1)))
                         (setf (aref buf n)
                               (if (or (and (>= c 48) (<= c 57)) (and (>= c 65) (<= c 90)) (and (>= c 97) (<= c 122))
                                       (= c 95) (= c 45) (= c 46))
                                   c 95))
                         (setq n (+ n 1)))))
          (when (or (= n 0) (= n dots)) (setq ok 0))))
    (setq *gs-tl* n)
    ok))

(defmacro gs-same (arr base len)
  "1 when the LEN bytes of ARR at BASE are *GS-TMP*"
  (let ((b (gensym)) (n (gensym)) (r (gensym)) (i (gensym)))
    `(let* ((,b ,base) (,n ,len) (,r (if (= ,n *gs-tl*) 1 0)))
       (declare (type u32 ,b ,n ,r))
       (dotimes (,i ,n) (when (/= (aref ,arr (+ ,b ,i)) (aref *gs-tmp* ,i)) (setq ,r 0)))
       ,r)))

(defmacro gs-copy-tmp (arr base)
  (let ((b (gensym)) (i (gensym)))
    `(let ((,b ,base))
       (declare (type u32 ,b))
       (dotimes (,i *gs-tl*) (setf (aref ,arr (+ ,b ,i)) (aref *gs-tmp* ,i)))
       nil)))

(defmacro gs-put-name (arr base len ea)
  "the LEN bytes of ARR at BASE written at EA with a NUL"
  (let ((b (gensym)) (n (gensym)) (e (gensym)) (i (gensym)))
    `(let ((,b ,base) (,n ,len) (,e ,ea))
       (declare (type u32 ,b ,n) (type u64 ,e))
       (dotimes (,i ,n) (mem-write 8 (+ ,e ,i) (aref ,arr (+ ,b ,i))))
       (mem-write 8 (+ ,e ,n) 0)
       nil)))

;;; ---- handles ------------------------------------------------------------------------------------

(defun gs-prov-of (h)
  "the provider slot of handle H, -1 when it is not a live one"
  (declare (type u64 h))
  (if (and (>= h +gs-hbase+) (< h (+ +gs-hbase+ (* 16 +gs-provs+))) (= (logand (- h +gs-hbase+) 15) 0)
           (> (aref *gs-pref* (ash (- h +gs-hbase+) -4)) 0))
      (ash (- h +gs-hbase+) -4)
      -1))

(defun gs-ctx-of (h)
  (declare (type u64 h))
  (let ((b (+ +gs-hbase+ #x200)))
    (if (and (>= h b) (< h (+ b (* 16 +gs-ctxs+))) (= (logand (- h b) 15) 0) (> (aref *gs-xref* (ash (- h b) -4)) 0))
        (ash (- h b) -4)
        -1)))

(defun gs-upd-of (h)
  (declare (type u64 h))
  (let ((b (+ +gs-hbase+ #x400)))
    (if (and (>= h b) (< h (+ b (* 16 +gs-upds+))) (= (logand (- h b) 15) 0) (> (aref *gs-uref* (ash (- h b) -4)) 0))
        (ash (- h b) -4)
        -1)))

(defun gs-root-of-tmp ()
  "the root (a configuration's store) named *GS-TMP*, made when new -> its index, -1 when all are used"
  (let ((r -1) (free -1))
    (declare (type (signed-byte 32) r free))
    (dotimes (i +gs-roots+)
      (cond ((= (aref *gs-rlen* i) 0) (when (< free 0) (setq free i)))
            ((and (< r 0) (= (gs-same *gs-rname* (* i +gs-name+) (aref *gs-rlen* i)) 1)) (setq r i))))
    (when (and (< r 0) (>= free 0))
      (gs-copy-tmp *gs-rname* (* free +gs-name+))
      (setf (aref *gs-rlen* free) *gs-tl*)
      (setq r free))
    r))

(defun gs-new-provider (user config)
  "a provider of the configuration id CONFIG -> its handle, or an HRESULT's negative: -1 invalid, -2 no room"
  (declare (type u64 user config))
  (let ((h -1) (slot -1))
    (declare (type (signed-byte 64) h) (type (signed-byte 32) slot))
    (if (or (= user 0) (= (gs-sanitize config *gs-tmp*) 0))
        (setq h -1)
        (let ((root (gs-root-of-tmp)))
          (dotimes (i +gs-provs+) (when (and (< slot 0) (= (aref *gs-pref* i) 0)) (setq slot i)))
          (if (or (< root 0) (< slot 0))
              (setq h -2)
              (progn (setf (aref *gs-pref* slot) 1 (aref *gs-proot* slot) root)
                     (setq h (+ +gs-hbase+ (* 16 slot)))))))
    h))

(defun gs-used-by-root (root)
  "the bytes of the blobs of the root's containers"
  (declare (type u32 root))
  (let ((n 0))
    (declare (type u64 n))
    (dotimes (b +gs-blobs+)
      (when (and (> (aref *gs-bcont* b) 0) (= (aref *gs-croot* (- (aref *gs-bcont* b) 1)) root))
        (setq n (+ n (aref *gs-bsize* b)))))
    n))

(defun gs-quota (root)
  (declare (type u32 root))
  (let ((u (gs-used-by-root root))) (if (>= u +gs-quota+) 0 (- +gs-quota+ u))))

(defun gs-find-container (root)
  "the container named *GS-TMP* of ROOT -> its index, -1 when there is none"
  (declare (type u32 root))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (c +gs-conts+)
      (when (and (< r 0) (= (aref *gs-cused* c) 1) (= (aref *gs-croot* c) root)
                 (= (gs-same *gs-cname* (* c +gs-name+) (aref *gs-clen* c)) 1))
        (setq r c)))
    r))

(defun gs-make-container (root)
  "the container named *GS-TMP* of ROOT, made when new -> its index, -1 when all are used"
  (declare (type u32 root))
  (let ((c (gs-find-container root)) (free -1))
    (declare (type (signed-byte 32) c free))
    (when (< c 0)
      (dotimes (i +gs-conts+) (when (and (< free 0) (= (aref *gs-cused* i) 0)) (setq free i)))
      (when (>= free 0)
        (gs-copy-tmp *gs-cname* (* free +gs-name+))
        (setf (aref *gs-cused* free) 1 (aref *gs-clen* free) *gs-tl* (aref *gs-croot* free) root)
        (setq c free)))
    c))

(defun gs-find-blob (c)
  "the blob named *GS-TMP* of container C -> its index, -1 when there is none"
  (declare (type u32 c))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (b +gs-blobs+)
      (when (and (< r 0) (= (aref *gs-bcont* b) (+ c 1)) (= (gs-same *gs-bname* (* b +gs-name+) (aref *gs-blen* b)) 1))
        (setq r b)))
    r))

(defun gs-drop-blob (b)
  (declare (type u32 b))
  (when (/= (aref *gs-bdata* b) 0) (heap-free (aref *gs-bdata* b)))
  (setf (aref *gs-bcont* b) 0 (aref *gs-bdata* b) 0 (aref *gs-bsize* b) 0 (aref *gs-blen* b) 0)
  nil)

(defun gs-delete-container (c)
  (declare (type u32 c))
  (dotimes (b +gs-blobs+) (when (= (aref *gs-bcont* b) (+ c 1)) (gs-drop-blob b)))
  (setf (aref *gs-cused* c) 0 (aref *gs-clen* c) 0)
  nil)

(defun gs-set-blob (c len data size)
  "the blob named *GS-TMP* of container C written with SIZE bytes of the heap block DATA (kept) -> 1, 0 when all are used"
  (declare (type u32 c len size) (type u64 data))
  (let ((b (gs-find-blob c)) (free -1) (ok 1))
    (declare (type (signed-byte 32) b free) (type u32 ok))
    (when (< b 0)
      (dotimes (i +gs-blobs+) (when (and (< free 0) (= (aref *gs-bcont* i) 0)) (setq free i)))
      (if (>= free 0)
          (progn (gs-copy-tmp *gs-bname* (* free +gs-name+))
                 (setf (aref *gs-blen* free) len (aref *gs-bcont* free) (+ c 1) (aref *gs-bdata* free) 0)
                 (setq b free))
          (setq ok 0)))
    (when (>= b 0)
      (when (/= (aref *gs-bdata* b) 0) (heap-free (aref *gs-bdata* b)))
      (setf (aref *gs-bdata* b) data (aref *gs-bsize* b) size))
    ok))

;;; ---- the info structs and the enumerations -------------------------------------------------------

(defun gs-scratch ()
  "the block the callbacks' info lives in (48 bytes, then a name) -> its address, 0 when the heap is full"
  (when (= *gs-info* 0) (setq *gs-info* (heap-alloc 192)))
  *gs-info*)

(defmacro gs-match (arr base len exact)
  "1 when the name of ARR at BASE (LEN bytes) is *GS-PRE* (EXACT) or starts with it"
  (let ((b (gensym)) (n (gensym)) (x (gensym)) (r (gensym)) (i (gensym)))
    `(let* ((,b ,base) (,n ,len) (,x ,exact) (,r (if (= ,x 1) (if (= ,n *gs-pl*) 1 0) (if (>= ,n *gs-pl*) 1 0))))
       (declare (type u32 ,b ,n ,x ,r))
       (dotimes (,i *gs-pl*) (when (and (= ,r 1) (/= (aref ,arr (+ ,b ,i)) (aref *gs-pre* ,i))) (setq ,r 0)))
       ,r)))

(defun gs-prefix (ea sanitise)
  "the prefix at EA into *GS-PRE* (as it is, or SANITISE: as a name; at most 127 bytes) -> 1, 0 when it is a bad name"
  (declare (type u64 ea) (type u32 sanitise))
  (let ((n 0) (ok 1))
    (declare (type u32 n ok))
    (if (= sanitise 1)
        (progn (setq ok (gs-sanitize ea *gs-tmp*))
               (when (= ok 1) (dotimes (i *gs-tl*) (setf (aref *gs-pre* i) (aref *gs-tmp* i))) (setq n *gs-tl*)))
        (progn (loop while (and (< n 127) (/= ea 0) (/= (mem-read 8 (+ ea n)) 0))
                     do (setf (aref *gs-pre* n) (mem-read 8 (+ ea n))) (setq n (+ n 1)))))
    (setq *gs-pl* n)
    ok))

(defun gs-enum-containers (ps exact ctx cb)
  "the containers of provider slot PS that match *GS-PRE* given to CB(info, CTX) while it says true -> how many were given"
  (declare (type u32 ps exact) (type u64 ctx cb))
  (let ((sc (gs-scratch)) (given 0) (go 1))
    (declare (type u64 sc) (type u32 given go))
    (unless (= sc 0)
      (dotimes (c +gs-conts+)
        (when (and (= go 1) (= (aref *gs-cused* c) 1) (= (aref *gs-croot* c) (aref *gs-proot* ps))
                   (= (gs-match *gs-cname* (* c +gs-name+) (aref *gs-clen* c) exact) 1))
          (let ((blobs 0) (total 0))
            (declare (type u32 blobs) (type u64 total))
            (dotimes (b +gs-blobs+)
              (when (= (aref *gs-bcont* b) (+ c 1)) (setq blobs (+ blobs 1) total (+ total (aref *gs-bsize* b)))))
            (gs-put-name *gs-cname* (* c +gs-name+) (aref *gs-clen* c) (+ sc 48))
            (mem-write 64 sc (+ sc 48) :le) (mem-write 64 (+ sc 8) (+ sc 48) :le)
            (mem-write 32 (+ sc 16) blobs :le) (mem-write 32 (+ sc 20) 0 :le)
            (mem-write 64 (+ sc 24) total :le) (mem-write 64 (+ sc 32) 0 :le)
            (mem-write 64 (+ sc 40) 0 :le)
            (setq given (+ given 1))
            (when (= (logand (guest-call cb sc ctx 0 0) 255) 0) (setq go 0))))))
    given))

(defun gs-enum-blobs (c exact ctx cb)
  "the blobs of container C that match *GS-PRE* given to CB(info, CTX) while it says true"
  (declare (type u32 c exact) (type u64 ctx cb))
  (let ((sc (gs-scratch)) (go 1))
    (declare (type u64 sc) (type u32 go))
    (unless (= sc 0)
      (dotimes (b +gs-blobs+)
        (when (and (= go 1) (= (aref *gs-bcont* b) (+ c 1))
                   (= (gs-match *gs-bname* (* b +gs-name+) (aref *gs-blen* b) exact) 1))
          (gs-put-name *gs-bname* (* b +gs-name+) (aref *gs-blen* b) (+ sc 48))
          (mem-write 64 sc (+ sc 48) :le) (mem-write 32 (+ sc 8) (aref *gs-bsize* b) :le)
          (mem-write 32 (+ sc 12) 0 :le)
          (when (= (logand (guest-call cb sc ctx 0 0) 255) 0) (setq go 0)))))
    0))

;;; ---- providers --------------------------------------------------------------------------------

(defun gs-init-hr (h)
  (declare (type (signed-byte 64) h))
  (cond ((= h -1) +e-invalidarg+) ((= h -2) +e-outofmemory+) (t 0)))

(defxhle "xgameruntime.dll" "XGameSaveInitializeProvider"
  (if (= provider 0)
      +e-invalidarg+
      (let ((h (gs-new-provider requesting-user configuration-id)))
        (if (< h 0)
            (gs-init-hr h)
            (progn (mem-write 64 provider h :le) 0)))))

(defxhle "xgameruntime.dll" "XGameSaveInitializeProviderAsync"
  (let ((hr (hle-async async +hle-op-gs-init+)))
    (when (= hr 0)
      (setf (aref *gs-a0* *xgr-begun*) requesting-user (aref *gs-a1* *xgr-begun*) configuration-id))
    hr))

(defxhle "xgameruntime.dll" "XGameSaveInitializeProviderResult"
  (if (= provider 0)
      +e-invalidarg+
      (let ((st (hle-async-result async)))
        (when (= st 0) (mem-write 64 provider *xgr-result* :le))
        st)))

(defxhle "xgameruntime.dll" "XGameSaveCloseProvider"
  (let ((p (gs-prov-of provider)))
    (when (>= p 0) (setf (aref *gs-pref* p) (- (aref *gs-pref* p) 1)))
    0))

(defxhle "xgameruntime.dll" "XGameSaveGetRemainingQuota"
  (let ((p (gs-prov-of provider)))
    (if (or (< p 0) (= remaining-quota 0))
        +e-invalidarg+
        (progn (mem-write 64 remaining-quota (gs-quota (aref *gs-proot* p)) :le) 0))))

(defxhle "xgameruntime.dll" "XGameSaveGetRemainingQuotaAsync"
  (if (< (gs-prov-of provider) 0)
      +e-invalidarg+
      (let ((hr (hle-async async +hle-op-gs-quota+)))
        (when (= hr 0) (setf (aref *gs-a0* *xgr-begun*) provider))
        hr)))

(defxhle "xgameruntime.dll" "XGameSaveGetRemainingQuotaResult"
  (if (= remaining-quota 0)
      +e-invalidarg+
      (let ((st (hle-async-result async)))
        (when (= st 0) (mem-write 64 remaining-quota *xgr-result* :le))
        st)))

(defxhle "xgameruntime.dll" "XGameSaveFilesGetRemainingQuota"
  (if (or (= user-context 0) (= remaining-quota 0))
      +e-invalidarg+
      (progn (mem-write 64 remaining-quota 0 :le)
             (if (= (gs-sanitize configuration-id *gs-tmp*) 0)
                 +e-invalidarg+
                 (let ((root (gs-root-of-tmp)))
                   (if (< root 0)
                       +e-outofmemory+
                       (progn (mem-write 64 remaining-quota (gs-quota root) :le) 0)))))))

(defxhle "xgameruntime.dll" "XGameSaveFilesGetFolderWithUiAsync"
  (if (or (= requesting-user 0) (= (gs-sanitize configuration-id *gs-tmp*) 0))
      +e-invalidarg+
      (hle-async async +hle-op-gs-folder+)))

;; the saves have no folder of the host's to name (the file's head)
(defxhle "xgameruntime.dll" "XGameSaveFilesGetFolderWithUiResult"
  (hle-async-result async))

;;; ---- containers -------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XGameSaveCreateContainer"
  (let ((p (gs-prov-of provider)))
    (cond ((or (< p 0) (= container-context 0)) +e-invalidarg+)
          ((= (gs-sanitize name *gs-tmp*) 0) +e-invalidarg+)
          (t (let ((c (gs-make-container (aref *gs-proot* p))) (slot -1))
               (declare (type (signed-byte 32) c slot))
               (dotimes (i +gs-ctxs+) (when (and (< slot 0) (= (aref *gs-xref* i) 0)) (setq slot i)))
               (if (or (< c 0) (< slot 0))
                   +e-outofmemory+
                   (progn (setf (aref *gs-xref* slot) 1 (aref *gs-xcont* slot) c (aref *gs-xprov* slot) p
                                (aref *gs-pref* p) (+ (aref *gs-pref* p) 1))
                          (mem-write 64 container-context (+ +gs-hbase+ #x200 (* 16 slot)) :le)
                          0)))))))

(defxhle "xgameruntime.dll" "XGameSaveCloseContainer"
  (let ((x (gs-ctx-of context)))
    (when (>= x 0)
      (setf (aref *gs-xref* x) 0)
      (let ((p (aref *gs-xprov* x)))
        (when (> (aref *gs-pref* p) 0) (setf (aref *gs-pref* p) (- (aref *gs-pref* p) 1)))))
    0))

(defun gs-delete-named (p name)
  "the container NAME of provider slot P removed -> an HRESULT (S_OK when there is none)"
  (declare (type u32 p) (type u64 name))
  (if (= (gs-sanitize name *gs-tmp*) 0)
      +e-invalidarg+
      (let ((c (gs-find-container (aref *gs-proot* p))))
        (when (>= c 0) (gs-delete-container (wrap 32 c)))
        0)))

(defxhle "xgameruntime.dll" "XGameSaveDeleteContainer"
  (let ((p (gs-prov-of provider)))
    (if (< p 0) +e-invalidarg+ (gs-delete-named (wrap 32 p) name))))

(defxhle "xgameruntime.dll" "XGameSaveDeleteContainerAsync"
  (let ((p (gs-prov-of provider)))
    (if (or (< p 0) (= (gs-sanitize name *gs-tmp*) 0))
        +e-invalidarg+
        (let ((hr (hle-async async +hle-op-gs-delete+)))
          (when (= hr 0)
            (setf (aref *gs-a0* *xgr-begun*) provider)
            ;; the name is kept as the sanitised bytes in a heap block, the work finds it there
            (let ((blk (heap-alloc 128)))
              (unless (= blk 0)
                (dotimes (i *gs-tl*) (mem-write 8 (+ blk i) (aref *gs-tmp* i)))
                (setf (aref *gs-a1* *xgr-begun*) blk))))
          hr))))

(defxhle "xgameruntime.dll" "XGameSaveDeleteContainerResult"
  (hle-async-result async))

(defxhle "xgameruntime.dll" "XGameSaveEnumerateContainerInfo"
  (let ((p (gs-prov-of provider)))
    (if (or (< p 0) (= callback 0))
        +e-invalidarg+
        (progn (setq *gs-pl* 0)
               (gs-enum-containers (wrap 32 p) 0 context callback)
               0))))

(defxhle "xgameruntime.dll" "XGameSaveEnumerateContainerInfoByName"
  (let ((p (gs-prov-of provider)))
    (if (or (< p 0) (= callback 0))
        +e-invalidarg+
        (progn (gs-prefix container-name-prefix 0)
               (gs-enum-containers (wrap 32 p) 0 context callback)
               0))))

(defxhle "xgameruntime.dll" "XGameSaveGetContainerInfo"
  (let ((p (gs-prov-of provider)))
    (cond ((or (< p 0) (= callback 0) (= container-name 0) (= (mem-read 8 container-name) 0)) +e-invalidarg+)
          (t (gs-prefix container-name 0)
             (if (= (gs-enum-containers (wrap 32 p) 1 context callback) 0) +e-gs-not-in-sync+ 0)))))

;;; ---- blobs: info and data ---------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XGameSaveEnumerateBlobInfo"
  (let ((x (gs-ctx-of container)))
    (if (or (< x 0) (= callback 0))
        +e-invalidarg+
        (progn (setq *gs-pl* 0) (gs-enum-blobs (aref *gs-xcont* x) 0 context callback)))))

(defxhle "xgameruntime.dll" "XGameSaveEnumerateBlobInfoByName"
  (let ((x (gs-ctx-of container)))
    (if (or (< x 0) (= callback 0))
        +e-invalidarg+
        (progn (gs-prefix blob-name-prefix 0) (gs-enum-blobs (aref *gs-xcont* x) 0 context callback)))))

(defun gs-read-size (c names count)
  "the bytes the blob data of the COUNT names at NAMES of container C takes -> them, or 4000000000000001h for a bad
   name, 4000000000000002h for a blob that is not there"
  (declare (type u32 c count) (type u64 names))
  (let ((total (* 24 count)) (bad 0))
    (declare (type u64 total) (type u32 bad))
    (dotimes (i count)
      (when (= bad 0)
        (let ((n (mem-read 64 (+ names (* 8 i)) :le)))
          (if (= (gs-sanitize n *gs-tmp*) 0)
              (setq bad 1)
              (let ((b (gs-find-blob c)))
                (if (< b 0)
                    (setq bad 2)
                    (setq total (+ total *gs-tl* 1 (aref *gs-bsize* b)))))))))
    (if (= bad 0) total (+ #x4000000000000000 bad))))

(defun gs-read-fill (c names count base)
  "the blob data written at BASE (records, then name and bytes for each)"
  (declare (type u32 c count) (type u64 names base))
  (let ((at (+ base (* 24 count))))
    (declare (type u64 at))
    (dotimes (i count)
      (let ((n (mem-read 64 (+ names (* 8 i)) :le)))
        (gs-sanitize n *gs-tmp*)
        (let* ((b (gs-find-blob c)) (rec (+ base (* 24 i))) (sz (aref *gs-bsize* b)))
          (gs-put-name *gs-bname* (* b +gs-name+) (aref *gs-blen* b) at)
          (mem-write 64 rec at :le) (mem-write 32 (+ rec 8) sz :le) (mem-write 32 (+ rec 12) 0 :le)
          (setq at (+ at (aref *gs-blen* b) 1))
          (mem-write 64 (+ rec 16) at :le)
          (when (> sz 0) (guest-move (wrap 32 at) (wrap 32 (aref *gs-bdata* b)) sz))
          (setq at (+ at sz)))))
    nil))

(defun gs-hr-of-read (n)
  (declare (type u64 n))
  (cond ((= n #x4000000000000001) +e-invalidarg+) ((= n #x4000000000000002) +e-gs-blob-not-found+) (t 0)))

(defxhle "xgameruntime.dll" "XGameSaveReadBlobData"
  (let ((x (gs-ctx-of container)))
    (if (or (< x 0) (= blob-names 0) (= count-of-blobs 0) (= blob-data 0))
        +e-invalidarg+
        (let* ((count (mem-read 32 count-of-blobs :le)) (c (aref *gs-xcont* x)))
          (if (< blobs-size (* 24 count))
              +e-gs-buffer-small+
              (let ((total (gs-read-size c blob-names count)))
                (cond ((>= total #x4000000000000000) (gs-hr-of-read total))
                      ((< blobs-size total) +e-gs-buffer-small+)
                      (t (gs-read-fill c blob-names count blob-data) 0))))))))

(defxhle "xgameruntime.dll" "XGameSaveReadBlobDataAsync"
  (let ((x (gs-ctx-of container)))
    (if (or (< x 0) (= blob-names 0))
        +e-invalidarg+
        (let ((total (gs-read-size (aref *gs-xcont* x) blob-names count-of-blobs)))
          (if (= total #x4000000000000001)
              +e-invalidarg+
              (let ((hr (hle-async async +hle-op-gs-read+)))
                (when (= hr 0)
                  (setf (aref *gs-a0* *xgr-begun*) container (aref *gs-a1* *xgr-begun*) blob-names
                        (aref *gs-a2* *xgr-begun*) count-of-blobs))
                hr))))))

(defxhle "xgameruntime.dll" "XGameSaveReadBlobDataResult"
  (if (or (= blob-data 0) (= count-of-blobs 0))
      +e-invalidarg+
      (let ((s (async-of async)))
        (if (< s 0)
            (block-status async)
            (progn
              (async-wait (wrap 32 s))
              (let ((st (aref *as-status* s)) (size (aref *as-size* s)) (p (aref *as-result* s)))
                (cond ((= st +e-pending+) st)
                      ((hr-failed-p st) (async-cleanup (wrap 32 s)) st)
                      ((< blobs-size size) +e-gs-buffer-small+)
                      (t (let ((n (mem-read 64 p :le)))
                           (declare (type u64 n))
                           ;; the payload's first eightbyte is the count, the blob data follows
                           (guest-move (wrap 32 blob-data) (wrap 32 (+ p 8)) (wrap 32 (- size 8)))
                           (dotimes (i n)
                             (let ((rec (+ blob-data (* 24 i))))
                               (mem-write 64 rec (+ (mem-read 64 rec :le) (- blob-data (+ p 8))) :le)
                               (mem-write 64 (+ rec 16) (+ (mem-read 64 (+ rec 16) :le) (- blob-data (+ p 8))) :le)))
                           (mem-write 32 count-of-blobs n :le)
                           (async-cleanup (wrap 32 s))
                           0)))))))))

;;; ---- updates ------------------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XGameSaveCreateUpdate"
  (let ((x (gs-ctx-of container)) (slot -1))
    (declare (type (signed-byte 32) slot))
    (dotimes (i +gs-upds+) (when (and (< slot 0) (= (aref *gs-uref* i) 0)) (setq slot i)))
    (cond ((or (< x 0) (= update-context 0) (= display-name 0)) +e-invalidarg+)
          ((< slot 0) +e-outofmemory+)
          (t (setf (aref *gs-uref* slot) 1 (aref *gs-ucx* slot) x (aref *gs-uwn* slot) 0 (aref *gs-udn* slot) 0)
             (mem-write 64 update-context (+ +gs-hbase+ #x400 (* 16 slot)) :le)
             0))))

(defun gs-update-free (k)
  "the pending writes of update K given back"
  (declare (type u32 k))
  (dotimes (j (aref *gs-uwn* k))
    (let ((e (+ (* k +gs-pend+) j)))
      (when (/= (aref *gs-wdata* e) 0) (heap-free (aref *gs-wdata* e)) (setf (aref *gs-wdata* e) 0))))
  (setf (aref *gs-uwn* k) 0 (aref *gs-udn* k) 0)
  nil)

(defxhle "xgameruntime.dll" "XGameSaveCloseUpdate"
  (let ((k (gs-upd-of context)))
    (when (>= k 0) (gs-update-free (wrap 32 k)) (setf (aref *gs-uref* k) 0))
    0))

(defun gs-pend-find (k)
  "the pending write of update K named *GS-TMP* -> its entry, -1 when none"
  (declare (type u32 k))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (j (aref *gs-uwn* k))
      (let ((e (+ (* k +gs-pend+) j)))
        (when (and (< r 0) (= (gs-same *gs-wname* (* e +gs-name+) (aref *gs-wlen* e)) 1)) (setq r e))))
    r))

(defxhle "xgameruntime.dll" "XGameSaveSubmitBlobWrite"
  (let ((k (gs-upd-of update-context)))
    (cond ((< k 0) +e-invalidarg+)
          ((= (gs-sanitize blob-name *gs-tmp*) 0) +e-invalidarg+)
          ((and (= data 0) (/= byte-count 0)) +e-invalidarg+)
          (t (let ((e (gs-pend-find (wrap 32 k))) (blk (if (= byte-count 0) 0 (heap-alloc byte-count))))
               (declare (type (signed-byte 32) e) (type u64 blk))
               (cond ((and (/= byte-count 0) (= blk 0)) +e-outofmemory+)
                     ((and (< e 0) (>= (aref *gs-uwn* k) +gs-pend+)) (when (/= blk 0) (heap-free blk)) +e-outofmemory+)
                     (t (when (/= byte-count 0) (guest-move (wrap 32 blk) (wrap 32 data) (wrap 32 byte-count)))
                        (if (>= e 0)
                            (when (/= (aref *gs-wdata* e) 0) (heap-free (aref *gs-wdata* e)))
                            (progn (setq e (+ (* k +gs-pend+) (aref *gs-uwn* k)))
                                   (setf (aref *gs-uwn* k) (+ (aref *gs-uwn* k) 1))
                                   (gs-copy-tmp *gs-wname* (* e +gs-name+))
                                   (setf (aref *gs-wlen* e) *gs-tl*)))
                        (setf (aref *gs-wdata* e) blk (aref *gs-wsize* e) byte-count)
                        0)))))))

(defxhle "xgameruntime.dll" "XGameSaveSubmitBlobDelete"
  (let ((k (gs-upd-of update-context)))
    (cond ((< k 0) +e-invalidarg+)
          ((= (gs-sanitize blob-name *gs-tmp*) 0) +e-invalidarg+)
          (t (let ((e (gs-pend-find (wrap 32 k))))
               (declare (type (signed-byte 32) e))
               ;; a pending write of the name is taken away: its entry becomes the last one's
               (when (>= e 0)
                 (when (/= (aref *gs-wdata* e) 0) (heap-free (aref *gs-wdata* e)))
                 (let ((last (+ (* k +gs-pend+) (aref *gs-uwn* k) -1)))
                   (setf (aref *gs-wdata* e) (aref *gs-wdata* last) (aref *gs-wsize* e) (aref *gs-wsize* last)
                         (aref *gs-wlen* e) (aref *gs-wlen* last) (aref *gs-wdata* last) 0)
                   (dotimes (i +gs-name+) (setf (aref *gs-wname* (+ (* e +gs-name+) i)) (aref *gs-wname* (+ (* last +gs-name+) i)))))
                 (setf (aref *gs-uwn* k) (- (aref *gs-uwn* k) 1)))
               (if (>= (aref *gs-udn* k) +gs-pend+)
                   +e-outofmemory+
                   (let ((d (+ (* k +gs-pend+) (aref *gs-udn* k))))
                     (gs-copy-tmp *gs-dname* (* d +gs-name+))
                     (setf (aref *gs-dlen* d) *gs-tl* (aref *gs-udn* k) (+ (aref *gs-udn* k) 1))
                     0)))))))

(defun gs-submit (k)
  "update K applied: the deletes, then the writes; it is empty after -> an HRESULT"
  (declare (type u32 k))
  (let ((c (aref *gs-ucx* k)) (hr 0))
    (declare (type u32 c) (type u32 hr))
    (let ((cont (aref *gs-xcont* c)))
      (declare (type u32 cont))
      (dotimes (j (aref *gs-udn* k))
        (let ((d (+ (* k +gs-pend+) j)))
          (dotimes (i (aref *gs-dlen* d)) (setf (aref *gs-tmp* i) (aref *gs-dname* (+ (* d +gs-name+) i))))
          (setq *gs-tl* (aref *gs-dlen* d))
          (let ((b (gs-find-blob cont))) (when (>= b 0) (gs-drop-blob (wrap 32 b))))))
      (dotimes (j (aref *gs-uwn* k))
        (let ((e (+ (* k +gs-pend+) j)))
          (dotimes (i (aref *gs-wlen* e)) (setf (aref *gs-tmp* i) (aref *gs-wname* (+ (* e +gs-name+) i))))
          (setq *gs-tl* (aref *gs-wlen* e))
          (if (= (gs-set-blob cont (aref *gs-wlen* e) (aref *gs-wdata* e) (aref *gs-wsize* e)) 1)
              (setf (aref *gs-wdata* e) 0)       ; the store holds the block now
              (setq hr +e-fail+)))))
    (gs-update-free k)
    hr))

(defxhle "xgameruntime.dll" "XGameSaveSubmitUpdate"
  (let ((k (gs-upd-of update-context)))
    (if (< k 0) +e-invalidarg+ (gs-submit (wrap 32 k)))))

(defxhle "xgameruntime.dll" "XGameSaveSubmitUpdateAsync"
  (if (< (gs-upd-of update-context) 0)
      +e-invalidarg+
      (let ((hr (hle-async async +hle-op-gs-submit+)))
        (when (= hr 0) (setf (aref *gs-a0* *xgr-begun*) update-context))
        hr)))

(defxhle "xgameruntime.dll" "XGameSaveSubmitUpdateResult"
  (hle-async-result async))

;;; ---- the work of the async operations (xuserx.lisp's xgr-hle-work calls this) -------------------------

(defun gs-work (s)
  "the DoWork of the XGameSave operation S -> 1 when it was one"
  (declare (type u32 s))
  (let ((op (aref *as-op* s)) (a0 (aref *gs-a0* s)) (a1 (aref *gs-a1* s)) (a2 (aref *gs-a2* s)))
    (declare (type u32 op) (type u64 a0 a1 a2))
    (case op
      (6 (let ((h (gs-new-provider a0 a1)))
           (if (< h 0)
               (async-complete s (gs-init-hr h) 0)
               (progn (setf (aref *as-result* s) h) (async-complete s 0 8))))
         1)
      (7 (let ((p (gs-prov-of a0)))
           (if (< p 0)
               (async-complete s +e-invalidarg+ 0)
               (progn (setf (aref *as-result* s) (gs-quota (aref *gs-proot* p))) (async-complete s 0 8))))
         1)
      (8 (let ((p (gs-prov-of a0)))
           (if (< p 0)
               (async-complete s +e-invalidarg+ 0)
               (progn
                 (dotimes (i 128) (setf (aref *gs-tmp* i) (mem-read 8 (+ a1 i))))
                 (setq *gs-tl* (cstr-len (wrap 32 a1) 127))
                 (let ((c (gs-find-container (aref *gs-proot* p)))) (when (>= c 0) (gs-delete-container (wrap 32 c))))
                 (async-complete s 0 0)))
           (when (/= a1 0) (heap-free a1)))
         1)
      (9 (let ((x (gs-ctx-of a0)))
           (if (< x 0)
               (async-complete s +e-invalidarg+ 0)
               (let ((total (gs-read-size (aref *gs-xcont* x) a1 (wrap 32 a2))))
                 (if (>= total #x4000000000000000)
                     (async-complete s (gs-hr-of-read total) 0)
                     (let ((p (heap-alloc (+ total 8))))
                       (if (= p 0)
                           (async-complete s +e-outofmemory+ 0)
                           (progn (mem-write 64 p a2 :le)
                                  (gs-read-fill (aref *gs-xcont* x) a1 (wrap 32 a2) (+ p 8))
                                  (setf (aref *as-result* s) p)
                                  (async-complete s 0 (+ total 8)))))))))
         1)
      (10 (let ((k (gs-upd-of a0)))
            (async-complete s (if (< k 0) +e-invalidarg+ (gs-submit (wrap 32 k))) 0))
          1)
      (11 (async-complete s +e-not-supported+ 0) 1)
      (14 (xb-list-work s) 1)
      (13 (if (= a0 0)
              (async-complete s +e-outofmemory+ 0)
              (progn (setf (aref *as-result* s) a0) (async-complete s 0 a1)))
          1)
      (12 (let ((m (package-mount a0)))
            (if (= m 0)
                (async-complete s +e-outofmemory+ 0)
                (progn (setf (aref *as-result* s) m) (async-complete s 0 8))))
          1)
      (otherwise 0))))

;;; ---- the API area: XGameSave's interface (slot order [BLACKWALL2]) ---------------------------------------

(defxarea :gamesave ("704C3F58-E629-4CC2-B197-30511B996FE2" "704C3F58-E629-4CC2-B197-30511B996EE2")
  "XGameSaveInitializeProvider" "XGameSaveInitializeProviderAsync" "XGameSaveInitializeProviderResult"
  "XGameSaveCloseProvider" "XGameSaveGetRemainingQuota" "XGameSaveGetRemainingQuotaAsync"
  "XGameSaveGetRemainingQuotaResult" "XGameSaveDeleteContainer" "XGameSaveDeleteContainerAsync"
  "XGameSaveDeleteContainerResult"
  (:method "GetContainerInfo" ((provider :addr) (container-name :addr) (context :addr) (callback :addr))
    (let ((p (gs-prov-of provider)))
      (cond ((or (< p 0) (= callback 0) (= container-name 0) (= (mem-read 8 container-name) 0)) +e-invalidarg+)
            (t (gs-prefix container-name 1)
               (gs-enum-containers (wrap 32 p) 1 context callback)
               0))))
  "XGameSaveEnumerateContainerInfo"
  (:method "EnumerateContainerInfoByName" ((provider :addr) (container-name-prefix :addr) (context :addr) (callback :addr))
    (let ((p (gs-prov-of provider)))
      (if (or (< p 0) (= callback 0))
          +e-invalidarg+
          (progn (gs-prefix container-name-prefix 1)
                 (gs-enum-containers (wrap 32 p) 0 context callback)
                 0))))
  "XGameSaveCreateContainer" "XGameSaveCloseContainer" "XGameSaveEnumerateBlobInfo"
  (:method "EnumerateBlobInfoByName" ((container :addr) (blob-name-prefix :addr) (context :addr) (callback :addr))
    (let ((x (gs-ctx-of container)))
      (if (or (< x 0) (= callback 0))
          +e-invalidarg+
          (progn (gs-prefix blob-name-prefix 1) (gs-enum-blobs (aref *gs-xcont* x) 0 context callback)))))
  "XGameSaveReadBlobData" "XGameSaveReadBlobDataAsync" "XGameSaveReadBlobDataResult" "XGameSaveCreateUpdate"
  "XGameSaveCloseUpdate" "XGameSaveSubmitBlobWrite" "XGameSaveSubmitBlobDelete" "XGameSaveSubmitUpdate"
  "XGameSaveSubmitUpdateAsync" "XGameSaveSubmitUpdateResult" "XGameSaveFilesGetFolderWithUiAsync"
  "XGameSaveFilesGetFolderWithUiResult" "XGameSaveFilesGetRemainingQuota")
