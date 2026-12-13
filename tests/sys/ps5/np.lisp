;;;; np.lisp - the PSN libraries of a user signed out, through the HLE: their state and their answers.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; libSceNpManager's requests and state callbacks; libSceNpAuth's requests and an authorization
;;;; code (SIGNED_OUT); libSceNpCommerce's dialog, which finishes cancelled at its open;
;;;; libSceNpGameIntent with no intent and a property looked up in a text of JSON;
;;;; libSceNpEntitlementAccess's SKU, add-ons, a list request and its poll; libSceNpUniversalDataSystem's
;;;; contexts and events (a post before the registration, an _UnlockTrophy without its id);
;;;; libSceNpSessionSignaling's contexts; libSceNetCtl's NAT information. Each line: the call and RAX,
;;;; then what it wrote.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (label f a0 a1 a2 &optional (a3 0) (a4 0) (a5 0))
  "run the HLE function named F with the arguments in RDI, RSI, RDX, RCX, R8 and R9; say LABEL and RAX
   -> RAX"
  `(let ((c *cpu*))
     (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 1) ,a3 (gpr 8) ,a4 (gpr 9) ,a5 (gpr 0) #xDEAD)
     (,f c)
     (say 0 ,label " " (hex (gpr 0) 1))
     (gpr 0)))

(defmacro t-cstr (ea s)
  "the literal S and its NUL at EA -> EA"
  `(let ((e ,ea)) (mem-write 8 (+ e (put-literal e ,s)) 0) e))

(defun t-u32 (label ea)
  (declare (type u64 ea))
  (say 0 "  " (text label (cstr-len label 32)) " " (hex (mem-read 32 ea :le) 1)))

(define-entry main "main" ()
  (stage-reset)
  (let ((a (+ +t-mem+ #x100)) (b (+ +t-mem+ #x200)) (lbl (+ +t-mem+ #x80)) (big (+ +t-mem+ #x1000)))
    ;; libSceNpManager
    (let ((r1 (t-call "sceNpCreateRequest" hle/scenpcreaterequest 0 0 0))
          (r2 (t-call "sceNpCreateRequest" hle/scenpcreaterequest 0 0 0)))
      (guest-zero a 64) (mem-write 64 a 56 :le)
      (t-call "sceNpCheckPremium" hle/scenpcheckpremium r1 a b)
      (mem-write 64 a 8 :le)
      (t-call "sceNpCheckPremium, a size too small" hle/scenpcheckpremium r1 a b)
      (t-call "sceNpDeleteRequest" hle/scenpdeleterequest r1 0 0)
      (t-call "sceNpDeleteRequest again" hle/scenpdeleterequest r1 0 0)
      (t-call "sceNpDeleteRequest" hle/scenpdeleterequest r2 0 0))
    (mem-write 8 a 7)
    (t-call "sceNpHasSignedUp" hle/scenphassignedup 1 a 0)
    (say 0 "  " (udec (mem-read 8 a)))
    (t-call "sceNpRegisterStateCallbackA" hle/scenpregisterstatecallbacka #x4000 0 0)
    (t-call "sceNpRegisterStateCallbackA, the same" hle/scenpregisterstatecallbacka #x4000 0 0)
    (t-call "sceNpUnregisterStateCallbackA 1" hle/scenpunregisterstatecallbacka 1 0 0)
    (t-call "sceNpUnregisterStateCallbackA 1 again" hle/scenpunregisterstatecallbacka 1 0 0)
    (t-call "sceNpUnregisterStateCallbackA 9" hle/scenpunregisterstatecallbacka 9 0 0)
    (t-call "sceNpUnregisterNpReachabilityStateCallback" hle/scenpunregisternpreachabilitystatecallback 0 0 0)
    ;; libSceNpAuth
    (let ((r (t-call "sceNpAuthCreateRequest" hle/scenpauthcreaterequest 0 0 0)))
      (guest-zero a 32) (mem-write 64 a 32 :le) (mem-write 32 (+ a 8) 1 :le)
      (mem-write 64 (+ a 16) lbl :le) (mem-write 64 (+ a 24) lbl :le)
      (t-call "sceNpAuthGetAuthorizationCodeV3" hle/scenpauthgetauthorizationcodev3 r a big b)
      (t-call "sceNpAuthGetAuthorizationCodeV3 again" hle/scenpauthgetauthorizationcodev3 r a big b)
      (mem-write 64 (+ a 24) 0 :le)
      (t-call "sceNpAuthGetAuthorizationCodeV3, no scope" hle/scenpauthgetauthorizationcodev3 r a big b)
      (t-call "sceNpAuthDeleteRequest" hle/scenpauthdeleterequest r 0 0)
      (t-call "sceNpAuthDeleteRequest again" hle/scenpauthdeleterequest r 0 0))
    ;; libSceNpCommerce
    (guest-zero big 136)
    (t-call "sceNpCommerceDialogOpen2, not initialized" hle/scenpcommercedialogopen2 big 0 0)
    (t-call "sceNpCommerceDialogInitialize" hle/scenpcommercedialoginitialize 0 0 0)
    (t-call "sceNpCommerceDialogInitialize again" hle/scenpcommercedialoginitialize 0 0 0)
    (t-call "sceNpCommerceDialogOpen2, no base" hle/scenpcommercedialogopen2 big 0 0)
    (mem-write 64 big 48 :le) (mem-write 32 (+ big 48) 136 :le) (mem-write 32 (+ big 52) 1 :le)
    (mem-write 32 (+ big 56) 2 :le) (mem-write 64 (+ big 96) #x1234 :le)
    (t-call "sceNpCommerceDialogGetResult, not finished" hle/scenpcommercedialoggetresult b 0 0)
    (t-call "sceNpCommerceDialogOpen2" hle/scenpcommercedialogopen2 big 0 0)
    (t-call "sceNpCommerceDialogUpdateStatus" hle/scenpcommercedialogupdatestatus 0 0 0)
    (t-call "sceNpCommerceDialogGetResult" hle/scenpcommercedialoggetresult b 0 0)
    (say 0 "  result " (udec (mem-read 32 b :le)) " authorized " (udec (mem-read 8 (+ b 4)))
         " userData " (hex (mem-read 64 (+ b 8) :le) 1))
    (t-call "sceNpCommerceDialogTerminate" hle/scenpcommercedialogterminate 0 0 0)
    ;; libSceNpGameIntent
    (guest-zero big 16704) (mem-write 64 big 16704 :le)
    (t-call "sceNpGameIntentReceiveIntent" hle/scenpgameintentreceiveintent big 0 0)
    (t-u32 (t-cstr lbl "userId") (+ big 8))
    (t-cstr big "{\"activityId\" : \"act\\\"01\", \"n\": 5, \"s\":\"x\\\"activityId\\\":\\\"no\"}")
    (t-cstr lbl "activityId")
    (when (= (t-call "sceNpGameIntentGetPropertyValueString" hle/scenpgameintentgetpropertyvaluestring big lbl a 64) 0)
      (say 0 "  " (text a (cstr-len a 64))))
    (t-call "  in 7 bytes" hle/scenpgameintentgetpropertyvaluestring big lbl a 7)
    (t-cstr lbl "n")
    (t-call "  a number" hle/scenpgameintentgetpropertyvaluestring big lbl a 64)
    (t-cstr lbl "none")
    (t-call "  not there" hle/scenpgameintentgetpropertyvaluestring big lbl a 64)
    ;; libSceNpEntitlementAccess
    (t-call "sceNpEntitlementAccessGetSkuFlag" hle/scenpentitlementaccessgetskuflag a 0 0)
    (t-u32 (t-cstr lbl "sku") a)
    (t-call "sceNpEntitlementAccessGenerateTransactionId, not initialized"
            hle/scenpentitlementaccessgeneratetransactionid big 0 0)
    (t-call "sceNpEntitlementAccessInitialize" hle/scenpentitlementaccessinitialize a b 0)
    (when (= (t-call "sceNpEntitlementAccessGenerateTransactionId" hle/scenpentitlementaccessgeneratetransactionid big 0 0) 0)
      (say 0 "  " (text big (cstr-len big 72))))
    (mem-write 32 b 9 :le)
    (t-call "sceNpEntitlementAccessGetAddcontEntitlementInfoList" hle/scenpentitlementaccessgetaddcontentitlementinfolist 0 0 0 b)
    (t-u32 (t-cstr lbl "hits") b)
    (guest-zero big 32) (mem-write 64 big 32 :le) (mem-write 32 (+ big 8) 2 :le) (mem-write 32 (+ big 16) 10 :le)
    (t-call "sceNpEntitlementAccessRequestUnifiedEntitlementInfoList"
            hle/scenpentitlementaccessrequestunifiedentitlementinfolist 1 0 0 0 big a)
    (let ((id (mem-read 64 a :le)))
      (say 0 "  request " (udec id))
      (t-call "sceNpEntitlementAccessPollServiceEntitlementInfo, the wrong kind"
              hle/scenpentitlementaccesspollserviceentitlementinfo id b big)
      (t-call "sceNpEntitlementAccessDeleteRequest" hle/scenpentitlementaccessdeleterequest id 0 0)
      (t-call "sceNpEntitlementAccessAbortRequest, deleted" hle/scenpentitlementaccessabortrequest id 0 0))
    (mem-write 32 (+ big 8) 1 :le)
    (t-call "sceNpEntitlementAccessRequestUnifiedEntitlementInfoList, the wrong type"
            hle/scenpentitlementaccessrequestunifiedentitlementinfolist 1 0 0 0 big a)
    (t-call "sceNpEntitlementAccessRequestUnifiedEntitlementInfo" hle/scenpentitlementaccessrequestunifiedentitlementinfo 1 0 lbl a)
    (let ((id (mem-read 64 a :le)))
      (t-call "sceNpEntitlementAccessPollUnifiedEntitlementInfo" hle/scenpentitlementaccesspollunifiedentitlementinfo id b big)
      (t-u32 (t-cstr lbl "result") b))
    ;; libSceNpUniversalDataSystem
    (t-call "sceNpUniversalDataSystemCreateContext" hle/scenpuniversaldatasystemcreatecontext a 1 0 0)
    (let ((ctx (mem-read 32 a :le)))
      (t-call "sceNpUniversalDataSystemCreateEvent" hle/scenpuniversaldatasystemcreateevent (t-cstr lbl "_UnlockTrophy") 0 a b)
      (let ((ev (mem-read 64 a :le)) (obj (mem-read 64 b :le)))
        (t-call "sceNpUniversalDataSystemPostEvent, not registered" hle/scenpuniversaldatasystempostevent ctx 1 ev 0)
        (t-call "sceNpUniversalDataSystemRegisterContext" hle/scenpuniversaldatasystemregistercontext ctx 1 0)
        (t-call "sceNpUniversalDataSystemRegisterContext again" hle/scenpuniversaldatasystemregistercontext ctx 1 0)
        (t-call "sceNpUniversalDataSystemPostEvent, no _trophy_id" hle/scenpuniversaldatasystempostevent ctx 1 ev 0)
        (t-call "sceNpUniversalDataSystemEventPropertyObjectSetString" hle/scenpuniversaldatasystemeventpropertyobjectsetstring
                obj (t-cstr lbl "_trophy_id") lbl)
        (t-call "sceNpUniversalDataSystemEventToString" hle/scenpuniversaldatasystemeventtostring ev big 64 a)
        (say 0 "  " (text big (cstr-len big 64)) " " (udec (mem-read 64 a :le)))
        (t-call "sceNpUniversalDataSystemDestroyEvent" hle/scenpuniversaldatasystemdestroyevent ev 0 0)
        (t-call "sceNpUniversalDataSystemDestroyEvent, freed" hle/scenpuniversaldatasystemdestroyevent ev 0 0))
      (t-call "sceNpUniversalDataSystemCreateEvent" hle/scenpuniversaldatasystemcreateevent (t-cstr lbl "Activity") 0 a 0)
      (t-call "sceNpUniversalDataSystemPostEvent" hle/scenpuniversaldatasystempostevent ctx 1 (mem-read 64 a :le) 0)
      (t-call "sceNpUniversalDataSystemDestroyContext" hle/scenpuniversaldatasystemdestroycontext ctx 0 0)
      (t-call "sceNpUniversalDataSystemDestroyContext again" hle/scenpuniversaldatasystemdestroycontext ctx 0 0))
    ;; libSceNpSessionSignaling
    (guest-zero big 56)
    (t-call "sceNpSessionSignalingCreateContext2, not initialized" hle/scenpsessionsignalingcreatecontext2 big a 0)
    (mem-write 64 (+ big 8) #x10000 :le)
    (t-call "sceNpSessionSignalingInitialize" hle/scenpsessionsignalinginitialize big 0 0)
    (mem-write 32 big 1 :le)
    (t-call "sceNpSessionSignalingCreateContext2" hle/scenpsessionsignalingcreatecontext2 big a 0)
    (t-u32 (t-cstr lbl "context") a)
    (t-call "sceNpSessionSignalingCreateContext2, the same user" hle/scenpsessionsignalingcreatecontext2 big b 0)
    (t-call "sceNpSessionSignalingGetConnectionStatus" hle/scenpsessionsignalinggetconnectionstatus (mem-read 32 a :le) 1 b 0 0)
    (t-call "sceNpSessionSignalingDestroyContext" hle/scenpsessionsignalingdestroycontext (mem-read 32 a :le) 0 0)
    (t-call "sceNpSessionSignalingCreateContext2" hle/scenpsessionsignalingcreatecontext2 big a 0)
    (t-u32 (t-cstr lbl "context") a)
    (t-call "sceNpSessionSignalingTerminate" hle/scenpsessionsignalingterminate 0 0 0)
    ;; libSceNetCtl
    (mem-write 32 a 16 :le)
    (t-call "sceNetCtlGetNatInfo" hle/scenetctlgetnatinfo a 0 0)
    (mem-write 32 a 12 :le)
    (t-call "sceNetCtlGetNatInfo, a size of 12" hle/scenetctlgetnatinfo a 0 0))
  nil)
#-ctil (main)
