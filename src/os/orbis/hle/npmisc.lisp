;;;; npmisc.lisp - the small PSN libraries for a user signed out: NpAuth, NpCommerce, NpGameIntent, NpSessionSignaling, NpUtility.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The one user is signed out and the console is offline (np.lisp). Each
;;;; library's own state works (requests, contexts, the dialog's status);
;;;; what needs PSN answers as the library does without it:
;;;;
;;;;   NpAuth         an authorization code or an ID token: SIGNED_OUT
;;;;   NpCommerce     the store dialog finishes as it opens, cancelled by
;;;;                  the user; the PS Store icon has nothing to show
;;;;   NpGameIntent   no intent comes (the game was not started from an
;;;;                  activity card): INTENT_NOT_FOUND
;;;;   NpSessionSignaling  contexts exist, sessions and connections never
;;;;                  do (UNAVAILABLE, CONN_NOT_FOUND, GROUP_NOT_FOUND)
;;;;   NpUtility      no bandwidth test starts: SIGNED_OUT
;;;;
;;;; The codes, layouts and checks are [KYTYPS5] src/libs/libNpAuth.cpp,
;;;; libNpCommerce.cpp, libNpGameIntent.cpp and [ANYPS5]
;;;; core/libs/prx/libSceNpCommerce, libSceNpSessionSignaling and
;;;; libSceNpUtility (Export.cpp), libSceCommonDialog/CommonDialog.hpp.

(in-package :os.orbis)

;;; ---- libSceNpAuth -------------------------------------------------------------------------------
;;; Requests: ids #x10000001 + a slot, 16 at most (REQUEST_MAX). A request's state: 0 free, 1 ready,
;;; 3 complete. SceNpAuthGetAuthorizationCodeParameterV3 {size u64, userId at 8, clientId* at 16,
;;; scope* at 24}: 32 bytes; SceNpAuthGetIdTokenParameterV3 {size, userId, clientId* 16, clientSecret*
;;; 24, scope* 32}: 40. The code's buffer (136 bytes) and the token's (4104) are zeroed. A request
;;; used a second time is INVALID_ARGUMENT.

(defconstant +npauth-error-invalid-argument+ #x80550301)
(defconstant +npauth-error-invalid-size+ #x80550302)
(defconstant +npauth-error-request-max+ #x80550305)
(defconstant +npauth-error-request-not-found+ #x80550306)
(defconstant +npauth-request-id+ #x10000001)
(defconstant +npauth-requests+ 16)
(declaim (type (simple-array u64 (16)) *npauth-req*))
(defparameter *npauth-req* (make-array 16 :element-type 'u64 :initial-element 0))

(defun npauth-req-of (id)
  "request ID's slot, or +npauth-requests+"
  (declare (type u64 id))
  (let ((i (wrap 32 id)))
    (if (and (>= i +npauth-request-id+) (< i (+ +npauth-request-id+ +npauth-requests+))
             (/= (aref *npauth-req* (- i +npauth-request-id+)) 0))
        (- i +npauth-request-id+)
        +npauth-requests+)))

;; an asynchronous request (sceNpAuthCreateAsyncRequest) returns 0 from its operation and keeps the
;; result for sceNpAuthPollAsync / sceNpAuthWaitAsync; an aborted one (state 2) gives ABORTED. As [KYTYPS5]
;; src/libs/libNpAuth.cpp (np_auth_complete_unavailable, np_auth_wait_or_poll_async)
(defconstant +npauth-error-aborted+ #x80550304)
(defconstant +npauth-error-invalid-id+ #x80550307)
(declaim (type (simple-array u64 (16)) *npauth-async* *npauth-result*))
(defparameter *npauth-async* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *npauth-result* (make-array 16 :element-type 'u64 :initial-element 0))

(defun npauth-complete (id)
  "request ID done: SIGNED_OUT (0 for an asynchronous one), or the error of a request not there, done
before or aborted"
  (declare (type u64 id))
  (let ((r (npauth-req-of id)))
    (cond ((= r +npauth-requests+) +npauth-error-request-not-found+)
          ((= (aref *npauth-req* r) 3)
           (setf (aref *npauth-result* r) +npauth-error-invalid-argument+) +npauth-error-invalid-argument+)
          ((= (aref *npauth-req* r) 2) (setf (aref *npauth-result* r) +npauth-error-aborted+) +npauth-error-aborted+)
          (t (setf (aref *npauth-req* r) 3 (aref *npauth-result* r) +np-error-signed-out+)
             (if (= (aref *npauth-async* r) 1) 0 +np-error-signed-out+)))))

(defun npauth-new (async)
  (declare (type u64 async))
  (let ((free +npauth-requests+))
    (declare (type u64 free))
    (dotimes (i +npauth-requests+) (when (and (= free +npauth-requests+) (= (aref *npauth-req* i) 0)) (setq free i)))
    (if (= free +npauth-requests+)
        +npauth-error-request-max+
        (progn (setf (aref *npauth-req* free) 1 (aref *npauth-async* free) async (aref *npauth-result* free) 0)
               (+ +npauth-request-id+ free)))))

(defhle "libSceNpAuth" "sceNpAuthCreateRequest" :ret :i32 :args () (npauth-new 0))
;; (*param): its fields (a thread's priority and affinity) unused
(defhle "libSceNpAuth" "sceNpAuthCreateAsyncRequest" :ret :i32 :args ((param :addr)) (npauth-new 1))
;; an operation not complete is aborted
(defhle "libSceNpAuth" "sceNpAuthAbortRequest" :ret :i32 :args ((id :i32))
  (let ((r (npauth-req-of id)))
    (cond ((= r +npauth-requests+) +npauth-error-request-not-found+)
          (t (when (/= (aref *npauth-req* r) 3) (setf (aref *npauth-req* r) 2)) 0))))
(defun npauth-poll (id result)
  (declare (type u64 id result))
  (let ((r (npauth-req-of id)))
    (cond ((= result 0) +npauth-error-invalid-argument+)
          ((= r +npauth-requests+) +npauth-error-request-not-found+)
          ((or (= (aref *npauth-async* r) 0) (= (aref *npauth-req* r) 1)) +npauth-error-invalid-id+)
          (t (mem-write 32 result (aref *npauth-result* r) :le) 0))))
(defhle "libSceNpAuth" "sceNpAuthPollAsync" :ret :i32 :args ((id :i32) (result :addr)) (npauth-poll id result))
(defhle "libSceNpAuth" "sceNpAuthWaitAsync" :ret :i32 :args ((id :i32) (result :addr)) (npauth-poll id result))
;; (req resolveRetry resolveTimeout connectTimeout sendTimeout receiveTimeout): the limits checked
;; ([ANYPS5] core/libs/prx/libSceNpAuth/Export.cpp); nothing is sent
(defhle "libSceNpAuth" "sceNpAuthSetTimeout" :ret :i32 :args ((id :i32) (retry :i32) (resolve :u32) (conn :u32) (send :u32) (recv :u32))
  (let ((rt (wrap 32 resolve)) (ct (wrap 32 conn)) (st (wrap 32 send)) (vt (wrap 32 recv)))
    (cond ((logbitp 31 retry) +npauth-error-invalid-argument+)
          ((= (logior (wrap 32 retry) rt ct st vt) 0) +npauth-error-invalid-argument+)
          ((or (and (/= rt 0) (< rt 1000000)) (and (/= ct 0) (< ct 10000000))
               (and (/= st 0) (< st 10000000)) (and (/= vt 0) (< vt 10000000)))
           +npauth-error-invalid-argument+)
          ((= (npauth-req-of id) +npauth-requests+) +npauth-error-request-not-found+)
          (t 0))))
(defhle "libSceNpAuth" "sceNpAuthDeleteRequest" :ret :i32 :args ((id :i32))
  (let ((r (npauth-req-of id)))
    (if (= r +npauth-requests+)
        +npauth-error-request-not-found+
        (progn (setf (aref *npauth-req* r) 0) 0))))
;; (req *param *authCode *issuerId)
(defhle "libSceNpAuth" "sceNpAuthGetAuthorizationCodeV3" :ret :i32 :args ((id :i32) (param :addr) (code :addr) (issuer :addr))
  (cond ((or (= (wrap 32 id) 0) (logbitp 31 id) (= param 0) (= code 0)) +npauth-error-invalid-argument+)
        ((< (mem-read 64 param :le) 32) +npauth-error-invalid-size+)
        ((or (= (mem-read 64 (+ param 16) :le) 0) (= (mem-read 64 (+ param 24) :le) 0)) +npauth-error-invalid-argument+)
        (t (guest-zero (wrap 32 code) 136)
           (when (/= issuer 0) (mem-write 32 issuer 0 :le))
           (npauth-complete id))))
;; (req *param *idToken)
(defhle "libSceNpAuth" "sceNpAuthGetIdTokenV3" :ret :i32 :args ((id :i32) (param :addr) (token :addr))
  (cond ((or (= (wrap 32 id) 0) (logbitp 31 id) (= param 0) (= token 0)) +npauth-error-invalid-argument+)
        ((< (mem-read 64 param :le) 40) +npauth-error-invalid-size+)
        ((or (= (mem-read 64 (+ param 16) :le) 0) (= (mem-read 64 (+ param 24) :le) 0)
             (= (mem-read 64 (+ param 32) :le) 0))
         +npauth-error-invalid-argument+)
        (t (guest-zero (wrap 32 token) 4104)
           (npauth-complete id))))

;;; ---- libSceNpCommerce -----------------------------------------------------------------------------
;;; A CommonDialog: statuses 0 none, 1 initialized, 3 finished (dialog.lisp's). SceNpCommerceDialogParam2
;;; (136 bytes): the common base (48: its size, a u64, 48), size (u32) at 48, userId 52, mode 56, option
;;; 60, contentMode 64, products* 72, productCount 80, argument 88, userData 96, reserved[32] 104. The
;;; result (48 bytes): result (s32) 0, authorized (bool) 4, userData 8, reserved[32] 16. An open with
;;; the user not logged in, a mode past 5 or reserved bytes set is INVALID_ARGUMENT.

(defconstant +commerce-error-invalid-argument+ #x80B8000A)
(defconstant +commerce-result-user-canceled+ 1)
(defparameter *commerce-status* 0)
(defparameter *commerce-user-data* 0)
(declaim (type u64 *commerce-status* *commerce-user-data*))
(defparameter *commerce-result* +commerce-result-user-canceled+)
(declaim (type u64 *commerce-result*))

(define-cdlg-init "libSceNpCommerce" "sceNpCommerceDialogInitialize" *commerce-status*)
(defhle "libSceNpCommerce" "sceNpCommerceDialogTerminate" :ret :i32 :args ()
  (if (= *commerce-status* +cdlg-none+)
      +cdlg-error-not-initialized+
      (progn (setq *commerce-status* +cdlg-none+ *commerce-user-data* 0) 0)))
(defhle "libSceNpCommerce" "sceNpCommerceDialogUpdateStatus" :ret :i32 :args () *commerce-status*)
(defhle "libSceNpCommerce" "sceNpCommerceDialogOpen2" :ret :i32 :args ((param :addr))
  (let ((res 0))
    (declare (type u64 res))
    (when (/= param 0) (dotimes (i 32) (setq res (logior res (mem-read 8 (+ param 104 i))))))
    (cond ((= param 0) +cdlg-error-arg-null+)
          ((/= (mem-read 64 param :le) 48) +commerce-error-invalid-argument+)
          ((= *commerce-status* +cdlg-none+) +cdlg-error-not-initialized+)
          ((or (/= (mem-read 32 (+ param 48) :le) 136) (/= (mem-read 32 (+ param 52) :le) +user-id+)
               (> (mem-read 32 (+ param 56) :le) 5) (/= res 0))
           +commerce-error-invalid-argument+)
          (t (setq *commerce-user-data* (mem-read 64 (+ param 96) :le) *commerce-status* +cdlg-finished+
                   *commerce-result* +commerce-result-user-canceled+)
             (say 1 "commerce: the store dialog closes at once (offline), cancelled by the user")
             0))))
;; (*SceNpCommerceDialogParam): the first form, 136 bytes as the second (base 48, size 48, userId 52, mode
;; 56, serviceLabel 60, targets* 64, numTargets 72, features 80, userData 88... as [KYTYPS5]
;; src/libs/libNpCommerce.cpp has it: userData at 96, reserved[32] at 104). The dialog finishes at once; a
;; size not 136, a mode past 5 or reserved bytes set finish it with PARAM_INVALID, its result too
(defhle "libSceNpCommerce" "sceNpCommerceDialogOpen" :ret :i32 :args ((param :addr))
  (let ((res 0))
    (declare (type u64 res))
    (when (/= param 0) (dotimes (i 32) (setq res (logior res (mem-read 8 (+ param 104 i))))))
    (cond ((= *commerce-status* +cdlg-none+) +cdlg-error-not-initialized+)
          ((= param 0) +cdlg-error-arg-null+)
          (t (setq *commerce-status* +cdlg-finished+
                   *commerce-user-data* (if (= (mem-read 32 (+ param 48) :le) 136) (mem-read 64 (+ param 96) :le) 0))
             (if (or (/= (mem-read 32 (+ param 48) :le) 136) (logbitp 31 (mem-read 32 (+ param 56) :le))
                     (> (mem-read 32 (+ param 56) :le) 5) (/= res 0))
                 (progn (setq *commerce-result* +commerce-error-invalid-argument+) +commerce-error-invalid-argument+)
                 (progn (setq *commerce-result* +commerce-result-user-canceled+)
                        (say 1 "commerce: the store dialog closes at once (offline), cancelled by the user")
                        0))))))
(defhle "libSceNpCommerce" "sceNpCommerceDialogGetResult" :ret :i32 :args ((out :addr))
  (cond ((= out 0) +cdlg-error-arg-null+)
        ((= *commerce-status* +cdlg-none+) +cdlg-error-not-initialized+)
        ((/= *commerce-status* +cdlg-finished+) +cdlg-error-not-finished+)
        (t (guest-zero (wrap 32 out) 48)
           (mem-write 32 out *commerce-result* :le)
           (mem-write 64 (+ out 8) *commerce-user-data* :le)
           *commerce-result*)))
;; the PS Store icon: (position), (), (layout): there is no overlay to draw it on
(defhle "libSceNpCommerce" "sceNpCommerceShowPsStoreIcon" :ret :i32 :args ((pos :i32)) 0)
(defhle "libSceNpCommerce" "sceNpCommerceHidePsStoreIcon" :ret :i32 :args () 0)
(defhle "libSceNpCommerce" "sceNpCommerceSetPsStoreIconLayout" :ret :i32 :args ((layout :i32)) 0)

;;; ---- libSceNpGameIntent ---------------------------------------------------------------------------
;;; SceNpGameIntentInfo (16704 bytes): size (u64) 0, userId 8, intentType[33] 12, reserved[256] 52,
;;; intentData[16392] 308 (its text JSON). ReceiveIntent with no intent sets userId -1 and clears
;;; the type and the data. GetPropertyValueString (data key buffer size) looks KEY up in the data's
;;; object: a string value (its escapes kept as they are) into BUFFER, cleared first.

(defconstant +gameintent-error-invalid-argument+ #x80553804)
(defconstant +gameintent-error-insufficient-buffer+ #x80553805)
(defconstant +gameintent-error-intent-not-found+ #x80553806)
(defconstant +gameintent-error-value-not-found+ #x80553807)
(defconstant +gameintent-data-max+ 16392)

(defhle "libSceNpGameIntent" "sceNpGameIntentInitialize" :ret :i32 :args ((param :addr)) 0)
(defhle "libSceNpGameIntent" "sceNpGameIntentTerminate" :ret :i32 :args () 0)
(defhle "libSceNpGameIntent" "sceNpGameIntentReceiveIntent" :ret :i32 :args ((info :addr))
  (if (or (= info 0) (/= (mem-read 64 info :le) 16704))
      +gameintent-error-invalid-argument+
      (progn (mem-write 32 (+ info 8) #xFFFFFFFF :le)
             (guest-zero (wrap 32 (+ info 12)) 33)
             (guest-zero (wrap 32 (+ info 308)) +gameintent-data-max+)
             +gameintent-error-intent-not-found+)))

(defun intent-key-at (data i end key klen)
  "1 when the bytes at DATA + I (before END) are KEY (KLEN bytes) in quotes, else 0"
  (declare (type u64 data i end key klen))
  (if (or (> (+ i klen 2) end) (/= (mem-read 8 (+ data i)) 34) (/= (mem-read 8 (+ data i klen 1)) 34))
      0
      (let ((same 1))
        (declare (type u64 same))
        (dotimes (k klen) (when (/= (mem-read 8 (+ data i 1 k)) (mem-read 8 (+ key k))) (setq same 0)))
        same)))

(defun intent-skip-space (data i end)
  "the index past the white space at DATA + I"
  (declare (type u64 data i end))
  (let ((j i))
    (declare (type u64 j))
    (loop while (and (< j end) (let ((c (mem-read 8 (+ data j)))) (or (= c 32) (= c 9) (= c 10) (= c 13))))
          do (setq j (+ j 1)))
    j))

(defhle "libSceNpGameIntent" "sceNpGameIntentGetPropertyValueString" :ret :i32 :args ((data :addr) (key :addr) (buf :addr) (size :usize))
  (if (or (= data 0) (= key 0) (= buf 0) (= size 0) (= (mem-read 8 key) 0))
      +gameintent-error-invalid-argument+
      (let* ((end (cstr-len (wrap 32 data) +gameintent-data-max+)) (klen (cstr-len (wrap 32 key) 255))
             (vs 0) (vl 0) (found 0) (instr 0) (skip 0))
        (declare (type u64 end klen vs vl found instr skip))
        (guest-zero (wrap 32 buf) (min size #x7FFFFFFF))
        ;; a key is a quoted string outside a string, followed by ':' and a string
        (dotimes (i end)
          (when (= found 0)
            (let ((c (mem-read 8 (+ data i))))
              (cond ((= skip 1) (setq skip 0))
                    ((and (= instr 0) (= (intent-key-at data i end key klen) 1)
                          (let ((j (intent-skip-space data (+ i klen 2) end)))
                            (and (< j end) (= (mem-read 8 (+ data j)) 58))))
                     (let ((j (intent-skip-space data (+ (intent-skip-space data (+ i klen 2) end) 1) end)))
                       (when (and (< j end) (= (mem-read 8 (+ data j)) 34))
                         (let ((k (+ j 1)))
                           (declare (type u64 k))
                           (loop while (and (< k end) (/= (mem-read 8 (+ data k)) 34))
                                 do (setq k (+ k (if (= (mem-read 8 (+ data k)) 92) 2 1))))
                           (when (< k end) (setq vs (+ j 1) vl (- k j 1) found 1))))
                       (when (= found 0) (setq found 2))))
                    ((= c 34) (setq instr (- 1 instr)))
                    ((and (= c 92) (= instr 1)) (setq skip 1))))))
        (cond ((or (/= found 1) (= vl 0)) +gameintent-error-value-not-found+)
              ((>= vl size) +gameintent-error-insufficient-buffer+)
              (t (guest-move (wrap 32 buf) (wrap 32 (+ data vs)) vl) 0)))))

;;; ---- libSceNpSessionSignaling ----------------------------------------------------------------------
;;; 10 contexts; a slot's id starts at 1000 + the slot and grows by 10 at each release (past 100000 back
;;; to 1000 + the slot), so an id names one slot: id mod 10. One context a user (CONTEXT_LIMIT).
;;; SceNpSessionSignalingInitParam {userId, poolSize (u64) at 8, ...}: a pool of 0 is INVALID_ARGUMENT.
;;; SceNpSessionSignalingContextParam2 {userId at 0, the callbacks}: 56 bytes. SessionParam {mode,
;;; option}: mode 1 with an option, or 2 without, INVALID_ARGUMENT.

(defconstant +sigl-error-not-initialized+ #x80553301)
(defconstant +sigl-error-already-initialized+ #x80553302)
(defconstant +sigl-error-invalid-argument+ #x80553303)
(defconstant +sigl-error-context-limit+ #x80553307)
(defconstant +sigl-error-context-not-found+ #x80553308)
(defconstant +sigl-error-group-not-found+ #x8055330A)
(defconstant +sigl-error-conn-not-found+ #x8055330C)
(defconstant +sigl-error-unavailable+ #x80552D06)
(defconstant +sigl-contexts+ 10)
(declaim (type (simple-array u64 (10)) *sigl-id* *sigl-user* *sigl-active*))
(defparameter *sigl-id* (make-array 10 :element-type 'u64 :initial-element 0))
(defparameter *sigl-user* (make-array 10 :element-type 'u64 :initial-element 0))
(defparameter *sigl-active* (make-array 10 :element-type 'u64 :initial-element 0))
(defparameter *sigl-up* 0)
(declaim (type u64 *sigl-up*))

(defun sigl-ctx (id)
  "context ID's slot when it is live, else +sigl-contexts+"
  (declare (type u64 id))
  (let ((s (mod (wrap 32 id) +sigl-contexts+)))
    (if (and (= (aref *sigl-active* s) 1) (= (aref *sigl-id* s) (wrap 32 id))) s +sigl-contexts+)))

(defun sigl-check (id)
  "0 when the library is up and context ID live, else the error"
  (declare (type u64 id))
  (cond ((= *sigl-up* 0) +sigl-error-not-initialized+)
        ((= (sigl-ctx id) +sigl-contexts+) +sigl-error-context-not-found+)
        (t 0)))

(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingInitialize" :ret :i32 :args ((param :addr))
  (cond ((= *sigl-up* 1) +sigl-error-already-initialized+)
        ((or (= param 0) (= (mem-read 64 (+ param 8) :le) 0)) +sigl-error-invalid-argument+)
        (t (dotimes (i +sigl-contexts+)
             (setf (aref *sigl-id* i) (+ 1000 i) (aref *sigl-user* i) 0 (aref *sigl-active* i) 0))
           (setq *sigl-up* 1)
           0)))
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingTerminate" :ret :i32 :args ()
  (if (= *sigl-up* 0)
      +sigl-error-not-initialized+
      (progn (dotimes (i +sigl-contexts+) (setf (aref *sigl-active* i) 0)) (setq *sigl-up* 0) 0)))
;; (*param *contextId)
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingCreateContext2" :ret :i32 :args ((param :addr) (out :addr))
  (if (= *sigl-up* 0)
      +sigl-error-not-initialized+
      (if (or (= param 0) (= out 0))
          +sigl-error-invalid-argument+
          (let ((user (mem-read 32 param :le)) (free +sigl-contexts+) (dup 0))
            (declare (type u64 user free dup))
            (dotimes (i +sigl-contexts+)
              (when (and (= (aref *sigl-active* i) 1) (= (aref *sigl-user* i) user)) (setq dup 1))
              (when (and (= free +sigl-contexts+) (= (aref *sigl-active* i) 0)) (setq free i)))
            (if (or (= dup 1) (= free +sigl-contexts+))
                +sigl-error-context-limit+
                (progn (setf (aref *sigl-user* free) user (aref *sigl-active* free) 1)
                       (mem-write 32 out (aref *sigl-id* free) :le)
                       0))))))
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingDestroyContext" :ret :i32 :args ((id :u32))
  (let ((e (sigl-check id)))
    (if (/= e 0)
        e
        (let* ((s (sigl-ctx id)) (next (+ (aref *sigl-id* s) +sigl-contexts+)))
          (setf (aref *sigl-active* s) 0 (aref *sigl-id* s) (if (< next 100001) next (+ 1000 s)))
          0))))
;; (context sessionId sessionType *param *groupId)
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingActivateSession" :ret :i32 :args ((id :u32) (session :addr) (type :u32) (param :addr) (group :addr))
  (cond ((= *sigl-up* 0) +sigl-error-not-initialized+)
        ((or (= session 0) (= param 0) (= group 0)) +sigl-error-invalid-argument+)
        ((= (sigl-ctx id) +sigl-contexts+) +sigl-error-context-not-found+)
        ((let ((mode (mem-read 32 param :le)) (opt (mem-read 32 (+ param 4) :le)))
           (or (and (= mode 1) (/= opt 0)) (and (= mode 2) (= opt 0))))
         +sigl-error-invalid-argument+)
        (t +sigl-error-unavailable+)))
;; (context *peerAddress *connectionId)
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingActivateUser" :ret :i32 :args ((id :u32) (peer :addr) (conn :addr))
  (cond ((= *sigl-up* 0) +sigl-error-not-initialized+)
        ((or (= peer 0) (= conn 0)) +sigl-error-invalid-argument+)
        ((= (sigl-ctx id) +sigl-contexts+) +sigl-error-context-not-found+)
        (t +sigl-error-unavailable+)))
;; (context connectionId): no connection was ever made
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingDeactivate" :ret :i32 :args ((id :u32) (conn :u32))
  (let ((e (sigl-check id))) (if (/= e 0) e +sigl-error-group-not-found+)))
;; (context connectionId *status *peerAddress *peerPort)
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingGetConnectionStatus" :ret :i32 :args ((id :u32) (conn :u32) (status :addr) (addr :addr) (port :addr))
  (cond ((= *sigl-up* 0) +sigl-error-not-initialized+)
        ((= status 0) +sigl-error-invalid-argument+)
        ((= (sigl-ctx id) +sigl-contexts+) +sigl-error-context-not-found+)
        (t +sigl-error-conn-not-found+)))
;; (context connectionId code *info)
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingGetConnectionInfo" :ret :i32 :args ((id :u32) (conn :u32) (code :u32) (info :addr))
  (cond ((= *sigl-up* 0) +sigl-error-not-initialized+)
        ((= info 0) +sigl-error-invalid-argument+)
        ((= (sigl-ctx id) +sigl-contexts+) +sigl-error-context-not-found+)
        (t +sigl-error-conn-not-found+)))
;; (context *info): the NAT mapping needs the network
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingGetLocalNetInfo" :ret :i32 :args ((id :u32) (info :addr))
  (cond ((= *sigl-up* 0) +sigl-error-not-initialized+)
        ((= info 0) +sigl-error-invalid-argument+)
        (t +sigl-error-unavailable+)))
;; (context *requestId)
(defhle "libSceNpSessionSignaling" "sceNpSessionSignalingRequestPrepare" :ret :i32 :args ((id :u32) (req :addr))
  (cond ((= *sigl-up* 0) +sigl-error-not-initialized+)
        ((= req 0) +sigl-error-invalid-argument+)
        ((= (sigl-ctx id) +sigl-contexts+) +sigl-error-context-not-found+)
        (t +sigl-error-unavailable+)))

;;; ---- libSceNpUtility: the bandwidth test --------------------------------------------------------------
;;; A test needs PSN: a start is SIGNED_OUT, so no test context exists, and the calls that take one
;;; are INVALID_ARGUMENT (GetStatus sets the status 0, none, first).

(defhle "libSceNpUtility" "sceNpBandwidthTestInitStartDownload" :ret :i32 :args ((param :addr)) +np-error-signed-out+)
(defhle "libSceNpUtility" "sceNpBandwidthTestInitStartUpload" :ret :i32 :args ((param :addr)) +np-error-signed-out+)
(defhle "libSceNpUtility" "sceNpBandwidthTestGetStatus" :ret :i32 :args ((ctx :i32) (status :addr))
  (when (/= status 0) (mem-write 32 status 0 :le))
  +np-error-invalid-argument+)
(defhle "libSceNpUtility" "sceNpBandwidthTestShutdown" :ret :i32 :args ((ctx :i32) (result :addr)) +np-error-invalid-argument+)

;;; ---- libSceNpAuth's first forms ----------------------------------------------------------------------
;;; GetAuthorizationCode, GetAuthorizationCodeA, GetIdToken and GetIdTokenA are the V3 calls on their own
;;; parameter forms ([ANYPS5] Export.cpp passes them on): the parameter and the output checked, the output
;;; zeroed (the code's 136 bytes, the token's 4104), the request completed SIGNED_OUT.
(defhle "libSceNpAuth" "sceNpAuthGetAuthorizationCode" :ret :i32 :args ((id :i32) (param :addr) (code :addr))
  (if (or (= param 0) (= code 0))
      +npauth-error-invalid-argument+
      (progn (guest-zero (wrap 32 code) 136) (npauth-complete id))))
(defhle "libSceNpAuth" "sceNpAuthGetAuthorizationCodeA" :ret :i32 :args ((id :i32) (param :addr) (code :addr) (issuer :addr))
  (if (or (= param 0) (= code 0))
      +npauth-error-invalid-argument+
      (progn (guest-zero (wrap 32 code) 136)
             (when (/= issuer 0) (mem-write 32 issuer 0 :le))
             (npauth-complete id))))
(defhle "libSceNpAuth" "sceNpAuthGetIdToken" :ret :i32 :args ((id :i32) (param :addr) (token :addr))
  (if (or (= param 0) (= token 0))
      +npauth-error-invalid-argument+
      (progn (guest-zero (wrap 32 token) 4104) (npauth-complete id))))
(defhle "libSceNpAuth" "sceNpAuthGetIdTokenA" :ret :i32 :args ((req-id :i32) (param :addr) (token :addr))
  (hle-as "sceNpAuthGetIdToken"))

;;; ---- libSceNpPartner001: EA Access --------------------------------------------------------------------
;;; No subscription offline. Initialize and Terminate take no argument; the answers are [KYTYPS5]
;;; src/libs/libNet.cpp's (0 always); [ANYPS5] core/libs/prx/libSceNpPartner001 stops the program on a
;;; second Initialize, a Terminate or a query not initialized: said here once, 0 returned.
(defparameter *eaaccess-up* 0)
(declaim (type u32 *eaaccess-up*))
(defun eaaccess-misuse ()
  (say 1 "npPartner001: EA Access used out of order (AnyPS5 stops there; 0 returned, as KytyPS5)")
  0)
(defhle "libSceNpPartner001" "sceNpEAAccessInitialize" :ret :i32 :args ()
  (when (= *eaaccess-up* 1) (eaaccess-misuse))
  (setq *eaaccess-up* 1)
  0)
(defhle "libSceNpPartner001" "sceNpEAAccessTerminate" :ret :i32 :args ()
  (when (= *eaaccess-up* 0) (eaaccess-misuse))
  (setq *eaaccess-up* 0)
  0)
;; (userId *bool)
(defhle "libSceNpPartner001" "sceNpHasEAAccessSubscription" :ret :i32 :args ((user :i32) (out :addr))
  (when (= *eaaccess-up* 0) (eaaccess-misuse))
  (when (/= out 0) (mem-write 8 out 0))
  0)
(defhle "libSceNpPartner001" "sceNpHasEAAccessSubscriptionAbortRequest" :ret :i32 :args ()
  (when (= *eaaccess-up* 0) (eaaccess-misuse))
  0)

;;; ---- libSceGameLiveStreaming: what KytyPS5 gives ----------------------------------------------------------
;;; Nothing is broadcast. SceGameLiveStreamingStatus2 (72 bytes): userId (s32) at 0, isOnAir (bool) 4,
;;; spectatorCount 8, text and command message counts 12 and 16; all 0, the user INVALID (-1). The social
;;; feedback types are 1 to 3. As [KYTYPS5] src/libs/libNet.cpp (LibGameLiveStreaming): no checks of the
;;; heap size or of the library's state ([ANYPS5] wants a heap of #x4000 and checks the state).
(defconstant +gls-error-invalid-param+ #x80A00002)
(defparameter *gls-up* 0)
(declaim (type u32 *gls-up*))
(defhle "libSceGameLiveStreaming" "sceGameLiveStreamingInitialize" :ret :i32 :args ((heap :usize)) (setq *gls-up* 1) 0)
(defhle "libSceGameLiveStreaming" "sceGameLiveStreamingTerminate" :ret :i32 :args () (setq *gls-up* 0) 0)
(defhle "libSceGameLiveStreaming" "sceGameLiveStreamingGetCurrentStatus2" :ret :i32 :args ((status :addr))
  (if (= status 0)
      +gls-error-invalid-param+
      (progn (guest-zero (wrap 32 status) 72) (mem-write 32 status #xFFFFFFFF :le) 0)))
(defhle "libSceGameLiveStreaming" "sceGameLiveStreamingGetSocialFeedbackMessagesCount" :ret :i32 :args ((type :i32) (count :addr))
  (let ((ty (wrap 32 type)))
    (if (or (< ty 1) (> ty 3) (= count 0))
        +gls-error-invalid-param+
        (progn (mem-write 32 count 0 :le) 0))))
