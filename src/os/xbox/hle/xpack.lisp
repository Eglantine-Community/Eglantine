;;;; xpack.lisp - XPackage's interface of QueryApiImpl: the one package, its chunks, monitors and mounts (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (xgr_api_tables.cpp's table AF406016): the title is one package, of kind main (0);
;;;; every other identifier is E_INVALIDARG where a call checks it. IsPackagedProcess is true. The identifier
;;;; call needs 43 bytes. No feature and no chunk is listed; a chunk is Ready (0) for the package and
;;;; Unavailable (3) for another; the estimate is 0. A monitor is a handle from 1, any non-empty identifier; its
;;;; progress is {totalBytes u64 @0 = 0, installedBytes u64 @8 = 0, totalChunks u32 @16 = 1, installedChunks
;;;; u32 @20 = 1, launchable u32 @24 = 1}; a handle that is not one is E_HANDLE (80070006h). A mount is a handle
;;;; from 5041434B00000001h, any non-empty identifier, its path longer by one than the path. The write stats are
;;;; all zero {startTime u64 @0, duration u64 @8, bytesWritten u64 @16, writeCount u32 @24}. The package
;;;; enumeration lists nothing and calls nothing; the registrations give tokens from 1 and call nothing. The
;;;; install and uninstall calls are E_NOTIMPL: a download never starts. The older interface 0B9D556E has 40
;;;; slots: slot 4 is QueryInterface, slot 39 the enumeration, the rest E_NOTIMPL. The slot order is
;;;; Blackwall's, the public header's, confirmed for slots 11, 20 to 22, 28 to 30 and 35 to 37 *(unverified)*.
;;;;
;;;; Ours: the identifier "Xspe.Title_1.0.0.0_x64__xspe00000000000000" and the mount path "G:\packages\<identifier>".

(in-package :os.xbox)

(defconstant +e-handle+ #x80070006)
(defconstant +pk-monitors+ 8)
(defconstant +pk-mounts+ 8)
(defconstant +pk-mount-base+ #x5041434B00000001)

(declaim (type (simple-array u8 (8)) *pk-mon* *pk-mnt*) (type (simple-array u8 (512)) *pk-mid*)
         (type (simple-array u32 (8)) *pk-midlen*) (type u64 *pk-installed* *pk-progress*))
(defparameter *pk-mon* (make-array 8 :element-type 'u8 :initial-element 0))
(defparameter *pk-mnt* (make-array 8 :element-type 'u8 :initial-element 0))
(defparameter *pk-mid* (make-array 512 :element-type 'u8 :initial-element 0))     ; each mount's identifier, 64 bytes
(defparameter *pk-midlen* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *pk-installed* 0)
(defparameter *pk-progress* 0)

(defun xpack-reset ()
  (dotimes (i 8) (setf (aref *pk-mon* i) 0 (aref *pk-mnt* i) 0 (aref *pk-midlen* i) 0))
  (setq *pk-installed* 0 *pk-progress* 0)
  nil)

(defmacro package-identifier-p (id)
  "1 when the string at ID is the title's package"
  `(let ((a ,id))
     (if (and (/= a 0) (= (cstr-len (wrap 32 a) 64) 42)
              (= (text-same a "Xspe.Title_1.0.0.0_x64__xspe00000000000000") 1))
         1 0)))

(defmacro text-same (a s)
  "1 when the bytes at A are the literal S"
  `(let ((r 1) (p ,a))
     (declare (type u32 r) (type u64 p))
     ,@(loop for c across s for k from 0 collect `(when (/= (mem-read 8 (+ p ,k)) ,(char-code c)) (setq r 0)))
     r))

(defxhle "xgameruntime.dll" "$com$package$IsPackagedProcess" :ret :u64 :args ((this :addr) (is-packaged :addr))
  (if (= is-packaged 0) +e-pointer+ (progn (mem-write 8 is-packaged 1) 0)))

(defxhle "xgameruntime.dll" "$com$package$GetCurrentProcessPackageIdentifier" :ret :u64
  :args ((this :addr) (size :usize) (identifier :addr))
  (cond ((= identifier 0) +e-pointer+)
        ((< size 43) +e-not-sufficient-buffer+)
        (t (put-literal identifier "Xspe.Title_1.0.0.0_x64__xspe00000000000000") (mem-write 8 (+ identifier 42) 0) 0)))

(defxhle "xgameruntime.dll" "$com$package$GetPackageKind" :ret :u64 :args ((this :addr) (identifier :addr) (kind :addr))
  (cond ((or (= identifier 0) (= kind 0)) +e-pointer+)
        ((= (package-identifier-p identifier) 0) +e-invalidarg+)
        (t (mem-write 32 kind 0 :le) 0)))

(defxhle "xgameruntime.dll" "$com$package$EnumerateFeatures" :ret :u64
  :args ((this :addr) (identifier :addr) (context :addr) (callback :addr))
  (cond ((= callback 0) +e-invalidarg+)
        ((and (/= identifier 0) (= (package-identifier-p identifier) 0)) +e-invalidarg+)
        (t 0)))

(defxhle "xgameruntime.dll" "$com$package$EnumerateChunkAvailability" :ret :u64
  :args ((this :addr) (identifier :addr) (selector-count :usize) (selectors :addr) (context :addr) (callback :addr))
  (cond ((= callback 0) +e-invalidarg+)
        ((and (/= identifier 0) (= (package-identifier-p identifier) 0)) +e-invalidarg+)
        (t 0)))

(defxhle "xgameruntime.dll" "$com$package$FindChunkAvailability" :ret :u64
  :args ((this :addr) (identifier :addr) (selector-count :usize) (selectors :addr) (availability :addr))
  (cond ((= availability 0) +e-pointer+)
        ((or (= identifier 0) (and (> selector-count 0) (= selectors 0))) +e-invalidarg+)
        (t (mem-write 32 availability (if (= (package-identifier-p identifier) 1) 0 3) :le) 0)))

(defxhle "xgameruntime.dll" "$com$package$EstimateDownloadSize" :ret :u64
  :args ((this :addr) (identifier :addr) (selector-count :usize) (selectors :addr) (download-size :addr)
         (is-fully-downloaded :addr))
  (cond ((= download-size 0) +e-pointer+)
        ((or (= identifier 0) (= (package-identifier-p identifier) 0)) +e-invalidarg+)
        (t (mem-write 64 download-size 0 :le)
           (unless (= is-fully-downloaded 0) (mem-write 8 is-fully-downloaded 1))
           0)))

(defxhle "xgameruntime.dll" "$com$package$ChangeChunkInstallOrder" :ret :u64
  :args ((this :addr) (identifier :addr) (selector-count :usize) (selectors :addr))
  (if (and (/= identifier 0) (= (package-identifier-p identifier) 1)) 0 +e-invalidarg+))

(defun monitor-ok (m)
  (declare (type u64 m))
  (and (>= m 1) (<= m +pk-monitors+) (= (aref *pk-mon* (- m 1)) 1)))

(defxhle "xgameruntime.dll" "$com$package$GetInstallationProgress" :ret :u64
  :args ((this :addr) (monitor :u64) (progress :addr))
  (cond ((= progress 0) +e-pointer+)
        ((not (monitor-ok monitor)) +e-handle+)
        (t (guest-zero (wrap 32 progress) 32)
           (mem-write 32 (+ progress 16) 1 :le) (mem-write 32 (+ progress 20) 1 :le) (mem-write 32 (+ progress 24) 1 :le)
           0)))

(defxhle "xgameruntime.dll" "$com$package$CreateInstallationMonitor" :ret :u64
  :args ((this :addr) (identifier :addr) (selector-count :usize) (selectors :addr) (update-interval :u32)
         (queue :addr) (monitor :addr))
  (let ((slot -1))
    (declare (type (signed-byte 32) slot))
    (dotimes (i +pk-monitors+) (when (and (< slot 0) (= (aref *pk-mon* i) 0)) (setq slot i)))
    (cond ((= monitor 0) +e-pointer+)
          ((or (= identifier 0) (= (mem-read 8 identifier) 0)) +e-invalidarg+)
          ((< slot 0) +e-outofmemory+)
          (t (setf (aref *pk-mon* slot) 1)
             (mem-write 64 monitor (+ slot 1) :le)
             0))))

(defxhle "xgameruntime.dll" "$com$package$UpdateInstallationMonitor" :ret :u64 :args ((this :addr) (monitor :u64))
  (if (monitor-ok monitor) 0 +e-handle+))

(defxhle "xgameruntime.dll" "$com$package$CloseInstallationMonitorHandle" :ret :u64 :args ((this :addr) (monitor :u64))
  (if (monitor-ok monitor) (progn (setf (aref *pk-mon* (- monitor 1)) 0) 1) 0))

(defxhle "xgameruntime.dll" "$com$package$RegisterInstallationProgressChanged" :ret :u64
  :args ((this :addr) (monitor :u64) (queue :addr) (context :addr) (callback :addr) (token :addr))
  (cond ((or (= callback 0) (= token 0)) +e-invalidarg+)
        ((not (monitor-ok monitor)) +e-handle+)
        (t (setq *pk-progress* (+ *pk-progress* 1)) (mem-write 64 token *pk-progress* :le) 0)))

(defxhle "xgameruntime.dll" "$com$package$UnregisterInstallationProgressChanged" :ret :u64
  :args ((this :addr) (token :u64) (wait :u32))
  (if (and (/= token 0) (<= token *pk-progress*)) 1 0))

(defxhle "xgameruntime.dll" "$com$package$EnumeratePackages" :ret :u64
  :args ((this :addr) (kind :u32) (scope :u32) (context :addr) (callback :addr))
  (if (= callback 0) +e-invalidarg+ 0))

(defxhle "xgameruntime.dll" "$com$package$RegisterPackageInstalled" :ret :u64
  :args ((this :addr) (queue :addr) (context :addr) (callback :addr) (token :addr))
  (if (or (= callback 0) (= token 0))
      +e-invalidarg+
      (progn (setq *pk-installed* (+ *pk-installed* 1)) (mem-write 64 token *pk-installed* :le) 0)))

(defxhle "xgameruntime.dll" "$com$package$UnregisterPackageInstalled" :ret :u64 :args ((this :addr) (token :u64) (wait :u32))
  (if (and (/= token 0) (<= token *pk-installed*)) 1 0))

(defun package-mount (identifier)
  "the identifier's mount -> its handle, 0 when there is none to make"
  (declare (type u64 identifier))
  (let ((slot -1) (n (cstr-len (wrap 32 identifier) 63)))
    (declare (type (signed-byte 32) slot) (type u32 n))
    (dotimes (i +pk-mounts+) (when (and (< slot 0) (= (aref *pk-mnt* i) 0)) (setq slot i)))
    (if (< slot 0)
        0
        (progn (setf (aref *pk-mnt* slot) 1 (aref *pk-midlen* slot) n)
               (dotimes (i n) (setf (aref *pk-mid* (+ (* slot 64) i)) (mem-read 8 (+ identifier i))))
               (+ +pk-mount-base+ slot)))))

(defun mount-slot (m)
  (declare (type u64 m))
  (if (and (>= m +pk-mount-base+) (< m (+ +pk-mount-base+ +pk-mounts+)) (= (aref *pk-mnt* (- m +pk-mount-base+)) 1))
      (- m +pk-mount-base+)
      -1))

(defxhle "xgameruntime.dll" "$com$package$Mount" :ret :u64 :args ((this :addr) (identifier :addr) (mount :addr))
  (cond ((= mount 0) +e-pointer+)
        ((or (= identifier 0) (= (mem-read 8 identifier) 0)) +e-invalidarg+)
        (t (let ((m (package-mount identifier)))
             (if (= m 0) +e-outofmemory+ (progn (mem-write 64 mount m :le) 0))))))

(defxhle "xgameruntime.dll" "$com$package$MountWithUiAsync" :ret :u64 :args ((this :addr) (identifier :addr) (async :addr))
  (cond ((= async 0) +e-invalidarg+)
        ((or (= identifier 0) (= (mem-read 8 identifier) 0)) +e-invalidarg+)
        (t (let ((hr (hle-async async +hle-op-mount+)))
             (when (= hr 0) (setf (aref *gs-a0* *xgr-begun*) identifier))
             hr))))

(defxhle "xgameruntime.dll" "$com$package$MountWithUiResult" :ret :u64 :args ((this :addr) (async :addr) (mount :addr))
  (if (or (= async 0) (= mount 0))
      +e-invalidarg+
      (let ((st (hle-async-result async)))
        (when (= st 0) (mem-write 64 mount *xgr-result* :le))
        st)))

(defxhle "xgameruntime.dll" "$com$package$CloseMountHandle" :ret :u64 :args ((this :addr) (mount :u64))
  (let ((s (mount-slot mount)))
    (if (>= s 0) (progn (setf (aref *pk-mnt* s) 0) 1) 0)))

(defxhle "xgameruntime.dll" "$com$package$GetMountPathSize" :ret :u64 :args ((this :addr) (mount :u64) (size :addr))
  (let ((s (mount-slot mount)))
    (cond ((= size 0) +e-pointer+)
          ((< s 0) +e-handle+)
          (t (mem-write 64 size (+ 12 (aref *pk-midlen* s) 1) :le) 0))))

(defxhle "xgameruntime.dll" "$com$package$GetMountPath" :ret :u64
  :args ((this :addr) (mount :u64) (size :usize) (path :addr) (used :addr))
  (let ((s (mount-slot mount)))
    (cond ((= path 0) +e-pointer+)
          ((< s 0) +e-handle+)
          (t (let ((need (+ 12 (aref *pk-midlen* s) 1)))
               (unless (= used 0) (mem-write 64 used need :le))
               (if (< size need)
                   +e-not-sufficient-buffer+
                   (progn (put-literal path "G:\\packages\\")
                          (dotimes (i (aref *pk-midlen* s)) (mem-write 8 (+ path 12 i) (aref *pk-mid* (+ (* s 64) i))))
                          (mem-write 8 (+ path 12 (aref *pk-midlen* s)) 0)
                          0)))))))

(defxhle "xgameruntime.dll" "$com$package$GetWriteStats" :ret :u64 :args ((this :addr) (stats :addr))
  (if (= stats 0) +e-pointer+ (progn (guest-zero (wrap 32 stats) 32) 0)))

(defxarea :package ("AF406016-E850-4AA8-A88D-2F3DCB9DAC7E" "F92D8712-2B27-4D8A-BF01-11A6F8E3EB42")
  (:thunk "$com$package$IsPackagedProcess") (:thunk "$com$package$GetCurrentProcessPackageIdentifier")
  (:thunk "$com$package$GetPackageKind") (:thunk "$com$package$EnumerateFeatures")
  (:thunk "$com$package$EnumerateChunkAvailability") (:thunk "$com$package$FindChunkAvailability")
  (:thunk "$com$package$EstimateDownloadSize") (:thunk "$com$package$ChangeChunkInstallOrder")
  "XPackageGetUserLocale" (:thunk "$com$package$GetInstallationProgress")
  (:thunk "$com$package$CreateInstallationMonitor") (:thunk "$com$package$UpdateInstallationMonitor")
  (:thunk "$com$package$CloseInstallationMonitorHandle") (:thunk "$com$package$RegisterInstallationProgressChanged")
  nil nil nil
  (:thunk "$com$package$EnumeratePackages") (:thunk "$com$package$RegisterPackageInstalled")
  (:thunk "$com$package$UnregisterPackageInstalled") (:thunk "$com$package$Mount")
  (:thunk "$com$package$MountWithUiAsync") (:thunk "$com$package$MountWithUiResult")
  (:thunk "$com$package$CloseMountHandle") (:thunk "$com$package$GetMountPathSize")
  (:thunk "$com$package$EnumeratePackages") (:thunk "$com$package$RegisterPackageInstalled")
  (:thunk "$com$package$UnregisterPackageInstalled") (:thunk "$com$package$GetMountPath")
  (:thunk "$com$package$GetWriteStats") nil nil
  (:thunk "$com$package$EnumeratePackages") (:thunk "$com$package$RegisterPackageInstalled")
  (:thunk "$com$package$UnregisterPackageInstalled") (:thunk "$com$package$UnregisterInstallationProgressChanged"))

(defxarea :package-old ("0B9D556E-AB70-43F4-BAA0-9999AC4CB040" (:api "AF406016-E850-4AA8-A88D-2F3DCB9DAC7E"))
  nil (:thunk "$com$IUnknown$QueryInterface")
  nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil nil
  nil nil nil nil (:thunk "$com$package$EnumeratePackages"))
