;;;; xhttp.lisp - libHttpClient.GDK.dll, Blackwall's libHttpClient shim offline: calls, headers, bodies, mock responses.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (src/shims/libhttpclient_shim.cpp and include/blackwall/net/httpclient_abi.h, commit
;;;; 04b83c3), the defaults the GDK documents for a fresh call and the offline answers:
;;;; - A call starts with the method "GET", no URL, timeout 30 s, timeout window 20 s, retry delay 2 s (a set delay
;;;;   below 2 s becomes 2), retry cache id 0, retry allowed, tracing off, reference count 1. Duplicate adds a
;;;;   reference; close drops one and frees the call at the last. A call pointer that is null or unknown is
;;;;   E_INVALIDARG; a Get with a null call (not a null out pointer) gives the defaults.
;;;; - Request headers keep the order they were set in; a name set again keeps its place and takes the new value.
;;;; - Perform with no mock and no network: status 503, body {"status":"offline","emulator":"Blackwall"}, the
;;;;   headers Content-Type "application/json" and X-Blackwall-Offline "1" (in that order), network error S_OK.
;;;;   A mock rule whose method is empty, "*" or equal to the call's, and whose prefix the URL starts with, gives
;;;;   its status, body and Content-Type, and the X-Blackwall-Offline header. The headers of a mock are in the map,
;;;;   and the ordered list is only built from the map while it is empty, so after a fallback it keeps the
;;;;   fallback's values. The callback (an XAsyncBlock, its callback at +16) runs at once with the block as its
;;;;   argument, in the call; the result is S_OK.
;;;; - Response getters: the status, the network error (S_OK), the platform error (none: nullptr), the response
;;;;   string (empty before a perform), the body size and the bytes copied into a buffer of the given size.
;;;; - HCInitialize sets the initialised flag; cleanup and cleanup-async free every call (mock rules are kept);
;;;;   the library version is "Blackwall-libHttpClient-GDK-1.0"; the trace level is Off unless BLACKWALL_TRACE is
;;;;   set in the host, and trace messages are dropped at any level above Off.
;;;; - Mock registration: a null method is "*", a null content type "application/octet-stream", a null prefix is
;;;;   E_INVALIDARG. Mocks are tried in the order given; the first match answers. Clear drops them all.
;;;; - Cancel sets a flag the offline path never reads. Tracing and ETW are stored and have no output here.
;;;;
;;;; Ours: at most 32 calls, 16 request headers per call and 32 mock rules. Handles are addresses in the hobj range
;;;; (+hobj-base+ + 21000h, 16 bytes each). A full table, a full heap or a string of 64 KiB or more is said (say) and
;;;; fails with E_OUTOFMEMORY. The response header order is fixed (Content-Type, then X-Blackwall-Offline), since
;;;; the shim's map has no order of its own. The queued form of HCCleanupAsync (a block with a queue) is completed
;;;; inline, as the shim does without a queue; the queued completion is not modelled and is said. A trace message
;;;; at level Off is said, since it would need a format. The platform error is never set offline, so it is zero.

(in-package :os.xbox)

(defconstant +xhttp-call-max+ 32)
(defconstant +xhttp-hdr-max+ 16)
(defconstant +xhttp-mock-max+ 32)
(defconstant +xhttp-call-base+ (+ +hobj-base+ #x21000))
(defconstant +xhttp-str-max+ #x10000)
(defconstant +xhttp-lit-size+ 128)
(defconstant +xhttp-e-oom+ #x8007000E)

;; a call's fields, 32 per slot; a text is its address (0: empty) with its length at the next field
(defconstant +xhc-used+ 0)
(defconstant +xhc-refs+ 1)
(defconstant +xhc-meth+ 2)
(defconstant +xhc-url+ 4)
(defconstant +xhc-body+ 6)
(defconstant +xhc-timeout+ 8)
(defconstant +xhc-twin+ 9)
(defconstant +xhc-delay+ 10)
(defconstant +xhc-cache+ 11)
(defconstant +xhc-retry+ 12)
(defconstant +xhc-trace+ 13)
(defconstant +xhc-cancel+ 14)
(defconstant +xhc-status+ 15)
(defconstant +xhc-neterr+ 16)
(defconstant +xhc-rbody+ 17)
(defconstant +xhc-mapset+ 19)
(defconstant +xhc-mapct+ 20)
(defconstant +xhc-ordn+ 22)
(defconstant +xhc-ordct+ 23)
(defconstant +xhc-reqn+ 25)

;; a mock rule's fields, 16 per slot
(defconstant +xhm-used+ 0)
(defconstant +xhm-meth+ 1)
(defconstant +xhm-pre+ 3)
(defconstant +xhm-status+ 5)
(defconstant +xhm-body+ 6)
(defconstant +xhm-ct+ 8)

(declaim (type (simple-array u64 (1024)) *xhttp-c*)
         (type (simple-array u64 (512)) *xhttp-m*)
         (type (simple-array u64 (2048)) *xhttp-h*)
         (type (simple-array u64 (16)) *xhttp-lit*)
         (type (simple-array u32 (16)) *xhttp-llen*)
         (type u8 *xhttp-init*))
(defparameter *xhttp-c* (make-array 1024 :element-type 'u64 :initial-element 0))
(defparameter *xhttp-m* (make-array 512 :element-type 'u64 :initial-element 0))
(defparameter *xhttp-h* (make-array 2048 :element-type 'u64 :initial-element 0))
(defparameter *xhttp-lit* (make-array 16 :element-type 'u64 :initial-element 0))
(defparameter *xhttp-llen* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *xhttp-init* 0)

(defmacro xhc (s f) `(aref *xhttp-c* (+ (* ,s 32) ,f)))
(defmacro xhm (r f) `(aref *xhttp-m* (+ (* ,r 16) ,f)))
;; a request header: slot S, header I, field F (0 name, 1 its length, 2 value, 3 its length)
(defmacro xhh (s i f) `(aref *xhttp-h* (+ (* (+ (* ,s 16) ,i) 4) ,f)))

(defun xhttp-reset ()
  (dotimes (i 1024) (setf (aref *xhttp-c* i) 0))
  (dotimes (i 512) (setf (aref *xhttp-m* i) 0))
  (dotimes (i 2048) (setf (aref *xhttp-h* i) 0))
  (dotimes (i 16) (setf (aref *xhttp-lit* i) 0 (aref *xhttp-llen* i) 0))
  (setq *xhttp-init* 0)
  nil)

;;; ---- the shim's texts, each made once in the heap ------------------------------------------------

(defmacro xhttp-literals (i b &rest clauses)
  "each clause (index text) writes its text at B and keeps its length at index I of *XHTTP-LLEN*"
  `(case ,i
     ,@(loop for (n text) on clauses by #'cddr
             collect `(,n (setf (aref *xhttp-llen* ,i) (put-literal ,b ,text))))))

(defun xhttp-lit (i)
  "the shim's text I, made once -> its address (0 when the heap is full)"
  (declare (type u32 i))
  (when (= (aref *xhttp-lit* i) 0)
    (let ((b (heap-alloc +xhttp-lit-size+)))
      (setf (aref *xhttp-lit* i) b)
      (unless (= b 0)
        (xhttp-literals i b
          0 ""
          1 "GET"
          2 "*"
          3 "Content-Type"
          4 "X-Blackwall-Offline"
          5 "1"
          6 "application/json"
          7 "application/octet-stream"
          8 "{\"status\":\"offline\",\"emulator\":\"Blackwall\"}"
          9 "Blackwall-libHttpClient-GDK-1.0"))))
  (aref *xhttp-lit* i))

;;; ---- heap text --------------------------------------------------------------------------------

(defun xhttp-clen (p)
  "the length of the C string at P, at most 64 KiB (a longer one is said and cut)"
  (declare (type u64 p))
  (let ((n (cstr-len (wrap 32 p) +xhttp-str-max+)))
    (when (= n +xhttp-str-max+) (say 0 "xhttp: a string of 64 KiB or more is cut"))
    n))

(defun xhttp-dup (src n)
  "a heap copy of the N bytes at SRC, with a NUL -> its address; 0 for N 0, and for a full heap"
  (declare (type u64 src n))
  (if (or (= n 0) (= src 0))
      0
      (let ((b (heap-alloc (+ n 1))))
        (unless (= b 0) (guest-move (wrap 32 b) (wrap 32 src) n))
        b)))

(defun xhttp-str (p)
  "the text at P, or the empty text for 0"
  (declare (type u64 p))
  (if (= p 0) (xhttp-lit 0) p))

(defun xhttp-bytes-eq (a b n)
  "the N bytes at A and at B are equal"
  (declare (type u64 a b n))
  (let ((ok t))
    (dotimes (i n)
      (unless (= (mem-read 8 (+ a i)) (mem-read 8 (+ b i)))
        (setq ok nil)))
    ok))

(defun xhttp-set (s f src n)
  "the owned text of call slot S at field F (its length at F + 1) becomes a copy of the N bytes at SRC -> T, or NIL
   when the heap is full (the text kept)"
  (declare (type u64 s f src n))
  (let ((b (xhttp-dup src n)) (idx (+ (* s 32) f)))
    (if (and (> n 0) (= b 0))
        (progn (say 0 "xhttp: the heap is full: a string is not kept") nil)
        (progn (heap-free (aref *xhttp-c* idx))
               (setf (aref *xhttp-c* idx) b (aref *xhttp-c* (+ idx 1)) n)
               t))))

(defun xhttp-set-lit (s f i)
  "the owned text of call slot S at field F becomes the shim's text I -> T, or NIL"
  (declare (type u64 s f) (type u32 i))
  (let ((src (xhttp-lit i)))
    (xhttp-set s f src (aref *xhttp-llen* i))))

(defun xhttp-mset (r f src n)
  "the owned text of mock slot R at field F (its length at F + 1) becomes a copy of the N bytes at SRC -> T or NIL"
  (declare (type u64 r f src n))
  (let ((b (xhttp-dup src n)) (idx (+ (* r 16) f)))
    (if (and (> n 0) (= b 0))
        nil
        (progn (heap-free (aref *xhttp-m* idx))
               (setf (aref *xhttp-m* idx) b (aref *xhttp-m* (+ idx 1)) n)
               t))))

(defun xhttp-prefix-p (url urln pre pren)
  "the URL (URLN bytes) starts with PRE (PREN bytes)"
  (declare (type u64 url urln pre pren))
  (if (> pren urln)
      nil
      (xhttp-bytes-eq url pre pren)))

;;; ---- calls ----------------------------------------------------------------------------------

(defun xhttp-call-of (h)
  "the call slot of the handle H, -1 for none"
  (declare (type u64 h))
  (if (and (>= h +xhttp-call-base+)
           (< h (+ +xhttp-call-base+ (* 16 +xhttp-call-max+)))
           (= (logand (- h +xhttp-call-base+) 15) 0)
           (= (xhc (ash (- h +xhttp-call-base+) -4) +xhc-used+) 1))
      (ash (- h +xhttp-call-base+) -4)
      -1))

(defun xhttp-hdr-clear (s i)
  "the request header I of call S freed and cleared"
  (declare (type u64 s i))
  (heap-free (xhh s i 0))
  (heap-free (xhh s i 2))
  (dotimes (f 4) (setf (xhh s i f) 0))
  nil)

(defun xhttp-free-call (s)
  "the call slot S freed: its texts, its request headers, its slot"
  (declare (type u64 s))
  (heap-free (xhc s +xhc-meth+))
  (heap-free (xhc s +xhc-url+))
  (heap-free (xhc s +xhc-body+))
  (heap-free (xhc s +xhc-rbody+))
  (heap-free (xhc s +xhc-mapct+))
  (heap-free (xhc s +xhc-ordct+))
  (dotimes (i (xhc s +xhc-reqn+)) (xhttp-hdr-clear s i))
  (dotimes (f 32) (setf (xhc s f) 0))
  nil)

(defun xhttp-new-call ()
  "a free call slot with the defaults -> its slot, -1 for none"
  (let ((s -1))
    (declare (type (signed-byte 32) s))
    (dotimes (i +xhttp-call-max+)
      (when (and (< s 0) (= (xhc i +xhc-used+) 0)) (setq s i)))
    (cond ((< s 0) (say 0 "xhttp: no room for another call: NULL") -1)
          (t (dotimes (f 32) (setf (xhc s f) 0))
             (setf (xhc s +xhc-timeout+) 30
                   (xhc s +xhc-twin+) 20
                   (xhc s +xhc-delay+) 2
                   (xhc s +xhc-retry+) 1
                   (xhc s +xhc-refs+) 1)
             (if (xhttp-set-lit s +xhc-meth+ 1)
                 (progn (setf (xhc s +xhc-used+) 1) s)
                 (progn (xhttp-free-call s) -1))))))

(defun xhttp-cleanup-lib ()
  "CleanupLibraryState: every call freed, the initialised flag cleared (the mock rules are kept)"
  (dotimes (s +xhttp-call-max+)
    (when (= (xhc s +xhc-used+) 1) (xhttp-free-call s)))
  (setq *xhttp-init* 0)
  nil)

(defun xhttp-hdr-find (s name n)
  "the request header of call S named NAME (N bytes) -> its index, -1 for none"
  (declare (type u64 s name n))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i (xhc s +xhc-reqn+))
      (when (and (< r 0) (= (xhh s i 1) n) (xhttp-bytes-eq (xhh s i 0) name n))
        (setq r i)))
    r))

(defun xhttp-hdr-set (s i f src n)
  "the text of request header I of call S at field F (0 name, 2 value) becomes a copy -> T or NIL"
  (declare (type u64 s i f src n))
  (let ((b (xhttp-dup src n)))
    (if (and (> n 0) (= b 0))
        nil
        (progn (heap-free (xhh s i f))
               (setf (xhh s i f) b (xhh s i (+ f 1)) n)
               t))))

(defun xhttp-order-build (s)
  "the ordered response headers, built from the map when they are empty and the map is set"
  (declare (type u64 s))
  (when (and (= (xhc s +xhc-ordn+) 0) (= (xhc s +xhc-mapset+) 1))
    (setf (xhc s +xhc-ordn+) 2)
    (xhttp-set s +xhc-ordct+ (xhc s +xhc-mapct+) (xhc s (+ +xhc-mapct+ 1))))
  nil)

(defun xhttp-resp-hdr (s name)
  "the response header NAME of call S from the map -> its value's address, 0 for none"
  (declare (type u64 s name))
  (if (= (xhc s +xhc-mapset+) 0)
      0
      (let* ((ct (xhttp-lit 3))
             (off (xhttp-lit 4))
             (n (xhttp-clen name)))
        (cond ((and (/= ct 0) (= n (aref *xhttp-llen* 3)) (xhttp-bytes-eq name ct n))
               (xhttp-str (xhc s +xhc-mapct+)))
              ((and (/= off 0) (= n (aref *xhttp-llen* 4)) (xhttp-bytes-eq name off n))
               (xhttp-lit 5))
              (t 0)))))

(defun xhttp-mock-find (s)
  "the first mock rule that answers call S -> its slot, -1 for none"
  (declare (type u64 s))
  (let ((r -1)
        (meth (xhc s +xhc-meth+))
        (methn (xhc s (+ +xhc-meth+ 1)))
        (url (xhc s +xhc-url+))
        (urln (xhc s (+ +xhc-url+ 1))))
    (declare (type (signed-byte 32) r) (type u64 meth methn url urln))
    (dotimes (i +xhttp-mock-max+)
      (when (and (< r 0)
                 (= (xhm i +xhm-used+) 1)
                 (or (= (xhm i (+ +xhm-meth+ 1)) 0)
                     (and (= (xhm i (+ +xhm-meth+ 1)) 1) (= (mem-read 8 (xhm i +xhm-meth+)) 42))
                     (and (= (xhm i (+ +xhm-meth+ 1)) methn)
                          (xhttp-bytes-eq (xhm i +xhm-meth+) meth methn)))
                 (xhttp-prefix-p url urln (xhm i +xhm-pre+) (xhm i (+ +xhm-pre+ 1))))
        (setq r i)))
    r))

(defun xhttp-perform (s)
  "HCHttpCallPerformAsync's transfer of call S: a mock's answer, or the offline one -> T, or NIL when the heap is full"
  (declare (type u64 s))
  (let ((r (xhttp-mock-find s)))
    (declare (type (signed-byte 32) r))
    (if (>= r 0)
        (and (xhttp-set s +xhc-rbody+ (xhm r +xhm-body+) (xhm r (+ +xhm-body+ 1)))
             (xhttp-set s +xhc-mapct+ (xhm r +xhm-ct+) (xhm r (+ +xhm-ct+ 1)))
             (progn (setf (xhc s +xhc-status+) (xhm r +xhm-status+)
                          (xhc s +xhc-neterr+) 0
                          (xhc s +xhc-mapset+) 1)
                    t))
        (and (xhttp-set-lit s +xhc-rbody+ 8)
             (xhttp-set-lit s +xhc-mapct+ 6)
             (progn (setf (xhc s +xhc-ordn+) 2)
                    (xhttp-set-lit s +xhc-ordct+ 6))
             (progn (setf (xhc s +xhc-status+) 503
                          (xhc s +xhc-neterr+) 0
                          (xhc s +xhc-mapset+) 1)
                    t)))))

(defun xhttp-put (call f v)
  "the field F of the call CALL set to V -> 0, E_INVALIDARG for a null or unknown call"
  (declare (type u64 call f v))
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (< s 0))
        +e-invalidarg+
        (progn (setf (xhc s f) v) 0))))

(defun xhttp-get (call out f dflt)
  "the field F of the call CALL (DFLT for a null call) written as 32 bits at OUT -> an HRESULT"
  (declare (type u64 call out f dflt))
  (cond ((= out 0) +e-invalidarg+)
        ((= call 0) (mem-write 32 out dflt :le) 0)
        (t (let ((s (xhttp-call-of call)))
             (if (< s 0)
                 +e-invalidarg+
                 (progn (mem-write 32 out (xhc s f) :le) 0))))))

;;; ---- the functions --------------------------------------------------------------------------

(defxhle "libHttpClient.GDK.dll" "HCInitialize"
  (progn (setq *xhttp-init* 1) 0))

(defxhle "libHttpClient.GDK.dll" "HCCleanup"
  (xhttp-cleanup-lib))

(defxhle "libHttpClient.GDK.dll" "HCCleanupAsync"
  (if (= async 0)
      +e-invalidarg+
      (progn
        (when (/= (mem-read 64 async :le) 0)
          (say 1 "xhttp: HCCleanupAsync with a queue: completed inline, the queue is not used"))
        (xhttp-cleanup-lib)
        (let ((cb (mem-read 64 (+ async 16) :le)))
          (when (/= cb 0) (guest-call cb async 0 0 0)))
        0)))

(defxhle "libHttpClient.GDK.dll" "HCIsInitialized"
  *xhttp-init*)

(defxhle "libHttpClient.GDK.dll" "HCGetLibVersion"
  (if (= version 0)
      +e-invalidarg+
      (progn (mem-write 64 version (xhttp-lit 9) :le) 0)))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallCreate"
  (if (= call 0)
      +e-invalidarg+
      (let ((s (xhttp-new-call)))
        (if (< s 0)
            (progn (mem-write 64 call 0 :le) +xhttp-e-oom+)
            (progn (mem-write 64 call (+ +xhttp-call-base+ (* 16 s)) :le) 0)))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallCloseHandle"
  (let ((s (xhttp-call-of call)))
    (cond ((= call 0) +e-invalidarg+)
          ((< s 0) +e-invalidarg+)
          ((> (xhc s +xhc-refs+) 1)
           (setf (xhc s +xhc-refs+) (- (xhc s +xhc-refs+) 1))
           0)
          (t (xhttp-free-call s) 0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallDuplicateHandle"
  (let ((s (xhttp-call-of call)))
    (if (< s 0)
        0
        (progn (setf (xhc s +xhc-refs+) (+ (xhc s +xhc-refs+) 1))
               call))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallSetTracing"
  (xhttp-put call +xhc-trace+ (if (= trace-call 0) 0 1)))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallCancelAsync"
  (xhttp-put call +xhc-cancel+ 1))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetUrl"
  (let ((s (xhttp-call-of call)))
    (cond ((or (= call 0) (= method 0) (= url 0)) +e-invalidarg+)
          ((< s 0) +e-invalidarg+)
          ((and (xhttp-set s +xhc-meth+ method (xhttp-clen method))
                (xhttp-set s +xhc-url+ url (xhttp-clen url)))
           0)
          (t +xhttp-e-oom+))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallGetRequestUrl"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= url 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 64 url (xhttp-str (xhc s +xhc-url+)) :le) 0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetUrl"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= method 0) (= url 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 64 method (xhttp-str (xhc s +xhc-meth+)) :le)
               (mem-write 64 url (xhttp-str (xhc s +xhc-url+)) :le)
               0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetHeader"
  (let ((s (xhttp-call-of call)))
    (cond ((or (= call 0) (= header-name 0) (= header-value 0)) +e-invalidarg+)
          ((< s 0) +e-invalidarg+)
          (t
           (let* ((n (xhttp-clen header-name))
                  (vn (xhttp-clen header-value))
                  (i (xhttp-hdr-find s header-name n))
                  (k (xhc s +xhc-reqn+)))
             (declare (type (signed-byte 32) i) (type u64 k))
             (cond ((>= i 0)
                    (if (xhttp-hdr-set s i 2 header-value vn) 0 +xhttp-e-oom+))
                   ((>= k +xhttp-hdr-max+)
                    (say 0 "xhttp: a call holds 16 request headers: E_OUTOFMEMORY")
                    +xhttp-e-oom+)
                   ((and (xhttp-hdr-set s k 0 header-name n)
                         (xhttp-hdr-set s k 2 header-value vn))
                    (setf (xhc s +xhc-reqn+) (+ k 1))
                    0)
                   (t (xhttp-hdr-clear s k)
                      +xhttp-e-oom+)))))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetNumHeaders"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= num-headers 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 32 num-headers (xhc s +xhc-reqn+) :le) 0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetHeaderAtIndex"
  (let ((s (xhttp-call-of call)))
    (cond ((or (= call 0) (= header-name 0) (= header-value 0) (< s 0)) +e-invalidarg+)
          ((>= header-index (xhc s +xhc-reqn+)) +e-invalidarg+)
          (t (mem-write 64 header-name (xhttp-str (xhh s header-index 0)) :le)
             (mem-write 64 header-value (xhttp-str (xhh s header-index 2)) :le)
             0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetRequestBodyBytes"
  (let ((s (xhttp-call-of call)))
    (cond ((or (= call 0) (and (= request-body-bytes 0) (> request-body-size 0))) +e-invalidarg+)
          ((< s 0) +e-invalidarg+)
          ((xhttp-set s +xhc-body+ request-body-bytes request-body-size) 0)
          (t +xhttp-e-oom+))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetRequestBodyString"
  (let ((s (xhttp-call-of call)))
    (cond ((or (= call 0) (= request-body-string 0)) +e-invalidarg+)
          ((< s 0) +e-invalidarg+)
          ((xhttp-set s +xhc-body+ request-body-string (xhttp-clen request-body-string)) 0)
          (t +xhttp-e-oom+))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetRequestBodyBytes"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= request-body-bytes 0) (= request-body-size 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 64 request-body-bytes (xhc s +xhc-body+) :le)
               (mem-write 32 request-body-size (xhc s (+ +xhc-body+ 1)) :le)
               0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetTimeout"
  (xhttp-put call +xhc-timeout+ timeout-in-seconds))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetTimeout"
  (xhttp-get call timeout-in-seconds +xhc-timeout+ 30))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetTimeoutWindow"
  (xhttp-put call +xhc-twin+ timeout-window-in-seconds))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetTimeoutWindow"
  (xhttp-get call timeout-window-in-seconds +xhc-twin+ 20))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetRetryDelay"
  (xhttp-put call +xhc-delay+ (max retry-delay-in-seconds 2)))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetRetryDelay"
  (xhttp-get call retry-delay-in-seconds +xhc-delay+ 2))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetRetryCacheId"
  (xhttp-put call +xhc-cache+ retry-cache-id))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetRetryCacheId"
  (xhttp-get call retry-cache-id +xhc-cache+ 0))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestSetRetryAllowed"
  (xhttp-put call +xhc-retry+ (if (= retry-allowed 0) 0 1)))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRequestGetRetryAllowed"
  (cond ((= retry-allowed 0) +e-invalidarg+)
        ((= call 0) (mem-write 8 retry-allowed 1) 0)
        (t (let ((s (xhttp-call-of call)))
             (if (< s 0)
                 +e-invalidarg+
                 (progn (mem-write 8 retry-allowed (xhc s +xhc-retry+)) 0))))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetStatusCode"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= status-code 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 32 status-code (xhc s +xhc-status+) :le) 0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetNetworkErrorCode"
  (let ((s (xhttp-call-of call)))
    (cond ((or (= call 0) (= network-error-code 0) (< s 0)) +e-invalidarg+)
          (t (mem-write 32 network-error-code (xhc s +xhc-neterr+) :le)
             (when (/= platform-network-error-code 0)
               (mem-write 32 platform-network-error-code 0 :le))
             0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetPlatformNetworkErrorMessage"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= platform-network-error-message 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 64 platform-network-error-message 0 :le) 0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetResponseString"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= response-string 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 64 response-string (xhttp-str (xhc s +xhc-rbody+)) :le) 0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetResponseBodyBytesSize"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= buffer-size 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 64 buffer-size (xhc s (+ +xhc-rbody+ 1)) :le) 0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetResponseBodyBytes"
  (let ((s (xhttp-call-of call)))
    (cond ((or (= call 0) (and (= buffer 0) (> buffer-size 0)) (< s 0)) +e-invalidarg+)
          (t (let* ((have (xhc s (+ +xhc-rbody+ 1)))
                    (n (if (< buffer-size have) buffer-size have)))
               (when (> n 0) (guest-move (wrap 32 buffer) (wrap 32 (xhc s +xhc-rbody+)) n))
               (when (/= buffer-used 0) (mem-write 64 buffer-used n :le))
               0)))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetHeader"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= header-name 0) (= header-value 0) (< s 0))
        +e-invalidarg+
        (progn (mem-write 64 header-value (xhttp-resp-hdr s header-name) :le) 0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetNumHeaders"
  (let ((s (xhttp-call-of call)))
    (if (or (= call 0) (= num-headers 0) (< s 0))
        +e-invalidarg+
        (progn (xhttp-order-build s)
               (mem-write 32 num-headers (xhc s +xhc-ordn+) :le)
               0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallResponseGetHeaderAtIndex"
  (let ((s (xhttp-call-of call)))
    (cond ((or (= call 0) (= header-name 0) (= header-value 0) (< s 0)) +e-invalidarg+)
          (t (xhttp-order-build s)
             (cond ((>= header-index (xhc s +xhc-ordn+)) +e-invalidarg+)
                   ((= header-index 0)
                    (mem-write 64 header-name (xhttp-lit 3) :le)
                    (mem-write 64 header-value (xhttp-str (xhc s +xhc-ordct+)) :le)
                    0)
                   (t (mem-write 64 header-name (xhttp-lit 4) :le)
                      (mem-write 64 header-value (xhttp-lit 5) :le)
                      0))))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallPerformAsync"
  (let ((s (xhttp-call-of call)))
    (cond ((< s 0) +e-invalidarg+)
          ((not (xhttp-perform s)) +xhttp-e-oom+)
          (t (when (/= async-block 0)
               (let ((cb (mem-read 64 (+ async-block 16) :le)))
                 (when (/= cb 0) (guest-call cb async-block 0 0 0))))
             0))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallRegisterMock"
  (if (= url-prefix 0)
      +e-invalidarg+
      (let ((r -1))
        (declare (type (signed-byte 32) r))
        (dotimes (i +xhttp-mock-max+)
          (when (and (< r 0) (= (xhm i +xhm-used+) 0)) (setq r i)))
        (if (< r 0)
            (progn (say 0 "xhttp: no room for another mock rule: not kept") +xhttp-e-oom+)
            (let* ((mp (if (= method 0) (xhttp-lit 2) method))
                   (mn (if (= method 0) (aref *xhttp-llen* 2) (xhttp-clen method)))
                   (ctp (if (= content-type 0) (xhttp-lit 7) content-type))
                   (ctn (if (= content-type 0) (aref *xhttp-llen* 7) (xhttp-clen content-type)))
                   (bsz (if (= body 0) 0 body-size)))
              (if (and (xhttp-mset r +xhm-meth+ mp mn)
                       (xhttp-mset r +xhm-pre+ url-prefix (xhttp-clen url-prefix))
                       (xhttp-mset r +xhm-body+ body bsz)
                       (xhttp-mset r +xhm-ct+ ctp ctn))
                  (progn (setf (xhm r +xhm-status+) status-code
                               (xhm r +xhm-used+) 1)
                         0)
                  (progn
                    (heap-free (xhm r +xhm-meth+)) (heap-free (xhm r +xhm-pre+))
                    (heap-free (xhm r +xhm-body+)) (heap-free (xhm r +xhm-ct+))
                    (dotimes (f 16) (setf (xhm r f) 0))
                    (say 0 "xhttp: the heap is full: no mock rule")
                    +xhttp-e-oom+)))))))

(defxhle "libHttpClient.GDK.dll" "HCHttpCallClearMocks"
  (progn
    (dotimes (r +xhttp-mock-max+)
      (when (= (xhm r +xhm-used+) 1)
        (heap-free (xhm r +xhm-meth+))
        (heap-free (xhm r +xhm-pre+))
        (heap-free (xhm r +xhm-body+))
        (heap-free (xhm r +xhm-ct+)))
      (dotimes (f 16) (setf (xhm r f) 0)))
    nil))

(defxhle "libHttpClient.GDK.dll" "HCSettingsGetTraceLevel"
  (if (= trace-level 0)
      +e-invalidarg+
      (progn (mem-write 32 trace-level 0 :le) 0)))

(defxhle "libHttpClient.GDK.dll" "HCTraceImplMessage"
  (progn
    ;; the trace level is Off, so a message above Off is dropped; a message at Off passes the shim's filter
    ;; and needs its format (a guest varargs printf), which this file does not format
    (when (and (/= area 0) (/= format 0) (= level 0))
      (say 0 "xhttp: a trace message at level Off needs a format: not written"))
    nil))

(defxhle "libHttpClient.GDK.dll" "HCTraceSetEtwEnabled"
  0)
