;;;; xfile.lisp - the title's files: the guest handle table, the drive mapped over the host folder, kernel32's file API.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL] (commit 04b83c3; facts only, nothing copied): src/runtime/virtual_drive.cpp (a drive letter
;;;; maps to a package's folder), src/loader/package_vfs.cpp (a virtual path's '/' becomes '\', the keys are
;;;; case-insensitive, the host path is the mount root joined with the rest), src/runtime/hle_api.cpp (the \\?\ verbatim
;;;; prefix, '.' and '..' resolved, a drive letter in either case, the Win32 calls it forwards: CreateFileW/A, CreateFile2,
;;;; DeleteFileW/A, GetFileAttributesW/A/ExW, GetDiskFreeSpaceW/ExW, FindFirstFileW/ExW, MoveFileExW, ReadFile).
;;;;
;;;; The title sees one drive, G:, whose root is the folder of the title's executable (or --game-dir, the machine's
;;;; option). The drive is read only: a write, a create, a delete or a move is refused with ERROR_ACCESS_DENIED (5) and
;;;; counted. Refused, each with its Win32 error and counted by reason in *XF-REFUSED* (XF-REFUSE's numbers): 0 a write
;;;; on the read-only drive, 1 a name with a unit above 7FH, 2 a name on another drive or relative, 3 a UNC, device or
;;;; volume name, 4 a folder opened as a file, 5 a name, path or pattern too long or not supported. The first refusal
;;;; of each reason is said once on the log.
;;;;
;;;; The guest path is resolved component by component against the host folder. A host lookup is exact, so a name
;;;; that differs in case is found by listing its folder (the first exact match wins, else the first case-insensitive
;;;; one). The host calls are src/lib/hosts.lisp's: HOST-FILE-OPEN (read only), HOST-FILE-SIZE, HOST-FILE-READ (straight
;;;; into guest memory), HOST-FILE-CLOSE, HOST-FILE-DIRENT and HOST-FILE-DIRENT-SIZE (a folder's entries, byte order).
;;;;
;;;; Ours:
;;;; - Handles are values +XFILE-BASE+ + 4 I, I below +XF-MAX+ (64 slots): a range of their own, apart from the HLE's
;;;;   other objects (layout.lisp). XFILE-CLOSE-HANDLE is the file side of CloseHandle: the thread and kernel object side
;;;;   calls it for a handle of this range (1 when it closed one, 0 when the handle is not this layer's).
;;;; - A file's position is kept here (ReadFile, SetFilePointerEx, fread). An OVERLAPPED's Offset reads at that offset
;;;;   and moves the position past the bytes read (the synchronous handle's rule; no completion is signalled).
;;;; - Attributes: a file is FILE_ATTRIBUTE_READONLY (1), a folder FILE_ATTRIBUTE_DIRECTORY | READONLY (11H). The times are
;;;;   0: the host's times are not read. A volume reports 0 free bytes, 2048-byte sectors and 1 sector a cluster.
;;;; - A folder lists "." and ".." first, as Windows does, then its entries in the host's byte order.
;;;; - A host name's bytes are shown one per UTF-16 unit (not decoded). Open: the console's names are UTF-16 on disc.

(in-package :os.xbox)

(defconstant +xfile-base+ #x7E000100)
(defconstant +xf-max+ 64)
(defconstant +xf-dir-max+ 1024)               ; a find's folder, in bytes (kept by the find slot)
(defconstant +xf-in-max+ 1024)                ; a guest name, in units
(defconstant +xf-part-max+ 64)                ; the components of a path
(defconstant +xf-hp-max+ 4000)                ; a host path, in bytes (the scratch holds it at +0)
(defconstant +xf-scratch+ 8192)               ; the guest buffers: the host path at +0, an entry's name at +4096
(defconstant +xf-invalid+ #xFFFFFFFFFFFFFFFF) ; INVALID_HANDLE_VALUE

;; Win32 errors (winerror.h)
(defconstant +we-file-not-found+ 2)
(defconstant +we-path-not-found+ 3)
(defconstant +we-too-many-files+ 4)
(defconstant +we-access-denied+ 5)
(defconstant +we-invalid-handle+ 6)
(defconstant +we-invalid-name+ 123)
(defconstant +we-no-more-files+ 18)
(defconstant +we-invalid-parameter+ 87)
(defconstant +we-negative-seek+ 131)
(defconstant +we-filename-too-long+ 206)

(declaim (type u64 *xf-root-len* *xf-scratch* *xf-size*)
         (type u32 *xf-hp-len* *xf-hp-last* *xf-in-len* *xf-vpn* *xf-ent-len* *xf-ent-dir* *xf-ent-index*
                   *xf-kind* *xf-pat-len*)
         (type (simple-array u8 (4096)) *xf-root* *xf-hp* *xf-vp* *xf-ent* *xf-cand* *xf-pat*)
         (type (simple-array u8 (1024)) *xf-in*)
         (type (simple-array u32 (64)) *xf-vps* *xf-vpl* *xf-refused* *xf-fpath-len* *xf-fpat-len* *xf-index*
                                       *xf-dots*)
         (type (simple-array u8 (65536)) *xf-fpath*)
         (type (simple-array u8 (16384)) *xf-fpat*)
         (type (simple-array u8 (64)) *xf-kind-slot*)
         (type (simple-array s32 (64)) *xf-hfd*)
         (type (simple-array u64 (64)) *xf-slot-pos*))

(defparameter *xf-root* (make-array 4096 :element-type 'u8 :initial-element 0))
(defparameter *xf-root-len* 0)
(defparameter *xf-scratch* 0)                 ; the guest buffers (XFILE-MOUNT); 0 with no mount
(defparameter *xf-hp* (make-array 4096 :element-type 'u8 :initial-element 0))    ; the host path being resolved
(defparameter *xf-hp-len* 0)
(defparameter *xf-hp-last* 0)                 ; where the last component of *XF-HP* starts
(defparameter *xf-in* (make-array 1024 :element-type 'u8 :initial-element 0))   ; a guest name, as bytes
(defparameter *xf-in-len* 0)
(defparameter *xf-vp* (make-array 4096 :element-type 'u8 :initial-element 0))   ; the normalised components
(defparameter *xf-vpn* 0)
(defparameter *xf-vps* (make-array 64 :element-type 'u32 :initial-element 0))   ; each component's start in *XF-VP*
(defparameter *xf-vpl* (make-array 64 :element-type 'u32 :initial-element 0))   ; and its length
(defparameter *xf-ent* (make-array 4096 :element-type 'u8 :initial-element 0))  ; the entry found: its name
(defparameter *xf-ent-len* 0)
(defparameter *xf-ent-dir* 0)
(defparameter *xf-ent-index* 0)
(defparameter *xf-cand* (make-array 4096 :element-type 'u8 :initial-element 0)) ; a listed name
(defparameter *xf-size* 0)                    ; the size of the entry found (a file)
(defparameter *xf-kind* 0)                    ; the entry found: 1 a file, 2 a folder
(defparameter *xf-pat* (make-array 4096 :element-type 'u8 :initial-element 0))  ; the pattern being matched
(defparameter *xf-pat-len* 0)
(defparameter *xf-refused* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *xf-kind-slot* (make-array 64 :element-type 'u8 :initial-element 0)) ; 0 free, 1 file, 2 find
(defparameter *xf-hfd* (make-array 64 :element-type 's32 :initial-element -1))      ; a file's host handle
(defparameter *xf-slot-pos* (make-array 64 :element-type 'u64 :initial-element 0)) ; a file's position
(defparameter *xf-fpath* (make-array 65536 :element-type 'u8 :initial-element 0))  ; a find's folder (1 KiB a slot)
(defparameter *xf-fpath-len* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *xf-fpat* (make-array 16384 :element-type 'u8 :initial-element 0))   ; a find's pattern (256 a slot)
(defparameter *xf-fpat-len* (make-array 64 :element-type 'u32 :initial-element 0))
(defparameter *xf-index* (make-array 64 :element-type 'u32 :initial-element 0))    ; a find's next host entry
(defparameter *xf-dots* (make-array 64 :element-type 'u32 :initial-element 0))     ; a find's "." and ".." so far

(defun xfile-reset ()
  "the handle table emptied at a boot (the mount is made after the title is loaded: XFILE-MOUNT)"
  (dotimes (i +xf-max+)
    (setf (aref *xf-kind-slot* i) 0 (aref *xf-hfd* i) -1 (aref *xf-slot-pos* i) 0))
  nil)

;;; ---- refusals: counted, the first of each reason said once ----------------------------------

(defmacro xf-refuse (reason name)
  "count one refusal of REASON (the header's numbers), NAME said the first time -> NIL"
  `(let ((r ,reason))
     (declare (type u32 r))
     (when (= (aref *xf-refused* r) 0)
       (xbox-say 0 "xfile: refused " ,name))
     (setf (aref *xf-refused* r) (+ (aref *xf-refused* r) 1))
     nil))

(defun xf-set-error (code)
  "the calling thread's last error (its TEB's LastErrorValue, at 68H) -> CODE"
  (declare (type u32 code))
  (let ((teb (isa.x86:x86-gsbase *cpu*)))
    (when (/= teb 0) (mem-write 32 (+ teb #x68) code :le))
    code))

;;; ---- a guest name -> the title's components -----------------------------------------------

(defun xf-read-name (src wide)
  "the NUL-terminated name at SRC (UTF-16 when WIDE) into *XF-IN* as bytes -> 0, or the Win32 error"
  (declare (type u64 src) (type u32 wide))
  (setq *xf-in-len* 0)
  (let ((n 0))
    (declare (type u32 n))
    (loop
      (when (>= n +xf-in-max+)
        (xf-refuse 5 "a name longer than 1024 units")
        (return +we-filename-too-long+))
      (let ((unit (if (= wide 1) (mem-read 16 (+ src (* 2 n)) :le) (mem-read 8 (+ src n) :le))))
        (declare (type u32 unit))
        (when (= unit 0)
          (setq *xf-in-len* n)
          (return 0))
        (when (> unit 127)
          (xf-refuse 1 "a name with a unit above 7FH")
          (return +we-invalid-name+))
        (setf (aref *xf-in* n) unit)
        (setq n (+ n 1))))))

(defun xf-sep-p (c) (declare (type u32 c)) (or (= c 92) (= c 47)))

(defun xf-letter-p (c) (declare (type u32 c)) (or (and (>= c 65) (<= c 90)) (and (>= c 97) (<= c 122))))

(defun xf-lower (c) (declare (type u8 c)) (upcase8 c))

(defun xf-push-part (start len)
  "push the component of *XF-IN* at START, LEN bytes, onto *XF-VP* -> 0, or the error when there are too many"
  (declare (type u32 start len))
  (let ((at (if (= *xf-vpn* 0) 0 (+ (aref *xf-vps* (- *xf-vpn* 1)) (aref *xf-vpl* (- *xf-vpn* 1)) 1))))
    (declare (type u32 at))
    (cond ((or (>= *xf-vpn* +xf-part-max+) (> (+ at len) 4000))
           (xf-refuse 5 "a path with too many or too long components")
           +we-filename-too-long+)
          (t (dotimes (i len) (setf (aref *xf-vp* (+ at i)) (aref *xf-in* (+ start i))))
             (setf (aref *xf-vps* *xf-vpn*) at (aref *xf-vpl* *xf-vpn*) len)
             (setq *xf-vpn* (+ *xf-vpn* 1))
             0))))

(defun xf-map (src wide)
  "the guest name at SRC (UTF-16 when WIDE) as the title's components (*XF-VP*, *XF-VPN*) -> 0, or the Win32 error.
   '.' goes, '..' pops (at the root it stops), empty components go. A name on another drive, a relative name or a
   UNC, device or volume name is refused (reason 2 or 3)."
  (declare (type u64 src) (type u32 wide))
  (setq *xf-vpn* 0)
  (let ((e (xf-read-name src wide)) (s 0) (n *xf-in-len*))
    (declare (type u32 e s n))
    (when (/= e 0) (return-from xf-map e))
    ;; the verbatim prefix; any other leading \\ is UNC or a device
    (when (and (>= n 4) (xf-sep-p (aref *xf-in* 0)) (xf-sep-p (aref *xf-in* 1))
               (= (aref *xf-in* 2) 63) (xf-sep-p (aref *xf-in* 3)))
      (setq s 4))
    (when (and (= s 0) (>= n 2) (xf-sep-p (aref *xf-in* 0)) (xf-sep-p (aref *xf-in* 1)))
      (xf-refuse 3 "a UNC or device name")
      (return-from xf-map +we-path-not-found+))
    (unless (and (>= (- n s) 2) (xf-letter-p (aref *xf-in* s)) (= (aref *xf-in* (+ s 1)) 58))
      (xf-refuse (if (= s 4) 3 2) "a name with no drive letter (a volume or a relative name)")
      (return-from xf-map +we-path-not-found+))
    (unless (or (= (aref *xf-in* s) 71) (= (aref *xf-in* s) 103))
      (xf-refuse 2 "a drive other than the title's G:")
      (return-from xf-map +we-path-not-found+))
    (when (= *xf-root-len* 0)
      (xf-refuse 2 "a path with no title mounted")
      (return-from xf-map +we-path-not-found+))
    (when (and (> (- n s 2) 0) (not (xf-sep-p (aref *xf-in* (+ s 2)))))
      (xf-refuse 2 "a drive-relative name")
      (return-from xf-map +we-path-not-found+))
    (let ((i (+ s 2)))
      (declare (type u32 i))
      (loop while (< i n)
            do (loop while (and (< i n) (xf-sep-p (aref *xf-in* i))) do (setq i (+ i 1)))
               (when (< i n)
                 (let ((start i))
                   (declare (type u32 start))
                   (loop while (and (< i n) (not (xf-sep-p (aref *xf-in* i)))) do (setq i (+ i 1)))
                   (let ((len (- i start)))
                     (declare (type u32 len))
                     (cond ((and (= len 1) (= (aref *xf-in* start) 46)) nil)
                           ((and (= len 2) (= (aref *xf-in* start) 46) (= (aref *xf-in* (+ start 1)) 46))
                            (when (> *xf-vpn* 0) (setq *xf-vpn* (- *xf-vpn* 1))))
                           (t (let ((r (xf-push-part start len)))
                                (declare (type u32 r))
                                (when (/= r 0) (return-from xf-map r))))))))))
    0))

;;; ---- the host path and the mount ----------------------------------------------------------

(defun xfile-mount (path len)
  "the title's drive G: mapped over the host folder of the LEN bytes at PATH (guest memory) -> 0, or -1 when there is
   no room for the folder's name. An empty name is the current folder; a trailing separator is dropped."
  (declare (type u64 path) (type u32 len))
  (setq *xf-scratch* (stage-alloc +xf-scratch+))
  (when (or (= *xf-scratch* 0) (> len +xf-hp-max+))
    (return-from xfile-mount -1))
  (if (= len 0)
      (progn (setf (aref *xf-root* 0) 46) (setq *xf-root-len* 1))
      (progn
        (dotimes (i len) (setf (aref *xf-root* i) (mem-read 8 (+ path i) :le)))
        (setq *xf-root-len* len)
        (loop while (and (> *xf-root-len* 1) (= (aref *xf-root* (- *xf-root-len* 1)) 47))
              do (setq *xf-root-len* (- *xf-root-len* 1)))))
  0)

(defun xf-stage-hp (n)
  "copy the first N bytes of *XF-HP* to the scratch's path -> its address"
  (declare (type u32 n))
  (dotimes (i n) (mem-write 8 (+ *xf-scratch* i) (aref *xf-hp* i) :le))
  *xf-scratch*)

(defun xf-hp-add-ent ()
  "append '/' and the entry's name *XF-ENT* to *XF-HP* -> 0, or the error when the path would be too long"
  (let ((at *xf-hp-len*))
    (declare (type u32 at))
    (when (> (+ at *xf-ent-len* 1) +xf-hp-max+)
      (xf-refuse 5 "a host path longer than the buffer")
      (return-from xf-hp-add-ent +we-filename-too-long+))
    (setf (aref *xf-hp* at) 47)
    (dotimes (i *xf-ent-len*) (setf (aref *xf-hp* (+ at 1 i)) (aref *xf-ent* i)))
    (setq *xf-hp-last* (+ at 1) *xf-hp-len* (+ at 1 *xf-ent-len*))
    0))

(defun xf-find-entry (part-start part-len)
  "the entry of the folder *XF-HP* whose name is the component at PART-START, PART-LEN of *XF-VP*: exact, else the
   first one that differs in ASCII case -> 1 (its name in *XF-ENT*, *XF-ENT-DIR* 1 for a folder, *XF-SIZE* for a
   file) or 0"
  (declare (type u32 part-start part-len))
  (let ((found 0) (ci -1) (ci-len 0) (ci-dir 0) (i 0) (dl *xf-hp-len*))
    (declare (type u32 found i dl ci-len ci-dir) (type (signed-byte 32) ci))
    (xf-stage-hp dl)
    (loop
      (let* ((sc *xf-scratch*)
             (r (host-file-dirent sc dl i (+ sc 4096) 255)))
        (declare (type s32 r))
        (when (< r 0) (return))
        (let ((n (logand r #xFFFF)) (dir (if (logtest r #x10000) 1 0)))
          (declare (type u32 n dir))
          (dotimes (k n) (setf (aref *xf-cand* k) (mem-read 8 (+ sc 4096 k) :le)))
          (when (= n part-len)
            (let ((exact t) (ci-ok t))
              (dotimes (k n)
                (let ((a (aref *xf-cand* k)) (b (aref *xf-vp* (+ part-start k))))
                  (declare (type u8 a b))
                  (unless (= a b) (setq exact nil))
                  (unless (= (xf-lower a) (xf-lower b)) (setq ci-ok nil))))
              (cond (exact
                     (dotimes (k n) (setf (aref *xf-ent* k) (aref *xf-cand* k)))
                     (setq found 1 *xf-ent-len* n *xf-ent-dir* dir *xf-ent-index* i)
                     (return))
                    ((and ci-ok (< ci 0))
                     (setq ci i ci-len n ci-dir dir)
                     (dotimes (k n) (setf (aref *xf-ent* k) (aref *xf-cand* k)))))))))
      (setq i (+ i 1)))
    (when (and (= found 0) (>= ci 0))
      (setq found 1 *xf-ent-len* ci-len *xf-ent-dir* ci-dir *xf-ent-index* ci))
    (when (= found 1)
      (setq *xf-size* 0)
      (when (= *xf-ent-dir* 0)
        (let ((sz (host-file-dirent-size *xf-scratch* dl *xf-ent-index*)))
          (declare (type s64 sz))
          (setq *xf-size* (if (< sz 0) 0 sz)))))
    found))

(defun xf-walk (nwalk nparts)
  "walk the first NWALK components of *XF-VP* from the title's root into *XF-HP*. Of the NPARTS components, a missing
   one that is not the last gives ERROR_PATH_NOT_FOUND, the last ERROR_FILE_NOT_FOUND; a file in the middle gives
   ERROR_PATH_NOT_FOUND. -> 0 (then *XF-KIND* is 2 for a folder, 1 for a file, and *XF-SIZE*) or the error."
  (declare (type u32 nwalk nparts))
  (dotimes (i *xf-root-len*) (setf (aref *xf-hp* i) (aref *xf-root* i)))
  (setq *xf-hp-len* *xf-root-len* *xf-hp-last* *xf-root-len* *xf-kind* 2 *xf-size* 0)
  (dotimes (k nwalk 0)
    (when (= (xf-find-entry (aref *xf-vps* k) (aref *xf-vpl* k)) 0)
      (return (if (< k (- nparts 1)) +we-path-not-found+ +we-file-not-found+)))
    (when (and (= *xf-ent-dir* 0) (< k (- nparts 1)))
      (return +we-path-not-found+))
    (let ((e (xf-hp-add-ent)))
      (declare (type u32 e))
      (when (/= e 0) (return e)))
    (setq *xf-kind* (if (= *xf-ent-dir* 1) 2 1))
    (when (= *xf-kind* 2) (setq *xf-size* 0))))

;;; ---- the handle table ---------------------------------------------------------------------

(defun xf-handle (s)
  (declare (type u32 s))
  (+ +xfile-base+ (* 4 s)))

(defun xf-slot (h)
  "the slot of handle H, -1 when H is not of this range"
  (declare (type u64 h))
  (if (and (>= h +xfile-base+) (< h (+ +xfile-base+ (* 4 +xf-max+))) (= (logand h 3) (logand +xfile-base+ 3)))
      (floor (- h +xfile-base+) 4)
      -1))

(defun xf-slot-of (h kind)
  "the slot of handle H when it is a live handle of KIND (1 file, 2 find), else -1"
  (declare (type u64 h) (type u32 kind))
  (let ((s (xf-slot h)))
    (declare (type (signed-byte 32) s))
    (if (and (>= s 0) (= (aref *xf-kind-slot* s) kind)) s -1)))

(defun xf-free-slot ()
  (dotimes (i +xf-max+ -1) (when (= (aref *xf-kind-slot* i) 0) (return i))))

(defun xfile-close-handle (h)
  "the file side of CloseHandle: a live handle of this range is closed -> 1; any other handle -> 0"
  (declare (type u64 h))
  (let ((s (xf-slot h)))
    (declare (type (signed-byte 32) s))
    (cond ((or (< s 0) (= (aref *xf-kind-slot* s) 0)) 0)
          (t (when (and (= (aref *xf-kind-slot* s) 1) (>= (aref *xf-hfd* s) 0))
               (host-file-close (aref *xf-hfd* s)))
             (setf (aref *xf-kind-slot* s) 0 (aref *xf-hfd* s) -1 (aref *xf-slot-pos* s) 0)
             1))))

(defun xfile-size (h)
  "the size in bytes of the file of handle H (a live file of this range), or -1"
  (declare (type u64 h))
  (let ((s (xf-slot-of h 1)))
    (declare (type (signed-byte 32) s))
    (if (< s 0) -1 (host-file-size (aref *xf-hfd* s)))))

(defun xfile-read-at (h off ea n)
  "N bytes of the file of handle H at byte OFF to guest memory at EA, the position unchanged (DStorage's requests)
   -> the bytes read (fewer at the end of the file), or -1 for a handle that is not a live file"
  (declare (type u64 h off ea) (type u32 n))
  (let ((s (xf-slot-of h 1)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        -1
        (let* ((size (host-file-size (aref *xf-hfd* s)))
               (got (cond ((< size 0) -1)
                          ((>= off size) 0)
                          (t (host-file-read (aref *xf-hfd* s) off ea (min n (- size off)))))))
          (declare (type s64 size got))
          got))))

(defun xf-write-wanted-p (access disp)
  "a write, a create or a truncate is asked: GENERIC_WRITE or GENERIC_ALL, FILE_WRITE_DATA or FILE_APPEND_DATA, or a
   disposition that creates or truncates (CREATE_NEW 1, CREATE_ALWAYS 2, TRUNCATE_EXISTING 5)"
  (declare (type u32 access disp))
  (or (logtest access (logior #x40000000 #x10000000 #x6)) (= disp 1) (= disp 2) (= disp 5)))

(defun xf-open (src wide access disp)
  "CreateFile's work -> a handle of a file, or INVALID_HANDLE_VALUE with the last error set"
  (declare (type u64 src access disp) (type u32 wide))
  (let ((e (xf-map src wide)))
    (declare (type u32 e))
    (when (/= e 0) (return-from xf-open (progn (xf-set-error e) +xf-invalid+)))
    (unless (and (>= disp 1) (<= disp 5))
      (return-from xf-open (progn (xf-set-error +we-invalid-parameter+) +xf-invalid+)))
    (let ((w (xf-walk *xf-vpn* *xf-vpn*)))
      (declare (type u32 w))
      (cond ((or (xf-write-wanted-p access disp) (and (= disp 4) (/= w 0)))
             (xf-refuse 0 "a write, create or truncate on the title's read-only drive")
             (xf-set-error +we-access-denied+) +xf-invalid+)
            ((/= w 0) (xf-set-error w) +xf-invalid+)
            ((= *xf-kind* 2)
             (xf-refuse 4 "a folder opened as a file")
             (xf-set-error +we-access-denied+) +xf-invalid+)
            (t (let ((s (xf-free-slot)))
                 (declare (type (signed-byte 32) s))
                 (if (< s 0)
                     (progn (xf-set-error +we-too-many-files+) +xf-invalid+)
                     (let ((hfd (host-file-open (xf-stage-hp *xf-hp-len*) *xf-hp-len*)))
                       (declare (type s32 hfd))
                       (cond ((< hfd 0)
                              (xf-set-error (if (= hfd -6) +we-too-many-files+ +we-file-not-found+))
                              +xf-invalid+)
                             (t (setf (aref *xf-kind-slot* s) 1 (aref *xf-hfd* s) hfd
                                      (aref *xf-slot-pos* s) 0)
                                (xf-handle s)))))))))))

;;; ---- kernel32: files ------------------------------------------------------------------------

(defxhle "kernel32.dll" "CreateFileW" :ret :u64
  :args ((file-name :addr) (access :u32) (share :u32) (security :addr) (disposition :u32) (flags :u32) (template :u64))
  (progn share security flags template
         (xf-open file-name 1 access disposition)))

(defxhle "kernel32.dll" "CreateFileA" :ret :u64
  :args ((file-name :addr) (access :u32) (share :u32) (security :addr) (disposition :u32) (flags :u32) (template :u64))
  (progn share security flags template
         (xf-open file-name 0 access disposition)))

(defxhle "kernel32.dll" "CreateFile2" :ret :u64
  :args ((file-name :addr) (access :u32) (share :u32) (disposition :u32) (params :addr))
  (progn share params
         (xf-open file-name 1 access disposition)))

(defxhle "kernel32.dll" "ReadFile" :ret :i32
  :args ((file :u64) (buffer :addr) (n :u32) (read :addr) (overlapped :addr))
  (let ((s (xf-slot-of file 1)))
    (declare (type (signed-byte 32) s))
    (cond ((< s 0) (xf-set-error +we-invalid-handle+) 0)
          ((and (= buffer 0) (> n 0)) (xf-set-error +we-invalid-parameter+) 0)
          (t (let* ((at (logand (if (= overlapped 0) (aref *xf-slot-pos* s) (mem-read 64 (+ overlapped 8) :le))
                                  #x7fffffffffffffff))
                    (size (host-file-size (aref *xf-hfd* s)))
                    (got (cond ((< size 0) -1)
                               ((>= at size) 0)
                               (t (host-file-read (aref *xf-hfd* s) at buffer (min n (- size at)))))))
               (declare (type s64 at size got))
               (cond ((< got 0) (xf-set-error +we-invalid-handle+) 0)
                     (t (when (/= read 0) (mem-write 32 read got :le))
                        (setf (aref *xf-slot-pos* s) (the u64 (+ at got)))
                        1)))))))

(defxhle "kernel32.dll" "GetFileSizeEx" :ret :i32
  :args ((file :u64) (size :addr))
  (let ((s (xf-slot-of file 1)))
    (declare (type (signed-byte 32) s))
    (cond ((= size 0) (xf-set-error +we-invalid-parameter+) 0)
          ((< s 0) (xf-set-error +we-invalid-handle+) 0)
          (t (let ((n (host-file-size (aref *xf-hfd* s))))
               (declare (type s64 n))
               (if (< n 0)
                   (progn (xf-set-error +we-invalid-handle+) 0)
                   (progn (mem-write 64 size n :le) 1)))))))

(defxhle "kernel32.dll" "SetFilePointerEx" :ret :i32
  :args ((file :u64) (distance-bits :u64) (new-pointer :addr) (method :u32))
  (let ((s (xf-slot-of file 1)))
    (declare (type (signed-byte 32) s))
    (cond ((< s 0) (xf-set-error +we-invalid-handle+) 0)
          ((> method 2) (xf-set-error +we-invalid-parameter+) 0)
          (t (let* ((size (host-file-size (aref *xf-hfd* s)))
                    (base (case method (0 0) (1 (logand (aref *xf-slot-pos* s) #x7fffffffffffffff)) (t size)))
                    (distance (if (>= distance-bits #x8000000000000000)
                                 (- (- distance-bits #x8000000000000000) #x8000000000000000)
                                 distance-bits))
                    (at (+ base distance)))
               (declare (type s64 size base distance at))
               (if (< at 0)
                   (progn (xf-set-error +we-negative-seek+) 0)
                   (progn (setf (aref *xf-slot-pos* s) (logand at #x7fffffffffffffff))
                          (when (/= new-pointer 0) (mem-write 64 new-pointer at :le))
                          1)))))))

(defun xf-attr-now ()
  "the attributes of the entry the walk found: a folder READONLY|DIRECTORY, a file READONLY"
  (if (= *xf-kind* 2) #x11 #x01))

(defun xf-get-attributes (src wide)
  (declare (type u64 src) (type u32 wide))
  (let ((e (xf-map src wide)))
    (declare (type u32 e))
    (if (/= e 0)
        (progn (xf-set-error e) #xFFFFFFFF)
        (let ((w (xf-walk *xf-vpn* *xf-vpn*)))
          (declare (type u32 w))
          (if (/= w 0)
              (progn (xf-set-error w) #xFFFFFFFF)
              (xf-attr-now))))))

(defxhle "kernel32.dll" "GetFileAttributesW" :ret :u32
  :args ((file-name :addr))
  (xf-get-attributes file-name 1))

(defxhle "kernel32.dll" "GetFileAttributesA" :ret :u32
  :args ((file-name :addr))
  (xf-get-attributes file-name 0))

(defxhle "kernel32.dll" "GetFileAttributesExW" :ret :i32
  :args ((file-name :addr) (level :u32) (data :addr))
  (cond ((/= level 0) (xf-set-error +we-invalid-parameter+) 0)
        ((= data 0) (xf-set-error +we-invalid-parameter+) 0)
        (t (let ((e (xf-map file-name 1)))
             (declare (type u32 e))
             (if (/= e 0)
                 (progn (xf-set-error e) 0)
                 (let ((w (xf-walk *xf-vpn* *xf-vpn*)))
                   (declare (type u32 w))
                   (if (/= w 0)
                       (progn (xf-set-error w) 0)
                       (progn
                         (dotimes (i 36) (mem-write 8 (+ data i) 0 :le))
                         (mem-write 32 data (xf-attr-now) :le)
                         (mem-write 32 (+ data 28) (ash *xf-size* -32) :le)
                         (mem-write 32 (+ data 32) (logand *xf-size* #xFFFFFFFF) :le)
                         1))))))))

(defun xf-remove (src wide)
  "DeleteFile's work: the name is looked up (2 or 3 when it is not there), then refused (5): the drive is read only"
  (declare (type u64 src) (type u32 wide))
  (let ((e (xf-map src wide)))
    (declare (type u32 e))
    (if (/= e 0)
        (progn (xf-set-error e) 0)
        (let ((w (xf-walk *xf-vpn* *xf-vpn*)))
          (declare (type u32 w))
          (cond ((/= w 0) (xf-set-error w) 0)
                (t (xf-refuse 0 "a delete on the title's read-only drive")
                   (xf-set-error +we-access-denied+) 0))))))

(defxhle "kernel32.dll" "DeleteFileW" :ret :i32
  :args ((file-name :addr))
  (xf-remove file-name 1))

(defxhle "kernel32.dll" "DeleteFileA" :ret :i32
  :args ((file-name :addr))
  (xf-remove file-name 0))

(defxhle "kernel32.dll" "MoveFileExW" :ret :i32
  :args ((from :addr) (to :addr) (flags :u32))
  (progn to flags
         (let ((e (xf-map from 1)))
           (declare (type u32 e))
           (if (/= e 0)
               (progn (xf-set-error e) 0)
               (let ((w (xf-walk *xf-vpn* *xf-vpn*)))
                 (declare (type u32 w))
                 (if (/= w 0)
                     (progn (xf-set-error w) 0)
                     (progn (xf-refuse 0 "a move on the title's read-only drive")
                            (xf-set-error +we-access-denied+) 0)))))))

(defun xf-volume (root)
  "the root name of a volume query (0: the title's drive) -> 0, or the Win32 error"
  (declare (type u64 root))
  (if (= root 0)
      (progn (setq *xf-vpn* 0) 0)
      (xf-map root 1)))

(defxhle "kernel32.dll" "GetDiskFreeSpaceW" :ret :i32
  :args ((root :addr) (sectors :addr) (bytes :addr) (free :addr) (total :addr))
  (let ((e (xf-volume root)))
    (declare (type u32 e))
    (cond ((/= e 0) (xf-set-error e) 0)
          (t (when (/= sectors 0) (mem-write 32 sectors 1 :le))
             (when (/= bytes 0) (mem-write 32 bytes 2048 :le))
             (when (/= free 0) (mem-write 32 free 0 :le))
             (when (/= total 0) (mem-write 32 total 0 :le))
             1))))

(defxhle "kernel32.dll" "GetDiskFreeSpaceExW" :ret :i32
  :args ((dir :addr) (free-caller :addr) (total :addr) (total-free :addr))
  (let ((e (xf-volume dir)))
    (declare (type u32 e))
    (cond ((/= e 0) (xf-set-error e) 0)
          (t (when (/= free-caller 0) (mem-write 64 free-caller 0 :le))
             (when (/= total 0) (mem-write 64 total 0 :le))
             (when (/= total-free 0) (mem-write 64 total-free 0 :le))
             1))))

;;; ---- kernel32: folders ----------------------------------------------------------------------

(defun xf-glob (name nn)
  "the pattern *XF-PAT* (*XF-PAT-LEN* bytes: '*' any run, '?' one byte, else its byte, ASCII case ignored) takes the
   NN bytes of NAME -> 1 or 0. Windows' \"*.*\" takes every name."
  (declare (type u32 nn))
  (let ((pn *xf-pat-len*) (pat *xf-pat*))
    (declare (type u32 pn))
    (if (and (= pn 3) (= (aref pat 0) 42) (= (aref pat 1) 46) (= (aref pat 2) 42))
        1
        (let ((p 0) (n 0) (sp -1) (sn 0))
          (declare (type u32 p n sn) (type (signed-byte 32) sp))
          (loop while (< n nn)
                do (cond ((and (< p pn) (= (aref pat p) 42))
                          (setq sp p sn n p (+ p 1)))
                         ((and (< p pn)
                               (or (= (aref pat p) 63)
                                   (= (xf-lower (aref pat p)) (xf-lower (aref *xf-cand* n)))))
                          (setq p (+ p 1) n (+ n 1)))
                         ((>= sp 0)
                          (setq sn (+ sn 1) n sn p (+ sp 1)))
                         (t (return-from xf-glob 0))))
          (loop while (and (< p pn) (= (aref pat p) 42)) do (setq p (+ p 1)))
          (if (= p pn) 1 0)))))

(defun xf-put-find-data (data attr nn size)
  "the WIN32_FIND_DATAW at DATA: attributes, size, the name (NN units of *XF-CAND*), its times and alternate name 0"
  (declare (type u64 data size) (type u32 attr nn))
  (dotimes (i 592) (mem-write 8 (+ data i) 0 :le))
  (mem-write 32 data attr :le)
  (mem-write 32 (+ data 28) (ash size -32) :le)
  (mem-write 32 (+ data 32) (logand size #xFFFFFFFF) :le)
  (dotimes (i nn)
    (mem-write 16 (+ data 44 (* 2 i)) (aref *xf-cand* i) :le))
  nil)

(defun xf-find-next (s data)
  "the next entry of find slot S that its pattern takes, written at DATA -> 1, or 0 when there is none"
  (declare (type (signed-byte 32) s) (type u64 data))
  (let ((fl (aref *xf-fpath-len* s)) (base (* s +xf-dir-max+)))
    (declare (type u32 fl base))
    (setq *xf-pat-len* (aref *xf-fpat-len* s))
    (dotimes (i *xf-pat-len*) (setf (aref *xf-pat* i) (aref *xf-fpat* (+ (* s 256) i))))
    (loop
      (cond ((= (aref *xf-dots* s) 0)
             (setf (aref *xf-dots* s) 1 (aref *xf-cand* 0) 46)
             (when (= (xf-glob *xf-cand* 1) 1)
               (xf-put-find-data data #x10 1 0)
               (return 1)))
            ((= (aref *xf-dots* s) 1)
             (setf (aref *xf-dots* s) 2 (aref *xf-cand* 0) 46 (aref *xf-cand* 1) 46)
             (when (= (xf-glob *xf-cand* 2) 1)
               (xf-put-find-data data #x10 2 0)
               (return 1)))
            (t
             (let ((i (aref *xf-index* s)) (sc *xf-scratch*))
               (declare (type u32 i))
               (dotimes (k fl) (setf (aref *xf-hp* k) (aref *xf-fpath* (+ base k))))
               (xf-stage-hp fl)
               (let ((r (host-file-dirent sc fl i (+ sc 4096) 255)))
                 (declare (type s32 r))
                 (when (< r 0) (return 0))
                 (setf (aref *xf-index* s) (+ i 1))
                 (let ((n (logand r #xFFFF)) (dir (logtest r #x10000)))
                   (declare (type u32 n))
                   (dotimes (k n) (setf (aref *xf-cand* k) (mem-read 8 (+ sc 4096 k) :le)))
                   (when (= (xf-glob *xf-cand* n) 1)
                     (let ((sz (if dir 0 (host-file-dirent-size sc fl i))))
                       (declare (type s64 sz))
                       (xf-put-find-data data (if dir #x11 #x01) n (if (< sz 0) 0 sz))
                       (return 1)))))))))))

(defun xf-find-first (src wide data)
  "FindFirstFile's work: the last component of SRC is the pattern, its folder is walked -> a find handle, or
   INVALID_HANDLE_VALUE with the error (ERROR_FILE_NOT_FOUND when nothing matches)"
  (declare (type u64 src data) (type u32 wide))
  (let ((e (xf-map src wide)))
    (declare (type u32 e))
    (when (/= e 0) (return-from xf-find-first (progn (xf-set-error e) +xf-invalid+)))
    (let* ((n *xf-vpn*))
      (declare (type u32 n))
      (cond ((= n 0)
             (setq *xf-pat-len* 1)
             (setf (aref *xf-pat* 0) 42))
            (t (setq *xf-pat-len* (aref *xf-vpl* (- n 1)))
               (when (> *xf-pat-len* 255)
                 (xf-refuse 5 "a pattern longer than 255 bytes")
                 (return-from xf-find-first (progn (xf-set-error +we-filename-too-long+) +xf-invalid+)))
               (dotimes (k *xf-pat-len*) (setf (aref *xf-pat* k) (aref *xf-vp* (+ (aref *xf-vps* (- n 1)) k))))))
      (let ((w (xf-walk (if (= n 0) 0 (- n 1)) n)))
        (declare (type u32 w))
        (when (/= w 0) (return-from xf-find-first (progn (xf-set-error w) +xf-invalid+)))
        (unless (= *xf-kind* 2)
          (return-from xf-find-first (progn (xf-set-error +we-path-not-found+) +xf-invalid+)))
        (let ((s (xf-free-slot)))
          (declare (type (signed-byte 32) s))
          (when (< s 0) (return-from xf-find-first (progn (xf-set-error +we-too-many-files+) +xf-invalid+)))
          (when (> *xf-hp-len* (- +xf-dir-max+ 1))
            (xf-refuse 5 "a folder path longer than 1023 bytes")
            (return-from xf-find-first (progn (xf-set-error +we-filename-too-long+) +xf-invalid+)))
          (setf (aref *xf-kind-slot* s) 2)
          (dotimes (k *xf-hp-len*) (setf (aref *xf-fpath* (+ (* s +xf-dir-max+) k)) (aref *xf-hp* k)))
          (setf (aref *xf-fpath-len* s) *xf-hp-len*
                (aref *xf-fpat-len* s) *xf-pat-len*
                (aref *xf-index* s) 0
                (aref *xf-dots* s) 0)
          (dotimes (k *xf-pat-len*) (setf (aref *xf-fpat* (+ (* s 256) k)) (aref *xf-pat* k)))
          (if (= (xf-find-next s data) 1)
              (xf-handle s)
              (progn (setf (aref *xf-kind-slot* s) 0)
                     (xf-set-error +we-file-not-found+)
                     +xf-invalid+)))))))

(defxhle "kernel32.dll" "FindFirstFileW" :ret :u64
  :args ((file-name :addr) (data :addr))
  (xf-find-first file-name 1 data))

(defxhle "kernel32.dll" "FindFirstFileExW" :ret :u64
  :args ((file-name :addr) (level :u32) (data :addr) (search :u32) (filter :addr) (flags :u32))
  (if (or (/= level 0) (/= search 0) (/= filter 0) (/= flags 0))
      (progn (xf-refuse 5 "a FindFirstFileExW with a level, a search, a filter or flags other than the standard")
             (xf-set-error +we-invalid-parameter+) +xf-invalid+)
      (xf-find-first file-name 1 data)))

(defxhle "kernel32.dll" "FindNextFileW" :ret :i32
  :args ((find :u64) (data :addr))
  (let ((s (xf-slot-of find 2)))
    (declare (type (signed-byte 32) s))
    (cond ((< s 0) (xf-set-error +we-invalid-handle+) 0)
          ((= (xf-find-next s data) 1) 1)
          (t (xf-set-error +we-no-more-files+) 0))))

(defxhle "kernel32.dll" "FindClose" :ret :i32
  :args ((find :u64))
  (let ((s (xf-slot-of find 2)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        (progn (xf-set-error +we-invalid-handle+) 0)
        (progn (setf (aref *xf-kind-slot* s) 0) 1))))
