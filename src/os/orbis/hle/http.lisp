;;;; http.lisp - libSceHttp, libSceHttp2 and libSceSsl as an offline console has them.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The console here has no network past its loopback and no PSN sign-in,
;;;; so no request reaches a server. The libraries' set-up works all the
;;;; same: contexts, templates, requests and cookie boxes are made and kept
;;;; as handles, their options checked and taken; a request sent fails
;;;; with the library's error, and what asks for its answer gets that
;;;; error again. libSceSsl has no certificates: the CA list is empty.
;;;; libSceHttp's URI calls are whole: sceHttpUriParse splits a URI
;;;; (RFC 3986's generic syntax [RFC3986], the dot segments of its path
;;;; removed as 5.2.4 says) into a SceHttpUriElement and the caller's
;;;; pool; sceHttpUriEscape escapes what is not unreserved (2.3) as %XX.
;;;;
;;;; The error codes, the structures, the arguments and their checks are
;;;; those [ANYPS5] core/libs/prx/libSceHttp, libSceHttp2 and libSceSsl
;;;; (Export.cpp) and [KYTYPS5] src/libs/libHttp2.cpp give. A send fails
;;;; with libSceHttp2's TIMEOUT, as KytyPS5's does.

(in-package :os.orbis)

;;; ---- libSceHttp ---------------------------------------------------------------------------------

(defconstant +http-error-out-of-memory+ #x80431022)
(defconstant +http-error-invalid-id+ #x80431100)
(defconstant +http-error-invalid-value+ #x804311FE)
(defconstant +http-error-invalid-url+ #x80433060)

(defconstant +http-contexts+ 8)
(declaim (type (simple-array u64 (8)) *http-ctx-used*))
(defparameter *http-ctx-used* (make-array 8 :element-type 'u64 :initial-element 0))

;; sceHttpInit and sceHttpTerm: http1.lisp

;;; The URI's parts. SceHttpUriElement (80 bytes): opaque (s32) at 0; the pointers scheme 8, username
;;; 16, password 24, hostname 32, path 40, query 48, fragment 56; port (u16) at 64; reserved. Each
;;; part is a NUL-ended copy in the pool, in that order, an absent one empty; the query keeps its '?',
;;; the fragment its '#'. The path's room is its length as written (its dot segments removed in place).
;;; A scheme of http or https with no port gives 80 or 443.

(declaim (type (simple-array u64 (7)) *uri-start* *uri-len*))
(defparameter *uri-start* (make-array 7 :element-type 'u64 :initial-element 0))   ; in the source
(defparameter *uri-len* (make-array 7 :element-type 'u64 :initial-element 0))
(defconstant +uri-scheme+ 0)
(defconstant +uri-user+ 1)
(defconstant +uri-password+ 2)
(defconstant +uri-host+ 3)
(defconstant +uri-path+ 4)
(defconstant +uri-query+ 5)
(defconstant +uri-fragment+ 6)
(declaim (type u64 *uri-port*))
(defparameter *uri-port* 0)

;; T when the bytes at EA are those of the lower-case literal S, ignoring ASCII case
(defmacro bytes-equal-ci-lit (ea s)
  (let ((e (gensym "EA")))
    `(let ((,e ,ea))
       (and ,@(loop for c across s for k from 0
                    collect `(= (logior (mem-read 8 (+ ,e ,k)) 32) ,(char-code c)))))))


(defun uri-alpha-p (c) (declare (type u64 c)) (or (and (>= c 65) (<= c 90)) (and (>= c 97) (<= c 122))))
(defun uri-alnum-p (c) (declare (type u64 c)) (or (uri-alpha-p c) (and (>= c 48) (<= c 57))))
(defun uri-userinfo-p (c)
  "a byte of userinfo: unreserved, sub-delims, ':' and '%'"
  (declare (type u64 c))
  (or (uri-alnum-p c)
      (= c 45) (= c 46) (= c 95) (= c 126) (= c 33) (= c 36) (= c 37) (and (>= c 38) (<= c 44))
      (= c 58) (= c 59) (= c 61)))
(defun uri-end-p (c) "the end of a path: NUL, '?' or '#'" (declare (type u64 c)) (or (= c 0) (= c 63) (= c 35)))
(defun uri-unreserved-p (c) (declare (type u64 c)) (or (uri-alnum-p c) (= c 45) (= c 95) (= c 46) (= c 126)))

(defun uri-part (k start len)
  (declare (type u64 k start len))
  (setf (aref *uri-start* k) start (aref *uri-len* k) len))

(defun uri-split (src)
  "the parts of the URI at SRC into *URI-START* and *URI-LEN* -> 0 (not opaque), 1 (opaque), or 2
   when it is no URI; *URI-PORT* the port written, or #xFFFFFFFF"
  (declare (type u64 src))
  (dotimes (k 7) (uri-part k src 0))
  (setq *uri-port* #xFFFFFFFF)
  (let ((i 0) (bad 0) (opaque 0))
    (declare (type u64 i bad opaque))
    ;; the scheme, then ':'
    (loop while (let ((c (mem-read 8 (+ src i))))
                  (if (= i 0) (or (uri-alpha-p c) (= c 43) (= c 45) (= c 46))
                      (or (uri-alnum-p c) (= c 43) (= c 45) (= c 46))))
          do (setq i (+ i 1)))
    (if (or (= i 0) (/= (mem-read 8 (+ src i)) 58))
        (setq bad 1)
        (progn (uri-part +uri-scheme+ src i) (setq i (+ i 1))))
    (when (= bad 0)
      (if (and (= (mem-read 8 (+ src i)) 47) (= (mem-read 8 (+ src i 1)) 47))
          ;; the authority: [userinfo@]host[:port]
          (let ((a (+ src i 2)) (j 0) (colon 0))
            (declare (type u64 a j colon))
            (loop while (uri-userinfo-p (mem-read 8 (+ a j))) do
              (when (and (= colon 0) (= (mem-read 8 (+ a j)) 58)) (setq colon (+ j 1)))
              (setq j (+ j 1)))
            (if (= (mem-read 8 (+ a j)) 64)                                         ; @
                (progn (if (= colon 0)
                           (uri-part +uri-user+ a j)
                           (progn (uri-part +uri-user+ a (- colon 1)) (uri-part +uri-password+ (+ a colon) (- j colon))))
                       (setq a (+ a j 1)))
                (setq j 0))
            ;; the host: [...] or a name of letters, digits, '-', '.', '_', not starting with '.'
            (setq j 0)
            (if (= (mem-read 8 a) 91)
                (progn (loop while (and (/= (mem-read 8 (+ a j)) 93) (/= (mem-read 8 (+ a j)) 0)) do (setq j (+ j 1)))
                       (if (= (mem-read 8 (+ a j)) 93) (setq j (+ j 1)) (setq bad 1)))
                (progn (when (= (mem-read 8 a) 46) (setq bad 1))
                       (loop while (let ((c (mem-read 8 (+ a j)))) (or (uri-alnum-p c) (= c 45) (= c 46) (= c 95)))
                             do (setq j (+ j 1)))))
            (uri-part +uri-host+ a j)
            (setq i (+ a j))
            ;; the port: at most 5 digits, not above 65535
            (when (and (= bad 0) (= (mem-read 8 i) 58))
              (let ((p 0) (n 0))
                (declare (type u64 p n))
                (setq i (+ i 1))
                (loop while (and (>= (mem-read 8 i) 48) (<= (mem-read 8 i) 57)) do
                  (setq p (+ (* p 10) (- (mem-read 8 i) 48)) n (+ n 1) i (+ i 1)))
                (if (or (= n 0) (> n 5) (> p 65535)) (setq bad 1) (setq *uri-port* p))))
            (setq i (- i src))
            (unless (or (uri-end-p (mem-read 8 (+ src i))) (= (mem-read 8 (+ src i)) 47)) (setq bad 1)))
          (setq opaque 1)))
    (when (= bad 0)
      (let ((j 0))
        (declare (type u64 j))
        (loop while (not (uri-end-p (mem-read 8 (+ src i j)))) do (setq j (+ j 1)))
        (uri-part +uri-path+ (+ src i) j)
        (setq i (+ i j))
        (when (= (mem-read 8 (+ src i)) 63)
          (setq j 0)
          (loop while (and (/= (mem-read 8 (+ src i j)) 0) (/= (mem-read 8 (+ src i j)) 35)) do (setq j (+ j 1)))
          (uri-part +uri-query+ (+ src i) j)
          (setq i (+ i j)))
        (when (= (mem-read 8 (+ src i)) 35)
          (uri-part +uri-fragment+ (+ src i) (cstr-len (wrap 32 (+ src i)) 65536)))))
    (if (= bad 1) 2 opaque)))

(defun uri-drop-segment (buf o)
  "the output's end O less its last segment (from its last '/') -> the new end"
  (declare (type u64 buf o))
  (let ((k o))
    (declare (type u64 k))
    (loop while (and (> k 0) (/= (mem-read 8 (+ buf k -1)) 47)) do (setq k (- k 1)))
    (if (> k 0) (- k 1) 0)))

(defun uri-at (buf n i k)
  "the byte I + K of the N bytes at BUF, or 0 past them"
  (declare (type u64 buf n i k))
  (if (< (+ i k) n) (mem-read 8 (+ buf i k)) 0))

(defun uri-remove-dots (buf n)
  "RFC 3986 5.2.4 on the N-byte path at BUF, in place -> its new length"
  (declare (type u64 buf n))
  (let ((i 0) (o 0))
    (declare (type u64 i o))
    (progn
      (loop while (< i n) do
        (cond
          ;; A: "../" or "./"
          ((and (= (uri-at buf n i 0) 46) (= (uri-at buf n i 1) 46) (= (uri-at buf n i 2) 47)) (setq i (+ i 3)))
          ((and (= (uri-at buf n i 0) 46) (= (uri-at buf n i 1) 47)) (setq i (+ i 2)))
          ;; B: "/./" or "/." at the end -> "/"
          ((and (= (uri-at buf n i 0) 47) (= (uri-at buf n i 1) 46) (= (uri-at buf n i 2) 47)) (setq i (+ i 2)))
          ((and (= (uri-at buf n i 0) 47) (= (uri-at buf n i 1) 46) (= (+ i 2) n)) (mem-write 8 (+ buf i 1) 47) (setq i (+ i 1)))
          ;; C: "/../" or "/.." at the end -> "/", the last segment dropped
          ((and (= (uri-at buf n i 0) 47) (= (uri-at buf n i 1) 46) (= (uri-at buf n i 2) 46) (= (uri-at buf n i 3) 47)) (setq i (+ i 3) o (uri-drop-segment buf o)))
          ((and (= (uri-at buf n i 0) 47) (= (uri-at buf n i 1) 46) (= (uri-at buf n i 2) 46) (= (+ i 3) n))
           (mem-write 8 (+ buf i 2) 47) (setq i (+ i 2) o (uri-drop-segment buf o)))
          ;; D: "." or ".." alone
          ((or (and (= (uri-at buf n i 0) 46) (= (+ i 1) n)) (and (= (uri-at buf n i 0) 46) (= (uri-at buf n i 1) 46) (= (+ i 2) n))) (setq i n))
          ;; E: the first segment, with its '/', to the output
          (t (mem-write 8 (+ buf o) (mem-read 8 (+ buf i)))
             (setq o (+ o 1) i (+ i 1))
             (loop while (and (< i n) (/= (mem-read 8 (+ buf i)) 47)) do
               (mem-write 8 (+ buf o) (mem-read 8 (+ buf i)))
               (setq o (+ o 1) i (+ i 1)))))))
    o))

;; (*out src pool *require prepare)
(defhle "libSceHttp" "sceHttpUriParse" :ret :i32 :args ((out :addr) (src :addr) (pool :addr) (require :addr) (prepare :usize))
  (cond
    ((= src 0) +http-error-invalid-url+)
    ((and (or (= out 0) (= pool 0)) (= require 0)) +http-error-invalid-value+)
    (t
      (let ((opaque (uri-split src)) (size 0))
        (declare (type u64 opaque size))
        (dotimes (k 7) (setq size (+ size (aref *uri-len* k) 1)))
        (cond
          ((= opaque 2) +http-error-invalid-url+)
          (t
            (unless (= require 0) (mem-write 64 require size :le))
            (cond
              ((or (= out 0) (= pool 0)) 0)
              ((< prepare size) +http-error-out-of-memory+)
              (t
                (guest-zero (wrap 32 out) 80)
                (mem-write 32 out opaque :le)
                (let ((at pool))
                  (declare (type u64 at))
                  (dotimes (k 7)
                    (let ((n (aref *uri-len* k)))
                      (declare (type u64 n))
                      (guest-move (wrap 32 at) (wrap 32 (aref *uri-start* k)) n)
                      (when (= k +uri-path+) (setq n (uri-remove-dots at n)))
                      (mem-write 8 (+ at n) 0)
                      (mem-write 64 (+ out 8 (* 8 k)) at :le)
                      (setq at (+ at (aref *uri-len* k) 1)))))
                (let* ((sc (aref *uri-start* +uri-scheme+)) (sl (aref *uri-len* +uri-scheme+))
                       (port (cond ((/= *uri-port* #xFFFFFFFF) *uri-port*)
                                   ((and (= sl 5) (bytes-equal-ci-lit sc "https")) 443)
                                   ((and (= sl 4) (bytes-equal-ci-lit sc "http")) 80)
                                   (t 0))))
                  (declare (type u64 sc sl port))
                  (mem-write 16 (+ out 64) port :le))
                0))))))))

(defun uri-hex (v) (declare (type u64 v)) (if (< v 10) (+ v 48) (+ v 55)))

;; (*out *require prepare in): IN with every byte that is not unreserved (letters, digits, - . _ ~) as
;; %XX (upper-case hexadecimal), then a NUL; *REQUIRE the bytes needed
(defhle "libSceHttp" "sceHttpUriEscape" :ret :i32 :args ((out :addr) (require :addr) (prepare :usize) (in :addr))
  (if (or (= in 0) (and (= out 0) (= require 0)))
      +http-error-invalid-value+
      (let ((need 1) (n (cstr-len (wrap 32 in) #xFFFFFFFF)))
        (declare (type u64 need n))
        (dotimes (i n) (setq need (+ need (if (uri-unreserved-p (mem-read 8 (+ in i))) 1 3))))
        (unless (= require 0) (mem-write 64 require need :le))
        (cond ((= out 0) 0)
              ((< prepare need) +http-error-out-of-memory+)
              (t (let ((o out))
                   (declare (type u64 o))
                   (dotimes (i n)
                     (let ((c (mem-read 8 (+ in i))))
                       (declare (type u64 c))
                       (if (uri-unreserved-p c)
                           (progn (mem-write 8 o c) (setq o (+ o 1)))
                           (progn (mem-write 8 o 37)
                                  (mem-write 8 (+ o 1) (uri-hex (ash c -4)))
                                  (mem-write 8 (+ o 2) (uri-hex (logand c 15)))
                                  (setq o (+ o 3))))))
                   (mem-write 8 o 0))
                 0)))))

;;; ---- libSceHttp2 --------------------------------------------------------------------------------
;;; One table of handles, ids from 1: contexts, templates (of a context), requests (of a template) and
;;; cookie boxes. An option call takes a template or a request. A request's answer: BEFORE_SEND until it
;;; is sent, then the send's error.

(defconstant +http2-error-not-found+ #x817B1025)
(defconstant +http2-error-before-send+ #x817B1065)
(defconstant +http2-error-timeout+ #x817B1068)
(defconstant +http2-error-invalid-id+ #x817B1100)
(defconstant +http2-error-invalid-value+ #x817B11FE)
(defconstant +http2-error-out-of-memory+ #x817B1022)
(defconstant +http2-error-cookie-pool-small+ #x817B121D)   ; a cookie box's pool under 64 KiB
(defconstant +http2-error-null-pointer+ #x817B1225)

(defconstant +h2-handles+ 128)
(defconstant +h2-context+ 1)
(defconstant +h2-template+ 2)
(defconstant +h2-request+ 3)
(defconstant +h2-cookies+ 4)
(declaim (type (simple-array u64 (128)) *h2-kind* *h2-parent* *h2-result*))
(defparameter *h2-kind* (make-array 128 :element-type 'u64 :initial-element 0))    ; 0 free
(defparameter *h2-parent* (make-array 128 :element-type 'u64 :initial-element 0))  ; its context or template
(defparameter *h2-result* (make-array 128 :element-type 'u64 :initial-element 0))  ; a request's answer

(defun h2-of (id kind)
  "the slot of handle ID when it is of KIND (0: a template or a request), else +h2-handles+"
  (declare (type u64 id kind))
  (if (and (>= id 1) (<= id +h2-handles+)
           (let ((k (aref *h2-kind* (- id 1))))
             (if (= kind 0) (or (= k +h2-template+) (= k +h2-request+)) (= k kind))))
      (- id 1)
      +h2-handles+))

(defun h2-new (kind parent)
  "a new handle of KIND -> its id, or OUT_OF_MEMORY"
  (declare (type u64 kind parent))
  (let ((free +h2-handles+))
    (declare (type u64 free))
    (dotimes (i +h2-handles+) (when (and (= free +h2-handles+) (= (aref *h2-kind* i) 0)) (setq free i)))
    (if (= free +h2-handles+)
        +http2-error-out-of-memory+
        (progn (setf (aref *h2-kind* free) kind (aref *h2-parent* free) parent
                     (aref *h2-result* free) +http2-error-before-send+)
               (+ free 1)))))

(defun h2-free (slot)
  "handle SLOT let go, and what was made of it"
  (declare (type u64 slot))
  (setf (aref *h2-kind* slot) 0)
  (dotimes (i +h2-handles+)
    (when (and (or (= (aref *h2-kind* i) +h2-template+) (= (aref *h2-kind* i) +h2-request+))
               (= (aref *h2-parent* i) slot))
      (h2-free i)))
  0)

(defun h2-option (id)
  "an option of template or request ID taken: 0, or INVALID_ID"
  (declare (type u64 id))
  (if (= (h2-of id 0) +h2-handles+) +http2-error-invalid-id+ 0))

;; sceHttp2Init, CreateTemplate, CreateRequestWithURL, the settings and the cookie boxes: http2.lisp
(defhle "libSceHttp2" "sceHttp2Term" :ret :i32 :args ((ctx :i32))
  (let ((s (h2-of ctx +h2-context+))) (if (= s +h2-handles+) +http2-error-invalid-id+ (h2-free s))))
(defhle "libSceHttp2" "sceHttp2DeleteTemplate" :ret :i32 :args ((tmpl :i32))
  (let ((s (h2-of tmpl +h2-template+))) (if (= s +h2-handles+) +http2-error-invalid-id+ (h2-free s))))
(defhle "libSceHttp2" "sceHttp2DeleteRequest" :ret :i32 :args ((req :i32))
  (let ((s (h2-of req +h2-request+))) (if (= s +h2-handles+) +http2-error-invalid-id+ (h2-free s))))
;; (req name value mode)
(defhle "libSceHttp2" "sceHttp2AddRequestHeader" :ret :i32 :args ((req :i32) (name :addr) (value :addr) (mode :u32))
  (cond ((or (= name 0) (= value 0)) +http2-error-null-pointer+)
        ((= (h2-of req +h2-request+) +h2-handles+) +http2-error-invalid-id+)
        (t 0)))
(defhle "libSceHttp2" "sceHttp2SetRequestContentLength" :ret :i32 :args ((req :i32) (len :u64))
  (if (= (h2-of req +h2-request+) +h2-handles+) +http2-error-invalid-id+ 0))
(defhle "libSceHttp2" "sceHttp2SetRequestNoContentLength" :ret :i32 :args ((id :i32)) (h2-option id))
(defhle "libSceHttp2" "sceHttp2SslEnableOption" :ret :i32 :args ((id :i32) (flags :u32)) (h2-option id))
(defhle "libSceHttp2" "sceHttp2SslDisableOption" :ret :i32 :args ((id :i32) (flags :u32)) (h2-option id))
(defhle "libSceHttp2" "sceHttp2SetSslCallback" :ret :i32 :args ((id :i32) (cb :addr) (arg :addr)) (h2-option id))
(defhle "libSceHttp2" "sceHttp2SetRedirectCallback" :ret :i32 :args ((id :i32) (cb :addr) (arg :addr)) (h2-option id))
(defhle "libSceHttp2" "sceHttp2SetConnectTimeOut" :ret :i32 :args ((id :i32) (usec :u32)) (h2-option id))
(defhle "libSceHttp2" "sceHttp2SetSendTimeOut" :ret :i32 :args ((id :i32) (usec :u32)) (h2-option id))
(defhle "libSceHttp2" "sceHttp2SetRecvTimeOut" :ret :i32 :args ((id :i32) (usec :u32)) (h2-option id))

;; (req postData size): no server can be reached: TIMEOUT, kept as the request's answer
(defhle "libSceHttp2" "sceHttp2SendRequest" :ret :i32 :args ((req :i32) (data :addr) (size :usize))
  (let ((s (h2-of req +h2-request+)))
    (cond ((and (= data 0) (/= size 0)) +http2-error-null-pointer+)
          ((= s +h2-handles+) +http2-error-invalid-id+)
          (t (say 1 "http2: request " (udec req) " sent: no network, TIMEOUT")
             (setf (aref *h2-result* s) +http2-error-timeout+)
             +http2-error-timeout+))))
(defhle "libSceHttp2" "sceHttp2AbortRequest" :ret :i32 :args ((req :i32))
  (if (= (h2-of req +h2-request+) +h2-handles+) +http2-error-invalid-id+ 0))
;; (req *statusCode)
(defhle "libSceHttp2" "sceHttp2GetStatusCode" :ret :i32 :args ((req :i32) (out :addr))
  (let ((s (h2-of req +h2-request+)))
    (cond ((= out 0) +http2-error-null-pointer+)
          (t (mem-write 32 out 0 :le)
             (if (= s +h2-handles+) +http2-error-invalid-id+ (aref *h2-result* s))))))
;; (req *result *contentLength): *RESULT -1, the length 0
(defhle "libSceHttp2" "sceHttp2GetResponseContentLength" :ret :i32 :args ((req :i32) (result :addr) (len :addr))
  (let ((s (h2-of req +h2-request+)))
    (cond ((or (= result 0) (= len 0)) +http2-error-null-pointer+)
          (t (mem-write 32 result 0 :le)
             (mem-write 64 len 0 :le)
             (if (= s +h2-handles+)
                 +http2-error-invalid-id+
                 (progn (mem-write 32 result #xFFFFFFFF :le) (aref *h2-result* s)))))))
;; (req **header *headerSize): NULL and 0
(defhle "libSceHttp2" "sceHttp2GetAllResponseHeaders" :ret :i32 :args ((req :i32) (hdr :addr) (size :addr))
  (let ((s (h2-of req +h2-request+)))
    (cond ((or (= hdr 0) (= size 0)) +http2-error-null-pointer+)
          (t (mem-write 64 hdr 0 :le)
             (mem-write 64 size 0 :le)
             (if (= s +h2-handles+) +http2-error-invalid-id+ (aref *h2-result* s))))))
;; (req data size)
(defhle "libSceHttp2" "sceHttp2ReadData" :ret :i32 :args ((req :i32) (data :addr) (size :usize))
  (let ((s (h2-of req +h2-request+)))
    (cond ((and (= data 0) (/= size 0)) +http2-error-null-pointer+)
          ((= s +h2-handles+) +http2-error-invalid-id+)
          (t (aref *h2-result* s)))))

;;; ---- libSceSsl ----------------------------------------------------------------------------------
;;; Contexts from 1. SceSslCaCerts {certs (SceSslData*), num (size_t), pool}; SceSslMemoryPoolStats
;;; {poolSize, maxInuseSize, currentInuseSize (size_t each), reserved (s32)}: 32 bytes. No certificate
;;; is ever given out, so a call on one names none the library knows.

(defconstant +ssl-error-not-found+ #x8095F004)
(defconstant +ssl-error-invalid-id+ #x8095F006)
(defconstant +ssl-error-invalid-value+ #x8095F007)
(defconstant +ssl-error-invalid-cert+ #x8095F00A)
(defconstant +ssl-error-invalid-arg+ #x8095177A)
(defconstant +ssl-error-out-of-memory+ #x8095F008)

(defconstant +ssl-contexts+ 8)
(declaim (type (simple-array u64 (8)) *ssl-pool*))
(defparameter *ssl-pool* (make-array 8 :element-type 'u64 :initial-element 0))   ; 0 free

(defun ssl-of (ctx)
  "context CTX's slot, or +ssl-contexts+"
  (declare (type u64 ctx))
  (if (and (>= ctx 1) (<= ctx +ssl-contexts+) (/= (aref *ssl-pool* (- ctx 1)) 0)) (- ctx 1) +ssl-contexts+))

;; sceSslInit, sceSslTerm and the connections: ssl.lisp
;; (ctx *stats): a context not known gets zeros
(defhle "libSceSsl" "sceSslGetMemoryPoolStats" :ret :i32 :args ((ctx :i32) (stats :addr))
  (let ((s (ssl-of ctx)))
    (cond ((= stats 0) +ssl-error-invalid-value+)
          (t (guest-zero (wrap 32 stats) 32)
             (if (= s +ssl-contexts+)
                 +ssl-error-invalid-id+
                 (progn (mem-write 64 stats (aref *ssl-pool* s) :le) 0))))))
;; (ctx *caCerts): none: zeros and NOT_FOUND
(defhle "libSceSsl" "sceSslGetCaCerts" :ret :i32 :args ((ctx :i32) (certs :addr))
  (cond ((= certs 0) +ssl-error-invalid-value+)
        ((= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+)
        (t (guest-zero (wrap 32 certs) 24) +ssl-error-not-found+)))
(defhle "libSceSsl" "sceSslFreeCaCerts" :ret :i32 :args ((ctx :i32) (certs :addr))
  (if (= certs 0) +ssl-error-invalid-arg+ (progn (guest-zero (wrap 32 certs) 24) 0)))
;; (ctx cert) -> a name: none
(defhle "libSceSsl" "sceSslGetIssuerName" :ret :addr :args ((ctx :i32) (cert :addr)) 0)
(defhle "libSceSsl" "sceSslGetSubjectName" :ret :addr :args ((ctx :i32) (cert :addr)) 0)
;; (ctx cert *sbuf *len), (ctx cert *pem size)
(defhle "libSceSsl" "sceSslGetSerialNumber" :ret :i32 :args ((ctx :i32) (cert :addr) (buf :addr) (len :addr))
  (if (or (= cert 0) (= buf 0) (= len 0)) +ssl-error-invalid-value+ +ssl-error-invalid-cert+))
(defhle "libSceSsl" "sceSslGetPem" :ret :i32 :args ((ctx :i32) (cert :addr) (pem :addr) (size :addr))
  (if (= cert 0) +ssl-error-invalid-value+ +ssl-error-invalid-cert+))
(defhle "libSceSsl" "sceSslFreeSslCertName" :ret :i32 :args ((ctx :i32) (name :addr)) (if (= name 0) +ssl-error-invalid-value+ 0))
;; (ctx name), (ctx name index *info): a name the library does not know
(defhle "libSceSsl" "sceSslGetNameEntryCount" :ret :i32 :args ((ctx :i32) (name :addr))
  (if (= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+ +ssl-error-invalid-value+))
(defhle "libSceSsl" "sceSslGetNameEntryInfo" :ret :i32 :args ((ctx :i32) (name :addr) (index :i32) (info :addr) (max-oidname-len :usize) (value :addr) (max-value-len :usize) (value-len :addr))
  (if (= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+ +ssl-error-invalid-value+))
