;;;; trophy2.lisp - libSceNpTrophy2: the game's trophy set read from its package, kept and unlocked locally.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Trophies need no PSN: the set is the game's own file, its unlocks the
;;;; console's. A context (user, service label) is registered by reading
;;;; the set from /app0/sce_sys/trophy2/trophyNN.ucp (NN the label): a
;;;; container (big-endian: magic #xB228C60A, version 1, its size (u64) at
;;;; 8, the file count (u32) at #x10, the table's offset (u32) at #x14; at
;;;; table + #x20 an entry of #x40 bytes a file: its name[32], its offset
;;;; (u64) at #x20 and length (u64) at #x28). Of its files, tropconf.json
;;;; gives the trophies (id, grade "P" "G" "S" "B", groupId, hidden,
;;;; hasReward, platinumTrophyId, unlockCondition {progressive,
;;;; targetValue}) and the default language; tropmeta_<that>.json the
;;;; title (metadata.titleMetadata.name), the trophies' name, detail and
;;;; reward, and the groups' names. Without the file, or with a set it
;;;; can't read, the registration is TITLE_CONF_NOT_INSTALLED. The base
;;;; game is group -1, its name the title.
;;;;
;;;; A trophy is unlocked by the UDS event _UnlockTrophy (npuds.lisp):
;;;; once, with its time; never the platinum itself, which comes when the
;;;; last trophy that leads to it is unlocked. The unlocks last while the
;;;; machine runs (not saved). A group's or the game's progress is the
;;;; points earned of those there are: gold 6, silver 2, bronze 1, the
;;;; platinum none. No unlock callback is ever called (the set's own
;;;; callbacks are the system's); icons are not given (ICON_FILE_NOT_FOUND,
;;;; the size 0); the trophy list has nothing to show.
;;;;
;;;; As [KYTYPS5] src/libs/libTrophy.cpp and src/common/trophies.cpp (the
;;;; container, the files, the structures, the codes, the progress) and
;;;; [ANYPS5] core/libs/prx/libSceNpTrophy2 (the reward icon, the trophy
;;;; list, the unlock callbacks). Layouts:
;;;;
;;;;   GameDetails  {numGroups, numTrophies, numPlatinum, numGold, numSilver, numBronze, title[128]}: 152
;;;;   GameData     {unlockedTrophies, -Platinum, -Gold, -Silver, -Bronze, progressPercentage}: 24
;;;;   GroupDetails {groupId, numTrophies, numPlatinum..numBronze, title[128]}: 152
;;;;   GroupData    {groupId, unlockedTrophies, ..Bronze, progressPercentage, reserved[4]}: 32
;;;;   Details      {trophyId, grade, groupId, hidden (bool) 12, hasReward 13, target {type, value u64
;;;;                 at 8} at 16, name[128] 32, description[1024] 160, reward[128] 1184}: 1312
;;;;   Data         {trophyId, unlocked (bool) 4, progress {type, value} at 8, timestamp (u64) 24}: 32

(in-package :os.orbis)

(defconstant +trophy2-error-invalid-argument+ #x80553904)
(defconstant +trophy2-error-invalid-context+ #x80553909)
(defconstant +trophy2-error-invalid-trophy-id+ #x8055390A)
(defconstant +trophy2-error-invalid-group-id+ #x8055390B)
(defconstant +trophy2-error-context-already-exists+ #x80553910)
(defconstant +trophy2-error-icon-file-not-found+ #x80553911)
(defconstant +trophy2-error-context-exceeds-max+ #x8055391B)
(defconstant +trophy2-error-title-conf-not-installed+ #x8055391E)
(defconstant +trophy2-error-not-registered+ #x80553920)
(defconstant +trophy2-error-already-registered+ #x80553921)

(defconstant +tp-max+ 256)               ; trophies a set may have here
(defconstant +tg-max+ 64)                ; groups
(defconstant +tc-max+ 8)                 ; contexts
(defconstant +tp-base-group+ #xFFFFFFFF) ; -1

;;; the set: one label's, read at its first registration
(declaim (type (simple-array u64 (256)) *tp-id* *tp-grade* *tp-group* *tp-flags* *tp-plat* *tp-target*
                                        *tp-name* *tp-detail* *tp-reward* *tp-unlocked* *tp-time*)
         (type (simple-array u64 (64)) *tg-id* *tg-name*)
         (type (simple-array u64 (8)) *tc-id* *tc-user* *tc-label* *tc-reg*))
(defparameter *tp-id* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *tp-grade* (make-array 256 :element-type 'u64 :initial-element 0))     ; 1 P .. 4 B
(defparameter *tp-group* (make-array 256 :element-type 'u64 :initial-element 0))     ; -1 as a u32
(defparameter *tp-flags* (make-array 256 :element-type 'u64 :initial-element 0))     ; 1 hidden, 2 reward, 4 progressive
(defparameter *tp-plat* (make-array 256 :element-type 'u64 :initial-element 0))      ; platinum id + 1, 0 none
(defparameter *tp-target* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *tp-name* (make-array 256 :element-type 'u64 :initial-element 0))      ; string Values, 0 none
(defparameter *tp-detail* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *tp-reward* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *tp-unlocked* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *tp-time* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *tg-id* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *tg-name* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *tc-id* (make-array 8 :element-type 'u64 :initial-element 0))          ; 0 free
(defparameter *tc-user* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *tc-label* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *tc-reg* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *tp-count* 0)
(defparameter *tg-count* 0)
(defparameter *tp-label* #xFFFFFFFF)     ; the label of the set read, none yet
(defparameter *tp-title* 0)              ; its title's Value
(defparameter *tc-next* 1)
(declaim (type u64 *tp-count* *tg-count* *tp-label* *tp-title* *tc-next*))

;;; ---- reading the set ------------------------------------------------------------------------------

(defmacro tp-key (v s)
  "the Value of key S (a literal) in object Value V, or 0 (V not an object, the key not there)"
  (let ((k (gensym "K")) (o (gensym "O")) (f (gensym "F")))
    `(let ((,o ,v))
       (if (or (= ,o 0) (/= (jv-type ,o) 7))
           0
           (let* ((top *stage-top*) (,k (stage-alloc ,(max 1 (length s))))
                  (,f (progn (put-literal ,k ,s) (jo-find (mem-read 64 (jv-payload ,o) :le) ,k ,(length s)))))
             (setq *stage-top* top)
             (if (= (logand ,f 1) 0) 0 (jo-value (mem-read 64 (jv-payload ,o) :le) (ash ,f -1))))))))

(defun tp-int (v)
  "the number Value V holds, or the decimal digits of a string Value; #xFFFFFFFF for neither"
  (declare (type u64 v))
  (cond ((= v 0) #xFFFFFFFF)
        ((or (= (jv-type v) 2) (= (jv-type v) 3)) (wrap 32 (jv-payload v)))
        ((= (jv-type v) 5)
         (let* ((tx (jv-text v)) (p (jtext-bytes tx)) (n (jtext-len tx)) (r 0) (bad (if (= n 0) 1 0)))
           (declare (type u64 r bad))
           (dotimes (i n)
             (let ((c (mem-read 8 (+ p i))))
               (if (and (>= c 48) (<= c 57)) (setq r (+ (* r 10) (- c 48))) (setq bad 1))))
           (if (or (= bad 1) (> r #x7FFFFFFF)) #xFFFFFFFF r)))
        (t #xFFFFFFFF)))

(defun tp-true (v)
  "1 when V is the Value true"
  (declare (type u64 v))
  (if (and (/= v 0) (= (jv-type v) 1) (/= (jv-payload v) 0)) 1 0))

(defun tp-string (v)
  "V when it is a string Value, else 0"
  (declare (type u64 v))
  (if (and (/= v 0) (= (jv-type v) 5)) v 0))

(defun tp-put-text (dst max v)
  "the text of string Value V (none when 0) at DST, cut to MAX - 1 bytes, its NUL after"
  (declare (type u64 dst max v))
  (let ((n (if (= v 0) 0 (min (- max 1) (jtext-len (jv-text v))))))
    (when (> n 0) (guest-move (wrap 32 dst) (wrap 32 (jtext-bytes (jv-text v))) n))
    (mem-write 8 (+ dst n) 0)
    nil))

(defun tp-file (fd table count name nlen)
  "the file of the container open as FD whose name is the NLEN bytes at NAME, read into the heap and
   parsed -> its Value, or 0"
  (declare (type u64 fd table count name nlen))
  (let ((r 0) (top *stage-top*) (e (stage-alloc #x40)))
    (declare (type u64 r))
    (dotimes (i (min count 4096))
      (when (= r 0)
        (file-read fd e #x40 (+ table #x20 (* i #x40)))
        (when (and (= (mem-read 8 (+ e nlen)) 0) (= (cstr-len (wrap 32 name) nlen) nlen)
                   (let ((same 1)) (declare (type u64 same))
                     (dotimes (k nlen) (when (/= (mem-read 8 (+ e k)) (mem-read 8 (+ name k))) (setq same 0)))
                     (= same 1)))
          (let* ((off (mem-read 64 (+ e #x20))) (len (mem-read 64 (+ e #x28)))
                 (buf (if (> len #x1000000) 0 (heap-alloc (+ len 1) 16))))
            (declare (type u64 off len buf))
            (setq r 1)
            (when (/= buf 0)
              (let ((v (jv-new 0)))
                (if (and (= (file-read fd buf len off) len) (= (json-parse v buf len) 0))
                    (setq r v)
                    (progn (jv-release v) (heap-free v))))
              (heap-free buf))))))
    (setq *stage-top* top)
    (if (= r 1) 0 r)))

(defun tg-slot (g)
  "the slot of group G, added when new -> it, or +tg-max+ when full"
  (declare (type u64 g))
  (let ((r +tg-max+))
    (declare (type u64 r))
    (dotimes (i *tg-count*) (when (= (aref *tg-id* i) g) (setq r i)))
    (when (and (= r +tg-max+) (< *tg-count* +tg-max+))
      (setq r *tg-count*)
      (setf (aref *tg-id* r) g (aref *tg-name* r) 0)
      (setq *tg-count* (+ *tg-count* 1)))
    r))

(defun tp-index (id)
  "the slot of trophy ID, or +tp-max+"
  (declare (type u64 id))
  (let ((r +tp-max+))
    (declare (type u64 r))
    (dotimes (i *tp-count*) (when (= (aref *tp-id* i) (wrap 32 id)) (setq r i)))
    r))

(defun tp-swap (a b)
  (declare (type u64 a b))
  (macrolet ((sw (arr) `(let ((x (aref ,arr a))) (setf (aref ,arr a) (aref ,arr b) (aref ,arr b) x))))
    (sw *tp-id*) (sw *tp-grade*) (sw *tp-group*) (sw *tp-flags*) (sw *tp-plat*) (sw *tp-target*)
    (sw *tp-name*) (sw *tp-detail*) (sw *tp-reward*) (sw *tp-unlocked*) (sw *tp-time*))
  nil)

(defun tp-conf (conf)
  "the trophies of tropconf.json's Value CONF into the tables -> 1, 0 when it is not a set"
  (declare (type u64 conf))
  (let* ((list (tp-key conf "trophies")) (ok (if (and (/= list 0) (= (jv-type list) 6)) 1 0))
         (s (if (= ok 1) (mem-read 64 (jv-payload list) :le) 0)) (n (if (= ok 1) (jc-count s) 0)))
    (declare (type u64 ok s n))
    (setq *tp-count* 0 *tg-count* 0)
    (tg-slot +tp-base-group+)
    (when (> n +tp-max+) (setq ok 0))
    (dotimes (i n)
      (when (= ok 1)
        (let* ((d (ja-value s i)) (id (tp-int (tp-key d "id"))) (gr (tp-string (tp-key d "grade")))
               (gv (tp-key d "groupId")) (g (if (= gv 0) +tp-base-group+ (tp-int gv)))
               (pv (tp-key d "platinumTrophyId")) (cond0 (tp-key d "unlockCondition"))
               (grade (if (or (= gr 0) (/= (jtext-len (jv-text gr)) 1))
                          0
                          (case (mem-read 8 (jtext-bytes (jv-text gr))) (80 1) (71 2) (83 3) (66 4) (t 0)))))
          (declare (type u64 id gv g pv grade))
          (if (or (= id #xFFFFFFFF) (= grade 0) (and (/= gv 0) (= g #xFFFFFFFF)) (/= (tp-index id) +tp-max+)
                  (= (tg-slot g) +tg-max+))
              (setq ok 0)
              (let ((k *tp-count*) (pid (if (= pv 0) #xFFFFFFFF (tp-int pv))))
                (declare (type u64 k pid))
                (setf (aref *tp-id* k) id (aref *tp-grade* k) grade (aref *tp-group* k) g
                      (aref *tp-flags* k) (logior (tp-true (tp-key d "hidden")) (* 2 (tp-true (tp-key d "hasReward")))
                                                  (* 4 (tp-true (tp-key cond0 "progressive"))))
                      (aref *tp-plat* k) (if (= pid #xFFFFFFFF) 0 (+ pid 1))
                      (aref *tp-target* k) (let ((tv (tp-key cond0 "targetValue")))
                                             (if (= tv 0) 0 (let ((x (tp-int tv))) (if (= x #xFFFFFFFF) 0 x))))
                      (aref *tp-name* k) 0 (aref *tp-detail* k) 0 (aref *tp-reward* k) 0
                      (aref *tp-unlocked* k) 0 (aref *tp-time* k) 0)
                (setq *tp-count* (+ k 1)))))))
    ;; by id, as the library lists them
    (dotimes (i *tp-count*)
      (dotimes (j (- *tp-count* i 1))
        (when (> (aref *tp-id* j) (aref *tp-id* (+ j 1))) (tp-swap j (+ j 1)))))
    ok))

(defun tp-meta (meta)
  "the texts of tropmeta's Value META: the title, the trophies' and the groups' -> 1, 0 when it has none"
  (declare (type u64 meta))
  (let* ((md (tp-key meta "metadata")) (title (tp-string (tp-key (tp-key md "titleMetadata") "name")))
         (tl (tp-key md "trophyMetadata")) (gl (tp-key md "groupMetadata")))
    (declare (type u64 md title tl gl))
    (if (or (= title 0) (= tl 0) (/= (jv-type tl) 6))
        0
        (let ((s (mem-read 64 (jv-payload tl) :le)))
          (setq *tp-title* title)
          (dotimes (i (jc-count s))
            (let* ((x (ja-value s i)) (k (tp-index (tp-int (tp-key x "id")))))
              (when (< k +tp-max+)
                (setf (aref *tp-name* k) (tp-string (tp-key x "name"))
                      (aref *tp-detail* k) (tp-string (tp-key x "detail"))
                      (aref *tp-reward* k) (tp-string (tp-key x "reward"))))))
          (when (and (/= gl 0) (= (jv-type gl) 6))
            (let ((g (mem-read 64 (jv-payload gl) :le)))
              (dotimes (i (jc-count g))
                (let* ((x (ja-value g i)) (id (tp-int (tp-key x "id"))))
                  (dotimes (j *tg-count*)
                    (when (and (/= id #xFFFFFFFF) (= (aref *tg-id* j) id))
                      (setf (aref *tg-name* j) (tp-string (tp-key x "name")))))))))
          1))))

(defun tp-load (label)
  "the set of service LABEL read (once; another label replaces it) -> 1, or 0 when it is not there"
  (declare (type u64 label))
  (if (= *tp-label* label)
      1
      (let* ((top *stage-top*) (path (stage-alloc 64)) (hdr (stage-alloc #x40)) (name (stage-alloc 64))
             (n (put-literal path "/app0/sce_sys/trophy2/trophy")))
        (mem-write 8 (+ path n) (+ 48 (mod (floor label 10) 10)))
        (mem-write 8 (+ path n 1) (+ 48 (mod label 10)))
        (mem-write 8 (+ path n 2 (put-literal (+ path n 2) ".ucp")) 0)
        (let ((fd (file-open path 0)) (r 0))
          (declare (type u64 r))
          (when (>= fd 0)
            (when (and (= (file-read fd hdr #x40 0) #x40) (= (mem-read 32 hdr) #xB228C60A) (= (mem-read 32 (+ hdr 4)) 1))
              (let* ((count (mem-read 32 (+ hdr #x10))) (table (mem-read 32 (+ hdr #x14)))
                     (conf (tp-file fd table count name (put-literal name "tropconf.json"))))
                (declare (type u64 count table conf))
                (when (and (/= conf 0) (= (tp-conf conf) 1))
                  ;; tropmeta_<defaultLanguage>.json
                  (let* ((lang (tp-string (tp-key conf "defaultLanguage")))
                         (ll (if (= lang 0) 0 (min 16 (jtext-len (jv-text lang)))))
                         (k (put-literal name "tropmeta_")))
                    (when (> ll 0) (guest-move (wrap 32 (+ name k)) (wrap 32 (jtext-bytes (jv-text lang))) ll))
                    (let* ((nl (+ k ll (put-literal (+ name k ll) ".json")))
                           (meta (progn (mem-write 8 (+ name nl) 0) (tp-file fd table count name nl))))
                      (declare (type u64 nl meta))
                      (when (and (/= meta 0) (= (tp-meta meta) 1))
                        (setq *tp-label* label r 1)
                        (say 1 "trophy2: the set of label " (udec label) ": " (udec *tp-count*) " trophies, "
                             (udec *tg-count*) " groups")))))))
            (fd-close fd))
          (when (= r 0) (say 1 "trophy2: no trophy set for label " (udec label) " in /app0/sce_sys/trophy2"))
          (setq *stage-top* top)
          r))))

;;; ---- counts ---------------------------------------------------------------------------------------

(defun tp-counts (group details data)
  "the counts of GROUP's trophies (#x100000000: all) into DETAILS + 4 (numTrophies..numBronze) and
   DATA (unlocked..Bronze, then the percentage), each when given"
  (declare (type u64 group details data))
  (let ((tot 0) (got 0) (pts 0) (gpts 0))
    (declare (type u64 tot got pts gpts))
    (dotimes (i *tp-count*)
      (when (or (= group #x100000000) (= (aref *tp-group* i) group))
        (let ((gr (aref *tp-grade* i)) (w (case (aref *tp-grade* i) (2 6) (3 2) (4 1) (t 0))))
          (setq tot (+ tot 1) pts (+ pts w))
          (when (/= details 0)
            (mem-write 32 (+ details 4 (* 4 gr)) (+ 1 (mem-read 32 (+ details 4 (* 4 gr)) :le)) :le))
          (when (= (aref *tp-unlocked* i) 1)
            (setq got (+ got 1) gpts (+ gpts w))
            (when (/= data 0)
              (mem-write 32 (+ data (* 4 gr)) (+ 1 (mem-read 32 (+ data (* 4 gr)) :le)) :le))))))
    (when (/= details 0) (mem-write 32 (+ details 4) tot :le))
    (when (/= data 0)
      (mem-write 32 data got :le)
      (mem-write 32 (+ data 20) (if (= pts 0) 0 (floor (* gpts 100) pts)) :le))
    nil))

;;; ---- contexts -------------------------------------------------------------------------------------

(defun tc-of (ctx)
  "context CTX's slot, or +tc-max+"
  (declare (type u64 ctx))
  (let ((r +tc-max+))
    (declare (type u64 r))
    (dotimes (i +tc-max+) (when (and (/= (wrap 32 ctx) 0) (= (aref *tc-id* i) (wrap 32 ctx))) (setq r i)))
    r))

(defun tc-check (ctx)
  "0 when CTX is a context with its set registered, else the error"
  (declare (type u64 ctx))
  (let ((c (tc-of ctx)))
    (cond ((= c +tc-max+) +trophy2-error-invalid-context+)
          ((= (aref *tc-reg* c) 0) +trophy2-error-not-registered+)
          (t 0))))

;; (*handle): one handle does
(defhle "libSceNpTrophy2" "sceNpTrophy2CreateHandle" :ret :i32 :args ((out :addr))
  (if (= out 0) +trophy2-error-invalid-argument+ (progn (mem-write 32 out 1 :le) 0)))
(defhle "libSceNpTrophy2" "sceNpTrophy2DestroyHandle" :ret :i32 :args ((h :i32)) 0)

;; (*context user serviceLabel options): one context a (user, label), 8 at most
(defhle "libSceNpTrophy2" "sceNpTrophy2CreateContext" :ret :i32 :args ((out :addr) (user :i32) (label :u32) (options :u64))
  (let ((free +tc-max+) (dup 0))
    (declare (type u64 free dup))
    (dotimes (i +tc-max+)
      (if (= (aref *tc-id* i) 0)
          (when (= free +tc-max+) (setq free i))
          (when (and (= (aref *tc-user* i) (wrap 32 user)) (= (aref *tc-label* i) (wrap 32 label))) (setq dup 1))))
    (cond ((or (= out 0) (/= options 0) (logbitp 31 user)) +trophy2-error-invalid-argument+)
          ((= dup 1) +trophy2-error-context-already-exists+)
          ((= free +tc-max+) +trophy2-error-context-exceeds-max+)
          (t (setf (aref *tc-id* free) *tc-next* (aref *tc-user* free) (wrap 32 user)
                   (aref *tc-label* free) (wrap 32 label) (aref *tc-reg* free) 0)
             (mem-write 32 out *tc-next* :le)
             (setq *tc-next* (+ (wrap 31 *tc-next*) 1))
             0))))
(defhle "libSceNpTrophy2" "sceNpTrophy2DestroyContext" :ret :i32 :args ((ctx :i32))
  (let ((c (tc-of ctx)))
    (if (= c +tc-max+) +trophy2-error-invalid-context+ (progn (setf (aref *tc-id* c) 0) 0))))
;; (context handle options): the set read
(defhle "libSceNpTrophy2" "sceNpTrophy2RegisterContext" :ret :i32 :args ((ctx :i32) (h :i32) (options :u64))
  (let ((c (tc-of ctx)))
    (cond ((= c +tc-max+) +trophy2-error-invalid-context+)
          ((/= options 0) +trophy2-error-invalid-argument+)
          ((= (aref *tc-reg* c) 1) +trophy2-error-already-registered+)
          ((= (tp-load (aref *tc-label* c)) 0) +trophy2-error-title-conf-not-installed+)
          (t (setf (aref *tc-reg* c) 1) 0))))

;; (callback userdata), (): registered, never called
(defhle "libSceNpTrophy2" "sceNpTrophy2RegisterUnlockCallback" :ret :i32 :args ((cb :addr) (arg :addr)) 0)
(defhle "libSceNpTrophy2" "sceNpTrophy2UnregisterUnlockCallback" :ret :i32 :args () 0)
;; (context): the system's list of trophies is not drawn
(defhle "libSceNpTrophy2" "sceNpTrophy2ShowTrophyList" :ret :i32 :args ((ctx :i32)) 0)

;; (context handle *details *data)
(defhle "libSceNpTrophy2" "sceNpTrophy2GetGameInfo" :ret :i32 :args ((ctx :i32) (h :i32) (details :addr) (data :addr))
  (let ((e (tc-check ctx)))
    (cond ((and (= details 0) (= data 0)) +trophy2-error-invalid-argument+)
          ((/= e 0) e)
          (t (when (/= details 0)
               (guest-zero (wrap 32 details) 152)
               (mem-write 32 details *tg-count* :le)
               (tp-put-text (+ details 24) 128 *tp-title*))
             (when (/= data 0) (guest-zero (wrap 32 data) 24))
             (tp-counts #x100000000 (if (= details 0) 0 details) data)
             0))))
;; group slot G's details and data (each 0: not wanted)
(defun tg-fill (g details data)
  (declare (type u64 g details data))
  (let ((group (aref *tg-id* g)))
    (when (/= details 0)
      (guest-zero (wrap 32 details) 152)
      (mem-write 32 details group :le)
      (tp-put-text (+ details 24) 128 (if (= (aref *tg-name* g) 0) *tp-title* (aref *tg-name* g))))
    (when (/= data 0)
      (guest-zero (wrap 32 data) 32)
      (mem-write 32 data group :le))
    (tp-counts group details (if (= data 0) 0 (+ data 4))))
  nil)
;; (context handle groupId *details *data)
(defhle "libSceNpTrophy2" "sceNpTrophy2GetGroupInfo" :ret :i32 :args ((ctx :i32) (h :i32) (group :i32) (details :addr) (data :addr))
  (let ((e (tc-check ctx)) (g +tg-max+))
    (declare (type u64 g))
    (dotimes (i *tg-count*) (when (= (aref *tg-id* i) (wrap 32 group)) (setq g i)))
    (cond ((and (= details 0) (= data 0)) +trophy2-error-invalid-argument+)
          ((/= e 0) e)
          ((= g +tg-max+) +trophy2-error-invalid-group-id+)
          (t (tg-fill g details data) 0))))
;; trophy K's details and data (each 0: not wanted)
(defun tp-fill (k details data)
  (declare (type u64 k details data))
  (let ((prog (and (logbitp 2 (aref *tp-flags* k)) (/= (aref *tp-target* k) 0))))
    (when (/= details 0)
      (guest-zero (wrap 32 details) 1312)
      (mem-write 32 details (aref *tp-id* k) :le)
      (mem-write 32 (+ details 4) (aref *tp-grade* k) :le)
      (mem-write 32 (+ details 8) (aref *tp-group* k) :le)
      (mem-write 8 (+ details 12) (logand (aref *tp-flags* k) 1))
      (mem-write 8 (+ details 13) (logand (ash (aref *tp-flags* k) -1) 1))
      (when prog (mem-write 32 (+ details 16) 1 :le) (mem-write 64 (+ details 24) (aref *tp-target* k) :le))
      (tp-put-text (+ details 32) 128 (aref *tp-name* k))
      (tp-put-text (+ details 160) 1024 (aref *tp-detail* k))
      (tp-put-text (+ details 1184) 128 (aref *tp-reward* k)))
    (when (/= data 0)
      (guest-zero (wrap 32 data) 32)
      (mem-write 32 data (aref *tp-id* k) :le)
      (mem-write 8 (+ data 4) (aref *tp-unlocked* k))
      (when prog
        (mem-write 32 (+ data 8) 1 :le)
        (mem-write 64 (+ data 16) (if (= (aref *tp-unlocked* k) 1) (aref *tp-target* k) 0) :le))
      (mem-write 64 (+ data 24) (aref *tp-time* k) :le)))
  nil)
;; (context handle trophyId *details *data)
(defhle "libSceNpTrophy2" "sceNpTrophy2GetTrophyInfo" :ret :i32 :args ((ctx :i32) (h :i32) (id :i32) (details :addr) (data :addr))
  (let ((e (tc-check ctx)) (k (tp-index id)))
    (cond ((and (= details 0) (= data 0)) +trophy2-error-invalid-argument+)
          ((/= e 0) e)
          ((or (logbitp 31 id) (= k +tp-max+)) +trophy2-error-invalid-trophy-id+)
          (t (tp-fill k details data) 0))))

;; (context handle offset limit *detailsArray *dataArray *count): from the OFFSETth group (the base group
;; first, then the set's in its order) or trophy (by id), at most LIMIT, as [KYTYPS5] src/libs/libTrophy.cpp
;; (NpTrophy2GetGroupInfoArray, NpTrophy2GetTrophyInfoArray)
(defun tp-array (ctx offset limit details data out count kind)
  "KIND 0 groups (COUNT of them), 1 trophies: from OFFSET, at most LIMIT, filled -> 0 or the error"
  (declare (type u64 ctx offset limit details data out count kind))
  (let ((e (tc-check ctx)) (n 0))
    (declare (type u64 n))
    (cond ((or (= out 0) (and (= details 0) (= data 0))) +trophy2-error-invalid-argument+)
          ((/= e 0) e)
          (t (let ((i (wrap 32 offset)) (dsize (if (= kind 0) 152 1312)))
               (declare (type u64 i dsize))
               (loop while (and (< i count) (< n (wrap 32 limit)))
                     do (let ((dp (if (= details 0) 0 (+ details (* n dsize)))) (ap (if (= data 0) 0 (+ data (* n 32)))))
                          (if (= kind 0) (tg-fill i dp ap) (tp-fill i dp ap)))
                        (setq i (+ i 1) n (+ n 1))))
             (mem-write 32 out n :le)
             0))))
(defhle "libSceNpTrophy2" "sceNpTrophy2GetGroupInfoArray" :ret :i32 :args ((ctx :i32) (h :i32) (offset :u32) (limit :u32) (details :addr) (data :addr) (out :addr))
  (tp-array ctx offset limit details data out *tg-count* 0))
(defhle "libSceNpTrophy2" "sceNpTrophy2GetTrophyInfoArray" :ret :i32 :args ((ctx :i32) (h :i32) (offset :u32) (limit :u32) (details :addr) (data :addr) (out :addr))
  (tp-array ctx offset limit details data out *tp-count* 1))
;; (handle): no operation of a handle ever waits
(defhle "libSceNpTrophy2" "sceNpTrophy2AbortHandle" :ret :i32 :args ((h :i32)) 0)

;;; icons: (context handle *buffer *size), (context handle id *buffer *size): none is given
(defhle "libSceNpTrophy2" "sceNpTrophy2GetGameIcon" :ret :i32 :args ((ctx :i32) (h :i32) (buf :addr) (size :addr))
  (when (/= size 0) (mem-write 64 size 0 :le))
  +trophy2-error-icon-file-not-found+)
(defhle "libSceNpTrophy2" "sceNpTrophy2GetGroupIcon" :ret :i32 :args ((ctx :i32) (h :i32) (group :i32) (buf :addr) (size :addr))
  (when (/= size 0) (mem-write 64 size 0 :le))
  +trophy2-error-icon-file-not-found+)
(defhle "libSceNpTrophy2" "sceNpTrophy2GetTrophyIcon" :ret :i32 :args ((ctx :i32) (h :i32) (id :i32) (buf :addr) (size :addr))
  (when (/= size 0) (mem-write 64 size 0 :le))
  +trophy2-error-icon-file-not-found+)
(defhle "libSceNpTrophy2" "sceNpTrophy2GetRewardIcon" :ret :i32 :args ((ctx :i32) (h :i32) (id :i32) (buf :addr) (size :addr))
  (when (/= size 0) (mem-write 64 size 0 :le))
  +trophy2-error-icon-file-not-found+)

;;; ---- unlocking (the UDS event _UnlockTrophy) -------------------------------------------------------

(defun trophy-unlock (label id)
  "trophy ID of LABEL's set unlocked now, with the platinum it completes -> 1 when it was locked"
  (declare (type u64 label id))
  (let ((k (if (= (tp-load label) 1) (tp-index id) +tp-max+)) (r 0))
    (declare (type u64 k r))
    (when (and (< k +tp-max+) (/= (aref *tp-grade* k) 1) (= (aref *tp-unlocked* k) 0))
      (let ((now (+ (guest-usec) +tick-unix-epoch+)) (p (aref *tp-plat* k)))
        (setf (aref *tp-unlocked* k) 1 (aref *tp-time* k) now)
        (setq r 1)
        (say 1 "trophy2: trophy " (udec id) " unlocked")
        (when (/= p 0)
          (let ((pk (tp-index (- p 1))) (all 1))
            (declare (type u64 pk all))
            (dotimes (i *tp-count*) (when (and (= (aref *tp-plat* i) p) (= (aref *tp-unlocked* i) 0)) (setq all 0)))
            (when (and (< pk +tp-max+) (= all 1) (= (aref *tp-unlocked* pk) 0))
              (setf (aref *tp-unlocked* pk) 1 (aref *tp-time* pk) now)
              (say 1 "trophy2: the platinum, trophy " (udec (- p 1)) ", unlocked"))))))
    r))
