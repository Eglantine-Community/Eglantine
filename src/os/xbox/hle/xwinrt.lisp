;;;; xwinrt.lisp - XWinRT: HSTRINGs, IInspectable, IActivationFactory and the activation-factory registry, offline (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (xwinrt_activation.cpp, xgameruntime_abi.h's offline WinRT): these 17 exports are the
;;;; shim's own (a real console has no such DLL export), taken here because Blackwall implements them.
;;;; - An HSTRING is the shim's own string object. Create copies the LENGTH bytes (a null source with a length above 0
;;;;   is E_INVALIDARG, a null out E_POINTER); CreateStringReference copies as well; Duplicate of null E_POINTER. The raw
;;;;   buffer is the NUL-terminated text and the length in bytes (a null handle is the empty string). The ordinal compare
;;;;   goes byte by byte as unsigned bytes (ASCII lower case when ignoring case), the shorter prefix is less, the result
;;;;   -1, 0 or 1. HasEmbeddedNull looks for a NUL in the text.
;;;; - The registry is a map of class ids in byte order, 20 built-in classes (Windows.Gaming.Input.*, ...) that hand
;;;;   out a default instance and a registration, which does not unless it has an activation routine. Register: a null
;;;;   or empty id and one of 128 characters or more are E_INVALIDARG; a second registration replaces the first.
;;;;   Unregister: an empty id is E_INVALIDARG, an absent one E_NOTFOUND (80070490h). The count and the id by index
;;;;   (E_NOTFOUND past the end, used 0). GetActivationFactory (and Ro...: the id an HSTRING): a null pointer is
;;;;   E_POINTER, an empty id E_INVALIDARG, an interface other than IActivationFactory, IInspectable and IUnknown
;;;;   E_NOINTERFACE, an id not in the registry CLASS_E_CLASSNOTAVAILABLE (80040111h); the factory is an object that
;;;;   answers those three, GetIids with 0 and null, GetRuntimeClassName the id as an HSTRING, GetTrustLevel 2 (base),
;;;;   ActivateInstance (E_NOTIMPL for a class with neither a routine nor a default instance). An instance answers
;;;;   IInspectable, IUnknown, the shared typed interface 6B8F31A5-2C47-4E19-9D62-1AF408C35B77 and the one of its class
;;;;   (XWinRTTypedInterfaceIid: two hashes of the id, FNV-1a 64 and a final mix, laid in a GUID of version 5 and
;;;;   variant 4122); the typed vtable adds GetClassKind, GetItemCount and GetIsOffline (true). The info record is the
;;;;   class id (128 bytes), the kind, the item count and the offline flag 1 (140 bytes).
;;;;
;;;; The objects are blocks of the title's heap; their vtables are made at the first use.

(in-package :os.xbox)

(defconstant +e-notfound+ #x80070490)
(defconstant +class-not-available+ #x80040111)
(defconstant +wr-max+ 48)

(defmacro xthunk (name)
  `(+ +thunk-base+ (* 16 (hle-resolve ,(import-key-of "xgameruntime.dll" name)))))

(defmacro guid-is (p text)
  (destructuring-bind (a b c d) (guid-words text)
    `(let ((g ,p))
       (and (= (guid-word g 0) ,a) (= (guid-word g 1) ,b) (= (guid-word g 2) ,c) (= (guid-word g 3) ,d)))))

(declaim (type (simple-array u8 (6144)) *wr-id*) (type (simple-array u32 (48)) *wr-len* *wr-kind* *wr-items*)
         (type (simple-array u8 (48)) *wr-hands*) (type (simple-array u64 (48)) *wr-act* *wr-ctx*)
         (type (simple-array u8 (128)) *wr-tmp*) (type u32 *wr-tl* *wr-n* *wr-depth*) (type u64 *wr-fvt* *wr-ivt* *wr-empty*)
         (type u8 *wr-seeded*))
(defparameter *wr-id* (make-array 6144 :element-type 'u8 :initial-element 0))
(defparameter *wr-len* (make-array 48 :element-type 'u32 :initial-element 0))
(defparameter *wr-kind* (make-array 48 :element-type 'u32 :initial-element 0))
(defparameter *wr-items* (make-array 48 :element-type 'u32 :initial-element 0))
(defparameter *wr-hands* (make-array 48 :element-type 'u8 :initial-element 0))
(defparameter *wr-act* (make-array 48 :element-type 'u64 :initial-element 0))
(defparameter *wr-ctx* (make-array 48 :element-type 'u64 :initial-element 0))
(defparameter *wr-tmp* (make-array 128 :element-type 'u8 :initial-element 0))
(defparameter *wr-tl* 0)
(defparameter *wr-n* 0)
(defparameter *wr-depth* 0)
(defparameter *wr-fvt* 0)
(defparameter *wr-ivt* 0)
(defparameter *wr-empty* 0)
(defparameter *wr-seeded* 0)

(defun xwinrt-reset ()
  (setq *wr-tl* 0 *wr-n* 0 *wr-depth* 0 *wr-fvt* 0 *wr-ivt* 0 *wr-empty* 0 *wr-seeded* 0)
  nil)

;;; ---- the registry ------------------------------------------------------------------------------

(defun wr-compare (i)
  "entry I against *WR-TMP*: 0 equal, 1 the entry is less, 2 greater"
  (declare (type u32 i))
  (let ((n (aref *wr-len* i)) (r 0) (k 0))
    (declare (type u32 n r k))
    (loop while (and (= r 0) (< k n) (< k *wr-tl*))
          do (let ((a (aref *wr-id* (+ (* i 128) k))) (b (aref *wr-tmp* k)))
               (cond ((< a b) (setq r 1)) ((> a b) (setq r 2))))
             (setq k (+ k 1)))
    (when (= r 0) (cond ((< n *wr-tl*) (setq r 1)) ((> n *wr-tl*) (setq r 2))))
    r))

(defun wr-find ()
  "the entry named *WR-TMP* -> its index, -1 when there is none"
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i *wr-n*) (when (and (< r 0) (= (wr-compare i) 0)) (setq r i)))
    r))

(defun wr-put (i kind items act ctx hands)
  (declare (type u32 i kind items hands) (type u64 act ctx))
  (dotimes (k *wr-tl*) (setf (aref *wr-id* (+ (* i 128) k)) (aref *wr-tmp* k)))
  (setf (aref *wr-len* i) *wr-tl* (aref *wr-kind* i) kind (aref *wr-items* i) items (aref *wr-act* i) act
        (aref *wr-ctx* i) ctx (aref *wr-hands* i) hands)
  nil)

(defun wr-insert (kind items act ctx hands)
  "the class named *WR-TMP* registered, in byte order; one of that name is replaced -> an HRESULT"
  (declare (type u32 kind items hands) (type u64 act ctx))
  (let ((at (wr-find)))
    (declare (type (signed-byte 32) at))
    (cond ((>= at 0) (wr-put (wrap 32 at) kind items act ctx hands) 0)
          ((>= *wr-n* +wr-max+) +e-outofmemory+)
          (t (let ((pos 0))
               (declare (type u32 pos))
               (dotimes (i *wr-n*) (when (= (wr-compare i) 1) (setq pos (+ i 1))))
               (loop for j from *wr-n* above pos
                     do (dotimes (k 128) (setf (aref *wr-id* (+ (* j 128) k)) (aref *wr-id* (+ (* (- j 1) 128) k))))
                        (setf (aref *wr-len* j) (aref *wr-len* (- j 1)) (aref *wr-kind* j) (aref *wr-kind* (- j 1))
                              (aref *wr-items* j) (aref *wr-items* (- j 1)) (aref *wr-act* j) (aref *wr-act* (- j 1))
                              (aref *wr-ctx* j) (aref *wr-ctx* (- j 1)) (aref *wr-hands* j) (aref *wr-hands* (- j 1))))
               (setq *wr-n* (+ *wr-n* 1))
               (wr-put pos kind items act ctx hands)
               0)))))

(defmacro wr-builtin (id kind items)
  `(progn ,@(loop for c across id for k from 0 collect `(setf (aref *wr-tmp* ,k) ,(char-code c)))
          (setq *wr-tl* ,(length id))
          (wr-insert ,kind ,items 0 0 1)))

(defun wr-seed ()
  (when (= *wr-seeded* 0)
    (setq *wr-seeded* 1)
    (wr-builtin "Windows.Gaming.Input.ArcadeStick" 1 0) (wr-builtin "Windows.Gaming.Input.FlightStick" 1 0)
    (wr-builtin "Windows.Gaming.Input.Gamepad" 1 0) (wr-builtin "Windows.Gaming.Input.RacingWheel" 1 0)
    (wr-builtin "Windows.ApplicationModel.Core.CoreApplication" 2 1) (wr-builtin "Windows.ApplicationModel.Package" 2 1)
    (wr-builtin "Windows.ApplicationModel.PackageId" 2 1) (wr-builtin "Windows.Storage.ApplicationData" 3 1)
    (wr-builtin "Windows.Storage.StorageFile" 3 0) (wr-builtin "Windows.Storage.StorageFolder" 3 0)
    (wr-builtin "Windows.Storage.StorageLibrary" 3 0) (wr-builtin "Windows.System.Launcher" 4 1)
    (wr-builtin "Windows.System.User" 4 1) (wr-builtin "Windows.Graphics.Display.DisplayInformation" 5 1)
    (wr-builtin "Windows.UI.Core.CoreWindow" 6 1) (wr-builtin "Windows.UI.ViewManagement.ApplicationView" 6 1)
    (wr-builtin "Windows.Networking.Connectivity.NetworkInformation" 7 1) (wr-builtin "Windows.Foundation.Uri" 8 0)
    (wr-builtin "Windows.Foundation.Collections.PropertySet" 8 0) (wr-builtin "Windows.Foundation.Collections.StringMap" 8 0))
  nil)

(defun wr-load-tmp (ea)
  "the C string at EA into *WR-TMP* -> 1, or 0 when it is empty or 128 characters or more"
  (declare (type u64 ea))
  (let ((n 0))
    (declare (type u32 n))
    (loop while (and (< n 128) (/= (mem-read 8 (+ ea n)) 0))
          do (setf (aref *wr-tmp* n) (mem-read 8 (+ ea n))) (setq n (+ n 1)))
    (setq *wr-tl* n)
    (if (or (= n 0) (>= n 128)) 0 1)))

(defxhle "xgameruntime.dll" "XWinRTRegisterActivationFactory"
  (if (= registration 0)
      +e-pointer+
      (let ((id (mem-read 64 registration :le)))
        (wr-seed)
        (if (or (= id 0) (= (wr-load-tmp id) 0))
            +e-invalidarg+
            (wr-insert (mem-read 32 (+ registration 24) :le) (mem-read 32 (+ registration 28) :le)
                       (mem-read 64 (+ registration 8) :le) (mem-read 64 (+ registration 16) :le) 0)))))

(defxhle "xgameruntime.dll" "XWinRTUnregisterActivationFactory"
  (if (= activatable-class-id 0)
      +e-pointer+
      (progn
        (wr-seed)
        (if (= (cstr-len (wrap 32 activatable-class-id) 129) 0)
            +e-invalidarg+
            (progn (wr-load-tmp activatable-class-id)
                   (let ((at (wr-find)))
                     (declare (type (signed-byte 32) at))
                     (if (< at 0)
                         +e-notfound+
                         (progn
                           (loop for j from at below (- *wr-n* 1)
                                 do (dotimes (k 128) (setf (aref *wr-id* (+ (* j 128) k)) (aref *wr-id* (+ (* (+ j 1) 128) k))))
                                    (setf (aref *wr-len* j) (aref *wr-len* (+ j 1)) (aref *wr-kind* j) (aref *wr-kind* (+ j 1))
                                          (aref *wr-items* j) (aref *wr-items* (+ j 1)) (aref *wr-act* j) (aref *wr-act* (+ j 1))
                                          (aref *wr-ctx* j) (aref *wr-ctx* (+ j 1)) (aref *wr-hands* j) (aref *wr-hands* (+ j 1))))
                           (setq *wr-n* (- *wr-n* 1))
                           0))))))))

(defxhle "xgameruntime.dll" "XWinRTGetActivationFactoryCount"
  (progn (wr-seed) *wr-n*))

(defxhle "xgameruntime.dll" "XWinRTGetActivationFactoryClassId"
  (progn
    (wr-seed)
    (if (>= index *wr-n*)
        (progn (unless (= buffer-used 0) (mem-write 64 buffer-used 0 :le)) +e-notfound+)
        (let ((n (aref *wr-len* index)))
          (unless (= buffer-used 0) (mem-write 64 buffer-used (+ n 1) :le))
          (if (or (= buffer 0) (< buffer-size (+ n 1)))
              +e-not-sufficient-buffer+
              (progn (dotimes (k n) (mem-write 8 (+ buffer k) (aref *wr-id* (+ (* index 128) k))))
                     (mem-write 8 (+ buffer n) 0)
                     0))))))

;;; ---- strings --------------------------------------------------------------------------------------

(defun wr-new-string (src len)
  "an HSTRING of the LEN bytes at SRC -> its handle, 0 when the heap is full"
  (declare (type u64 src len))
  (let ((b (heap-alloc (+ len 16))))
    (unless (= b 0)
      (mem-write 64 b len :le)
      (dotimes (i len) (mem-write 8 (+ b 8 i) (mem-read 8 (+ src i))))
      (mem-write 8 (+ b 8 len) 0))
    b))

(defun wr-empty ()
  (when (= *wr-empty* 0) (setq *wr-empty* (heap-alloc 16)))
  *wr-empty*)

(defun wr-text (h) (declare (type u64 h)) (if (= h 0) (wr-empty) h))

(defxhle "xgameruntime.dll" "XWinRTCreateString"
  (cond ((= out-string 0) +e-pointer+)
        (t (mem-write 64 out-string 0 :le)
           (if (and (= source-string 0) (> length 0))
               +e-invalidarg+
               (let ((b (wr-new-string source-string (if (= source-string 0) 0 length))))
                 (if (= b 0) +e-outofmemory+ (progn (mem-write 64 out-string b :le) 0)))))))

(defxhle "xgameruntime.dll" "XWinRTCreateStringReference"
  (cond ((= out-string 0) +e-pointer+)
        (t (mem-write 64 out-string 0 :le)
           (if (and (= source-string 0) (> length 0))
               +e-invalidarg+
               (let ((b (wr-new-string source-string (if (= source-string 0) 0 length))))
                 (if (= b 0) +e-outofmemory+ (progn (mem-write 64 out-string b :le) 0)))))))

(defxhle "xgameruntime.dll" "XWinRTDeleteString"
  (progn (unless (or (= str 0) (= str *wr-empty*)) (heap-free str)) 0))

(defxhle "xgameruntime.dll" "XWinRTDuplicateString"
  (cond ((= str 0) +e-pointer+)
        ((= out-string 0) +e-pointer+)
        (t (let ((b (wr-new-string (+ str 8) (mem-read 64 str :le))))
             (mem-write 64 out-string b :le)
             (if (= b 0) +e-outofmemory+ 0)))))

(defxhle "xgameruntime.dll" "XWinRTGetStringRawBuffer"
  (let ((s (wr-text str)))
    (unless (= out-length 0) (mem-write 32 out-length (mem-read 64 s :le) :le))
    (+ s 8)))

(defun wr-lower (c) (declare (type u32 c)) (if (and (>= c 65) (<= c 90)) (+ c 32) c))

(defxhle "xgameruntime.dll" "XWinRTCompareStringOrdinal"
  (if (= result 0)
      +e-pointer+
      (let* ((l (wr-text left)) (r (wr-text right)) (ln (mem-read 64 l :le)) (rn (mem-read 64 r :le))
             (n (if (< ln rn) ln rn)) (res 0) (i 0))
        (declare (type u64 l r ln rn n i) (type u32 res))
        (loop while (and (= res 0) (< i n))
              do (let ((a (mem-read 8 (+ l 8 i))) (b (mem-read 8 (+ r 8 i))))
                   (when (/= ignore-case 0) (setq a (wr-lower a) b (wr-lower b)))
                   (cond ((< a b) (setq res #xFFFFFFFF)) ((> a b) (setq res 1))))
                 (setq i (+ i 1)))
        (when (and (= res 0) (/= ln rn)) (setq res (if (< ln rn) #xFFFFFFFF 1)))
        (mem-write 32 result res :le)
        0)))

(defxhle "xgameruntime.dll" "XWinRTStringHasEmbeddedNull"
  (let* ((s (wr-text str)) (n (mem-read 64 s :le)) (r 0))
    (declare (type u64 n) (type u32 r))
    (dotimes (i n) (when (= (mem-read 8 (+ s 8 i)) 0) (setq r 1)))
    r))

(defxhle "xgameruntime.dll" "XWinRTInitialize"
  (progn (setq *wr-depth* (+ *wr-depth* 1)) 0))

(defxhle "xgameruntime.dll" "XWinRTUninitialize"
  (progn (when (> *wr-depth* 0) (setq *wr-depth* (- *wr-depth* 1))) 0))

;;; ---- the typed interface id ---------------------------------------------------------------------------

(defun wr-derive (salt)
  "DeriveWord: the hash of *WR-TMP* with the salt byte and the mix"
  (declare (type u32 salt))
  (let ((h #xCBF29CE484222325))
    (declare (type u64 h))
    (dotimes (i *wr-tl*) (setq h (wrap 64 (* (logxor h (aref *wr-tmp* i)) #x100000001B3))))
    (setq h (wrap 64 (* (logxor h salt) #x100000001B3)))
    (setq h (logxor h (ash h -33)))
    (setq h (wrap 64 (* h #xFF51AFD7ED558CCD)))
    (logxor h (ash h -33))))

(defun wr-typed-iid (dst)
  "the typed interface id of the class named *WR-TMP* at DST"
  (declare (type u64 dst))
  (let ((high (wr-derive 1)) (low (wr-derive 2)))
    (declare (type u64 high low))
    (mem-write 32 dst (ash high -32) :le)
    (mem-write 16 (+ dst 4) (logand high #xFFFF) :le)
    (mem-write 16 (+ dst 6) (logior (logand (ash high -16) #x0FFF) #x5000) :le)
    (mem-write 8 (+ dst 8) (logior (logand (ash high -48) #x3F) #x80))
    (dotimes (i 7) (mem-write 8 (+ dst 9 i) (logand (ash low (* -8 i)) 255)))
    nil))

(defxhle "xgameruntime.dll" "XWinRTTypedInterfaceIid"
  (cond ((or (= activatable-class-id 0) (= iid 0)) +e-pointer+)
        (t (guest-zero (wrap 32 iid) 16)
           (setq *wr-tl* (cstr-len (wrap 32 activatable-class-id) 127))
           (if (= *wr-tl* 0)
               +e-invalidarg+
               (progn (dotimes (i *wr-tl*) (setf (aref *wr-tmp* i) (mem-read 8 (+ activatable-class-id i))))
                      (wr-typed-iid iid)
                      0)))))

;;; ---- the objects: a factory (192 bytes) and an instance (192 bytes) ------------------------------------------
;;; both: vtable @0, references @8; factory: kind @16, items @20, default instance @24, routine @32, context @40, id @48;
;;; instance: typed id @16 (16 bytes), info @32 (id[128], kind @160, items @164, offline @168), out slot @176

(defun wr-vtables ()
  "the factory's and the instance's vtables, made once -> 1"
  (when (= *wr-fvt* 0)
    (let ((f (heap-alloc 56)) (i (heap-alloc 72)))
      (declare (type u64 f i))
      (unless (or (= f 0) (= i 0))
        (mem-write 64 f (xthunk "$com$winrt$FQueryInterface") :le) (mem-write 64 (+ f 8) (xthunk "$com$winrt$AddRef") :le)
        (mem-write 64 (+ f 16) (xthunk "$com$winrt$Release") :le) (mem-write 64 (+ f 24) (xthunk "$com$winrt$GetIids") :le)
        (mem-write 64 (+ f 32) (xthunk "$com$winrt$FGetRuntimeClassName") :le)
        (mem-write 64 (+ f 40) (xthunk "$com$winrt$GetTrustLevel") :le)
        (mem-write 64 (+ f 48) (xthunk "$com$winrt$ActivateInstance") :le)
        (mem-write 64 i (xthunk "$com$winrt$IQueryInterface") :le) (mem-write 64 (+ i 8) (xthunk "$com$winrt$AddRef") :le)
        (mem-write 64 (+ i 16) (xthunk "$com$winrt$Release") :le) (mem-write 64 (+ i 24) (xthunk "$com$winrt$GetIids") :le)
        (mem-write 64 (+ i 32) (xthunk "$com$winrt$IGetRuntimeClassName") :le)
        (mem-write 64 (+ i 40) (xthunk "$com$winrt$GetTrustLevel") :le)
        (mem-write 64 (+ i 48) (xthunk "$com$winrt$GetClassKind") :le)
        (mem-write 64 (+ i 56) (xthunk "$com$winrt$GetItemCount") :le)
        (mem-write 64 (+ i 64) (xthunk "$com$winrt$GetIsOffline") :le)
        (setq *wr-ivt* i *wr-fvt* f))))
  (if (= *wr-fvt* 0) 0 1))

(defun wr-ref-up (self)
  (declare (type u64 self))
  (mem-write 32 (+ self 8) (+ (mem-read 32 (+ self 8) :le) 1) :le)
  nil)

(defxhle "xgameruntime.dll" "$com$winrt$FQueryInterface" :ret :u64 :args ((this :addr) (iid :addr) (out :addr))
  (cond ((= this 0) +e-pointer+)
        (t (unless (= out 0) (mem-write 64 out 0 :le))
           (cond ((= iid 0) +e-pointer+)
                 ((or (guid-is iid "00000035-0000-0000-C000-000000000046") (guid-is iid "AF86E2E0-B12D-4C6A-9C5A-D7AA65101E90")
                      (guid-is iid "00000000-0000-0000-C000-000000000046"))
                  (wr-ref-up this) (unless (= out 0) (mem-write 64 out this :le)) 0)
                 (t +e-nointerface+)))))

(defxhle "xgameruntime.dll" "$com$winrt$IQueryInterface" :ret :u64 :args ((this :addr) (iid :addr) (out :addr))
  (cond ((= this 0) +e-pointer+)
        (t (unless (= out 0) (mem-write 64 out 0 :le))
           (cond ((= iid 0) +e-pointer+)
                 ((or (guid-is iid "AF86E2E0-B12D-4C6A-9C5A-D7AA65101E90") (guid-is iid "00000000-0000-0000-C000-000000000046")
                      (guid-is iid "6B8F31A5-2C47-4E19-9D62-1AF408C35B77")
                      (and (= (guid-word iid 0) (mem-read 32 (+ this 16) :le)) (= (guid-word iid 1) (mem-read 32 (+ this 20) :le))
                           (= (guid-word iid 2) (mem-read 32 (+ this 24) :le)) (= (guid-word iid 3) (mem-read 32 (+ this 28) :le))))
                  (wr-ref-up this) (unless (= out 0) (mem-write 64 out this :le)) 0)
                 (t +e-nointerface+)))))

(defxhle "xgameruntime.dll" "$com$winrt$AddRef" :ret :u64 :args ((this :addr))
  (if (= this 0) 0 (progn (wr-ref-up this) (mem-read 32 (+ this 8) :le))))

(defxhle "xgameruntime.dll" "$com$winrt$Release" :ret :u64 :args ((this :addr))
  (if (= this 0)
      0
      (let ((r (- (mem-read 32 (+ this 8) :le) 1)))
        (mem-write 32 (+ this 8) r :le)
        (when (= r 0) (heap-free this))
        r)))

(defxhle "xgameruntime.dll" "$com$winrt$GetIids" :ret :u64 :args ((this :addr) (count :addr) (iids :addr))
  (cond ((= this 0) +e-pointer+)
        (t (unless (= count 0) (mem-write 32 count 0 :le))
           (unless (= iids 0) (mem-write 64 iids 0 :le))
           0)))

(defun wr-class-name-out (id-ea out)
  (declare (type u64 id-ea out))
  (if (= out 0)
      +e-pointer+
      (progn (mem-write 64 out 0 :le)
             (let ((b (wr-new-string id-ea (cstr-len (wrap 32 id-ea) 128))))
               (mem-write 64 out b :le)
               (if (= b 0) +e-outofmemory+ 0)))))

(defxhle "xgameruntime.dll" "$com$winrt$FGetRuntimeClassName" :ret :u64 :args ((this :addr) (name :addr))
  (if (= this 0) +e-pointer+ (wr-class-name-out (+ this 48) name)))

(defxhle "xgameruntime.dll" "$com$winrt$IGetRuntimeClassName" :ret :u64 :args ((this :addr) (name :addr))
  (if (= this 0) +e-pointer+ (wr-class-name-out (+ this 32) name)))

(defxhle "xgameruntime.dll" "$com$winrt$GetTrustLevel" :ret :u64 :args ((this :addr) (level :addr))
  (cond ((= this 0) +e-pointer+) ((= level 0) +e-pointer+) (t (mem-write 32 level 2 :le) 0)))

(defxhle "xgameruntime.dll" "$com$winrt$GetClassKind" :ret :u64 :args ((this :addr) (kind :addr))
  (if (or (= this 0) (= kind 0)) +e-pointer+ (progn (mem-write 32 kind (mem-read 32 (+ this 160) :le) :le) 0)))

(defxhle "xgameruntime.dll" "$com$winrt$GetItemCount" :ret :u64 :args ((this :addr) (items :addr))
  (if (or (= this 0) (= items 0)) +e-pointer+ (progn (mem-write 32 items (mem-read 32 (+ this 164) :le) :le) 0)))

(defxhle "xgameruntime.dll" "$com$winrt$GetIsOffline" :ret :u64 :args ((this :addr) (offline :addr))
  (if (or (= this 0) (= offline 0))
      +e-pointer+
      (progn (mem-write 8 offline (if (= (mem-read 32 (+ this 168) :le) 0) 0 1)) 0)))

(defxhle "xgameruntime.dll" "$com$winrt$ActivateInstance" :ret :u64 :args ((this :addr) (instance :addr))
  (cond ((or (= this 0) (= instance 0)) +e-pointer+)
        (t (mem-write 64 instance 0 :le)
           (let ((act (mem-read 64 (+ this 32) :le)))
             (if (and (= act 0) (= (mem-read 32 (+ this 24) :le) 0))
                 +e-notimpl+
                 (let ((o (heap-alloc 192)))
                   (if (= o 0)
                       +e-outofmemory+
                       (progn
                         (dotimes (k 128) (mem-write 8 (+ o 32 k) (mem-read 8 (+ this 48 k))))
                         (mem-write 32 (+ o 160) (mem-read 32 (+ this 16) :le) :le)
                         (mem-write 32 (+ o 164) (mem-read 32 (+ this 20) :le) :le)
                         (mem-write 32 (+ o 168) 1 :le)
                         (let ((hr 0))
                           (declare (type u64 hr))
                           (unless (= act 0)
                             (setq hr (wrap 32 (guest-call act (+ o 32) (mem-read 64 (+ this 40) :le) (+ o 176) (+ o 32)))))
                           (cond ((/= hr 0) (heap-free o) hr)
                                 ((/= (mem-read 64 (+ o 176) :le) 0)
                                  (mem-write 64 instance (mem-read 64 (+ o 176) :le) :le) (heap-free o) 0)
                                 (t (setq *wr-tl* (cstr-len (wrap 32 (+ o 32)) 127))
                                    (dotimes (k *wr-tl*) (setf (aref *wr-tmp* k) (mem-read 8 (+ o 32 k))))
                                    (wr-typed-iid (+ o 16))
                                    (mem-write 64 o *wr-ivt* :le)
                                    (mem-write 32 (+ o 8) 1 :le)
                                    (mem-write 64 instance o :le)
                                    0)))))))))))

(defun wr-get-factory (class-ea iid out)
  "the factory of the class at CLASS-EA (a C string) for the interface IID written to OUT -> an HRESULT"
  (declare (type u64 class-ea iid out))
  (mem-write 64 out 0 :le)
  (wr-seed)
  (cond ((= (cstr-len (wrap 32 class-ea) 129) 0) +e-invalidarg+)
        ((= iid 0) +e-pointer+)
        ((= (if (or (guid-is iid "00000035-0000-0000-C000-000000000046") (guid-is iid "AF86E2E0-B12D-4C6A-9C5A-D7AA65101E90")
                    (guid-is iid "00000000-0000-0000-C000-000000000046"))
                1 0)
            0)
         +e-nointerface+)
        (t (wr-load-tmp class-ea)
           (let ((at (wr-find)))
             (declare (type (signed-byte 32) at))
             (cond ((< at 0) +class-not-available+)
                   ((= (wr-vtables) 0) +e-outofmemory+)
                   (t (let ((f (heap-alloc 192)))
                        (if (= f 0)
                            +e-outofmemory+
                            (progn (mem-write 64 f *wr-fvt* :le) (mem-write 32 (+ f 8) 1 :le)
                                   (mem-write 32 (+ f 16) (aref *wr-kind* at) :le) (mem-write 32 (+ f 20) (aref *wr-items* at) :le)
                                   (mem-write 32 (+ f 24) (aref *wr-hands* at) :le)
                                   (mem-write 64 (+ f 32) (aref *wr-act* at) :le) (mem-write 64 (+ f 40) (aref *wr-ctx* at) :le)
                                   (dotimes (k (aref *wr-len* at)) (mem-write 8 (+ f 48 k) (aref *wr-id* (+ (* at 128) k))))
                                   (mem-write 64 out f :le)
                                   0)))))))))

(defxhle "xgameruntime.dll" "XWinRTGetActivationFactory"
  (if (or (= activatable-class-id 0) (= iid 0) (= out-factory 0))
      +e-pointer+
      (wr-get-factory activatable-class-id iid out-factory)))

(defxhle "xgameruntime.dll" "XWinRTRoGetActivationFactory"
  (if (= activatable-class-id 0)
      +e-pointer+
      (if (= out-factory 0)
          +e-pointer+
          (wr-get-factory (+ activatable-class-id 8) iid out-factory))))

(defxhle "xgameruntime.dll" "XWinRTGetOfflineClassInfo"
  (cond ((or (= instance 0) (= info 0)) +e-pointer+)
        (t (let ((vt (mem-read 64 instance :le)))
             (cond ((and (/= *wr-ivt* 0) (= vt *wr-ivt*))
                    (dotimes (k 140) (mem-write 8 (+ info k) (mem-read 8 (+ instance 32 k)))) 0)
                   ((and (/= *wr-fvt* 0) (= vt *wr-fvt*))
                    (guest-zero (wrap 32 info) 140)
                    (dotimes (k 128) (mem-write 8 (+ info k) (mem-read 8 (+ instance 48 k))))
                    (mem-write 32 (+ info 128) (mem-read 32 (+ instance 16) :le) :le)
                    (mem-write 32 (+ info 132) (mem-read 32 (+ instance 20) :le) :le)
                    (mem-write 32 (+ info 136) 1 :le)
                    0)
                   (t +e-invalidarg+))))))
