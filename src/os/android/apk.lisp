;;;; apk.lisp - Android APK/ZIP archive reader, validator and in-memory member pool.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Parses standard ZIP / APK archives [APPNOTE 4.3.7, 4.3.12, 4.3.16] staged in 32-bit
;;;; core memory:
;;;;   - Validates EOCD, Central Directory, Local File Headers, member paths (no "..",
;;;;     leading "/", "\"", ":" or NUL), flags (rejects encrypted), and ZIP64 refusals.
;;;;   - Supports method 0 (Stored) and method 8 (Deflate via lib:inflate) with full
;;;;     lib:crc32 verification of every unpacked member into +apk-pool-base+..+apk-pool-end+.
;;;;   - Exposes O(1) entry lookup for guest VFS (vfs.lisp: /assets/..., etc.) and
;;;;     lib/arm64-v8a/*.so discovery for DT_NEEDED ELF64 loading (loader.lisp).

(in-package :os.android)

(defconstant +zip-sig-local+     #x04034B50)
(defconstant +zip-sig-cd+        #x02014B50)
(defconstant +zip-sig-eocd+      #x06054B50)

(defconstant +apk-max-entries+   512)
(defconstant +apk-name-pool-cap+ 32768)

(declaim (type u8 *apk-mounted*)
         (type u32 *apk-entry-count* *apk-name-used* *apk-pool-cursor*)
         (type (simple-array (unsigned-byte 8) (32768)) *apk-names*)
         (type (simple-array (unsigned-byte 32) (512)) *apk-name-off* *apk-name-hash*
                                                       *apk-data-ea* *apk-data-size* *apk-crc*)
         (type (simple-array (unsigned-byte 16) (512)) *apk-name-len* *apk-method*))

(defparameter *apk-mounted* 0)
(defparameter *apk-entry-count* 0)
(defparameter *apk-name-used* 0)
(defparameter *apk-pool-cursor* +apk-pool-base+)

(defparameter *apk-names* (make-array 32768 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *apk-name-off* (make-array 512 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *apk-name-len* (make-array 512 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *apk-name-hash* (make-array 512 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *apk-data-ea* (make-array 512 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *apk-data-size* (make-array 512 :element-type '(unsigned-byte 32) :initial-element 0))
(defparameter *apk-method* (make-array 512 :element-type '(unsigned-byte 16) :initial-element 0))
(defparameter *apk-crc* (make-array 512 :element-type '(unsigned-byte 32) :initial-element 0))

(defun apk-reset ()
  "Unmount any active APK/ZIP archive and clear the unpacked member index."
  (setq *apk-mounted* 0
        *apk-entry-count* 0
        *apk-name-used* 0
        *apk-pool-cursor* +apk-pool-base+)
  (dotimes (i +apk-max-entries+)
    (setf (aref *apk-name-off* i) 0
          (aref *apk-name-len* i) 0
          (aref *apk-name-hash* i) 0
          (aref *apk-data-ea* i) 0
          (aref *apk-data-size* i) 0
          (aref *apk-method* i) 0
          (aref *apk-crc* i) 0))
  nil)

(defun apk-r8 (ea) (declare (type u32 ea)) (mem-read 8 ea))
(defun apk-r16 (ea) (declare (type u32 ea)) (mem-read 16 ea :le))
(defun apk-r32 (ea) (declare (type u32 ea)) (mem-read 32 ea :le))
(defun apk-r64 (ea) (declare (type u32 ea)) (mem-read 64 ea :le))

(defun apk-fnv32-stage (ea len)
  "32-bit FNV-1a hash of LEN bytes in 32-bit staging memory at EA."
  (declare (type u32 ea len))
  (let ((h #x811C9DC5))
    (declare (type u32 h))
    (dotimes (i len h)
      (setq h (wrap 32 (* (logxor h (mem-read 8 (wrap 32 (+ ea i)))) #x01000193))))))

(defun apk-name-ok-p (ea len)
  "Return 1 when ZIP member name at EA (LEN bytes) is safe: non-empty, not absolute,
   no '..' path component, and no ':', '\\' or NUL."
  (declare (type u32 ea len))
  (when (or (= len 0) (= (mem-read 8 ea) 47)) (return-from apk-name-ok-p 0))
  (let ((start 0))
    (declare (type u32 start))
    (dotimes (i (+ len 1) 1)
      (let ((c (if (= i len) 47 (mem-read 8 (wrap 32 (+ ea i))))))
        (declare (type u8 c))
        (when (or (= c 58) (= c 92) (= c 0))
          (return-from apk-name-ok-p 0))
        (when (= c 47)
          (when (and (= (- i start) 2)
                     (= (mem-read 8 (wrap 32 (+ ea start))) 46)
                     (= (mem-read 8 (wrap 32 (+ ea start 1))) 46))
            (return-from apk-name-ok-p 0))
          (setq start (+ i 1)))))))

(defun apk-find-eocd (base size)
  "Locate the ZIP End of Central Directory record at BASE (SIZE bytes) -> offset or -1."
  (declare (type u32 base size))
  (when (< size 22) (return-from apk-find-eocd -1))
  (let ((scan (min size (+ 22 65535))))
    (declare (type u32 scan))
    (dotimes (k (- scan 21))
      (let ((off (- size 22 k)))
        (declare (type u32 off))
        (when (and (= (apk-r32 (wrap 32 (+ base off))) +zip-sig-eocd+)
                   (= (+ off 22 (apk-r16 (wrap 32 (+ base off 20)))) size))
          (return-from apk-find-eocd (wrap 32 off))))))
  -1)

(defun apk-pool-alloc (n)
  "Allocate N bytes (8-byte aligned) in +apk-pool-base+..+apk-pool-end+ -> EA or 0."
  (declare (type u32 n))
  (let* ((aligned (logand (+ *apk-pool-cursor* 7) #xFFFFFFF8))
         (sz (if (= n 0) 8 n))
         (end (+ aligned sz)))
    (declare (type u32 aligned sz end))
    (if (or (< aligned +apk-pool-base+) (> end +apk-pool-end+) (< end aligned))
        0
        (progn
          (setq *apk-pool-cursor* end)
          aligned))))

(defun apk-entry-eq-stage-p (idx ea len)
  "Return 1 if mounted APK entry IDX has exact name matching EA..EA+LEN."
  (declare (type u32 idx ea len))
  (when (/= (aref *apk-name-len* idx) len) (return-from apk-entry-eq-stage-p 0))
  (let ((off (aref *apk-name-off* idx)))
    (declare (type u32 off))
    (dotimes (i len 1)
      (when (/= (aref *apk-names* (+ off i)) (mem-read 8 (wrap 32 (+ ea i))))
        (return-from apk-entry-eq-stage-p 0)))))

(defun apk-find-entry-stage (ea len)
  "Look up a relative path at staging EA..EA+LEN (stripping leading '/') in mounted APK -> index or -1."
  (declare (type u32 ea len))
  (when (= *apk-mounted* 0) (return-from apk-find-entry-stage -1))
  (let ((off 0))
    (declare (type u32 off))
    (loop while (and (< off len) (= (mem-read 8 (wrap 32 (+ ea off))) 47))
          do (setq off (+ off 1)))
    (let ((n (- len off))
          (p (wrap 32 (+ ea off))))
      (declare (type u32 n p))
      (when (= n 0) (return-from apk-find-entry-stage -1))
      (let ((h (apk-fnv32-stage p n)))
        (declare (type u32 h))
        (dotimes (i *apk-entry-count*)
          (when (and (= (aref *apk-name-hash* i) h)
                     (= (apk-entry-eq-stage-p i p n) 1))
            (return-from apk-find-entry-stage i))))))
  -1)

(defun apk-find-entry-wmem (va)
  "Look up a NUL-terminated guest path at wide VA in the mounted APK -> index or -1."
  (declare (type u64 va))
  (when (or (= *apk-mounted* 0) (= va 0)) (return-from apk-find-entry-wmem -1))
  (let ((len 0))
    (declare (type u32 len))
    (loop
      (when (>= len 511) (return))
      (let ((b (wmem-read 8 (+ va len))))
        (declare (type u8 b))
        (when (= b 0) (return))
        (mem-write 8 (wrap 32 (+ +vfs-path-stage+ len)) b)
        (setq len (+ len 1))))
    (apk-find-entry-stage +vfs-path-stage+ len)))

(defmacro apk-stage-prefix-and-find (prefix-str soname-va)
  "Stage PREFIX-STR + NUL-terminated SONAME-VA at +vfs-path-stage+ and look up in mounted APK -> index or -1."
  (let ((sva (gensym "SVA")) (pos (gensym "POS")) (i (gensym "I")) (b (gensym "B"))
        (plen (length prefix-str)))
    `(let ((,sva ,soname-va) (,pos 0))
       (declare (type u64 ,sva) (type u32 ,pos))
       (if (or (= *apk-mounted* 0) (= ,sva 0))
           -1
           (progn
             ,@(loop for k from 0 below plen
                     collect `(progn
                                (mem-write 8 (wrap 32 (+ +vfs-path-stage+ ,pos)) ,(char-code (char prefix-str k)))
                                (setq ,pos (+ ,pos 1))))
             (let ((,i 0))
               (declare (type u32 ,i))
               (loop
                 (when (or (>= ,i 255) (>= ,pos 511)) (return))
                 (let ((,b (wmem-read 8 (+ ,sva ,i))))
                   (declare (type u8 ,b))
                   (when (= ,b 0) (return))
                   (mem-write 8 (wrap 32 (+ +vfs-path-stage+ ,pos)) ,b)
                   (setq ,pos (+ ,pos 1) ,i (+ ,i 1)))))
             (apk-find-entry-stage +vfs-path-stage+ ,pos))))))

(defun apk-find-lib-wmem (soname-va)
  "Look up lib/arm64-v8a/<soname> in the mounted APK -> entry index or -1."
  (declare (type u64 soname-va))
  (apk-stage-prefix-and-find "lib/arm64-v8a/" soname-va))

(defmacro apk-entry-starts-with-p (idx prefix-str)
  (let ((id (gensym "IDX")) (off (gensym "OFF")) (plen (length prefix-str)))
    `(let ((,id ,idx))
       (declare (type u32 ,id))
       (if (< (aref *apk-name-len* ,id) ,plen)
           0
           (let ((,off (aref *apk-name-off* ,id)))
             (declare (type u32 ,off))
             (if (and ,@(loop for k from 0 below plen
                              collect `(= (aref *apk-names* (+ ,off ,k)) ,(char-code (char prefix-str k)))))
                 1 0))))))

(defmacro apk-entry-ends-with-p (idx suffix-str)
  (let ((id (gensym "IDX")) (nlen (gensym "NLEN")) (off (gensym "OFF")) (slen (length suffix-str)))
    `(let* ((,id ,idx) (,nlen (aref *apk-name-len* ,id)))
       (declare (type u32 ,id ,nlen))
       (if (< ,nlen ,slen)
           0
           (let ((,off (+ (aref *apk-name-off* ,id) (- ,nlen ,slen))))
             (declare (type u32 ,off))
             (if (and ,@(loop for k from 0 below slen
                              collect `(= (aref *apk-names* (+ ,off ,k)) ,(char-code (char suffix-str k)))))
                 1 0))))))

(defmacro apk-entry-equals-p (idx lit-str)
  (let ((id (gensym "IDX")) (off (gensym "OFF")) (llen (length lit-str)))
    `(let ((,id ,idx))
       (declare (type u32 ,id))
       (if (/= (aref *apk-name-len* ,id) ,llen)
           0
           (let ((,off (aref *apk-name-off* ,id)))
             (declare (type u32 ,off))
             (if (and ,@(loop for k from 0 below llen
                              collect `(= (aref *apk-names* (+ ,off ,k)) ,(char-code (char lit-str k)))))
                 1 0))))))

(defun apk-entry-elf64-ok-p (idx elf-machine)
  "Return 1 if APK entry IDX is a valid 64-bit little-endian ELF matching ELF-MACHINE."
  (declare (type u32 idx) (type u16 elf-machine))
  (let ((ea (aref *apk-data-ea* idx))
        (sz (aref *apk-data-size* idx)))
    (declare (type u32 ea sz))
    (if (and (>= sz 64)
             (= (apk-r32 ea) #x464C457F)
             (= (apk-r8 (wrap 32 (+ ea 4))) 2)
             (= (apk-r8 (wrap 32 (+ ea 5))) 1)
             (= (apk-r16 (wrap 32 (+ ea 18))) elf-machine))
        1 0)))

(defun apk-find-main-lib (elf-machine)
  "Select the entry ELF64 from lib/arm64-v8a/*.so in the mounted APK:
   1) lib/arm64-v8a/libmain.so, 2) first valid ELF64 with non-zero e_entry, 3) first valid ELF64.
   Returns entry index >= 0 or -1 if none found."
  (declare (type u16 elf-machine))
  (when (= *apk-mounted* 0) (return-from apk-find-main-lib -1))
  (let ((with-entry -1)
        (first-ok -1))
    (declare (type s32 with-entry first-ok))
    (dotimes (i *apk-entry-count*)
      (when (and (= (apk-entry-starts-with-p i "lib/arm64-v8a/") 1)
                 (= (apk-entry-ends-with-p i ".so") 1)
                 (= (apk-entry-elf64-ok-p i elf-machine) 1))
        (when (= (apk-entry-equals-p i "lib/arm64-v8a/libmain.so") 1)
          (return-from apk-find-main-lib i))
        (when (and (< with-entry 0) (/= (apk-r64 (wrap 32 (+ (aref *apk-data-ea* i) 24))) 0))
          (setq with-entry i))
        (when (< first-ok 0)
          (setq first-ok i))))
    (if (>= with-entry 0) with-entry first-ok)))

(defun apk-mount-bytes (base size)
  "Validate and mount a ZIP/APK archive staged at BASE (SIZE bytes) into the in-memory APK pool.
   Returns fmt-ok (0) on success, or fmt-e-format / fmt-e-inflate / fmt-e-space on any error."
  (declare (type u32 base size))
  (apk-reset)
  (let ((eocd-off (apk-find-eocd base size)))
    (declare (type s32 eocd-off))
    (when (< eocd-off 0) (return-from apk-mount-bytes fmt-e-format))
    (let* ((eocd (wrap 32 (+ base (wrap 32 eocd-off))))
           (count (apk-r16 (wrap 32 (+ eocd 10))))
           (cd-sz (apk-r32 (wrap 32 (+ eocd 12))))
           (cd-off (apk-r32 (wrap 32 (+ eocd 16)))))
      (declare (type u32 eocd count cd-sz cd-off))
      (when (or (= count #xFFFF) (= cd-sz #xFFFFFFFF) (= cd-off #xFFFFFFFF)
                (> (+ cd-off cd-sz) size))
        (return-from apk-mount-bytes fmt-e-format))
      (let ((e (wrap 32 (+ base cd-off)))
            (cd-end (wrap 32 (+ base cd-off cd-sz))))
        (declare (type u32 e cd-end))
        (dotimes (i count)
          (when (or (> (+ e 46) cd-end) (/= (apk-r32 e) +zip-sig-cd+))
            (apk-reset)
            (return-from apk-mount-bytes fmt-e-format))
          (let* ((flags (apk-r16 (wrap 32 (+ e 8))))
                 (method (apk-r16 (wrap 32 (+ e 10))))
                 (want-crc (apk-r32 (wrap 32 (+ e 16))))
                 (csize (apk-r32 (wrap 32 (+ e 20))))
                 (usize (apk-r32 (wrap 32 (+ e 24))))
                 (nlen (apk-r16 (wrap 32 (+ e 28))))
                 (elen (apk-r16 (wrap 32 (+ e 30))))
                 (clen (apk-r16 (wrap 32 (+ e 32))))
                 (loc-off (apk-r32 (wrap 32 (+ e 42))))
                 (name-ea (wrap 32 (+ e 46)))
                 (next-e (wrap 32 (+ e 46 nlen elen clen))))
            (declare (type u32 flags method want-crc csize usize nlen elen clen loc-off name-ea next-e))
            (when (or (> next-e cd-end)
                      (/= (logand flags 1) 0)                     ; encrypted refused
                      (not (or (= method 0) (= method 8)))        ; only Stored / Deflate
                      (= csize #xFFFFFFFF) (= usize #xFFFFFFFF) (= loc-off #xFFFFFFFF)
                      (= (apk-name-ok-p name-ea nlen) 0)
                      (and (= method 0) (/= csize usize)))
              (apk-reset)
              (return-from apk-mount-bytes fmt-e-format))
            ;; Skip directory entries (trailing '/'); unpack regular file entries
            (unless (= (apk-r8 (wrap 32 (+ name-ea (- nlen 1)))) 47)
              (when (or (>= *apk-entry-count* +apk-max-entries+)
                        (> (+ *apk-name-used* nlen) +apk-name-pool-cap+)
                        (> (+ loc-off 30) size))
                (apk-reset)
                (return-from apk-mount-bytes fmt-e-space))
              (let ((loc (wrap 32 (+ base loc-off))))
                (declare (type u32 loc))
                (when (/= (apk-r32 loc) +zip-sig-local+)
                  (apk-reset)
                  (return-from apk-mount-bytes fmt-e-format))
                (let* ((lnlen (apk-r16 (wrap 32 (+ loc 26))))
                       (lelen (apk-r16 (wrap 32 (+ loc 28))))
                       (data-off (+ loc-off 30 lnlen lelen)))
                  (declare (type u32 lnlen lelen data-off))
                  (when (> (+ data-off csize) size)
                    (apk-reset)
                    (return-from apk-mount-bytes fmt-e-format))
                  (let ((dst (apk-pool-alloc usize))
                        (src (wrap 32 (+ base data-off))))
                    (declare (type u32 dst src))
                    (when (= dst 0)
                      (apk-reset)
                      (return-from apk-mount-bytes fmt-e-space))
                    (if (= method 0)
                        (dotimes (k usize)
                          (mem-write 8 (wrap 32 (+ dst k)) (mem-read 8 (wrap 32 (+ src k)))))
                        (let ((r (inflate src csize dst usize)))
                          (declare (type s64 r))
                          (when (/= r usize)
                            (apk-reset)
                            (return-from apk-mount-bytes fmt-e-inflate))))
                    (when (/= (crc32 dst usize) want-crc)
                      (apk-reset)
                      (return-from apk-mount-bytes fmt-e-format))
                    ;; Record validated member
                    (let ((idx *apk-entry-count*)
                          (noff *apk-name-used*))
                      (declare (type u32 idx noff))
                      (dotimes (k nlen)
                        (setf (aref *apk-names* (+ noff k)) (mem-read 8 (wrap 32 (+ name-ea k)))))
                      (setf (aref *apk-name-off* idx) noff
                            (aref *apk-name-len* idx) (wrap 16 nlen)
                            (aref *apk-name-hash* idx) (apk-fnv32-stage name-ea nlen)
                            (aref *apk-data-ea* idx) dst
                            (aref *apk-data-size* idx) usize
                            (aref *apk-method* idx) (wrap 16 method)
                            (aref *apk-crc* idx) want-crc)
                      (setq *apk-name-used* (+ noff nlen)
                            *apk-entry-count* (+ idx 1)))))))
            (setq e next-e)))
        (setq *apk-mounted* 1)
        fmt-ok))))

(defun apk-mount-file (path-arg)
  "Read and mount an APK/ZIP archive from CLI option argument PATH-ARG."
  (declare (type u32 path-arg))
  (when (= path-arg #xFFFFFFFF) (return-from apk-mount-file fmt-ok))
  (arg-file-load (size path-arg +apk-raw-base+ 22 +apk-raw-max+) "android" "the APK archive"
    (apk-mount-bytes +apk-raw-base+ size)))
