;;;; xmisc.lisp - the offline areas of QueryApiImpl: XNetworking, XStore, XGameUI, XPersistentLocalStorage, XDisplay, XSpeechSynthesizer (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (xgr_api_tables.cpp), the offline answers of a machine with no account, no store and no
;;;; screen to ask. Slot orders are its table orders *(unverified against the console)*.
;;;; - XNetworking (37E56907, 24 slots; BF2346B2): Initialize and Uninitialize S_OK; the preferred UDP port 3074
;;;;   (a u16), also by an async call whose result is the u16; the connectivity level 2; the network is initialised;
;;;;   the cost policy 0 (unrestricted); the hint is 16 bytes (byte 0 the level 2, byte 1 the cost 0, byte 12 the
;;;;   initialised flag 1); the security information is an async result of 16 zero bytes; the registrations give
;;;;   tokens above 1000h (level), 2000h (hint) and 3000h (port) and call nothing, Unregister is true for a token
;;;;   given; VerifyServerCertificate S_OK; SetConfigurationSetting S_OK for a name that is not empty.
;;;; - XStore (0DD112AC, 77 slots; B09D803C, 2D42FEA5): one licensed title, no product. Only the slots Blackwall's
;;;;   table names have a method (it gives no slot names): the context handles from 57000001h; the product query is
;;;;   an async call whose result is a handle; no product, no more pages; the license is valid; the game license
;;;;   {skuStoreId[18] "0001" @0, isActive @18 = 1, isTrialOwnedByThisUser @19, isDiscLicense @20, isTrial @21,
;;;;   trialTimeRemainingInSeconds u32 @24, trialUniqueId[64] @28, expirationDate i64 @96 = 7FFFFFFF00000000h; 104
;;;;   bytes}; a count result is 0; an event registration gives tokens from 99000001h; every other slot is an async
;;;;   status. The package id is the one of xpack.lisp, 43 bytes.
;;;; - XGameUI (DFCD4649, 20 slots; EAF669DF): no UI: the profile card is S_OK; the text entry's result is the
;;;;   default text (an empty one for none) with its NUL, its size and its copy; the other slots are an async status.
;;;; - XPersistentLocalStorage (F4FAF4D4, 8 slots; D29411DF, 41A4E10C): the path and its size, the space {available
;;;;   free, total free, used, total} = 2 GiB, 2 GiB, 0, 2 GiB, the prompt for space no UI.
;;;; - XDisplay: HDR (03F0FE74, 35F07670): TryEnableHdr says 0 (SDR) in both slots; Shell (1B339674): LaunchUri
;;;;   S_OK, the deferral handle from the shared counter, its close; Capture (A4F1AEE2, 22E672D7): TakeScreenshot
;;;;   S_OK in its three slots.
;;;; - XSpeechSynthesizer (3E241977, 22 slots; D722B373): no voice; a handle and a stream from the shared counter;
;;;;   the stream is 44 bytes of zero (a silent WAV header); every other slot is S_OK.
;;;;
;;;; Ours: the persistent local storage path is "G:\pls". The shared handle counter is Blackwall's (store, shell
;;;; deferral, speech).

(in-package :os.xbox)

(defconstant +hle-op-payload+ 13)
(declaim (type u64 *h57* *xn-level* *xn-hint* *xn-port* *store-event* *pl-block*))
(defparameter *h57* #x57000001)
(defparameter *xn-level* #x1000)
(defparameter *xn-hint* #x2000)
(defparameter *xn-port* #x3000)
(defparameter *store-event* #x99000001)
(defparameter *pl-block* 0)

(defun xmisc-reset ()
  (setq *h57* #x57000001 *xn-level* #x1000 *xn-hint* #x2000 *xn-port* #x3000 *store-event* #x99000001 *pl-block* 0)
  nil)

(defun h57-take ()
  (let ((h *h57*)) (setq *h57* (+ *h57* 1)) h))

(defun payload-async (async size)
  "an async operation whose result is SIZE zero bytes, begun -> an HRESULT; the block in *PL-BLOCK* to fill (0 when
   the heap is full: the operation then ends E_OUTOFMEMORY)"
  (declare (type u64 async size))
  (setq *pl-block* 0)
  (if (= async 0)
      +e-invalidarg+
      (let ((hr (hle-async async +hle-op-payload+)))
        (when (= hr 0)
          (let ((b (heap-alloc size)))
            (setq *pl-block* b)
            (setf (aref *gs-a0* *xgr-begun*) b (aref *gs-a1* *xgr-begun*) size)))
        hr)))

(defun async-status-wait (async)
  "XAsyncGetStatus(async, true) -> its HRESULT"
  (declare (type u64 async))
  (if (= async 0)
      +e-invalidarg+
      (let ((s (async-of async)))
        (if (< s 0)
            (block-status async)
            (progn (async-wait (wrap 32 s))
                   (if (= (aref *as-used* s) 1) (aref *as-status* s) (block-status async)))))))

(defun empty-async (async)
  "an async operation with no result, S_OK"
  (declare (type u64 async))
  (if (= async 0) +e-invalidarg+ (hle-async async +hle-op-resolve+)))

;;; ---- XNetworking --------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "$com$net$Ok" :ret :u64 :args ((this :addr)) 0)

(defxhle "xgameruntime.dll" "$com$net$QueryPreferredLocalUdpMultiplayerPort" :ret :u64
  :args ((this :addr) (package-id :addr) (port :addr))
  (if (= port 0) +e-pointer+ (progn (mem-write 16 port 3074 :le) 0)))

(defmacro net-register (counter callback token)
  `(if (or (= ,callback 0) (= ,token 0))
       +e-invalidarg+
       (progn (setq ,counter (+ ,counter 1)) (mem-write 64 ,token ,counter :le) 0)))

(defxhle "xgameruntime.dll" "$com$net$RegisterConnectivityLevelChanged" :ret :u64
  :args ((this :addr) (queue :addr) (context :addr) (callback :addr) (token :addr))
  (net-register *xn-level* callback token))
(defxhle "xgameruntime.dll" "$com$net$RegisterConnectivityHintChanged" :ret :u64
  :args ((this :addr) (queue :addr) (context :addr) (callback :addr) (token :addr))
  (net-register *xn-hint* callback token))
(defxhle "xgameruntime.dll" "$com$net$RegisterPreferredLocalUdpMultiplayerPortChanged" :ret :u64
  :args ((this :addr) (queue :addr) (context :addr) (callback :addr) (token :addr))
  (net-register *xn-port* callback token))

(defxhle "xgameruntime.dll" "$com$net$UnregisterConnectivityLevelChanged" :ret :u64
  :args ((this :addr) (token :u64) (wait :u32))
  (if (and (/= token 0) (<= token *xn-level*) (> token #x1000)) 1 0))
(defxhle "xgameruntime.dll" "$com$net$UnregisterConnectivityHintChanged" :ret :u64
  :args ((this :addr) (token :u64) (wait :u32))
  (if (and (/= token 0) (<= token *xn-hint*) (> token #x2000)) 1 0))
(defxhle "xgameruntime.dll" "$com$net$UnregisterPreferredLocalUdpMultiplayerPortChanged" :ret :u64
  :args ((this :addr) (token :u64) (wait :u32))
  (if (and (/= token 0) (<= token *xn-port*) (> token #x3000)) 1 0))

(defxhle "xgameruntime.dll" "$com$net$GetConnectivityLevel" :ret :u64 :args ((this :addr) (level :addr))
  (if (= level 0) +e-pointer+ (progn (mem-write 32 level 2 :le) 0)))

(defxhle "xgameruntime.dll" "$com$net$IsNetworkInitialized" :ret :u64 :args ((this :addr) (initialized :addr))
  (if (= initialized 0) +e-pointer+ (progn (mem-write 8 initialized 1) 0)))

(defxhle "xgameruntime.dll" "$com$net$GetConnectivityCostPolicy" :ret :u64 :args ((this :addr) (cost :addr))
  (if (= cost 0) +e-pointer+ (progn (mem-write 32 cost 0 :le) 0)))

(defxhle "xgameruntime.dll" "$com$net$GetConnectivityHint" :ret :u64 :args ((this :addr) (hint :addr))
  (if (= hint 0)
      +e-pointer+
      (progn (guest-zero (wrap 32 hint) 16) (mem-write 8 hint 2) (mem-write 8 (+ hint 12) 1) 0)))

(defxhle "xgameruntime.dll" "$com$net$QuerySecurityInformationAsync" :ret :u64
  :args ((this :addr) (package-id :addr) (async :addr))
  (payload-async async 16))

(defxhle "xgameruntime.dll" "$com$net$ResultSize" :ret :u64 :args ((this :addr) (async :addr) (size :addr))
  (hle-async-size async size))

(defxhle "xgameruntime.dll" "$com$net$QuerySecurityInformationResult" :ret :u64
  :args ((this :addr) (async :addr) (size :usize) (buffer :addr) (used :addr))
  (hle-async-fetch async size buffer used))

(defxhle "xgameruntime.dll" "$com$net$QueryPreferredLocalUdpMultiplayerPortAsync" :ret :u64
  :args ((this :addr) (package-id :addr) (async :addr))
  (let ((hr (payload-async async 2)))
    (when (and (= hr 0) (/= *pl-block* 0)) (mem-write 16 *pl-block* 3074 :le))
    hr))

(defxhle "xgameruntime.dll" "$com$net$QueryPreferredLocalUdpMultiplayerPortResult" :ret :u64
  :args ((this :addr) (async :addr) (port :addr))
  (if (or (= async 0) (= port 0)) +e-invalidarg+ (hle-async-fetch async 2 port 0)))

(defxhle "xgameruntime.dll" "$com$net$VerifyServerCertificate" :ret :u64
  :args ((this :addr) (host :addr) (certificate :addr))
  0)

(defxhle "xgameruntime.dll" "$com$net$SetConfigurationSetting" :ret :u64
  :args ((this :addr) (name :addr) (value :addr))
  (if (and (/= name 0) (/= (mem-read 8 name) 0)) 0 +e-invalidarg+))

(defxarea :network ("37E56907-2F10-41E8-B72F-36EDB185331A" "BF2346B2-39AF-4658-B5EA-44713C7E83B3")
  (:thunk "$com$net$Ok") (:thunk "$com$net$Ok") (:thunk "$com$net$QueryPreferredLocalUdpMultiplayerPort")
  (:thunk "$com$net$RegisterConnectivityLevelChanged") (:thunk "$com$net$UnregisterConnectivityLevelChanged")
  (:thunk "$com$net$GetConnectivityLevel") (:thunk "$com$net$IsNetworkInitialized")
  (:thunk "$com$net$QuerySecurityInformationAsync") (:thunk "$com$net$ResultSize")
  (:thunk "$com$net$QuerySecurityInformationResult") (:thunk "$com$net$GetConnectivityCostPolicy")
  (:thunk "$com$net$RegisterConnectivityHintChanged") (:thunk "$com$net$GetConnectivityHint")
  (:thunk "$com$net$QueryPreferredLocalUdpMultiplayerPortAsync")
  (:thunk "$com$net$UnregisterPreferredLocalUdpMultiplayerPortChanged") (:thunk "$com$net$ResultSize")
  (:thunk "$com$net$QueryPreferredLocalUdpMultiplayerPortResult") (:thunk "$com$net$VerifyServerCertificate")
  (:thunk "$com$net$RegisterPreferredLocalUdpMultiplayerPortChanged")
  (:thunk "$com$net$UnregisterConnectivityHintChanged") (:thunk "$com$net$SetConfigurationSetting"))

;;; ---- XStore ---------------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "$com$store$CreateContext" :ret :u64 :args ((this :addr) (user :addr) (context :addr))
  (if (= context 0) +e-invalidarg+ (progn (mem-write 64 context (h57-take) :le) 0)))

(defxhle "xgameruntime.dll" "$com$store$CloseHandle" :ret :u64 :args ((this :addr) (handle :addr)) 0)

(defxhle "xgameruntime.dll" "$com$store$QueryProducts" :ret :u64
  :args ((this :addr) (context :addr) (kinds :u32) (ids :addr) (count :u32) (page :u32) (async :addr))
  (let ((hr (payload-async async 8)))
    (when (and (= hr 0) (/= *pl-block* 0)) (mem-write 64 *pl-block* (h57-take) :le))
    hr))

(defxhle "xgameruntime.dll" "$com$store$License" :ret :u64 :args ((this :addr) (context :addr) (sku :addr) (async :addr))
  (let ((hr (payload-async async 8)))
    (when (and (= hr 0) (/= *pl-block* 0)) (mem-write 64 *pl-block* (h57-take) :le))
    hr))

(defxhle "xgameruntime.dll" "$com$store$QueryResult" :ret :u64 :args ((this :addr) (async :addr) (out :addr))
  (if (or (= async 0) (= out 0)) +e-invalidarg+ (hle-async-fetch async 8 out 0)))

(defxhle "xgameruntime.dll" "$com$store$EnumerateProducts" :ret :u64 :args ((this :addr) (a :addr) (b :addr) (c :addr)) 0)
(defxhle "xgameruntime.dll" "$com$store$HasMorePages" :ret :u64 :args ((this :addr) (handle :addr)) 0)
(defxhle "xgameruntime.dll" "$com$store$IsLicenseValid" :ret :u64 :args ((this :addr) (handle :addr)) 1)

(defxhle "xgameruntime.dll" "$com$store$CompleteEmpty" :ret :u64 :args ((this :addr) (context :addr) (async :addr))
  (empty-async async))

(defxhle "xgameruntime.dll" "$com$store$GameLicense" :ret :u64 :args ((this :addr) (context :addr) (async :addr))
  (let ((hr (payload-async async 104)))
    (when (and (= hr 0) (/= *pl-block* 0))
      (put-literal *pl-block* "0001")
      (mem-write 8 (+ *pl-block* 18) 1)
      (mem-write 64 (+ *pl-block* 96) #x7FFFFFFF00000000 :le))
    hr))

(defxhle "xgameruntime.dll" "$com$store$GameLicenseResult" :ret :u64 :args ((this :addr) (async :addr) (license :addr))
  (if (or (= async 0) (= license 0)) +e-invalidarg+ (hle-async-fetch async 104 license 0)))

(defxhle "xgameruntime.dll" "$com$store$CountResult" :ret :u64 :args ((this :addr) (async :addr) (count :addr))
  (progn (unless (= count 0) (mem-write 32 count 0 :le))
         (async-status-wait async)))

(defxhle "xgameruntime.dll" "$com$store$StatusResult" :ret :u64 :args ((this :addr) (async :addr))
  (async-status-wait async))

(defxhle "xgameruntime.dll" "$com$store$GetPackageId" :ret :u64 :args ((this :addr) (sku :addr) (size :usize) (out :addr))
  (if (or (= out 0) (< size 43))
      +e-not-sufficient-buffer+
      (progn (put-literal out "Xspe.Title_1.0.0.0_x64__xspe00000000000000") (mem-write 8 (+ out 42) 0) 0)))

(defxhle "xgameruntime.dll" "$com$store$RegisterEvent" :ret :u64
  :args ((this :addr) (context :addr) (queue :addr) (callback-context :addr) (callback :addr) (token :addr))
  (if (= token 0)
      +e-invalidarg+
      (progn (mem-write 64 token *store-event* :le) (setq *store-event* (+ *store-event* 1)) 0)))

(defxhle "xgameruntime.dll" "$com$store$UnregisterEvent" :ret :u64
  :args ((this :addr) (context :addr) (token :u64) (wait :u32))
  1)

(defxarea :store ("0DD112AC-7C24-448C-B92B-3960FB5BD30C" "B09D803C-2414-4A05-82C6-66DFDC9E9A44" "2D42FEA5-E71D-4B76-97CD-C50AFBB3AE5D")
  (:thunk "$com$store$CreateContext") (:thunk "$com$store$CloseHandle")
  (:thunk "$com$store$QueryProducts") (:thunk "$com$store$QueryResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$QueryProducts") (:thunk "$com$store$QueryResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$EnumerateProducts") (:thunk "$com$store$HasMorePages")
  (:thunk "$com$store$CompleteEmpty") (:thunk "$com$store$QueryResult")
  (:thunk "$com$store$CloseHandle") (:thunk "$com$store$License")
  (:thunk "$com$store$QueryResult") (:thunk "$com$store$IsLicenseValid")
  (:thunk "$com$store$CloseHandle") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$GameLicense")
  (:thunk "$com$store$GameLicenseResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$CompleteEmpty") (:thunk "$com$store$CountResult")
  (:thunk "$com$store$CompleteEmpty") (:thunk "$com$store$CountResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$CompleteEmpty") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$CompleteEmpty") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$CompleteEmpty") (:thunk "$com$store$CountResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$GetPackageId") (:thunk "$com$store$RegisterEvent")
  (:thunk "$com$store$UnregisterEvent") (:thunk "$com$store$RegisterEvent")
  (:thunk "$com$store$UnregisterEvent") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$License") (:thunk "$com$store$QueryResult")
  (:thunk "$com$store$StatusResult") (:thunk "$com$store$StatusResult")
  (:thunk "$com$store$CompleteEmpty") (:thunk "$com$store$StatusResult"))

;;; ---- XGameUI --------------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "$com$ui$ProfileCardAsync" :ret :u64
  :args ((this :addr) (async :addr) (user :addr) (target-xuid :u64))
  (empty-async async))

(defxhle "xgameruntime.dll" "$com$ui$SimpleResult" :ret :u64 :args ((this :addr) (async :addr))
  (async-status-wait async))

(defxhle "xgameruntime.dll" "$com$ui$TextEntryAsync" :ret :u64
  :args ((this :addr) (async :addr) (title :addr) (description :addr) (default-text :addr) (input-scope :u32)
         (max-length :u32))
  (let* ((n (if (= default-text 0) 0 (cstr-len (wrap 32 default-text) 4096))) (hr (payload-async async (+ n 1))))
    (when (and (= hr 0) (/= *pl-block* 0))
      (dotimes (i n) (mem-write 8 (+ *pl-block* i) (mem-read 8 (+ default-text i))))
      (mem-write 8 (+ *pl-block* n) 0))
    hr))

(defxhle "xgameruntime.dll" "$com$ui$TextEntrySize" :ret :u64 :args ((this :addr) (async :addr) (size :addr))
  (if (or (= async 0) (= size 0))
      +e-invalidarg+
      (let ((s (async-of async)))
        (if (< s 0)
            (block-status async)
            (progn (async-wait (wrap 32 s))
                   (let ((st (aref *as-status* s)))
                     (unless (= st +e-pending+) (mem-write 32 size (aref *as-size* s) :le))
                     st))))))

(defxhle "xgameruntime.dll" "$com$ui$TextEntryResult" :ret :u64
  :args ((this :addr) (async :addr) (size :u32) (buffer :addr) (used :addr))
  (if (or (= async 0) (= buffer 0))
      +e-invalidarg+
      (let ((s (async-of async)) (n 0))
        (declare (type u64 n))
        (when (>= s 0) (setq n (aref *as-size* s)))
        (let ((hr (hle-async-fetch async size buffer 0)))
          (unless (= used 0) (mem-write 32 used (if (= hr 0) n 0) :le))
          hr))))

(defxarea :game-ui ("DFCD4649-4FF8-4043-BA07-35D607DF98B0" "EAF669DF-5542-4590-99A3-8DC061F837CC")
  (:repeat 4 (:thunk "$com$ui$SimpleResult")) (:thunk "$com$ui$ProfileCardAsync")
  (:repeat 9 (:thunk "$com$ui$SimpleResult")) (:thunk "$com$ui$TextEntryAsync") (:thunk "$com$ui$TextEntrySize")
  (:thunk "$com$ui$TextEntryResult"))

;;; ---- XPersistentLocalStorage -----------------------------------------------------------------------

(defxhle "xgameruntime.dll" "$com$pls$PathSize" :ret :u64 :args ((this :addr) (size :addr))
  (if (= size 0) +e-invalidarg+ (progn (mem-write 64 size 7 :le) 0)))

(defxhle "xgameruntime.dll" "$com$pls$Path" :ret :u64 :args ((this :addr) (size :usize) (path :addr) (used :addr))
  (if (or (= path 0) (< size 7))
      +e-not-sufficient-buffer+
      (progn (put-literal path "G:\\pls") (mem-write 8 (+ path 6) 0)
             (unless (= used 0) (mem-write 64 used 7 :le))
             0)))

(defxhle "xgameruntime.dll" "$com$pls$SpaceInfo" :ret :u64 :args ((this :addr) (info :addr))
  (if (= info 0)
      +e-invalidarg+
      (progn (mem-write 64 info #x80000000 :le) (mem-write 64 (+ info 8) #x80000000 :le)
             (mem-write 64 (+ info 16) 0 :le) (mem-write 64 (+ info 24) #x80000000 :le)
             0)))

(defxhle "xgameruntime.dll" "$com$pls$PromptSpaceAsync" :ret :u64 :args ((this :addr) (bytes :u64) (async :addr))
  (empty-async async))

(defxarea :storage ("F4FAF4D4-2D04-4FCE-B3E0-474A713A3E84" "D29411DF-0794-4553-8B27-95FC02D0F75D"
                    "41A4E10C-5A7E-41D9-8C37-37BDE62A07D6")
  (:thunk "$com$pls$PathSize") (:thunk "$com$pls$Path") (:thunk "$com$pls$SpaceInfo")
  (:thunk "$com$pls$PromptSpaceAsync") (:thunk "$com$ui$SimpleResult"))

;;; ---- XDisplay ---------------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "$com$display$TryEnableHdr" :ret :u64 :args ((this :addr) (result :addr) (meta :addr))
  (progn (unless (= result 0) (mem-write 32 result 0 :le)) 0))

(defxhle "xgameruntime.dll" "$com$display$LaunchUri" :ret :u64 :args ((this :addr) (user :addr) (uri :addr)) 0)

(defxhle "xgameruntime.dll" "$com$display$AcquireDeferral" :ret :u64 :args ((this :addr) (deferral :addr))
  (if (= deferral 0) +e-invalidarg+ (progn (mem-write 64 deferral (h57-take) :le) 0)))

(defxhle "xgameruntime.dll" "$com$display$CloseDeferral" :ret :u64 :args ((this :addr) (deferral :addr)) 0)
(defxhle "xgameruntime.dll" "$com$display$TakeScreenshot" :ret :u64 :args ((this :addr) (name :addr)) 0)

(defxarea :hdr ("03F0FE74-FDD9-4E5C-B630-F9339C47ACC5" "35F07670-706E-4BFB-9476-090798C5EBF3")
  (:thunk "$com$display$TryEnableHdr") (:thunk "$com$display$TryEnableHdr"))
(defxarea :shell ("1B339674-328D-4283-A200-3171F18D3639")
  (:thunk "$com$display$LaunchUri") (:thunk "$com$display$AcquireDeferral") (:thunk "$com$display$CloseDeferral"))
(defxarea :capture ("A4F1AEE2-4BF1-4485-B008-A7C26D52AC27" "22E672D7-B4E3-406C-BD50-8F0D25236F9E")
  (:thunk "$com$display$TakeScreenshot") (:thunk "$com$display$TakeScreenshot") (:thunk "$com$display$TakeScreenshot"))

;;; ---- XSpeechSynthesizer -----------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "$com$speech$Ok" :ret :u64 :args ((this :addr) (a :addr)) 0)
(defxhle "xgameruntime.dll" "$com$speech$EnumerateVoices" :ret :u64 :args ((this :addr) (a :addr) (b :addr)) 0)
(defxhle "xgameruntime.dll" "$com$speech$Create" :ret :u64 :args ((this :addr) (handle :addr))
  (if (= handle 0) +e-invalidarg+ (progn (mem-write 64 handle (h57-take) :le) 0)))
(defxhle "xgameruntime.dll" "$com$speech$SetVoice" :ret :u64 :args ((this :addr) (handle :addr) (voice :addr)) 0)
(defxhle "xgameruntime.dll" "$com$speech$CreateStream" :ret :u64
  :args ((this :addr) (handle :addr) (text :addr) (stream :addr))
  (if (= stream 0) +e-invalidarg+ (progn (mem-write 64 stream (h57-take) :le) 0)))
(defxhle "xgameruntime.dll" "$com$speech$StreamSize" :ret :u64 :args ((this :addr) (stream :addr) (size :addr))
  (if (= size 0) +e-invalidarg+ (progn (mem-write 64 size 44 :le) 0)))
(defxhle "xgameruntime.dll" "$com$speech$StreamData" :ret :u64
  :args ((this :addr) (stream :addr) (size :usize) (buffer :addr) (used :addr))
  (if (or (= buffer 0) (< size 44))
      +e-not-sufficient-buffer+
      (progn (guest-zero (wrap 32 buffer) 44)
             (unless (= used 0) (mem-write 64 used 44 :le))
             0)))

(defxarea :speech ("3E241977-6237-41E9-8559-102C2D9983F1" "D722B373-8C4D-4692-9E51-D6AD9B37AA7D")
  (:repeat 5 (:thunk "$com$speech$Ok")) (:thunk "$com$speech$EnumerateVoices") (:thunk "$com$speech$Create")
  (:thunk "$com$speech$Ok") (:thunk "$com$speech$SetVoice") (:thunk "$com$speech$SetVoice")
  (:thunk "$com$speech$CreateStream") (:thunk "$com$speech$Ok") (:thunk "$com$speech$StreamSize")
  (:thunk "$com$speech$StreamData") (:repeat 4 (:thunk "$com$speech$Ok")) (:thunk "$com$speech$CreateStream"))
