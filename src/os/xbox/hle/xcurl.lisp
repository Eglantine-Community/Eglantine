;;;; xcurl.lisp - XCurl.dll, Blackwall's curl shim offline: easy and multi handles, slists and mock responses.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (src/shims/xcurl_shim.cpp and include/blackwall/net/xcurl_abi.h, commit 04b83c3):
;;;; - An easy handle holds the URL, the method ("GET"), the user agent, the POST data, the write callback and its
;;;;   data, the timeout (30), and after a transfer the response code, the byte count and the content type.
;;;;   CUSTOMREQUEST sets the method; POST sets "POST" when the value is not zero; POSTFIELDS copies the C string.
;;;;   POSTFIELDSIZE, HTTPHEADER, FOLLOWLOCATION and SSL_VERIFYPEER are taken and not kept; other options are OK.
;;;; - curl_easy_perform: an empty URL is CURLE_URL_MALFORMAT (3). The first mock whose prefix the URL starts with
;;;;   gives the code, the content type and the body. Otherwise there is no network: 503, "application/json" and
;;;;   {"status":"offline","emulator":"Blackwall-XCurl"}. The write callback runs once with (body, 1, length, data);
;;;;   a count other than the length is CURLE_WRITE_ERROR (23).
;;;; - getinfo: RESPONSE_CODE writes a long (32 bits), SIZE_DOWNLOAD_T an int64, CONTENT_TYPE a char* that is never
;;;;   null; another info is CURLE_BAD_FUNCTION_ARGUMENT (43).
;;;; - duphandle copies every field; reset gives back the defaults and keeps the handle; cleanup detaches the handle
;;;;   from every multi handle. strerror gives the shim's texts for OK, 1, 3, 7, 23, 28 and 43, else "Unknown error".
;;;; - A multi handle keeps its attached handles in the order they were added, and the pending ones. Perform runs
;;;;   the handles pending when it is called, then queues a DONE message (handle, result) for each one still
;;;;   attached. info_read hands the messages out in order, in the same CURLMsg block; running_handles is 0.
;;;;   An unknown multi handle is CURLM_BAD_HANDLE (1), an unknown easy handle CURLM_BAD_EASY_HANDLE (2), and
;;;;   an add of an attached handle CURLM_ADDED_ALREADY (7).
;;;; - poll and wait take no socket and do not wait: numfds 0 and CURLM_OK (an unknown multi is CURLM_BAD_HANDLE).
;;;; - An slist node is {data, next}; append copies the string; free_all frees the nodes and their strings.
;;;; - Mock rules are kept in the order they were registered; the first whose prefix matches answers, and
;;;;   clear_mocks drops them all. The version is "Blackwall-XCurl/8.0.0-HLE".
;;;;
;;;; Ours: at most 32 easy handles, 8 multi handles with 16 attached handles and 32 DONE messages each, and 16
;;;; mock rules. Handles are addresses in the hobj range: easy handles from +hobj-base+ + 20000h (16 bytes each),
;;;; multi handles from +hobj-base+ + 20400h. A full table, a full heap, or a string of 64 KiB or more is said
;;;; (say) and fails with the error the curl API gives for it: CURLE_OUT_OF_MEMORY (27) and CURLM_OUT_OF_MEMORY (3)
;;;; *(unverified: curl's own numbers, from memory)*. A multi perform that a callback starts again on the same multi
;;;; handle is refused and said. The user agent is kept, though nothing reads it offline. The shim's host socket
;;;; path is not used.

(in-package :os.xbox)

(defconstant +xcurl-easy-max+ 32)
(defconstant +xcurl-multi-max+ 8)
(defconstant +xcurl-attach-max+ 16)
(defconstant +xcurl-done-max+ 32)
(defconstant +xcurl-mock-max+ 16)
(defconstant +xcurl-easy-base+ (+ +hobj-base+ #x20000))
(defconstant +xcurl-multi-base+ (+ +hobj-base+ #x20400))
(defconstant +xcurl-str-max+ #x10000)
(defconstant +xcurl-lit-size+ 128)

;; an easy handle's fields, 16 per slot; a text is its address (0: empty) and the length at the next field
(defconstant +xce-used+ 0)
(defconstant +xce-url+ 1)
(defconstant +xce-meth+ 3)
(defconstant +xce-ua+ 5)
(defconstant +xce-post+ 7)
(defconstant +xce-wcb+ 9)
(defconstant +xce-wdata+ 10)
(defconstant +xce-timeout+ 11)
(defconstant +xce-code+ 12)
(defconstant +xce-down+ 13)
(defconstant +xce-ct+ 14)

;; a multi handle's fields, 128 per slot
(defconstant +xcm-used+ 0)
(defconstant +xcm-nat+ 1)
(defconstant +xcm-npend+ 2)
(defconstant +xcm-ndone+ 3)
(defconstant +xcm-cur+ 4)
(defconstant +xcm-busy+ 5)
(defconstant +xcm-att+ 8)
(defconstant +xcm-pend+ 24)
(defconstant +xcm-dh+ 40)
(defconstant +xcm-dr+ 72)

;; a mock rule's fields, 8 per slot
(defconstant +xcr-used+ 0)
(defconstant +xcr-pre+ 1)
(defconstant +xcr-code+ 3)
(defconstant +xcr-ct+ 4)
(defconstant +xcr-body+ 6)

(declaim (type (simple-array u64 (512)) *xcurl-e*)
         (type (simple-array u64 (1024)) *xcurl-m*)
         (type (simple-array u64 (128)) *xcurl-r*)
         (type (simple-array u64 (128)) *xcurl-batch*)
         (type (simple-array u64 (16)) *xcurl-lit*)
         (type (simple-array u32 (16)) *xcurl-llen*)
         (type u8 *xcurl-ginit*))
(defparameter *xcurl-e* (make-array 512 :element-type 'u64 :initial-element 0))
(defparameter *xcurl-m* (make-array 1024 :element-type 'u64 :initial-element 0))
(defparameter *xcurl-r* (make-array 128 :element-type 'u64 :initial-element 0))
(defparameter *xcurl-batch* (make-array 128 :element-type 'u64 :initial-element 0))
(defparameter *xcurl-lit* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *xcurl-llen* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *xcurl-ginit* 0)

(defmacro xce (s f) `(aref *xcurl-e* (+ (* ,s 16) ,f)))
(defmacro xcm (m f) `(aref *xcurl-m* (+ (* ,m 128) ,f)))
(defmacro xcr (r f) `(aref *xcurl-r* (+ (* ,r 8) ,f)))

(defun xcurl-reset ()
  (dotimes (i 512) (setf (aref *xcurl-e* i) 0))
  (dotimes (i 1024) (setf (aref *xcurl-m* i) 0))
  (dotimes (i 128) (setf (aref *xcurl-r* i) 0 (aref *xcurl-batch* i) 0))
  (dotimes (i 16) (setf (aref *xcurl-lit* i) 0 (aref *xcurl-llen* i) 0))
  (setq *xcurl-ginit* 0)
  nil)

;;; ---- the shim's texts, each made once in the heap ------------------------------------------------

(defmacro xcurl-literals (i b &rest clauses)
  "each clause (index text) writes its text at B and keeps its length at index I of *XCURL-LLEN*"
  `(case ,i
     ,@(loop for (n text) on clauses by #'cddr
             collect `(,n (setf (aref *xcurl-llen* ,i) (put-literal ,b ,text))))))

(defun xcurl-lit (i)
  "the shim's text I, made once -> its address (0 when the heap is full)"
  (declare (type u32 i))
  (when (= (aref *xcurl-lit* i) 0)
    (let ((b (heap-alloc +xcurl-lit-size+)))
      (setf (aref *xcurl-lit* i) b)
      (unless (= b 0)
        (xcurl-literals i b
          0 ""
          1 "GET"
          2 "POST"
          3 "application/json"
          4 "application/octet-stream"
          5 "{\"status\":\"offline\",\"emulator\":\"Blackwall-XCurl\"}"
          6 "Blackwall-XCurl/8.0.0-HLE"
          7 "No error"
          8 "Unsupported protocol"
          9 "URL using bad/illegal format"
          10 "Couldn't connect to server"
          11 "Failed writing received data"
          12 "Timeout was reached"
          13 "Bad function argument"
          14 "Unknown error"))))
  (aref *xcurl-lit* i))

(defun xcurl-errlit (c)
  "the literal of the strerror text of CURLcode C"
  (declare (type u64 c))
  (case c
    (0 7) (1 8) (3 9) (7 10) (23 11) (28 12) (43 13)
    (otherwise 14)))

;;; ---- heap text --------------------------------------------------------------------------------

(defun xcurl-clen (p)
  "the length of the C string at P, at most 64 KiB (a longer one is said and cut)"
  (declare (type u64 p))
  (let ((n (cstr-len (wrap 32 p) +xcurl-str-max+)))
    (when (= n +xcurl-str-max+) (say 0 "xcurl: a string of 64 KiB or more is cut"))
    n))

(defun xcurl-dup (src n)
  "a heap copy of the N bytes at SRC, with a NUL -> its address; 0 for N 0, and for a full heap"
  (declare (type u64 src n))
  (if (or (= n 0) (= src 0))
      0
      (let ((b (heap-alloc (+ n 1))))
        (unless (= b 0) (guest-move (wrap 32 b) (wrap 32 src) n))
        b)))

(defun xcurl-str (p)
  "the text at P, or the empty text for 0"
  (declare (type u64 p))
  (if (= p 0) (xcurl-lit 0) p))

(defun xcurl-set (s f src n)
  "the owned text of easy slot S at field F (its length at F + 1) becomes a copy of the N bytes at SRC -> T, or NIL
   when the heap is full (the text kept)"
  (declare (type u64 s f src n))
  (let ((b (xcurl-dup src n)) (idx (+ (* s 16) f)))
    (if (and (> n 0) (= b 0))
        (progn (say 0 "xcurl: the heap is full: a string is not kept") nil)
        (progn (heap-free (aref *xcurl-e* idx))
               (setf (aref *xcurl-e* idx) b (aref *xcurl-e* (+ idx 1)) n)
               t))))

(defun xcurl-set-lit (s f i)
  "the owned text of easy slot S at field F becomes the shim's text I -> T, or NIL"
  (declare (type u64 s f) (type u32 i))
  (let ((src (xcurl-lit i)))
    (xcurl-set s f src (aref *xcurl-llen* i))))

(defun xcurl-prefix-p (url ulen pre plen)
  "the URL (ULEN bytes) starts with PRE (PLEN bytes)"
  (declare (type u64 url ulen pre plen))
  (if (> plen ulen)
      nil
      (let ((ok t))
        (dotimes (i plen)
          (unless (= (mem-read 8 (+ pre i)) (mem-read 8 (+ url i)))
            (setq ok nil)))
        ok)))

;;; ---- handles --------------------------------------------------------------------------------

(defun xcurl-easy-of (h)
  "the easy slot of the handle H, -1 for none"
  (declare (type u64 h))
  (if (and (>= h +xcurl-easy-base+)
           (< h (+ +xcurl-easy-base+ (* 16 +xcurl-easy-max+)))
           (= (logand (- h +xcurl-easy-base+) 15) 0)
           (= (xce (ash (- h +xcurl-easy-base+) -4) +xce-used+) 1))
      (ash (- h +xcurl-easy-base+) -4)
      -1))

(defun xcurl-multi-of (h)
  "the multi slot of the handle H, -1 for none"
  (declare (type u64 h))
  (if (and (>= h +xcurl-multi-base+)
           (< h (+ +xcurl-multi-base+ (* 16 +xcurl-multi-max+)))
           (= (logand (- h +xcurl-multi-base+) 15) 0)
           (= (xcm (ash (- h +xcurl-multi-base+) -4) +xcm-used+) 1))
      (ash (- h +xcurl-multi-base+) -4)
      -1))

(defun xcurl-easy-free (s)
  "the texts of easy slot S freed, and the slot cleared"
  (declare (type u64 s))
  (heap-free (xce s +xce-url+))
  (heap-free (xce s +xce-meth+))
  (heap-free (xce s +xce-ua+))
  (heap-free (xce s +xce-post+))
  (heap-free (xce s +xce-ct+))
  (dotimes (f 16) (setf (xce s f) 0))
  nil)

(defun xcurl-easy-init (s)
  "the defaults in the free easy slot S -> T, or NIL when the heap is full (the slot then stays free)"
  (declare (type u64 s))
  (dotimes (f 16) (setf (xce s f) 0))
  (setf (xce s +xce-timeout+) 30)
  (if (xcurl-set-lit s +xce-meth+ 1)
      (progn (setf (xce s +xce-used+) 1) t)
      (progn (xcurl-easy-free s) nil)))

(defun xcurl-easy-new ()
  "a free easy slot made with the defaults -> its slot, -1 for none"
  (let ((s -1))
    (declare (type (signed-byte 32) s))
    (dotimes (i +xcurl-easy-max+)
      (when (and (< s 0) (= (xce i +xce-used+) 0)) (setq s i)))
    (cond ((< s 0) (say 0 "xcurl: no room for another easy handle: NULL") -1)
          ((xcurl-easy-init s) s)
          (t -1))))

(defun xcurl-easy-copy (s)
  "a copy of easy slot S in a new slot -> its slot, -1 when there is no room"
  (declare (type u64 s))
  (let ((d (xcurl-easy-new)))
    (declare (type (signed-byte 32) d))
    (cond ((< d 0) -1)
          ((and (xcurl-set d +xce-url+ (xce s +xce-url+) (xce s (+ +xce-url+ 1)))
                (xcurl-set d +xce-meth+ (xce s +xce-meth+) (xce s (+ +xce-meth+ 1)))
                (xcurl-set d +xce-ua+ (xce s +xce-ua+) (xce s (+ +xce-ua+ 1)))
                (xcurl-set d +xce-post+ (xce s +xce-post+) (xce s (+ +xce-post+ 1)))
                (xcurl-set d +xce-ct+ (xce s +xce-ct+) (xce s (+ +xce-ct+ 1))))
           (setf (xce d +xce-wcb+) (xce s +xce-wcb+)
                 (xce d +xce-wdata+) (xce s +xce-wdata+)
                 (xce d +xce-timeout+) (xce s +xce-timeout+)
                 (xce d +xce-code+) (xce s +xce-code+)
                 (xce d +xce-down+) (xce s +xce-down+))
           d)
          (t (xcurl-easy-free d) -1))))

(defun xcurl-list-del (m base cnt h)
  "the handle H taken out of the list at BASE of multi slot M (its count at CNT)"
  (declare (type u64 m base cnt h))
  (let ((n (xcm m cnt)) (k 0))
    (declare (type u64 n k))
    (dotimes (i n)
      (let ((v (xcm m (+ base i))))
        (unless (= v h)
          (setf (xcm m (+ base k)) v)
          (setq k (+ k 1)))))
    (setf (xcm m cnt) k)
    nil))

(defun xcurl-done-del (m h)
  "the DONE messages of handle H taken out of multi slot M"
  (declare (type u64 m h))
  (let ((n (xcm m +xcm-ndone+)) (k 0))
    (declare (type u64 n k))
    (dotimes (i n)
      (unless (= (xcm m (+ +xcm-dh+ i)) h)
        (setf (xcm m (+ +xcm-dh+ k)) (xcm m (+ +xcm-dh+ i))
              (xcm m (+ +xcm-dr+ k)) (xcm m (+ +xcm-dr+ i)))
        (setq k (+ k 1))))
    (setf (xcm m +xcm-ndone+) k)
    nil))

(defun xcurl-detach (h)
  "the easy handle H taken out of every multi handle"
  (declare (type u64 h))
  (dotimes (m +xcurl-multi-max+)
    (when (= (xcm m +xcm-used+) 1)
      (xcurl-list-del m +xcm-att+ +xcm-nat+ h)
      (xcurl-list-del m +xcm-pend+ +xcm-npend+ h)
      (xcurl-done-del m h)))
  nil)

(defun xcurl-attached-p (m h)
  "the handle H is attached to multi slot M"
  (declare (type u64 m h))
  (let ((r nil))
    (dotimes (i (xcm m +xcm-nat+))
      (when (= (xcm m (+ +xcm-att+ i)) h) (setq r t)))
    r))

(defun xcurl-attached-any (h)
  "the handle H is attached to some multi handle"
  (declare (type u64 h))
  (let ((r nil))
    (dotimes (m +xcurl-multi-max+)
      (when (and (= (xcm m +xcm-used+) 1) (xcurl-attached-p m h)) (setq r t)))
    r))

(defun xcurl-multi-free (m)
  "the multi slot M cleared, its CURLMsg block freed"
  (declare (type u64 m))
  (heap-free (xcm m +xcm-cur+))
  (dotimes (f 128) (setf (xcm m f) 0))
  nil)

(defun xcurl-multi-new ()
  "a free multi slot with its CURLMsg block -> its slot, -1 for none"
  (let ((s -1))
    (declare (type (signed-byte 32) s))
    (dotimes (i +xcurl-multi-max+)
      (when (and (< s 0) (= (xcm i +xcm-used+) 0)) (setq s i)))
    (if (< s 0)
        (progn (say 0 "xcurl: no room for another multi handle: NULL") -1)
        (let ((cur (heap-alloc 32)))
          (if (= cur 0)
              (progn (say 0 "xcurl: the heap is full: no multi handle") -1)
              (progn (dotimes (f 128) (setf (xcm s f) 0))
                     (setf (xcm s +xcm-cur+) cur
                           (xcm s +xcm-used+) 1)
                     s))))))

(defun xcurl-done-push (m h result)
  "a DONE message (handle H, RESULT) queued on multi slot M"
  (declare (type u64 m h result))
  (let ((n (xcm m +xcm-ndone+)))
    (if (>= n +xcurl-done-max+)
        (say 0 "xcurl: a DONE message is dropped: the title does not read them")
        (setf (xcm m (+ +xcm-dh+ n)) h
              (xcm m (+ +xcm-dr+ n)) result
              (xcm m +xcm-ndone+) (+ n 1))))
  nil)

;;; ---- mock rules -----------------------------------------------------------------------------

(defun xcurl-mock-put (pre pren code ct ctn body bodyn)
  "a mock rule added at the end: a copy of the prefix, the content type and the body -> T, or NIL when full"
  (declare (type u64 pre pren code ct ctn body bodyn))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i +xcurl-mock-max+)
      (when (and (< r 0) (= (xcr i +xcr-used+) 0)) (setq r i)))
    (if (< r 0)
        (progn (say 0 "xcurl: no room for another mock rule: not kept") nil)
        (let ((p (xcurl-dup pre pren)) (c (xcurl-dup ct ctn)) (b (xcurl-dup body bodyn)))
          (if (or (and (> pren 0) (= p 0)) (and (> ctn 0) (= c 0)) (and (> bodyn 0) (= b 0)))
              (progn (heap-free p) (heap-free c) (heap-free b)
                     (say 0 "xcurl: the heap is full: no mock rule") nil)
              (progn (setf (xcr r +xcr-pre+) p
                           (xcr r (+ +xcr-pre+ 1)) pren
                           (xcr r +xcr-code+) code
                           (xcr r +xcr-ct+) c
                           (xcr r (+ +xcr-ct+ 1)) ctn
                           (xcr r +xcr-body+) b
                           (xcr r (+ +xcr-body+ 1)) bodyn
                           (xcr r +xcr-used+) 1)
                     t))))))

(defun xcurl-mock-find (url ulen)
  "the first mock rule whose prefix the URL starts with -> its slot, -1 for none"
  (declare (type u64 url ulen))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i +xcurl-mock-max+)
      (when (and (< r 0) (= (xcr i +xcr-used+) 1)
                 (xcurl-prefix-p url ulen (xcr i +xcr-pre+) (xcr i (+ +xcr-pre+ 1))))
        (setq r i)))
    r))

(defun xcurl-mock-clear ()
  (dotimes (r +xcurl-mock-max+)
    (when (= (xcr r +xcr-used+) 1)
      (heap-free (xcr r +xcr-pre+))
      (heap-free (xcr r +xcr-ct+))
      (heap-free (xcr r +xcr-body+)))
    (dotimes (f 8) (setf (xcr r f) 0)))
  nil)

;;; ---- transfers ------------------------------------------------------------------------------

(defun xcurl-perform (s)
  "curl_easy_perform of easy slot S -> a CURLcode"
  (declare (type u64 s))
  (if (= (xce s (+ +xce-url+ 1)) 0)
      3
      (let* ((url (xce s +xce-url+))
             (ulen (xce s (+ +xce-url+ 1)))
             (r (xcurl-mock-find url ulen))
             (code (if (>= r 0) (xcr r +xcr-code+) 503))
             (src (if (>= r 0) (xcr r +xcr-body+) (xcurl-lit 5)))
             (srcn (if (>= r 0) (xcr r (+ +xcr-body+ 1)) (aref *xcurl-llen* 5)))
             (ct (if (>= r 0) (xcr r +xcr-ct+) (xcurl-lit 3)))
             (ctn (if (>= r 0) (xcr r (+ +xcr-ct+ 1)) (aref *xcurl-llen* 3))))
        (declare (type (signed-byte 32) r))
        (if (not (xcurl-set s +xce-ct+ ct ctn))
            27
            (progn
              (setf (xce s +xce-code+) code
                    (xce s +xce-down+) srcn)
              (let ((cb (xce s +xce-wcb+))
                    (ud (xce s +xce-wdata+))
                    (result 0))
                (when (and (/= cb 0) (> srcn 0))
                  (let ((copy (xcurl-dup src srcn)))
                    (if (= copy 0)
                        (progn (say 0 "xcurl: the heap is full: no body for the callback") (setq result 27))
                        (let ((written (guest-call cb copy 1 srcn ud)))
                          (heap-free copy)
                          (when (/= (wrap 64 written) srcn) (setq result 23))))))
                result))))))

(defun xcurl-multi-poll (multi numfds)
  "poll and wait: no socket, no wait -> CURLMcode"
  (declare (type u64 multi numfds))
  (when (/= numfds 0) (mem-write 32 numfds 0 :le))
  (if (< (xcurl-multi-of multi) 0) 1 0))

(defun xcurl-multi-perform (multi)
  "curl_multi_perform: the handles pending now run, each leaves a DONE message -> CURLMcode"
  (declare (type u64 multi))
  (let ((m (xcurl-multi-of multi)))
    (declare (type (signed-byte 32) m))
    (cond ((< m 0) 1)
          ((= (xcm m +xcm-busy+) 1)
           (say 0 "xcurl: curl_multi_perform inside its own perform on the same handle: not run")
           0)
          (t
           (let ((n (xcm m +xcm-npend+)) (base (* m 16)) (i 0) (rc 0))
             (declare (type u64 n base i) (type (signed-byte 32) rc))
             (setf (xcm m +xcm-busy+) 1)
             (dotimes (k n)
               (setf (aref *xcurl-batch* (+ base k)) (xcm m (+ +xcm-pend+ k))))
             (setf (xcm m +xcm-npend+) 0)
             (loop while (and (< i n) (= rc 0))
                   do (let* ((h (aref *xcurl-batch* (+ base i)))
                             (s (xcurl-easy-of h))
                             (result (if (< s 0) 43 (xcurl-perform s)))
                             (mi (xcurl-multi-of multi)))
                        (declare (type (signed-byte 32) s mi))
                        (cond ((< mi 0) (setq rc 1))
                              ((xcurl-attached-p mi h) (xcurl-done-push mi h result)))
                        (setq i (+ i 1))))
             (let ((mi (xcurl-multi-of multi)))
               (declare (type (signed-byte 32) mi))
               (when (>= mi 0) (setf (xcm mi +xcm-busy+) 0)))
             rc)))))

(defun xcurl-info-read (multi msgs)
  "curl_multi_info_read: the oldest DONE message in the CURLMsg block (0: none), the count left in MSGS"
  (declare (type u64 multi msgs))
  (let ((m (xcurl-multi-of multi)))
    (declare (type (signed-byte 32) m))
    (if (or (< m 0) (= (xcm m +xcm-ndone+) 0))
        (progn (when (/= msgs 0) (mem-write 32 msgs 0 :le)) 0)
        (let* ((n (xcm m +xcm-ndone+))
               (cur (xcm m +xcm-cur+))
               (h (xcm m +xcm-dh+))
               (res (xcm m +xcm-dr+)))
          (dotimes (i (- n 1))
            (setf (xcm m (+ +xcm-dh+ i)) (xcm m (+ +xcm-dh+ i 1))
                  (xcm m (+ +xcm-dr+ i)) (xcm m (+ +xcm-dr+ i 1))))
          (setf (xcm m +xcm-ndone+) (- n 1))
          (mem-write 32 cur 1 :le)
          (mem-write 64 (+ cur 8) h :le)
          (mem-write 64 (+ cur 16) res :le)
          (when (/= msgs 0) (mem-write 32 msgs (- n 1) :le))
          cur))))

(defun xcurl-drop-all ()
  "curl_global_cleanup: the easy and multi handles dropped (the mock rules are kept, as the shim keeps them)"
  (dotimes (s +xcurl-easy-max+)
    (when (= (xce s +xce-used+) 1) (xcurl-easy-free s)))
  (dotimes (m +xcurl-multi-max+)
    (when (= (xcm m +xcm-used+) 1) (xcurl-multi-free m)))
  (setq *xcurl-ginit* 0)
  nil)

;;; ---- the functions --------------------------------------------------------------------------

(defxhle "XCurl.dll" "curl_global_init"
  (progn (setq *xcurl-ginit* 1) 0))

(defxhle "XCurl.dll" "curl_global_cleanup"
  (xcurl-drop-all))

(defxhle "XCurl.dll" "curl_easy_init"
  (let ((s (xcurl-easy-new)))
    (if (< s 0) 0 (+ +xcurl-easy-base+ (* 16 s)))))

(defxhle "XCurl.dll" "curl_easy_duphandle"
  (let ((s (xcurl-easy-of curl)))
    (if (< s 0)
        0
        (let ((d (xcurl-easy-copy s)))
          (if (< d 0) 0 (+ +xcurl-easy-base+ (* 16 d)))))))

(defxhle "XCurl.dll" "curl_easy_cleanup"
  (progn
    (when (/= curl 0)
      (xcurl-detach curl)
      (let ((s (xcurl-easy-of curl)))
        (when (>= s 0) (xcurl-easy-free s))))
    nil))

(defxhle "XCurl.dll" "curl_easy_reset"
  (let ((s (xcurl-easy-of curl)))
    (when (>= s 0)
      (xcurl-easy-free s)
      (unless (xcurl-easy-init s)
        (say 0 "xcurl: curl_easy_reset ran out of heap: the handle is freed"))))
  nil)

(defxhle "XCurl.dll" "curl_easy_setopt"
  (let ((s (xcurl-easy-of curl)) (value (gpr 8)))
    (declare (type u64 value))
    (cond ((< s 0) 43)
          ((= option 10002)
           (if (xcurl-set s +xce-url+ value (if (= value 0) 0 (xcurl-clen value))) 0 27))
          ((= option 10018)
           (if (xcurl-set s +xce-ua+ value (if (= value 0) 0 (xcurl-clen value))) 0 27))
          ((= option 10036)
           (if (or (= value 0) (xcurl-set s +xce-meth+ value (xcurl-clen value))) 0 27))
          ((= option 47)
           (if (or (= (wrap 32 value) 0) (xcurl-set-lit s +xce-meth+ 2)) 0 27))
          ((= option 10015)
           (if (or (= value 0) (xcurl-set s +xce-post+ value (xcurl-clen value))) 0 27))
          ((= option 20011) (setf (xce s +xce-wcb+) value) 0)
          ((= option 10001) (setf (xce s +xce-wdata+) value) 0)
          ((= option 13) (setf (xce s +xce-timeout+) (wrap 32 value)) 0)
          (t 0))))

(defxhle "XCurl.dll" "curl_easy_getinfo"
  (let ((s (xcurl-easy-of curl)) (out (gpr 8)))
    (declare (type u64 out))
    (cond ((< s 0) 43)
          ((= info #x200002)
           (when (/= out 0) (mem-write 32 out (xce s +xce-code+) :le))
           0)
          ((= info #x600008)
           (when (/= out 0) (mem-write 64 out (xce s +xce-down+) :le))
           0)
          ((= info #x100012)
           (when (/= out 0) (mem-write 64 out (xcurl-str (xce s +xce-ct+)) :le))
           0)
          (t 43))))

(defxhle "XCurl.dll" "curl_easy_perform"
  (let ((s (xcurl-easy-of curl)))
    (if (< s 0) 43 (xcurl-perform s))))

(defxhle "XCurl.dll" "curl_easy_strerror"
  (xcurl-lit (xcurl-errlit code)))

(defxhle "XCurl.dll" "curl_version"
  (xcurl-lit 6))

(defxhle "XCurl.dll" "curl_slist_append"
  (if (= string 0)
      list
      (let* ((n (xcurl-clen string))
             (node (heap-alloc 16))
             (d (heap-alloc (+ n 1))))
        (if (or (= node 0) (= d 0))
            (progn (heap-free node) (heap-free d)
                   (say 0 "xcurl: the heap is full: no slist node")
                   0)
            (progn
              (guest-move (wrap 32 d) (wrap 32 string) n)
              (mem-write 64 node d :le)
              (mem-write 64 (+ node 8) 0 :le)
              (if (= list 0)
                  node
                  (let ((tail list))
                    (loop while (/= (mem-read 64 (+ tail 8) :le) 0)
                          do (setq tail (mem-read 64 (+ tail 8) :le)))
                    (mem-write 64 (+ tail 8) node :le)
                    list)))))))

(defxhle "XCurl.dll" "curl_slist_free_all"
  (let ((p list))
    (loop while (/= p 0)
          do (let ((next (mem-read 64 (+ p 8) :le)))
               (heap-free (mem-read 64 p :le))
               (heap-free p)
               (setq p next))))
  nil)

(defxhle "XCurl.dll" "curl_multi_init"
  (let ((m (xcurl-multi-new)))
    (if (< m 0) 0 (+ +xcurl-multi-base+ (* 16 m)))))

(defxhle "XCurl.dll" "curl_multi_cleanup"
  (let ((m (xcurl-multi-of multi)))
    (if (< m 0)
        1
        (progn (xcurl-multi-free m) 0))))

(defxhle "XCurl.dll" "curl_multi_add_handle"
  (let ((m (xcurl-multi-of multi)))
    (declare (type (signed-byte 32) m))
    (cond ((< m 0) 1)
          ((< (xcurl-easy-of curl) 0) 2)
          ((xcurl-attached-any curl) 7)
          ((>= (xcm m +xcm-nat+) +xcurl-attach-max+)
           (say 0 "xcurl: a multi handle holds 16 easy handles: CURLM_OUT_OF_MEMORY")
           3)
          (t (let ((n (xcm m +xcm-nat+)) (k (xcm m +xcm-npend+)))
               (setf (xcm m (+ +xcm-att+ n)) curl
                     (xcm m +xcm-nat+) (+ n 1)
                     (xcm m (+ +xcm-pend+ k)) curl
                     (xcm m +xcm-npend+) (+ k 1)))
             0))))

(defxhle "XCurl.dll" "curl_multi_remove_handle"
  (let ((m (xcurl-multi-of multi)))
    (cond ((< m 0) 1)
          ((< (xcurl-easy-of curl) 0) 2)
          (t (xcurl-list-del m +xcm-att+ +xcm-nat+ curl)
             (xcurl-list-del m +xcm-pend+ +xcm-npend+ curl)
             (xcurl-done-del m curl)
             0))))

(defxhle "XCurl.dll" "curl_multi_perform"
  (let ((rc (xcurl-multi-perform multi)))
    (when (/= running-handles 0) (mem-write 32 running-handles 0 :le))
    rc))

(defxhle "XCurl.dll" "curl_multi_info_read"
  (xcurl-info-read multi msgs-in-queue))

(defxhle "XCurl.dll" "curl_multi_poll"
  (xcurl-multi-poll multi numfds))

(defxhle "XCurl.dll" "curl_multi_wait"
  (xcurl-multi-poll multi numfds))

(defxhle "XCurl.dll" "curl_multi_setopt"
  (if (< (xcurl-multi-of multi) 0) 1 0))

(defxhle "XCurl.dll" "xcurl_register_mock_response"
  (if (= url-prefix 0)
      43
      (let* ((pren (xcurl-clen url-prefix))
             (ctp (if (= content-type 0) (xcurl-lit 4) content-type))
             (ctn (if (= content-type 0) (aref *xcurl-llen* 4) (xcurl-clen content-type)))
             (bsz (if (= body 0) 0 body-size)))
        (if (xcurl-mock-put url-prefix pren response-code ctp ctn body bsz) 0 27))))

(defxhle "XCurl.dll" "xcurl_clear_mocks"
  (xcurl-mock-clear))
