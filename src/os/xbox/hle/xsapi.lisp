;;;; xsapi.lisp - XSAPI's Xbl calls, offline: the profile, presence, achievements, one statistic, a multiplayer session (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (xgameruntime_shim.cpp, the Xbl state of one process): XblInitialize is S_OK, takes the
;;;; service configuration id from the arguments (XblInitArgs {queue @0, scid @8}; "00000000-0000-0000-0000-000000000000"
;;;; for none) and sets the flag; XblCleanup clears the flag, the achievements, the statistics and the presence (the id
;;;; stays). A context handle needs a user and an out pointer. A profile is {xboxUserId u64 @0, appDisplayName[128] @8,
;;;; gamertag[64] @136, gamerscore u32 @200 = 1000; 208 bytes}; a gamertag a string with its NUL; a presence record
;;;; {xboxUserId u64 @0, presenceState u32 @8, presenceText[128] @12; 144 bytes}, state Online (1) while the user is
;;;; active and Away (2) when not (never Unknown or Offline), the text cut to 127 characters. An achievement update
;;;; with no id is E_INVALIDARG; it keeps the id, the name "Achievement <id>" and the percent (at most 100), its state 1
;;;; (achieved) at 100, 3 above 0 and 2 at 0; an achievement not stored is a record in state 2 with percent 0. The
;;;; achievement {id[64] @0, name[128] @64, progressState u32 @192, percentComplete u32 @196; 200 bytes}. The list takes
;;;; the stored ones (only state 1 when unlocked-only), skips the first SKIP, stops at MAX (0: no limit); its result is
;;;; a handle with a count and an array (null when empty) and a reference count. XblUserStatisticsTrackStatisticsAsync
;;;; is not async: a null array or an empty name is E_INVALIDARG. The statistic {name[64] @0, value[64] @64}, the value
;;;; the decimal of the FNV-1a (64 bits) of the name modulo 1000000. A multiplayer session handle: visibility 2, join
;;;; restriction 0, member count 0, not closed, not joined; Join sets joined and the count 1, Leave clears both; the
;;;; state {visibility u32 @0, joinRestriction u32 @4, memberCount u32 @8, closed u8 @12, joined u8 @13; 16 bytes}.
;;;;
;;;; Ours: the profile's display name "Xspe Player" and the gamertag "xspe"; the stored achievements keep 63 characters
;;;; of the id and are 32 at most (the list is in the order they were first updated), a session 8 at most.

(in-package :os.xbox)

(defconstant +hle-op-xbl-list+ 14)
(defconstant +xb-ctx-base+ (+ +hobj-base+ #x7000))
(defconstant +xb-ses-base+ (+ +hobj-base+ #x7400))
(defconstant +xb-ach-max+ 32)

(declaim (type u8 *xb-init* *xb-active*) (type (simple-array u8 (64)) *xb-scid*) (type (simple-array u8 (128)) *xb-text*)
         (type u32 *xb-textlen* *xb-scidlen*)
         (type (simple-array u32 (8)) *xb-cref* *xb-sused* *xb-svis* *xb-sjoinr* *xb-smem* *xb-sclosed* *xb-sjoined*)
         (type (simple-array u8 (2048)) *xb-aid*) (type (simple-array u32 (32)) *xb-alen* *xb-apct*)
         (type (simple-array u64 (64)) *gs-a3* *gs-a4*))
(defparameter *xb-init* 0)
(defparameter *xb-active* 0)
(defparameter *xb-scid* (make-array 64 :element-type 'u8 :initial-element 0))
(defparameter *xb-text* (make-array 128 :element-type 'u8 :initial-element 0))
(defparameter *xb-textlen* 0)
(defparameter *xb-scidlen* 0)
(defparameter *xb-cref* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xb-sused* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xb-svis* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xb-sjoinr* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xb-smem* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xb-sclosed* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xb-sjoined* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xb-aid* (make-array 2048 :element-type 'u8 :initial-element 0))
(defparameter *xb-alen* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *xb-apct* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *gs-a3* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *gs-a4* (make-array 64 :element-type 'u64 :initial-element 0))

(defun xsapi-reset ()
  (setq *xb-init* 0 *xb-active* 0 *xb-textlen* 0 *xb-scidlen* 0)
  (dotimes (i 8) (setf (aref *xb-cref* i) 0 (aref *xb-sused* i) 0))
  (dotimes (i 32) (setf (aref *xb-alen* i) 0 (aref *xb-apct* i) 0))
  nil)

(defun xb-ctx-of (h)
  (declare (type u64 h))
  (if (and (>= h +xb-ctx-base+) (< h (+ +xb-ctx-base+ 128)) (= (logand (- h +xb-ctx-base+) 15) 0)
           (> (aref *xb-cref* (ash (- h +xb-ctx-base+) -4)) 0))
      (ash (- h +xb-ctx-base+) -4)
      -1))

(defun xb-ses-of (h)
  (declare (type u64 h))
  (if (and (>= h +xb-ses-base+) (< h (+ +xb-ses-base+ 128)) (= (logand (- h +xb-ses-base+) 15) 0)
           (= (aref *xb-sused* (ash (- h +xb-ses-base+) -4)) 1))
      (ash (- h +xb-ses-base+) -4)
      -1))

(defun xb-copy-text (dst src max)
  "the C string at SRC copied to DST (at most MAX characters) with a NUL -> its length"
  (declare (type u64 dst src max))
  (let ((n 0))
    (declare (type u32 n))
    (loop while (and (< n max) (/= (mem-read 8 (+ src n)) 0))
          do (mem-write 8 (+ dst n) (mem-read 8 (+ src n))) (setq n (+ n 1)))
    (mem-write 8 (+ dst n) 0)
    n))

;;; ---- the service configuration and the context ---------------------------------------------------

(defxhle "xgameruntime.dll" "XblInitialize"
  (progn
    (setq *xb-init* 1)
    (if (or (= args 0) (= (mem-read 64 (+ args 8) :le) 0))
        (progn (dotimes (i 36) (setf (aref *xb-scid* i) (if (or (= i 8) (= i 13) (= i 18) (= i 23)) 45 48)))
               (setq *xb-scidlen* 36))
        (let ((s (mem-read 64 (+ args 8) :le)) (n 0))
          (declare (type u64 s) (type u32 n))
          (loop while (and (< n 63) (/= (mem-read 8 (+ s n)) 0))
                do (setf (aref *xb-scid* n) (mem-read 8 (+ s n))) (setq n (+ n 1)))
          (setq *xb-scidlen* n)))
    0))

(defxhle "xgameruntime.dll" "XblCleanup"
  (progn (setq *xb-init* 0 *xb-active* 0 *xb-textlen* 0)
         (dotimes (i 32) (setf (aref *xb-alen* i) 0 (aref *xb-apct* i) 0))
         0))

(defxhle "xgameruntime.dll" "XblGetScid"
  (progn (unless (= buffer-used 0) (mem-write 64 buffer-used (+ *xb-scidlen* 1) :le))
         (if (or (= buffer 0) (< buffer-size (+ *xb-scidlen* 1)))
             +e-not-sufficient-buffer+
             (progn (dotimes (i *xb-scidlen*) (mem-write 8 (+ buffer i) (aref *xb-scid* i)))
                    (mem-write 8 (+ buffer *xb-scidlen*) 0)
                    0))))

(defxhle "xgameruntime.dll" "XblIsInitialized"
  (if (= is-initialized 0) +e-invalidarg+ (progn (mem-write 8 is-initialized *xb-init*) 0)))

(defxhle "xgameruntime.dll" "XblContextCreateHandle"
  (let ((slot -1))
    (declare (type (signed-byte 32) slot))
    (dotimes (i 8) (when (and (< slot 0) (= (aref *xb-cref* i) 0)) (setq slot i)))
    (cond ((or (= user 0) (= context 0)) +e-invalidarg+)
          ((< slot 0) +e-outofmemory+)
          (t (setf (aref *xb-cref* slot) 1)
             (mem-write 64 context (+ +xb-ctx-base+ (* 16 slot)) :le)
             0))))

(defxhle "xgameruntime.dll" "XblContextDuplicateHandle"
  (let ((c (xb-ctx-of xbox-live-context-handle)))
    (if (or (< c 0) (= duplicated-handle 0))
        +e-invalidarg+
        (progn (setf (aref *xb-cref* c) (+ (aref *xb-cref* c) 1))
               (mem-write 64 duplicated-handle xbox-live-context-handle :le)
               0))))

(defxhle "xgameruntime.dll" "XblContextCloseHandle"
  (let ((c (xb-ctx-of xbox-live-context-handle)))
    (when (>= c 0) (setf (aref *xb-cref* c) (- (aref *xb-cref* c) 1)))
    0))

;;; ---- the profile ----------------------------------------------------------------------------------

(defun xb-xuid (xuid) (declare (type u64 xuid)) (if (= xuid 0) +user-xuid+ xuid))

(defxhle "xgameruntime.dll" "XblProfileGetUserProfileAsync"
  (if (< (xb-ctx-of xbox-live-context) 0)
      +e-invalidarg+
      (let ((hr (payload-async async 208)))
        (when (and (= hr 0) (/= *pl-block* 0))
          (mem-write 64 *pl-block* (xb-xuid xbox-user-id) :le)
          (put-literal (+ *pl-block* 8) "Xspe Player")
          (put-literal (+ *pl-block* 136) "xspe")
          (mem-write 32 (+ *pl-block* 200) 1000 :le))
        hr)))

(defxhle "xgameruntime.dll" "XblProfileGetUserProfileResult"
  (if (or (= async 0) (= profile 0)) +e-invalidarg+ (hle-async-fetch async 208 profile 0)))

(defxhle "xgameruntime.dll" "XblProfileGetGamertagAsync"
  (if (< (xb-ctx-of xbox-live-context) 0)
      +e-invalidarg+
      (let ((hr (payload-async async 5)))
        (when (and (= hr 0) (/= *pl-block* 0)) (put-literal *pl-block* "xspe"))
        hr)))

(defxhle "xgameruntime.dll" "XblProfileGetGamertagResult"
  (if (= async 0)
      +e-invalidarg+
      (let ((hr (hle-async-fetch async buffer-size buffer 0)))
        (when (and (= hr 0) (/= buffer-used 0)) (mem-write 64 buffer-used 5 :le))
        hr)))

;;; ---- presence -------------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XblPresenceSetPresenceAsync"
  (if (< (xb-ctx-of xbox-live-context) 0)
      +e-invalidarg+
      (progn (setq *xb-active* (if (= is-user-active 0) 0 1))
             (setq *xb-textlen* 0)
             (unless (= custom-status 0)
               (let ((n 0))
                 (declare (type u32 n))
                 (loop while (and (< n 127) (/= (mem-read 8 (+ custom-status n)) 0))
                       do (setf (aref *xb-text* n) (mem-read 8 (+ custom-status n))) (setq n (+ n 1)))
                 (setq *xb-textlen* n)))
             (empty-async async))))

(defxhle "xgameruntime.dll" "XblPresenceGetPresenceAsync"
  (if (< (xb-ctx-of xbox-live-context) 0)
      +e-invalidarg+
      (let ((hr (payload-async async 144)))
        (when (and (= hr 0) (/= *pl-block* 0))
          (mem-write 64 *pl-block* (xb-xuid xbox-user-id) :le)
          (mem-write 32 (+ *pl-block* 8) (if (= *xb-active* 1) 1 2) :le)
          (dotimes (i *xb-textlen*) (mem-write 8 (+ *pl-block* 12 i) (aref *xb-text* i))))
        hr)))

(defxhle "xgameruntime.dll" "XblPresenceGetPresenceResult"
  (if (or (= async 0) (= record 0)) +e-invalidarg+ (hle-async-fetch async 144 record 0)))

;;; ---- achievements ---------------------------------------------------------------------------------

(defun xb-find-ach (id)
  "the stored achievement whose id is the C string at ID -> its entry, -1 when none"
  (declare (type u64 id))
  (let ((n (cstr-len (wrap 32 id) 63)) (r -1))
    (declare (type u32 n) (type (signed-byte 32) r))
    (dotimes (e +xb-ach-max+)
      (when (and (< r 0) (= (aref *xb-alen* e) n) (> n 0))
        (let ((same 1))
          (declare (type u32 same))
          (dotimes (i n) (when (/= (aref *xb-aid* (+ (* e 64) i)) (mem-read 8 (+ id i))) (setq same 0)))
          (when (= same 1) (setq r e)))))
    r))

(defun xb-state (pct) (declare (type u32 pct)) (cond ((>= pct 100) 1) ((> pct 0) 3) (t 2)))

(defun xb-put-ach (dst id-ea pct)
  "the achievement record at DST: the id at ID-EA (a C string), its percent"
  (declare (type u64 dst id-ea) (type u32 pct))
  (guest-zero (wrap 32 dst) 200)
  (let ((n (xb-copy-text dst id-ea 63)))
    (declare (type u32 n))
    (put-literal (+ dst 64) "Achievement ")
    (xb-copy-text (+ dst 76) id-ea 63))
  (mem-write 32 (+ dst 192) (xb-state pct) :le)
  (mem-write 32 (+ dst 196) pct :le)
  nil)

(defxhle "xgameruntime.dll" "XblAchievementsUpdateAchievementAsync"
  (cond ((< (xb-ctx-of xbox-live-context) 0) +e-invalidarg+)
        ((or (= achievement-id 0) (= (mem-read 8 achievement-id) 0)) +e-invalidarg+)
        (t (let ((e (xb-find-ach achievement-id)) (pct (if (> percent-complete 100) 100 percent-complete)))
             (declare (type (signed-byte 32) e) (type u32 pct))
             (when (< e 0)
               (dotimes (i +xb-ach-max+) (when (and (< e 0) (= (aref *xb-alen* i) 0)) (setq e i)))
               (when (>= e 0)
                 (let ((n (cstr-len (wrap 32 achievement-id) 63)))
                   (dotimes (i n) (setf (aref *xb-aid* (+ (* e 64) i)) (mem-read 8 (+ achievement-id i))))
                   (setf (aref *xb-alen* e) n))))
             (if (< e 0)
                 +e-outofmemory+
                 (progn (setf (aref *xb-apct* e) pct) (empty-async async)))))))

(defxhle "xgameruntime.dll" "XblAchievementsGetAchievementAsync"
  (cond ((< (xb-ctx-of xbox-live-context) 0) +e-invalidarg+)
        ((or (= achievement-id 0) (= (mem-read 8 achievement-id) 0)) +e-invalidarg+)
        (t (let ((hr (payload-async async 200)) (e (xb-find-ach achievement-id)))
             (declare (type (signed-byte 32) e))
             (when (and (= hr 0) (/= *pl-block* 0))
               (xb-put-ach *pl-block* achievement-id (if (>= e 0) (aref *xb-apct* e) 0)))
             hr))))

(defxhle "xgameruntime.dll" "XblAchievementsGetAchievementResult"
  (if (or (= async 0) (= achievement 0)) +e-invalidarg+ (hle-async-fetch async 200 achievement 0)))

(defxhle "xgameruntime.dll" "XblAchievementsGetAchievementsForTitleIdAsync"
  (if (< (xb-ctx-of xbox-live-context) 0)
      +e-invalidarg+
      (let ((hr (hle-async async +hle-op-xbl-list+)))
        (when (= hr 0)
          (setf (aref *gs-a0* *xgr-begun*) unlocked-only (aref *gs-a1* *xgr-begun*) skip-items
                (aref *gs-a2* *xgr-begun*) max-items))
        hr)))

(defun xb-list-work (s)
  "the list's block: [reference count, count, records...] -> the operation's result handle"
  (declare (type u32 s))
  (let ((unlocked (aref *gs-a0* s)) (skip (aref *gs-a1* s)) (maxn (aref *gs-a2* s)) (n 0) (seen 0))
    (declare (type u64 unlocked skip maxn n seen))
    (dotimes (e +xb-ach-max+)
      (when (and (> (aref *xb-alen* e) 0) (or (= unlocked 0) (= (xb-state (aref *xb-apct* e)) 1)))
        (when (and (>= seen skip) (or (= maxn 0) (< n maxn))) (setq n (+ n 1)))
        (setq seen (+ seen 1))))
    (let ((b (heap-alloc (+ 16 (* 200 n)))))
      (if (= b 0)
          (async-complete s +e-outofmemory+ 0)
          (let ((k 0) (seen2 0))
            (declare (type u64 k seen2))
            (mem-write 64 b 1 :le) (mem-write 64 (+ b 8) n :le)
            (dotimes (e +xb-ach-max+)
              (when (and (> (aref *xb-alen* e) 0) (or (= unlocked 0) (= (xb-state (aref *xb-apct* e)) 1)))
                (when (and (>= seen2 skip) (< k n))
                  (let ((id (heap-alloc 64)))
                    (unless (= id 0)
                      (dotimes (i (aref *xb-alen* e)) (mem-write 8 (+ id i) (aref *xb-aid* (+ (* e 64) i))))
                      (xb-put-ach (+ b 16 (* 200 k)) id (aref *xb-apct* e))
                      (heap-free id)))
                  (setq k (+ k 1)))
                (setq seen2 (+ seen2 1))))
            (setf (aref *as-result* s) b)
            (async-complete s 0 8))))
    nil))

(defxhle "xgameruntime.dll" "XblAchievementsGetAchievementsForTitleIdResult"
  (if (= result 0)
      +e-invalidarg+
      (let ((st (hle-async-result async)))
        (when (= st 0) (mem-write 64 result *xgr-result* :le))
        st)))

(defun xb-list-p (h)
  "1 when H is a list's block (its reference count live)"
  (declare (type u64 h))
  (if (and (>= h +heap-base+) (< h +heap-end+) (/= (mem-read 64 h :le) 0)) 1 0))

(defxhle "xgameruntime.dll" "XblAchievementsResultGetAchievements"
  (if (or (= result-handle 0) (= achievements 0) (= achievements-count 0) (= (xb-list-p result-handle) 0))
      +e-invalidarg+
      (let ((n (mem-read 64 (+ result-handle 8) :le)))
        (mem-write 64 achievements (if (= n 0) 0 (+ result-handle 16)) :le)
        (mem-write 32 achievements-count n :le)
        0)))

(defxhle "xgameruntime.dll" "XblAchievementsResultDuplicateHandle"
  (if (or (= result-handle 0) (= duplicated-handle 0) (= (xb-list-p result-handle) 0))
      +e-invalidarg+
      (progn (mem-write 64 result-handle (+ (mem-read 64 result-handle :le) 1) :le)
             (mem-write 64 duplicated-handle result-handle :le)
             0)))

(defxhle "xgameruntime.dll" "XblAchievementsResultCloseHandle"
  (when (= (xb-list-p result-handle) 1)
    (let ((r (mem-read 64 result-handle :le)))
      (if (<= r 1) (heap-free result-handle) (mem-write 64 result-handle (- r 1) :le))))
  0)

;;; ---- one statistic ------------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XblUserStatisticsTrackStatisticsAsync"
  (let ((bad 0))
    (declare (type u32 bad))
    (if (or (= statistic-names 0) (= statistic-count 0))
        (setq bad 1)
        (dotimes (i statistic-count)
          (let ((p (mem-read 64 (+ statistic-names (* 8 i)) :le)))
            (when (or (= p 0) (= (mem-read 8 p) 0)) (setq bad 1)))))
    (if (or (= bad 1) (< (xb-ctx-of xbox-live-context) 0)) +e-invalidarg+ 0)))

(defxhle "xgameruntime.dll" "XblUserStatisticsGetSingleUserStatisticAsync"
  (cond ((< (xb-ctx-of xbox-live-context) 0) +e-invalidarg+)
        ((or (= statistic-name 0) (= (mem-read 8 statistic-name) 0)) +e-invalidarg+)
        (t (let ((hr (payload-async async 128)))
             (when (and (= hr 0) (/= *pl-block* 0))
               (xb-copy-text *pl-block* statistic-name 63)
               (let ((h +gfx-fnv-offset+) (n (cstr-len (wrap 32 statistic-name) 4096)))
                 (declare (type u64 h n))
                 (dotimes (i n) (setq h (wrap 64 (* (logxor h (mem-read 8 (+ statistic-name i))) +gfx-fnv-prime+))))
                 (let ((v (mod h 1000000)) (digits 1) (t0 0))
                   (declare (type u64 v digits t0))
                   (setq t0 v)
                   (loop while (>= t0 10) do (setq t0 (floor t0 10) digits (+ digits 1)))
                   (dotimes (i digits)
                     (mem-write 8 (+ *pl-block* 64 (- digits 1 i)) (+ 48 (mod v 10)))
                     (setq v (floor v 10)))
                   (mem-write 8 (+ *pl-block* 64 digits) 0))))
             hr))))

(defxhle "xgameruntime.dll" "XblUserStatisticsGetSingleUserStatisticResult"
  (if (or (= async 0) (= statistic 0)) +e-invalidarg+ (hle-async-fetch async 128 statistic 0)))

;;; ---- a multiplayer session -------------------------------------------------------------------------------

(defxhle "xgameruntime.dll" "XblMultiplayerCreateSessionHandle"
  (let ((slot -1))
    (declare (type (signed-byte 32) slot))
    (dotimes (i 8) (when (and (< slot 0) (= (aref *xb-sused* i) 0)) (setq slot i)))
    (cond ((or (= scid 0) (= session-template-name 0) (= session-name 0) (= handle 0)) +e-invalidarg+)
          ((< slot 0) +e-outofmemory+)
          (t (setf (aref *xb-sused* slot) 1 (aref *xb-svis* slot) 2 (aref *xb-sjoinr* slot) 0 (aref *xb-smem* slot) 0
                   (aref *xb-sclosed* slot) 0 (aref *xb-sjoined* slot) 0)
             (mem-write 64 handle (+ +xb-ses-base+ (* 16 slot)) :le)
             0))))

(defxhle "xgameruntime.dll" "XblMultiplayerSessionJoin"
  (let ((s (xb-ses-of handle)))
    (if (< s 0) +e-invalidarg+ (progn (setf (aref *xb-sjoined* s) 1 (aref *xb-smem* s) 1) 0))))

(defxhle "xgameruntime.dll" "XblMultiplayerSessionLeave"
  (let ((s (xb-ses-of handle)))
    (if (< s 0) +e-invalidarg+ (progn (setf (aref *xb-sjoined* s) 0 (aref *xb-smem* s) 0) 0))))

(defxhle "xgameruntime.dll" "XblMultiplayerSessionSetVisibility"
  (let ((s (xb-ses-of handle)))
    (if (< s 0) +e-invalidarg+ (progn (setf (aref *xb-svis* s) visibility) 0))))

(defxhle "xgameruntime.dll" "XblMultiplayerSessionSetJoinRestriction"
  (let ((s (xb-ses-of handle)))
    (if (< s 0) +e-invalidarg+ (progn (setf (aref *xb-sjoinr* s) join-restriction) 0))))

(defxhle "xgameruntime.dll" "XblMultiplayerSessionSetClosed"
  (let ((s (xb-ses-of handle)))
    (if (< s 0) +e-invalidarg+ (progn (setf (aref *xb-sclosed* s) (if (= closed 0) 0 1)) 0))))

(defxhle "xgameruntime.dll" "XblMultiplayerSessionSetMemberCount"
  (let ((s (xb-ses-of handle)))
    (if (< s 0) +e-invalidarg+ (progn (setf (aref *xb-smem* s) member-count) 0))))

(defxhle "xgameruntime.dll" "XblMultiplayerSessionGetState"
  (let ((s (xb-ses-of handle)))
    (if (or (< s 0) (= state 0))
        +e-invalidarg+
        (progn (guest-zero (wrap 32 state) 16)
               (mem-write 32 state (aref *xb-svis* s) :le) (mem-write 32 (+ state 4) (aref *xb-sjoinr* s) :le)
               (mem-write 32 (+ state 8) (aref *xb-smem* s) :le)
               (mem-write 8 (+ state 12) (aref *xb-sclosed* s)) (mem-write 8 (+ state 13) (aref *xb-sjoined* s))
               0))))

(defxhle "xgameruntime.dll" "XblMultiplayerSessionCloseHandle"
  (let ((s (xb-ses-of handle)))
    (when (>= s 0) (setf (aref *xb-sused* s) 0))
    0))
