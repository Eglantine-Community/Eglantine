;;;; xwreg.lisp - advapi32.dll's registry calls (the OEM key only) and rpcrt4.dll's UUID calls, offline.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (src/runtime/hle_api.cpp, commit 04b83c3, read for facts only):
;;;; - HKEY_LOCAL_MACHINE is 80000002h, sign-extended to 0xFFFFFFFF80000002 on x64. The one key that opens is
;;;;   HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\OEM (case-insensitive). It has no subkeys. Its value
;;;;   ConsoleMode is a REG_DWORD (4), 0x64 for the Series X and 0x60 for the other model *(the second is Blackwall's
;;;;   mapping by model; not verified against a console)*.
;;;; - Query rules: a NULL value name is FILE_NOT_FOUND. A data pointer with a NULL size is ERROR_INVALID_PARAMETER.
;;;;   The type (when given) is REG_DWORD. The size is set to 4 in every case. A NULL data pointer is a size query.
;;;;   A buffer shorter than 4 is ERROR_MORE_DATA (234) with the size set to 4.
;;;; - Codes and signatures: [MSREGFN] (the Registry functions, the predefined keys, REG_DWORD, KEY_* access), [MSWINERR]
;;;;   (ERROR_FILE_NOT_FOUND 2, ERROR_INVALID_HANDLE 6, ERROR_INVALID_PARAMETER 87, ERROR_MORE_DATA 234). Edition not
;;;;   pinned; from memory, not fetched *(unverified)*.
;;;; - UUIDs: [MSRPCUUID] (UuidCreate, UuidCreateSequential, UuidFromString, UuidToString, RpcStringFree; RPC_S_OK 0,
;;;;   RPC_S_OUT_OF_MEMORY 14, RPC_S_INVALID_ARG 87, RPC_S_INVALID_STRING_UUID 1705) *(unverified)*. The version 4 and
;;;;   variant bits are [RFC4122] section 4.4 *(unverified)*. Blackwall fills a random version 4 identifier on the host.
;;;;
;;;; Ours:
;;;; - The OEM key is a handle at a constant address of the title's heap window (+xwreg-oem+); its value is never read.
;;;;   Every other key, opened or queried, is ERROR_FILE_NOT_FOUND (2), explicitly. RegCloseKey of the OEM key or of a
;;;;   predefined root is ERROR_SUCCESS (a no-op); of any other handle, ERROR_INVALID_HANDLE (6). That close rule is
;;;;   a reading of the brief (no other key can exist, so no other handle is open); it is not a documented result.
;;;; - The access mask and the options are ignored: the one key is read-only and no value can be written here. A NULL
;;;;   result pointer is ERROR_INVALID_PARAMETER (Blackwall's shim returns success and writes nothing; unverified).
;;;; - ConsoleMode is 0x64 on every build of this area, as the brief asks. Blackwall maps it by model (0x60 for the
;;;;   other model); that needs a model choice (defmodel or model-case, zero cost). GAP, named.
;;;; - UUIDs: no host RNG. A deterministic generator: a 64-bit counter, mixed by splitmix64 with the fixed seed
;;;;   +xwreg-seed+ (set by xwreg-reset), so every OS and every run writes the same sequence. The 16 bytes are the
;;;;   version 4 layout (byte 7 high nibble 4, byte 8 top bits 10). UuidCreateSequential gives the same layout: the
;;;;   sequential (version 1) layout is not produced (GAP, named). A NULL output is RPC_S_INVALID_ARG (87), where
;;;;   Blackwall says 1705 (unverified: the Windows value for a NULL pointer is not confirmed).
;;;; - Strings from UuidToString are heap blocks; RpcStringFree frees them and sets the pointer to NULL.
;;;;
;;;; xwreg-reset sets the generator's seed and counter (dispatch.lisp).

(in-package :os.xbox)

(defconstant +xwreg-oem+ (+ +hobj-base+ #x22000))
(defconstant +xwreg-lm-a+ #x80000002)
(defconstant +xwreg-lm-b+ #xFFFFFFFF80000002)
(defconstant +xwreg-console-mode+ #x64)
(defconstant +werr-file-not-found+ 2)
(defconstant +werr-invalid-parameter+ 87)
(defconstant +werr-more-data+ 234)
(defconstant +rpc-ok+ 0)
(defconstant +rpc-out-of-memory+ 14)
(defconstant +rpc-invalid-arg+ 87)
(defconstant +rpc-invalid-string-uuid+ 1705)

(declaim (type u64 *xwreg-seed* *xwreg-ctr*)
         (type (simple-array u8 (16)) *xwreg-tb*)
         (type (simple-array u8 (37)) *xwreg-fmt*))
(defparameter *xwreg-seed* 0)
(defparameter *xwreg-ctr* 0)
(defparameter *xwreg-tb* (make-array 16 :element-type 'u8 :initial-element 0))
(defparameter *xwreg-fmt* (make-array 37 :element-type 'u8 :initial-element 0))

(defun xwreg-reset ()
  (setq *xwreg-seed* #x9E3779B97F4A7C15 *xwreg-ctr* 0)
  nil)

;;; ---- the registry -----------------------------------------------------------------------------------

(defun xwreg-lower (u)
  "the ASCII letter U in lower case"
  (declare (type u64 u))
  (if (and (>= u 65) (<= u 90)) (+ u 32) u))

(defmacro xwreg-wide-is (ea text)
  "t when the 16-bit characters at EA spell TEXT (lower case; ASCII case folded), and a NUL follows"
  (let ((e (gensym "EA")))
    `(let ((,e ,ea))
       (and ,@(loop for ch across text for k from 0
                    collect `(= (xwreg-lower (mem-read 16 (+ ,e ,(* 2 k)) :le)) ,(char-code ch)))
            (= (mem-read 16 (+ ,e ,(* 2 (length text))) :le) 0)))))

(defun xwreg-oem-path-p (sub)
  "t when SUB names the OEM key's path under the local machine root"
  (declare (type u64 sub))
  (and (/= sub 0) (xwreg-wide-is sub "software\\microsoft\\windows nt\\currentversion\\oem")))

(defun xwreg-lm-p (key)
  "t when KEY is the local machine root, in either of its 64-bit forms"
  (declare (type u64 key))
  (or (= key +xwreg-lm-a+) (= key +xwreg-lm-b+)))

(defun xwreg-open (root sub out)
  "RegOpenKeyW and RegOpenKeyExW: the OEM key, else ERROR_FILE_NOT_FOUND"
  (declare (type u64 root sub out))
  (cond ((not (xwreg-lm-p root)) +werr-file-not-found+)
        ((not (xwreg-oem-path-p sub)) +werr-file-not-found+)
        ((= out 0) +werr-invalid-parameter+)
        (t (mem-write 64 out +xwreg-oem+ :le)
           0)))

(defun xwreg-name-is-console-mode (name)
  "t when the value name at NAME is ConsoleMode (ASCII case folded)"
  (declare (type u64 name))
  (xwreg-wide-is name "consolemode"))

(defun xwreg-query (key name kind data size)
  "RegQueryValueExW: ConsoleMode of the OEM key as a DWORD; anything else is ERROR_FILE_NOT_FOUND"
  (declare (type u64 key name kind data size))
  (cond ((/= key +xwreg-oem+) +werr-file-not-found+)
        ((or (= name 0) (not (xwreg-name-is-console-mode name))) +werr-file-not-found+)
        ((and (/= data 0) (= size 0)) +werr-invalid-parameter+)
        (t (when (/= kind 0) (mem-write 32 kind 4 :le))
           (cond ((= size 0) 0)
                 (t (let ((room (mem-read 32 size :le)))
                      (declare (type u64 room))
                      (mem-write 32 size 4 :le)
                      (cond ((= data 0) 0)
                            ((< room 4) +werr-more-data+)
                            (t (mem-write 32 data +xwreg-console-mode+ :le)
                               0))))))))

(defun xwreg-close (key)
  "RegCloseKey: the OEM key and the predefined root are no-ops; any other handle is ERROR_INVALID_HANDLE"
  (declare (type u64 key))
  (if (or (= key +xwreg-oem+) (xwreg-lm-p key)) 0 +werr-invalid-handle+))

(defxhle "advapi32.dll" "RegOpenKeyW" :ret :i32 :args ((root :addr) (sub :addr) (out :addr))
  (xwreg-open root sub out))

(defxhle "advapi32.dll" "RegOpenKeyExW" :ret :i32
  :args ((root :addr) (sub :addr) (options :u32) (access :u32) (out :addr))
  (xwreg-open root sub out))

(defxhle "advapi32.dll" "RegQueryValueExW" :ret :i32
  :args ((key :addr) (name :addr) (reserved :addr) (kind :addr) (data :addr) (size :addr))
  (xwreg-query key name kind data size))

(defxhle "advapi32.dll" "RegCloseKey" :ret :i32 :args ((key :addr))
  (xwreg-close key))

;;; ---- the UUIDs of rpcrt4.dll ------------------------------------------------------------------------

(defun xwreg-next ()
  "the next 64-bit value: splitmix64 of the seed and the counter"
  (setq *xwreg-ctr* (wrap 64 (+ *xwreg-ctr* 1)))
  (let ((z (wrap 64 (+ *xwreg-seed* (* *xwreg-ctr* #x9E3779B97F4A7C15)))))
    (declare (type u64 z))
    (setq z (wrap 64 (* (logxor z (ash z -30)) #xBF58476D1CE4E5B9)))
    (setq z (wrap 64 (* (logxor z (ash z -27)) #x94D049BB133111EB)))
    (logxor z (ash z -31))))

(defun xwreg-fill-uuid (ea)
  "16 bytes at EA: a version 4 identifier from the generator"
  (declare (type u64 ea))
  (let ((a (xwreg-next)) (b (xwreg-next)))
    (declare (type u64 a b))
    (dotimes (i 16)
      (let ((w (if (< i 8) a b)))
        (mem-write 8 (+ ea i) (logand (ash w (- (* 8 (mod i 8)))) 255))))
    (mem-write 8 (+ ea 7) (logior (logand (mem-read 8 (+ ea 7)) 15) 64))
    (mem-write 8 (+ ea 8) (logior (logand (mem-read 8 (+ ea 8)) 63) 128))
    nil))

(defun xwreg-unit (ea wide k)
  "character K of the text at EA (WIDE 1: 16-bit)"
  (declare (type u64 ea k) (type u8 wide))
  (if (= wide 1) (mem-read 16 (+ ea (* 2 k)) :le) (mem-read 8 (+ ea k))))

(defun xwreg-text-len (text wide)
  "the characters before the NUL at TEXT, at most 39 (39 when there is none)"
  (declare (type u64 text) (type u8 wide))
  (let ((n 0))
    (declare (type u64 n))
    (loop while (and (< n 39) (/= (xwreg-unit text wide n) 0)) do (setq n (+ n 1)))
    n))

(defun xwreg-hex (u)
  "the value of the hex digit U, or 255"
  (declare (type u64 u))
  (cond ((and (>= u 48) (<= u 57)) (- u 48))
        ((and (>= u 97) (<= u 102)) (- u 87))
        ((and (>= u 65) (<= u 70)) (- u 55))
        (t 255)))

(defun xwreg-parse (text wide uuid)
  "the UUID text at TEXT (optional braces, 8-4-4-4-12 with the dashes in place) into UUID; RPC_S_OK, or
   RPC_S_INVALID_STRING_UUID with UUID untouched. The text bytes go to *XWREG-TB* in text order first; the
   memory order is the GUID's (the first three fields little-endian)."
  (declare (type u64 text uuid) (type u8 wide))
  (let* ((n (xwreg-text-len text wide))
         (brace (if (and (> n 0) (= (xwreg-unit text wide 0) 123)) 1 0))
         (ok (if (or (> n 38)
                     (and (= brace 1) (or (< n 2) (/= (xwreg-unit text wide (- n 1)) 125))))
                 0 1))
         (blen (if (and (= brace 1) (>= n 2)) (- n 2) n))
         (good (if (and (= ok 1) (= blen 36)) 1 0))
         (nib 0)
         (hi 0))
    (declare (type u64 n brace blen) (type u32 ok good nib hi))
    (when (= good 1)
      (dotimes (i 36)
        (let ((u (xwreg-unit text wide (+ brace i))))
          (cond ((or (= i 8) (= i 13) (= i 18) (= i 23))
                 (when (/= u 45) (setq good 0)))
                (t (let ((v (xwreg-hex u)))
                     (declare (type u32 v))
                     (cond ((= v 255) (setq good 0))
                           ((= (mod nib 2) 0) (setq hi v) (setq nib (+ nib 1)))
                           (t (setf (aref *xwreg-tb* (floor nib 2)) (wrap 8 (+ (* hi 16) v)))
                              (setq nib (+ nib 1))))))))))
    (cond ((= good 1)
           (dotimes (i 16)
             (let ((j (cond ((< i 4) (- 3 i)) ((< i 6) (- 9 i)) ((< i 8) (- 13 i)) (t i))))
               (mem-write 8 (+ uuid i) (aref *xwreg-tb* j))))
           +rpc-ok+)
          (t +rpc-invalid-string-uuid+))))

(defun xwreg-format (uuid)
  "the lower-case text of the UUID at UUID (36 characters) in *XWREG-FMT*, then a NUL"
  (declare (type u64 uuid))
  (dotimes (b 16)
    (let* ((src (cond ((< b 4) (- 3 b)) ((< b 6) (- 9 b)) ((< b 8) (- 13 b)) (t b)))
           (v (mem-read 8 (+ uuid src)))
           (dashes (cond ((>= b 10) 4) ((>= b 8) 3) ((>= b 6) 2) ((>= b 4) 1) (t 0)))
           (pos (+ (* 2 b) dashes)))
      (declare (type u64 v) (type u32 pos dashes))
      (dotimes (k 2)
        (let ((d (if (= k 0) (floor v 16) (mod v 16))))
          (setf (aref *xwreg-fmt* (+ pos k)) (wrap 8 (if (< d 10) (+ 48 d) (+ 87 d))))))))
  (setf (aref *xwreg-fmt* 8) 45)
  (setf (aref *xwreg-fmt* 13) 45)
  (setf (aref *xwreg-fmt* 18) 45)
  (setf (aref *xwreg-fmt* 23) 45)
  (setf (aref *xwreg-fmt* 36) 0)
  nil)

(defun xwreg-put (ea wide n)
  "the N characters of *XWREG-FMT* at EA (WIDE 1: 16-bit), then a NUL"
  (declare (type u64 ea n) (type u8 wide))
  (dotimes (i n)
    (let ((c (aref *xwreg-fmt* i)))
      (if (= wide 1)
          (mem-write 16 (+ ea (* 2 i)) (wrap 16 c) :le)
          (mem-write 8 (+ ea i) c))))
  (let ((z (+ ea (if (= wide 1) (* 2 n) n))))
    (if (= wide 1)
        (mem-write 16 z 0 :le)
        (mem-write 8 z 0))))

(defun xwreg-tostring (uuid out wide)
  "UuidToStringA (WIDE 0) and UuidToStringW (WIDE 1): a heap string into OUT"
  (declare (type u64 uuid out) (type u8 wide))
  (cond ((or (= uuid 0) (= out 0)) +rpc-invalid-arg+)
        (t (let ((p (heap-alloc (if (= wide 1) 74 37))))
             (declare (type u64 p))
             (cond ((= p 0) +rpc-out-of-memory+)
                   (t (xwreg-format uuid)
                      (xwreg-put p wide 36)
                      (mem-write 64 out p :le)
                      +rpc-ok+))))))

(defun xwreg-free (string)
  "RpcStringFreeA and RpcStringFreeW: the heap string at *STRING freed, the pointer set to NULL"
  (declare (type u64 string))
  (when (/= string 0)
    (let ((p (mem-read 64 string :le)))
      (declare (type u64 p))
      (when (/= p 0) (heap-free p))
      (mem-write 64 string 0 :le)))
  +rpc-ok+)

(defun xwreg-fill (uuid)
  "UuidCreate and UuidCreateSequential: a NULL pointer is RPC_S_INVALID_ARG, else a generated identifier"
  (declare (type u64 uuid))
  (cond ((= uuid 0) +rpc-invalid-arg+)
        (t (xwreg-fill-uuid uuid)
           +rpc-ok+)))

(defxhle "rpcrt4.dll" "UuidCreate" :ret :i32 :args ((uuid :addr))
  (xwreg-fill uuid))

(defxhle "rpcrt4.dll" "UuidCreateSequential" :ret :i32 :args ((uuid :addr))
  (xwreg-fill uuid))

(defxhle "rpcrt4.dll" "UuidFromStringA" :ret :i32 :args ((text :addr) (uuid :addr))
  (if (or (= text 0) (= uuid 0)) +rpc-invalid-string-uuid+ (xwreg-parse text 0 uuid)))

(defxhle "rpcrt4.dll" "UuidFromStringW" :ret :i32 :args ((text :addr) (uuid :addr))
  (if (or (= text 0) (= uuid 0)) +rpc-invalid-string-uuid+ (xwreg-parse text 1 uuid)))

(defxhle "rpcrt4.dll" "UuidToStringA" :ret :i32 :args ((uuid :addr) (out :addr))
  (xwreg-tostring uuid out 0))

(defxhle "rpcrt4.dll" "UuidToStringW" :ret :i32 :args ((uuid :addr) (out :addr))
  (xwreg-tostring uuid out 1))

(defxhle "rpcrt4.dll" "RpcStringFreeA" :ret :i32 :args ((string :addr))
  (xwreg-free string))

(defxhle "rpcrt4.dll" "RpcStringFreeW" :ret :i32 :args ((string :addr))
  (xwreg-free string))
