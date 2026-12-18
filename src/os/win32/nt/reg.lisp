;;;; reg.lisp - the registry described in Lisp, and the NLS files.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The registry is a table written below (define-reg-table). At compile time the macro turns it into typed
;;;; arrays: a key record per key (its name, parent, link), a value record per value (its key, name, type,
;;;; data) and one pool of elements: a UTF-16 code unit for each unit of a name, a byte for each byte of
;;;; data. The arrays have the table's keys and values, then free slots for the keys and values a program
;;;; creates (NtCreateKey, NtSetValueKey), of fixed capacities (+reg-rt-keys+, +reg-rt-values+,
;;;; +reg-rt-pool+). Nothing is saved to a file: the registry is in memory only (gap).
;;;;
;;;; A key handle is an object of kind +obj-key+ whose payload is the key's index (object.lisp). Names are
;;;; compared case-insensitively ([WINESRC] dlls/ntdll/unix/registry.c: NT keys are not case sensitive).
;;;; A name relative to RootDirectory joins the key of that handle; an absolute name begins with
;;;; \Registry and the walk starts at the top ([WINESRC] server/registry.c, the \REGISTRY root).
;;;;
;;;; The values of this table: [WINESRC] loader/wine.inf.in, the HKLM and HKCU lines named in each group
;;;; (the key names and most values are Wine's); *(unverified)* marks a value chosen here, or one whose
;;;; number is not in Wine's file. The control set link: [WINESRC] server/registry.c, the KEY_SYMLINK key
;;;; that sets ControlSet001 (set_value REG_LINK).
;;;;
;;;; The NLS files: [WINESRC] dlls/ntdll/unix/env.c, get_nls_file_path and NtGetNlsSectionPtr. The
;;;; directory is --nls-dir (*opt-nls-dir*) or, without it, /usr/share/wine/nls (the default of a Wine
;;;; package *(unverified: the path of a distribution's Wine package)*). The section numbers are
;;;; [WINESRC] dlls/ntdll/locale_private.h (SORTKEYS 9, CASEMAP 10, CODEPAGE 11, NORMALIZE 12).
;;;;
;;;; Gaps: no saved hives (NtSaveKey, NtLoadKey, NtFlushKey are not implemented); NtNotifyChangeKey and
;;;; NtNotifyChangeMultipleKeys are not implemented; NtRenameKey is not implemented; a transacted open or
;;;; create (a non-zero transaction handle) is not implemented; a value that is set again with more data
;;;; than its old data takes new pool space and the old space is not reused; a buffer too small for a
;;;; query returns STATUS_BUFFER_TOO_SMALL with no partial data; LastWriteTime is zero.

(in-package :os.win32)

(declaim (type u32 *reg-ready* *reg-created* *reg-err* *reg-said* *loc-user* *loc-sys* *ui-user*))

;;; ---- the table: its macro (compile time) ----------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defconstant +reg-rt-keys+ 256)       ; the keys a program creates, after the table's
  (defconstant +reg-rt-values+ 512)     ; the values, after the table's
  (defconstant +reg-rt-pool+ 65536)     ; the pool's elements for them

  (defun reg-split (path)
    "the components of PATH, split at each backslash"
    (let ((parts nil) (start 0))
      (dotimes (i (+ (length path) 1))
        (when (or (= i (length path)) (char= (char path i) #\\))
          (when (> i start) (push (subseq path start i) parts))
          (setq start (+ i 1))))
      (nreverse parts)))

  (defun reg-sz-bytes (s)
    "the bytes of a REG_SZ: each ASCII character as UTF-16LE, then the NUL unit"
    (let ((r nil))
      (loop for c across s
            do (when (>= (char-code c) 128) (error "win32 registry: the table's value ~S is not ASCII" s))
               (push (char-code c) r) (push 0 r))
      (push 0 r) (push 0 r)
      (nreverse r)))

  (defun reg-dword-bytes (d)
    "the bytes of a REG_DWORD, little endian"
    (list (ldb (byte 8 0) d) (ldb (byte 8 8) d) (ldb (byte 8 16) d) (ldb (byte 8 24) d)))

  (defun reg-name-units (s)
    "the UTF-16 units of the ASCII name S"
    (let ((r nil))
      (loop for c across s
            do (when (>= (char-code c) 128) (error "win32 registry: the table's name ~S is not ASCII" s))
               (push (char-code c) r))
      (nreverse r)))

  (defun reg-table-expand (rows)
    "the forms of the table ROWS: a row is (path) for a key, (path name type data) for a value (type :sz or
     :dword), or (:link path target) for a key whose subkeys are those of TARGET (the ControlSet001 link)"
    (let ((keys nil) (nkeys 0)
          (index (make-hash-table :test #'equal))
          (vals nil) (links nil)
          (pool nil) (npool 0))
      (labels ((key-of (path)
                 (or (gethash path index)
                     (let* ((parts (reg-split path))
                            (parent (if (cdr parts)
                                        (key-of (format nil "~{~a~^\\~}" (butlast parts)))
                                        -1))
                            (i nkeys))
                       (push (list (car (last parts)) parent) keys)
                       (incf nkeys)
                       (setf (gethash path index) i)))))
        (dolist (row rows)
          (cond ((eq (first row) :link) (push (cons (key-of (second row)) (key-of (third row))) links))
                ((= (length row) 1) (key-of (first row)))
                (t (push (list (key-of (first row)) (second row) (third row) (fourth row)) vals))))
        ;; ctil's arrays have no fill pointer: the keys and the pool are lists built in reverse, then arrays
        (setq keys (make-array nkeys :initial-contents (reverse keys)))
        (let ((recs nil) (vrecs nil) (nk (length keys)) (nv (length vals)))
          ;; the pool: each key's name, then each value's name and data
          (dotimes (k nk)
            (let* ((e (aref keys k)) (off npool) (units (reg-name-units (first e))))
              (dolist (u units) (push u pool) (incf npool))
              (push (list off (length units) (second e)) recs)))
          (dolist (v (reverse vals))
            (destructuring-bind (k name type data) v
              (let* ((noff npool) (nunits (reg-name-units name)))
                (dolist (u nunits) (push u pool) (incf npool))
                (let* ((doff npool)
                       (bytes (ecase type
                                (:sz (reg-sz-bytes data))
                                (:dword (reg-dword-bytes data))))
                       (tyc (ecase type (:sz 1) (:dword 4))))
                  (dolist (b bytes) (push b pool) (incf npool))
                  (push (list k noff (length nunits) tyc doff (length bytes)) vrecs)))))
          (setq recs (reverse recs) vrecs (reverse vrecs))
          (setq pool (make-array npool :initial-contents (reverse pool)))
          (let* ((np (length pool))
                 (kmax (+ nk +reg-rt-keys+))
                 (vmax (+ nv +reg-rt-values+))
                 (pmax (+ np +reg-rt-pool+)))
            `(progn
               (defconstant +reg-keys-max+ ,kmax)
               (defconstant +reg-values-max+ ,vmax)
               (defconstant +reg-pool-max+ ,pmax)
               (declaim (type (simple-array u32 (,kmax)) *rk-off* *rk-len* *rk-link*)
                        (type (simple-array (signed-byte 32) (,kmax)) *rk-parent*)
                        (type (simple-array u8 (,kmax)) *rk-used*)
                        (type (simple-array (signed-byte 32) (,vmax)) *rv-key*)
                        (type (simple-array u32 (,vmax)) *rv-name-off* *rv-name-len* *rv-type*
                              *rv-data-off* *rv-data-len*)
                        (type (simple-array u8 (,vmax)) *rv-used*)
                        (type (simple-array u16 (,pmax)) *reg-pool*)
                        (type u32 *reg-pool-top*))
               (defparameter *rk-off* (make-array ,kmax :element-type 'u32 :initial-element 0))
               (defparameter *rk-len* (make-array ,kmax :element-type 'u32 :initial-element 0))
               (defparameter *rk-link* (make-array ,kmax :element-type 'u32 :initial-element 0))
               (defparameter *rk-parent* (make-array ,kmax :element-type '(signed-byte 32) :initial-element -1))
               (defparameter *rk-used* (make-array ,kmax :element-type 'u8 :initial-element 0))
               (defparameter *rv-key* (make-array ,vmax :element-type '(signed-byte 32) :initial-element -1))
               (defparameter *rv-name-off* (make-array ,vmax :element-type 'u32 :initial-element 0))
               (defparameter *rv-name-len* (make-array ,vmax :element-type 'u32 :initial-element 0))
               (defparameter *rv-type* (make-array ,vmax :element-type 'u32 :initial-element 0))
               (defparameter *rv-data-off* (make-array ,vmax :element-type 'u32 :initial-element 0))
               (defparameter *rv-data-len* (make-array ,vmax :element-type 'u32 :initial-element 0))
               (defparameter *rv-used* (make-array ,vmax :element-type 'u8 :initial-element 0))
               (defparameter *reg-pool* (make-array ,pmax :element-type 'u16 :initial-element 0))
               (defparameter *reg-pool-top* 0)
               (defun reg-table-load ()
                 ,@(loop for k from 0 below np
                         collect `(setf (aref *reg-pool* ,k) ,(aref pool k)))
                 ,@(loop for r in recs for k from 0
                         collect `(setf (aref *rk-off* ,k) ,(first r) (aref *rk-len* ,k) ,(second r)
                                        (aref *rk-parent* ,k) ,(third r) (aref *rk-used* ,k) 1))
                 ,@(loop for l in links
                         collect `(setf (aref *rk-link* ,(car l)) ,(+ (cdr l) 1)))
                 ,@(loop for v in vrecs for i from 0
                         collect `(setf (aref *rv-key* ,i) ,(first v) (aref *rv-name-off* ,i) ,(second v)
                                        (aref *rv-name-len* ,i) ,(third v) (aref *rv-type* ,i) ,(fourth v)
                                        (aref *rv-data-off* ,i) ,(fifth v) (aref *rv-data-len* ,i) ,(sixth v)
                                        (aref *rv-used* ,i) 1))
                 (setq *reg-pool-top* ,np)
                 nil)))))))

  )

;;; the table's macro: one form per row; a key row names a key, a value row a value of that key
(defmacro define-reg-table (&rest rows)
  "the registry's arrays and their loader, from the table ROWS (see reg-table-expand)"
  (reg-table-expand rows))

;;; ---- the table ------------------------------------------------------------------------------------------

;; [WINESRC] loader/wine.inf.in, HKLM,System\CurrentControlSet\Control\Session Manager\Environment; the
;; values are *(unverified)* unless named. SystemRoot is Wine's CurrentVersionNT value (line 376).
(define-reg-table
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "SystemRoot" :sz "C:\\windows")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "windir" :sz "C:\\windows")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "TEMP" :sz "C:\\windows\\temp")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "TMP" :sz "C:\\windows\\temp")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "PATH" :sz
   "C:\\windows\\system32;C:\\windows")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "ComSpec" :sz
   "C:\\windows\\system32\\cmd.exe")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "PATHEXT" :sz
   ".COM;.EXE;.BAT;.CMD")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "PROCESSOR_ARCHITECTURE" :sz "AMD64")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "NUMBER_OF_PROCESSORS" :sz "4")
  ("Machine\\System\\ControlSet001\\Control\\Session Manager\\Environment" "OS" :sz "Windows_NT")
  ;; [WINESRC] loader/wine.inf.in, HKLM,System\CurrentControlSet\Control\Nls\Language and \Nls\CodePage
  ("Machine\\System\\ControlSet001\\Control\\Nls\\Language" "Default" :sz "0409")
  ("Machine\\System\\ControlSet001\\Control\\Nls\\Language" "InstallLanguage" :sz "0409")
  ("Machine\\System\\ControlSet001\\Control\\Nls\\CodePage" "ACP" :sz "1252")       ; *(unverified)* values
  ("Machine\\System\\ControlSet001\\Control\\Nls\\CodePage" "OEMCP" :sz "437")
  ("Machine\\System\\ControlSet001\\Control\\Nls\\CodePage" "MACCP" :sz "10000")
  ("Machine\\System\\ControlSet001\\Control\\Nls\\Locale" "" :sz "00000409")
  ("Machine\\System\\ControlSet001\\Control\\Nls\\Sorting")
  ;; [WINESRC] loader/wine.inf.in, HKLM,System\CurrentControlSet\Control\TimeZoneInformation (the UTC zone:
  ;; the name keys are Wine's "" values; the zone and the bias are *(unverified)*)
  ("Machine\\System\\ControlSet001\\Control\\TimeZoneInformation" "TimeZoneKeyName" :sz "UTC")
  ("Machine\\System\\ControlSet001\\Control\\TimeZoneInformation" "StandardName" :sz "")
  ("Machine\\System\\ControlSet001\\Control\\TimeZoneInformation" "Bias" :dword 0)
  ;; [WINESRC] server/registry.c, the symbolic link ControlSet001 ([WINESRC] loader/wine.inf.in names the
  ;; key CurrentControlSet, Control\Nls and the rest under it)
  (:link "Machine\\System\\CurrentControlSet" "Machine\\System\\ControlSet001")
  ;; [WINESRC] loader/wine.inf.in, HKLM,%CurrentVersionNT% (line 373-376): ProductName and the build are
  ;; *(unverified)* except CurrentVersion 6.3 and the build 19045, which the brief names
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "ProductName" :sz "Windows 10 Pro")
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "CurrentVersion" :sz "6.3")
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "CurrentBuild" :sz "19045")
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "CurrentBuildNumber" :sz "19045")
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "CurrentMajorVersionNumber" :dword 10)
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "CurrentMinorVersionNumber" :dword 0)
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "EditionID" :sz "Professional")
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "InstallationType" :sz "Client")
  ("Machine\\Software\\Microsoft\\Windows NT\\CurrentVersion" "SystemRoot" :sz "C:\\windows")
  ;; [WINESRC] loader/wine.inf.in, HKLM,%CurrentVersion% (lines 345, 348): the directories are *(unverified)*
  ("Machine\\Software\\Microsoft\\Windows\\CurrentVersion" "ProgramFilesDir" :sz "C:\\Program Files")
  ("Machine\\Software\\Microsoft\\Windows\\CurrentVersion" "CommonFilesDir" :sz "C:\\Program Files\\Common Files")
  ;; [WINESRC] loader/wine.inf.in, HKCU,Environment is not in the file: the user's Environment keys are
  ;; *(unverified)*, for .Default and for the user SID the program runs as (a chosen SID)
  ("User\\.Default\\Environment" "TEMP" :sz "C:\\windows\\temp")
  ("User\\.Default\\Environment" "TMP" :sz "C:\\windows\\temp")
  ("User\\.Default\\Control Panel\\International" "LocaleName" :sz "en-US")
  ("User\\.Default\\Control Panel\\International" "sLanguage" :sz "ENU")
  ("User\\.Default\\Control Panel\\International" "sCountry" :sz "United States")
  ("User\\.Default\\Control Panel\\International" "sDecimal" :sz ".")
  ("User\\.Default\\Control Panel\\International" "sThousand" :sz ",")
  ("User\\.Default\\Control Panel\\International" "sShortDate" :sz "M/d/yyyy")
  ("User\\S-1-5-21-0-0-0-1000\\Environment" "TEMP" :sz "C:\\windows\\temp")
  ("User\\S-1-5-21-0-0-0-1000\\Environment" "TMP" :sz "C:\\windows\\temp")
  ("User\\S-1-5-21-0-0-0-1000\\Control Panel\\International" "LocaleName" :sz "en-US")
  ("User\\S-1-5-21-0-0-0-1000\\Control Panel\\International" "sLanguage" :sz "ENU")
  ("User\\S-1-5-21-0-0-0-1000\\Control Panel\\International" "sCountry" :sz "United States")
  ("User\\S-1-5-21-0-0-0-1000\\Control Panel\\International" "sDecimal" :sz ".")
  ("User\\S-1-5-21-0-0-0-1000\\Control Panel\\International" "sThousand" :sz ",")
  ("User\\S-1-5-21-0-0-0-1000\\Control Panel\\International" "sShortDate" :sz "M/d/yyyy"))

;;; ---- the state --------------------------------------------------------------------------------------------

(defparameter *reg-ready* 0)           ; 1 once the table is loaded (reg-ensure)
(defparameter *reg-created* 0)         ; 1 when the last component of a create walk was made
(defparameter *reg-err* 0)             ; the status of a failed walk or create
(defparameter *reg-said* 0)            ; bit N: the unsupported call N was named once
(defparameter *loc-user* #x409)        ; the user's default locale (LCID en-US); Wine's user_lcid
(defparameter *loc-sys* #x409)         ; the system's default locale; Wine's system_lcid
(defparameter *ui-user* #x409)         ; the user's default UI language (LANGID)

(defconstant +reg-created-new+ 1)      ; REG_CREATED_NEW_KEY
(defconstant +reg-opened-existing+ 2)  ; REG_OPENED_EXISTING_KEY
(defconstant +status-invalid-parameter-1+ #xC00000EF)  ; [WINESRC] include/ntstatus.h
(defconstant +status-cannot-delete+ #xC0000121)        ; [WINESRC] include/ntstatus.h
(defconstant +reg-scratch+ (+ +buf-base+ #x60000))     ; a key's full name, UTF-16 (guest memory)
(declaim (type u32 *opt-nls-dir*))
(defparameter *opt-nls-dir* #xFFFFFFFF)               ; --nls-dir: the argument's index, #xFFFFFFFF none
(declaim (type (simple-array u32 (5)) *reg-stats*))
(defparameter *reg-stats* (make-array 5 :element-type 'u32 :initial-element 0))

(defun key-release (payload)
  "the last handle to the key PAYLOAD (its index) is closed: the key stays in the registry, nothing to free"
  (declare (type u32 payload) (ignorable payload))
  nil)

(defun reg-ensure ()
  "the table is loaded (once) and the locale state is set"
  (when (= *reg-ready* 0)
    (reg-table-load)
    (setq *reg-ready* 1))
  nil)

(defun reg-first-time (bit)
  "T the first time the unsupported call numbered BIT is made (the caller says its name then)"
  (declare (type u32 bit))
  (let ((m (ash 1 bit)))
    (if (= (logand *reg-said* m) 0)
        (progn (setq *reg-said* (logior *reg-said* m)) t)
        nil)))

;;; ---- the key and value records ----------------------------------------------------------------------------

(defun reg-match-name (ga gn off n)
  "the GN guest UTF-16 units at GA are the pool's N units at OFF, case ignored"
  (declare (type u64 ga) (type u32 gn off n))
  (if (/= gn n)
      nil
      (let ((d 0))
        (declare (type u32 d))
        (dotimes (i n)
          (when (/= (wchar-lower (mem-read 16 (+ ga (* 2 i)) :le)) (wchar-lower (aref *reg-pool* (+ off i))))
            (setq d 1)))
        (= d 0))))

(defun reg-link-target (k)
  "the key K names, or the key its symbolic link names"
  (declare (type (signed-byte 32) k))
  (if (< k 0) k (let ((l (aref *rk-link* k))) (if (> l 0) (- l 1) k))))

(defun reg-key-child (parent ga gn)
  "the key under PARENT (-1: the top) named by the GN units at GA -> its index, -1 when none"
  (declare (type (signed-byte 32) parent) (type u64 ga) (type u32 gn))
  (let ((r -1) (k 0))
    (declare (type (signed-byte 32) r) (type u32 k))
    (loop while (and (< k +reg-keys-max+) (< r 0))
          do (when (and (= (aref *rk-used* k) 1) (= (aref *rk-parent* k) parent)
                        (reg-match-name ga gn (aref *rk-off* k) (aref *rk-len* k)))
               (setq r k))
             (setq k (+ k 1)))
    r))

(defun reg-free-key ()
  "a free key slot -> its index, -1 when the table is full"
  (let ((r -1) (k 0))
    (declare (type (signed-byte 32) r) (type u32 k))
    (loop while (and (< k +reg-keys-max+) (< r 0))
          do (when (= (aref *rk-used* k) 0) (setq r k))
             (setq k (+ k 1)))
    r))

(defun reg-free-value ()
  "a free value slot -> its index, -1 when the table is full"
  (let ((r -1) (v 0))
    (declare (type (signed-byte 32) r) (type u32 v))
    (loop while (and (< v +reg-values-max+) (< r 0))
          do (when (= (aref *rv-used* v) 0) (setq r v))
             (setq v (+ v 1)))
    r))

(defun reg-pool-alloc (n)
  "N elements of the pool -> their offset, -1 when the pool is full"
  (declare (type u32 n))
  (if (> (+ *reg-pool-top* n) +reg-pool-max+)
      -1
      (let ((off *reg-pool-top*))
        (setq *reg-pool-top* (+ off n))
        off)))

(defun reg-pool-in-units (off ga n)
  "the N guest UTF-16 units at GA are copied into the pool at OFF"
  (declare (type u32 off n) (type u64 ga))
  (dotimes (i n) (setf (aref *reg-pool* (+ off i)) (mem-read 16 (+ ga (* 2 i)) :le)))
  nil)

(defun reg-pool-in-bytes (off ga n)
  "the N guest bytes at GA are copied into the pool at OFF, one element a byte"
  (declare (type u32 off n) (type u64 ga))
  (dotimes (i n) (setf (aref *reg-pool* (+ off i)) (mem-read 8 (+ ga i))))
  nil)

(defun reg-key-new (parent ga gn)
  "a new key named by the GN units at GA under PARENT -> its index, -1 when no slot or pool is left"
  (declare (type (signed-byte 32) parent) (type u64 ga) (type u32 gn))
  (let ((k (reg-free-key)))
    (declare (type (signed-byte 32) k))
    (if (< k 0)
        -1
        (let ((off (reg-pool-alloc gn)))
          (declare (type (signed-byte 32) off))
          (if (< off 0)
              -1
              (progn
                (reg-pool-in-units off ga gn)
                (setf (aref *rk-off* k) off (aref *rk-len* k) gn (aref *rk-parent* k) parent
                      (aref *rk-link* k) 0 (aref *rk-used* k) 1)
                k))))))

(defun reg-nth-child (k index)
  "the INDEXth (from 0) child of key K -> its index, -1 when none"
  (declare (type (signed-byte 32) k) (type u32 index))
  (let ((r -1) (c 0) (n 0))
    (declare (type (signed-byte 32) r) (type u32 c n))
    (loop while (and (< c +reg-keys-max+) (< r 0))
          do (when (and (= (aref *rk-used* c) 1) (= (aref *rk-parent* c) k))
               (when (= n index) (setq r c))
               (setq n (+ n 1)))
             (setq c (+ c 1)))
    r))

(defun reg-nth-value (k index)
  "the INDEXth (from 0) value of key K -> its index, -1 when none"
  (declare (type (signed-byte 32) k) (type u32 index))
  (let ((r -1) (v 0) (n 0))
    (declare (type (signed-byte 32) r) (type u32 v n))
    (loop while (and (< v +reg-values-max+) (< r 0))
          do (when (and (= (aref *rv-used* v) 1) (= (aref *rv-key* v) k))
               (when (= n index) (setq r v))
               (setq n (+ n 1)))
             (setq v (+ v 1)))
    r))

(defun reg-value-find (k ga gn)
  "the value of key K named by the GN units at GA (case ignored, 0 units: the default value) -> its index, -1"
  (declare (type (signed-byte 32) k) (type u64 ga) (type u32 gn))
  (let ((r -1) (v 0))
    (declare (type (signed-byte 32) r) (type u32 v))
    (loop while (and (< v +reg-values-max+) (< r 0))
          do (when (and (= (aref *rv-used* v) 1) (= (aref *rv-key* v) k)
                        (reg-match-name ga gn (aref *rv-name-off* v) (aref *rv-name-len* v)))
               (setq r v))
             (setq v (+ v 1)))
    r))

(defun reg-value-set (k ga gn type data count)
  "the value of key K named by the GN units at GA is set to the COUNT bytes at DATA with TYPE -> an NTSTATUS"
  (declare (type (signed-byte 32) k) (type u64 ga data) (type u32 gn type count))
  (let ((v (reg-value-find k ga gn)))
    (declare (type (signed-byte 32) v))
    (if (>= v 0)
        (let ((doff 0))
          (declare (type (signed-byte 32) doff))
          (if (<= count (aref *rv-data-len* v))
              (setq doff (aref *rv-data-off* v))
              (setq doff (reg-pool-alloc count)))
          (if (< doff 0)
              +status-insufficient-resources+
              (progn
                (reg-pool-in-bytes doff data count)
                (setf (aref *rv-data-off* v) doff (aref *rv-data-len* v) count (aref *rv-type* v) type)
                +status-success+)))
        (let ((f (reg-free-value)))
          (declare (type (signed-byte 32) f))
          (if (< f 0)
              +status-insufficient-resources+
              (let ((noff (reg-pool-alloc gn)))
                (declare (type (signed-byte 32) noff))
                (if (< noff 0)
                    +status-insufficient-resources+
                    (let ((doff (reg-pool-alloc count)))
                      (declare (type (signed-byte 32) doff))
                      (if (< doff 0)
                          +status-insufficient-resources+
                          (progn
                            (reg-pool-in-units noff ga gn)
                            (reg-pool-in-bytes doff data count)
                            (setf (aref *rv-key* f) k (aref *rv-name-off* f) noff (aref *rv-name-len* f) gn
                                  (aref *rv-type* f) type (aref *rv-data-off* f) doff
                                  (aref *rv-data-len* f) count (aref *rv-used* f) 1)
                            +status-success+))))))))))

;;; ---- walks: open and create ----------------------------------------------------------------------------------

(defun reg-walk (base skip ga gn)
  "the key the path (GN units at GA) names from BASE -> its index; -1 the top of the registry (no key);
   -2 a component is missing. SKIP 1: the path is absolute and its first component is \\Registry."
  (declare (type (signed-byte 32) base) (type u32 skip gn) (type u64 ga))
  (let ((cur base) (i 0) (ok 1) (skip-now skip))
    (declare (type (signed-byte 32) cur) (type u32 i ok skip-now))
    (loop while (and (< i gn) (= ok 1))
          do (if (= (mem-read 16 (+ ga (* 2 i)) :le) 92)
                 (setq i (+ i 1))
                 (let ((s i))
                   (declare (type u32 s))
                   (loop while (and (< i gn) (/= (mem-read 16 (+ ga (* 2 i)) :le) 92))
                         do (setq i (+ i 1)))
                   (if (= skip-now 1)
                       (progn
                         (setq skip-now 0)
                         (unless (wstr-literal-ieq (+ ga (* 2 s)) (* 2 (- i s)) "Registry") (setq ok 0)))
                       (let ((c (reg-key-child cur (+ ga (* 2 s)) (- i s))))
                         (declare (type (signed-byte 32) c))
                         (if (< c 0)
                             (setq ok 0)
                             (setq cur (reg-link-target c))))))))
    (if (= ok 1) cur -2)))

(defun reg-create-walk (base skip ga gn)
  "as reg-walk, creating each missing component -> its index, -2 with *reg-err* set when none can be made;
   *reg-created* is 1 when the last component was made"
  (declare (type (signed-byte 32) base) (type u32 skip gn) (type u64 ga))
  (let ((cur base) (i 0) (ok 1) (skip-now skip) (made 0))
    (declare (type (signed-byte 32) cur) (type u32 i ok skip-now made))
    (setq *reg-err* +status-success+ *reg-created* 0)
    (loop while (and (< i gn) (= ok 1))
          do (if (= (mem-read 16 (+ ga (* 2 i)) :le) 92)
                 (setq i (+ i 1))
                 (let ((s i))
                   (declare (type u32 s))
                   (loop while (and (< i gn) (/= (mem-read 16 (+ ga (* 2 i)) :le) 92))
                         do (setq i (+ i 1)))
                   (if (= skip-now 1)
                       (progn
                         (setq skip-now 0)
                         (unless (wstr-literal-ieq (+ ga (* 2 s)) (* 2 (- i s)) "Registry") (setq ok 0)))
                       (let ((c (reg-key-child cur (+ ga (* 2 s)) (- i s))))
                         (declare (type (signed-byte 32) c))
                         (setq made 0)
                         (when (< c 0)
                           (setq c (reg-key-new cur (+ ga (* 2 s)) (- i s)))
                           (setq made 1)
                           (when (< c 0)
                             (setq *reg-err* +status-insufficient-resources+ ok 0)))
                         (when (= ok 1) (setq cur (reg-link-target c))))))))
    (setq *reg-created* made)
    (if (= ok 1) cur -2)))

(defun reg-base (rh)
  "the walk's start for a RootDirectory handle RH (0: none, the absolute root) -> -1 the root, the key's index,
   or -3 when RH names no key"
  (declare (type u64 rh))
  (cond ((= rh 0) -1)
        ((= (obj-kind rh) +obj-key+) (obj-payload rh))
        (t -3)))

(defun reg-open (out access oa)
  "NtOpenKey's work: the key the attributes OA name, its handle at OUT -> an NTSTATUS"
  (declare (type u64 out oa) (type u32 access))
  (reg-ensure)
  (let* ((rh (oa-root oa)) (us (oa-name oa)) (base (reg-base rh)) (skip (if (= rh 0) 1 0)))
    (declare (type (signed-byte 32) base) (type u32 skip))
    (cond ((= us 0) +status-invalid-parameter+)
          ((= base -3) +status-invalid-handle+)
          (t (let ((k (reg-walk base skip (ustr-buf us) (floor (ustr-len us) 2))))
               (declare (type (signed-byte 32) k))
               (if (< k 0)
                   +status-object-name-not-found+
                   (let ((h (obj-new +obj-key+ k access)))
                     (if (= h 0)
                         +status-insufficient-resources+
                         (progn (mem-write 64 out h :le) +status-success+)))))))))

(defun reg-create (out access oa disp)
  "NtCreateKey's work: the key the attributes OA name, made when missing, its handle at OUT and the
   disposition at DISP (0: none) -> an NTSTATUS"
  (declare (type u64 out oa disp) (type u32 access))
  (reg-ensure)
  (let* ((rh (oa-root oa)) (us (oa-name oa)) (base (reg-base rh)) (skip (if (= rh 0) 1 0)))
    (declare (type (signed-byte 32) base) (type u32 skip))
    (cond ((= us 0) +status-invalid-parameter+)
          ((= base -3) +status-invalid-handle+)
          (t (let ((k (reg-create-walk base skip (ustr-buf us) (floor (ustr-len us) 2))))
               (declare (type (signed-byte 32) k))
               (cond ((= k -2) *reg-err*)
                     ((< k 0) +status-invalid-parameter+)
                     (t (let ((h (obj-new +obj-key+ k access)))
                          (cond ((= h 0) +status-insufficient-resources+)
                                (t (mem-write 64 out h :le)
                                   (when (/= disp 0)
                                     (mem-write 32 disp (if (= *reg-created* 1) +reg-created-new+ +reg-opened-existing+) :le))
                                   +status-success+))))))))))

;;; ---- queries: keys -----------------------------------------------------------------------------------------

(defun reg-key-path (k)
  "the full name of key K (\\REGISTRY\\...) written UTF-16 at the scratch area +reg-scratch+ -> its units"
  (declare (type (signed-byte 32) k))
  (let ((total 9) (c k) (pos 0) (e 0))
    (declare (type u32 total pos e) (type (signed-byte 32) c))
    (loop while (>= c 0)
          do (setq total (+ total 1 (aref *rk-len* c)))
             (setq c (aref *rk-parent* c)))
    (setq pos total e 0)
    ;; the components from the last: each one's units, then the backslash before it
    (setq c k)
    (loop while (>= c 0)
          do (let ((n (aref *rk-len* c)))
               (declare (type u32 n))
               (setq pos (- pos n))
               (dotimes (i n)
                 (mem-write 16 (+ +reg-scratch+ (* 2 (+ pos i))) (aref *reg-pool* (+ (aref *rk-off* c) i)) :le))
               (setq pos (- pos 1))
               (mem-write 16 (+ +reg-scratch+ (* 2 pos)) 92 :le)
               (setq c (aref *rk-parent* c))))
    ;; \REGISTRY at the start
    (mem-write 16 (+ +reg-scratch+ 0) 92 :le)
    (mem-write 16 (+ +reg-scratch+ 2) 82 :le)
    (mem-write 16 (+ +reg-scratch+ 4) 69 :le)
    (mem-write 16 (+ +reg-scratch+ 6) 71 :le)
    (mem-write 16 (+ +reg-scratch+ 8) 73 :le)
    (mem-write 16 (+ +reg-scratch+ 10) 83 :le)
    (mem-write 16 (+ +reg-scratch+ 12) 84 :le)
    (mem-write 16 (+ +reg-scratch+ 14) 82 :le)
    (mem-write 16 (+ +reg-scratch+ 16) 89 :le)
    total))

(defun reg-key-stats (k)
  "the statistics of key K into *reg-stats*: 0 its subkeys, 1 the longest subkey name (bytes), 2 its values,
   3 the longest value name (bytes), 4 the longest value data (bytes)"
  (declare (type (signed-byte 32) k))
  (dotimes (i 5) (setf (aref *reg-stats* i) 0))
  (dotimes (c +reg-keys-max+)
    (when (and (= (aref *rk-used* c) 1) (= (aref *rk-parent* c) k))
      (setf (aref *reg-stats* 0) (+ (aref *reg-stats* 0) 1))
      (when (> (* 2 (aref *rk-len* c)) (aref *reg-stats* 1))
        (setf (aref *reg-stats* 1) (* 2 (aref *rk-len* c))))))
  (dotimes (v +reg-values-max+)
    (when (and (= (aref *rv-used* v) 1) (= (aref *rv-key* v) k))
      (setf (aref *reg-stats* 2) (+ (aref *reg-stats* 2) 1))
      (when (> (* 2 (aref *rv-name-len* v)) (aref *reg-stats* 3))
        (setf (aref *reg-stats* 3) (* 2 (aref *rv-name-len* v))))
      (when (> (aref *rv-data-len* v) (aref *reg-stats* 4))
        (setf (aref *reg-stats* 4) (aref *rv-data-len* v)))))
  nil)

(defun reg-key-info (k class info length retlen)
  "the key K's information of CLASS (KeyBasic 0, KeyNode 1, KeyFull 2, KeyName 3, KeyCached 4) written at
   INFO (LENGTH bytes, its size at RETLEN) -> an NTSTATUS"
  (declare (type (signed-byte 32) k) (type u32 class length) (type u64 info retlen))
  (let ((nlen (aref *rk-len* k)))
    (declare (type u32 nlen))
    (cond ((= class 0) (reg-key-basic k info length retlen 16 nlen))
          ((= class 1) (reg-key-basic k info length retlen 24 nlen))
          ((= class 2)
           (reg-key-stats k)
           (if (< length 44)
               (progn (put-u32 retlen 44) +status-buffer-too-small+)
               (progn
                 (mem-write 64 info 0 :le) (mem-write 32 (+ info 8) 0 :le)
                 (mem-write 32 (+ info 12) #xFFFFFFFF :le) (mem-write 32 (+ info 16) 0 :le)
                 (mem-write 32 (+ info 20) (aref *reg-stats* 0) :le)
                 (mem-write 32 (+ info 24) (aref *reg-stats* 1) :le)
                 (mem-write 32 (+ info 28) 0 :le)
                 (mem-write 32 (+ info 32) (aref *reg-stats* 2) :le)
                 (mem-write 32 (+ info 36) (aref *reg-stats* 3) :le)
                 (mem-write 32 (+ info 40) (aref *reg-stats* 4) :le)
                 (put-u32 retlen 44)
                 +status-success+)))
          ((= class 3)
           (let ((units (reg-key-path k)))
             (declare (type u32 units))
             (if (< length (+ 4 (* 2 units)))
                 (progn (put-u32 retlen (+ 4 (* 2 units))) +status-buffer-too-small+)
                 (progn
                   (mem-write 32 info (* 2 units) :le)
                   (dotimes (i units)
                     (mem-write 16 (+ info 4 (* 2 i)) (mem-read 16 (+ +reg-scratch+ (* 2 i)) :le) :le))
                   (put-u32 retlen (+ 4 (* 2 units)))
                   +status-success+))))
          ((= class 4)
           (reg-key-stats k)
           (if (< length 36)
               (progn (put-u32 retlen 36) +status-buffer-too-small+)
               (progn
                 (mem-write 64 info 0 :le) (mem-write 32 (+ info 8) 0 :le)
                 (mem-write 32 (+ info 12) (aref *reg-stats* 0) :le)
                 (mem-write 32 (+ info 16) (aref *reg-stats* 1) :le)
                 (mem-write 32 (+ info 20) (aref *reg-stats* 2) :le)
                 (mem-write 32 (+ info 24) (aref *reg-stats* 3) :le)
                 (mem-write 32 (+ info 28) (aref *reg-stats* 4) :le)
                 (mem-write 32 (+ info 32) (* 2 nlen) :le)
                 (put-u32 retlen 36)
                 +status-success+)))
          (t +status-invalid-info-class+))))

(defun reg-key-basic (k info length retlen fixed nlen)
  "KeyBasic (FIXED 16) or KeyNode (FIXED 24): the key's own name after the header at INFO"
  (declare (type (signed-byte 32) k) (type u64 info retlen) (type u32 length fixed nlen))
  (let ((need (+ fixed (* 2 nlen))))
    (declare (type u32 need))
    (if (< length need)
        (progn (put-u32 retlen need) +status-buffer-too-small+)
        (progn
          (mem-write 64 info 0 :le) (mem-write 32 (+ info 8) 0 :le)
          (if (= fixed 16)
              (mem-write 32 (+ info 12) (* 2 nlen) :le)
              (progn
                (mem-write 32 (+ info 12) 0 :le) (mem-write 32 (+ info 16) 0 :le)
                (mem-write 32 (+ info 20) (* 2 nlen) :le)))
          (dotimes (i nlen)
            (mem-write 16 (+ info fixed (* 2 i)) (aref *reg-pool* (+ (aref *rk-off* k) i)) :le))
          (put-u32 retlen need)
          +status-success+))))

(defun reg-key-handle (h class info length retlen)
  "NtQueryKey: the key H names, its information of CLASS"
  (declare (type u64 h info retlen) (type u32 class length))
  (reg-ensure)
  (if (/= (obj-kind h) +obj-key+)
      +status-invalid-handle+
      (reg-key-info (obj-payload h) class info length retlen)))

(defun reg-enum-key (h index class info length retlen)
  "NtEnumerateKey: the INDEXth subkey of the key H names (KeyBasic, KeyNode or KeyFull)"
  (declare (type u64 h info retlen) (type u32 index class length))
  (reg-ensure)
  (cond ((/= (obj-kind h) +obj-key+) +status-invalid-handle+)
        ((> class 2) +status-invalid-info-class+)
        (t (let ((c (reg-nth-child (obj-payload h) index)))
             (declare (type (signed-byte 32) c))
             (if (< c 0)
                 +status-no-more-entries+
                 (reg-key-info c class info length retlen))))))

;;; ---- queries: values ----------------------------------------------------------------------------------------

(defun reg-value-info (v class info length retlen)
  "the value V's information of CLASS (ValueBasic 0, ValueFull 1, ValuePartial 2, ValueFullAlign64 3,
   ValuePartialAlign64 4) written at INFO (LENGTH bytes, its size at RETLEN) -> an NTSTATUS"
  (declare (type (signed-byte 32) v) (type u32 class length) (type u64 info retlen))
  (let* ((nlen (aref *rv-name-len* v)) (dlen (aref *rv-data-len* v)) (name-bytes (* 2 nlen))
         (dstart 0) (need 0))
    (declare (type u32 nlen dlen name-bytes dstart need))
    ;; the data's start: Full (1) after the name at 4 bytes, Full Align64 (3) at 8; Partial (2) at 12,
    ;; Partial Align64 (4) at 8; Basic (0) has no data
    (cond ((= class 0) (setq need (+ 12 name-bytes)))
          ((= class 1) (setq dstart (* 4 (floor (+ 20 name-bytes 3) 4))) (setq need (+ dstart dlen)))
          ((= class 3) (setq dstart (* 8 (floor (+ 20 name-bytes 7) 8))) (setq need (+ dstart dlen)))
          ((= class 2) (setq dstart 12) (setq need (+ 12 dlen)))
          ((= class 4) (setq dstart 8) (setq need (+ 8 dlen))))
    (cond ((> class 4) +status-invalid-info-class+)
          ((< length need) (put-u32 retlen need) +status-buffer-too-small+)
          (t
           (cond ((= class 0)
                  (mem-write 32 info 0 :le) (mem-write 32 (+ info 4) (aref *rv-type* v) :le)
                  (mem-write 32 (+ info 8) name-bytes :le))
                 ((or (= class 1) (= class 3))
                  (mem-write 32 info 0 :le) (mem-write 32 (+ info 4) (aref *rv-type* v) :le)
                  (mem-write 32 (+ info 8) dstart :le) (mem-write 32 (+ info 12) dlen :le)
                  (mem-write 32 (+ info 16) name-bytes :le))
                 ((= class 2)
                  (mem-write 32 info 0 :le) (mem-write 32 (+ info 4) (aref *rv-type* v) :le)
                  (mem-write 32 (+ info 8) dlen :le))
                 (t
                  (mem-write 32 info (aref *rv-type* v) :le) (mem-write 32 (+ info 4) dlen :le)))
           (when (or (= class 0) (= class 1) (= class 3))
             (dotimes (i nlen)
               (mem-write 16 (+ info (if (= class 0) 12 20) (* 2 i))
                          (aref *reg-pool* (+ (aref *rv-name-off* v) i)) :le)))
           (when (> class 0)
             (dotimes (i dlen)
               (mem-write 8 (+ info dstart i) (aref *reg-pool* (+ (aref *rv-data-off* v) i)))))
           (put-u32 retlen need)
           +status-success+))))

(defun reg-name-units (us)
  "a UNICODE_STRING's units (0 for a null pointer, the default value)"
  (declare (type u64 us))
  (if (= us 0) 0 (floor (ustr-len us) 2)))

(defun reg-name-buf (us)
  "a UNICODE_STRING's buffer (0 for a null pointer)"
  (declare (type u64 us))
  (if (= us 0) 0 (ustr-buf us)))

(defun reg-query-value (h us class info length retlen)
  "NtQueryValueKey: the value of the key H names that US names, its information of CLASS"
  (declare (type u64 h us info retlen) (type u32 class length))
  (reg-ensure)
  (if (/= (obj-kind h) +obj-key+)
      +status-invalid-handle+
      (let ((v (reg-value-find (obj-payload h) (reg-name-buf us) (reg-name-units us))))
        (declare (type (signed-byte 32) v))
        (if (< v 0)
            +status-object-name-not-found+
            (reg-value-info v class info length retlen)))))

(defun reg-enum-value (h index class info length retlen)
  "NtEnumerateValueKey: the INDEXth value of the key H names"
  (declare (type u64 h info retlen) (type u32 index class length))
  (reg-ensure)
  (cond ((/= (obj-kind h) +obj-key+) +status-invalid-handle+)
        (t (let ((v (reg-nth-value (obj-payload h) index)))
             (declare (type (signed-byte 32) v))
             (if (< v 0)
                 +status-no-more-entries+
                 (reg-value-info v class info length retlen))))))

(defun reg-query-multiple (h entries count buf length retlen)
  "NtQueryMultipleValueKey: COUNT KEY_VALUE_ENTRYs (24 bytes each) at ENTRIES; each value's data laid out in
   BUF one after another, its DataOffset and DataLength and Type written in its entry -> an NTSTATUS
   (*(unverified)*: Wine's function is a FIXME stub; the layout is the documented one)"
  (declare (type u64 h entries buf retlen) (type u32 count length))
  (reg-ensure)
  (if (/= (obj-kind h) +obj-key+)
      +status-invalid-handle+
      (let ((k (obj-payload h)) (i 0) (total 0) (st +status-success+) (miss 0))
        (declare (type (signed-byte 32) k) (type u32 i total miss) (type u32 st))
        (loop while (and (< i count) (= miss 0))
              do (let* ((e (+ entries (* 24 i)))
                        (us (mem-read 64 e :le))
                        (v (reg-value-find k (reg-name-buf us) (reg-name-units us))))
                   (declare (type u64 e us) (type (signed-byte 32) v))
                   (if (< v 0)
                       (progn (setq miss 1) (setq st +status-object-name-not-found+))
                       (let ((dlen (aref *rv-data-len* v)))
                         (declare (type u32 dlen))
                         (mem-write 32 (+ e 8) dlen :le)
                         (mem-write 32 (+ e 12) total :le)
                         (mem-write 32 (+ e 16) (aref *rv-type* v) :le)
                         (when (<= (+ total dlen) length)
                           (dotimes (b dlen)
                             (mem-write 8 (+ buf total b) (aref *reg-pool* (+ (aref *rv-data-off* v) b)))))
                         (when (> (+ total dlen) length) (setq st +status-buffer-too-small+))
                         (setq total (+ total dlen)))))
                 (setq i (+ i 1)))
        (put-u32 retlen total)
        st)))

;;; ---- changes -------------------------------------------------------------------------------------------------

(defun reg-set-value-handle (h us index type data count)
  "NtSetValueKey: the value of the key H names that US names is set (its title INDEX is not used)"
  (declare (type u64 h us data) (type u32 index type count))
  (reg-ensure)
  (if (/= (obj-kind h) +obj-key+)
      +status-invalid-handle+
      (reg-value-set (obj-payload h) (reg-name-buf us) (reg-name-units us) type data count)))

(defun reg-delete-value-handle (h us)
  "NtDeleteValueKey: the value of the key H names that US names is removed"
  (declare (type u64 h us))
  (reg-ensure)
  (if (/= (obj-kind h) +obj-key+)
      +status-invalid-handle+
      (let ((v (reg-value-find (obj-payload h) (reg-name-buf us) (reg-name-units us))))
        (declare (type (signed-byte 32) v))
        (if (< v 0)
            +status-object-name-not-found+
            (progn (setf (aref *rv-used* v) 0) +status-success+)))))

(defun reg-delete-key-handle (h)
  "NtDeleteKey: the key H names is removed with its values, when it has no subkeys"
  (declare (type u64 h))
  (reg-ensure)
  (if (/= (obj-kind h) +obj-key+)
      +status-invalid-handle+
      (let ((k (obj-payload h)))
        (declare (type (signed-byte 32) k))
        (cond ((>= (reg-nth-child k 0) 0) +status-cannot-delete+)
              (t (setf (aref *rk-used* k) 0)
                 (dotimes (v +reg-values-max+)
                   (when (= (aref *rv-key* v) k) (setf (aref *rv-used* v) 0)))
                 +status-success+)))))

;;; ---- the NLS files --------------------------------------------------------------------------------------------

(defconstant +nls-path+ (+ +buf-base+ #x70000))   ; the NLS file path's scratch, guest memory
(defconstant +nls-cache-max+ 16)

(declaim (type u32 *nls-count*)
         (type (simple-array u32 (#.+nls-cache-max+)) *nls-key* *nls-base* *nls-size*))
(defparameter *nls-count* 0)
(defparameter *nls-key* (make-array +nls-cache-max+ :element-type 'u32 :initial-element 0))
(defparameter *nls-base* (make-array +nls-cache-max+ :element-type 'u32 :initial-element 0))
(defparameter *nls-size* (make-array +nls-cache-max+ :element-type 'u32 :initial-element 0))

(defun nls-digits (at id)
  "the decimal digits of ID written at AT, at least three (\"%03u\") -> their count"
  (declare (type u64 at) (type u32 id))
  (let ((d 1) (t0 id))
    (declare (type u32 d t0))
    (loop while (>= t0 10) do (setq t0 (floor t0 10)) (setq d (+ d 1)))
    (let ((w (max 3 d)) (x id))
      (declare (type u32 w x))
      (dotimes (j w)
        (mem-write 8 (+ at (- (- w 1) j)) (+ 48 (mod x 10)))
        (setq x (floor x 10))))
    (max 3 d)))

(defun nls-path (kind id)
  "the file of an NLS section: KIND 0 locale.nls, 9 sortdefault, 10 l_intl, 11 c_NNN (ID), 12 normalisation
   (ID 1 normnfc, 2 normnfd, 5 normnfkc, 6 normnfkd, 13 normidna) -> the path's length at +nls-path+, -1
   when the section has no file"
  (declare (type u32 kind id))
  (let* ((n -1) (p +nls-path+) (q 0))
    (declare (type (signed-byte 32) n q))
    (setq n (if (= *opt-nls-dir* #xFFFFFFFF) -1 (host-arg *opt-nls-dir* p 3000)))
    (when (< n 0) (setq n (put-literal p "/usr/share/wine/nls")))
    (setq q (+ n 1))
    (mem-write 8 (+ p n) 47)
    (cond ((= kind 0) (setq q (+ q (put-literal (+ p q) "locale"))))
          ((= kind 9) (setq q (+ q (put-literal (+ p q) "sortdefault"))))
          ((= kind 10) (setq q (+ q (put-literal (+ p q) "l_intl"))))
          ((= kind 11) (setq q (+ q (put-literal (+ p q) "c_")))
                       (setq q (+ q (nls-digits (+ p q) id))))
          ((= kind 12)
           (cond ((= id 1) (setq q (+ q (put-literal (+ p q) "normnfc"))))
                 ((= id 2) (setq q (+ q (put-literal (+ p q) "normnfd"))))
                 ((= id 5) (setq q (+ q (put-literal (+ p q) "normnfkc"))))
                 ((= id 6) (setq q (+ q (put-literal (+ p q) "normnfkd"))))
                 ((= id 13) (setq q (+ q (put-literal (+ p q) "normidna"))))
                 (t (setq q -1))))
          (t (setq q -1)))
    (if (< q 0)
        -1
        (+ q (put-literal (+ p q) ".nls")))))

(defun nls-file (kind id)
  "the NLS file of section (KIND ID), read whole into a committed region the first time -> its base, 0 when
   none could be read (its size at *nls-size* of the entry, through nls-size-of)"
  (declare (type u32 kind id))
  (let* ((key (if (= kind 0) #xFFFFFFFF (+ (* kind 65536) id)))
         (r 0) (i 0))
    (declare (type u32 key r i))
    (loop while (and (< i *nls-count*) (= r 0))
          do (when (= (aref *nls-key* i) key) (setq r (+ i 1)))
             (setq i (+ i 1)))
    (if (> r 0)
        (aref *nls-base* (- r 1))
        (let ((len (nls-path kind id)))
          (declare (type (signed-byte 32) len))
          (if (or (< len 0) (>= *nls-count* +nls-cache-max+))
              0
              (let ((h (host-file-open +nls-path+ len)))
                (declare (type (signed-byte 32) h))
                (if (< h 0)
                    0
                    (let* ((size (wrap 32 (host-file-size h)))
                           (base (vm-alloc size)))
                      (declare (type u64 size base))
                      (if (= base 0)
                          (progn (host-file-close h) 0)
                          (progn
                            (host-file-read h 0 (wrap 32 base) size)
                            (host-file-close h)
                            (setf (aref *nls-key* *nls-count*) key
                                  (aref *nls-base* *nls-count*) base
                                  (aref *nls-size* *nls-count*) size)
                            (setq *nls-count* (+ *nls-count* 1))
                            base))))))))))

(defun nls-size-of (kind id)
  "the size of the NLS file of section (KIND ID) as read by nls-file -> its bytes, 0 when none"
  (declare (type u32 kind id))
  (let* ((key (if (= kind 0) #xFFFFFFFF (+ (* kind 65536) id))) (r 0) (i 0))
    (declare (type u32 key r i))
    (loop while (and (< i *nls-count*) (= r 0))
          do (when (= (aref *nls-key* i) key) (setq r (+ i 1)))
             (setq i (+ i 1)))
    (if (> r 0) (aref *nls-size* (- r 1)) 0)))

(defun reg-nls-section (kind id ptr size)
  "NtGetNlsSectionPtr: the section (KIND ID) mapped; its address at PTR, its size at SIZE -> an NTSTATUS"
  (declare (type u32 kind id) (type u64 ptr size))
  (reg-ensure)
  (cond ((and (= kind 9) (/= id 0)) +status-invalid-parameter-1+)
        ((and (= kind 10) (/= id 0)) +status-unsuccessful+)
        ((or (= kind 9) (= kind 10) (= kind 11)) (reg-nls-map kind id ptr size))
        ((= kind 12) (reg-nls-map kind id ptr size))
        (t +status-invalid-parameter-1+)))

(defun reg-nls-map (kind id ptr size)
  "the file of section (KIND ID) -> its address at PTR and its size at SIZE, or the failure's status"
  (declare (type u32 kind id) (type u64 ptr size))
  (let ((base (nls-file kind id)))
    (declare (type u64 base))
    (if (= base 0)
        +status-object-name-not-found+
        (progn
          (mem-write 64 ptr base :le)
          (put-u64 size (nls-size-of kind id))
          +status-success+))))

(defun reg-nls-init (ptr lcid size)
  "NtInitializeNlsFiles: locale.nls's address at PTR, the system locale at LCID -> an NTSTATUS"
  (declare (type u64 ptr lcid size) (ignorable size))
  (reg-ensure)
  (let ((base (nls-file 0 0)))
    (declare (type u64 base))
    (if (= base 0)
        +status-object-name-not-found+
        (progn
          (mem-write 64 ptr base :le)
          (mem-write 32 lcid *loc-sys* :le)
          +status-success+))))
