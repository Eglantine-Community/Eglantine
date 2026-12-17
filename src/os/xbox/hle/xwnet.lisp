;;;; xwnet.lisp - ws2_32.dll and winhttp.dll, offline: every address refused, every name unanswered, no WinHTTP session.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (src/runtime/hle_api.cpp, commit 04b83c3, the shim's offline policy; read for facts only):
;;;; - A socket address is reachable only when it is loopback (127.0.0.0/8 or ::1). A host name is reachable when it
;;;;   is empty, "localhost" or an IP literal. A reverse lookup is answered only for loopback. A name-space query
;;;;   (WSALookupServiceBegin) is refused. bind narrows an unspecified address to loopback.
;;;; - Refusals: an address off the machine is WSAENETUNREACH (10051); a name that would need a lookup is
;;;;   WSAHOST_NOT_FOUND (11001); a bind to an address that is not this machine is WSAEADDRNOTAVAIL (10049); an
;;;;   unknown service is WSA_SERVICE_NOT_FOUND (10108); WSAIoctl with SIO_GET_MULTIPLE_EXTENSION_FUNCTION_POINTER
;;;;   is WSAEINVAL (10022). WinHTTP: a server that is not loopback is ERROR_WINHTTP_CANNOT_CONNECT (12029); proxy
;;;;   auto-detection fails with ERROR_WINHTTP_AUTODETECTION_FAILED (12180); the proxy option is ignored there.
;;;; - Codes and signatures: [MSWINSOCK] (the Winsock functions), [MSWSAERR] (the WSAE codes), [MSWINHTTP] (the WinHTTP
;;;;   functions), [MSWINERR] (the Win32 codes). Edition not pinned; from memory, not fetched *(unverified)*.
;;;;   The x64 argument passing is [MSX64ABI] (hle.lisp's :win64).
;;;;
;;;; Ours: there is no socket layer and no resolver here, so nothing reaches the network and no socket exists.
;;;; - Every SOCKET is invalid (no socket table). A call that takes an address answers with the error of the address
;;;;   (below), as the shim does; a call that would act on a socket, and has no address error, fails with WSAENOTSOCK
;;;;   (10038). A send, a connect, a bind or a WSAIoctl never returns success here.
;;;; - Address class (xwnet-addr-class): 0 none (a null pointer, a negative length, or shorter than the family's
;;;;   sockaddr), 1 another family, 2 off the machine, 3 loopback, 4 unspecified (0.0.0.0 or ::).
;;;;   connect, WSAConnect, WSAJoinLeaf, sendto and WSASendTo: 0 WSAEFAULT (10014), 1 WSAEAFNOSUPPORT (10047),
;;;;   2 and 4 WSAENETUNREACH, 3 WSAECONNREFUSED (10061): nothing listens on a loopback port here.
;;;;   bind: 0 WSAEFAULT, 1 WSAEAFNOSUPPORT, 2 WSAEADDRNOTAVAIL, 3 and 4 WSAENOTSOCK (the shim's loopback bind needs
;;;;   a socket, which this machine has none of).
;;;; - Names (xwnet-name-kind): 0 none (null or empty) -> WSAEINVAL (10022); 1 loopback -> WSAECONNREFUSED; 2 an IP
;;;;   literal off the machine -> WSAENETUNREACH; 3 any other name -> WSAHOST_NOT_FOUND (11001). The text is read from
;;;;   the title's memory up to 256 characters; a longer one is a name.
;;;; - Lookups (getaddrinfo, GetAddrInfoW, gethostbyname, gethostbyaddr): every lookup fails with WSAHOST_NOT_FOUND.
;;;;   GAP (named): a loopback or literal lookup could be answered from a table, but getaddrinfo's ADDRINFO records and
;;;;   gethostbyname's HOSTENT are not built here, so they are refused as the shim refuses a name it cannot resolve.
;;;; - getnameinfo, GetNameInfoW: IPv4 only. The host is the numeric dotted address (never a name, since there is no
;;;;   reverse lookup; a loopback address gets the numeric form too), the service the decimal port (no services file).
;;;;   NI_NAMEREQD (4) without NI_NUMERICHOST (2) is WSAHOST_NOT_FOUND. A buffer too small is WSAEFAULT (10014)
;;;;   *(unverified: the Windows code for a short buffer is not confirmed)*. An IPv6 address is WSAEAFNOSUPPORT: its text
;;;;   form (zero compression) is not written here (GAP, named). Both host and serv null is WSAEINVAL (unverified).
;;;; - Last error: *xwnet-err* is the thread's last error. WSAGetLastError and GetLastError are one value on Windows
;;;;   *(unverified)*. Neither getter is in src/os/xbox/gen/exports.lisp, so no body here reads it: a title that imports
;;;;   WSAGetLastError binds to the table's stub (GAP, named; the lead decides whether to add it).
;;;; - Notes: the first refusal of each kind is said once on stdout (say), with no name (a name is not a run-time string).
;;;;
;;;; WinHTTP: no session object exists, so WinHttpOpen returns NULL with ERROR_NOT_SUPPORTED (50) *(unverified: a
;;;; session that cannot be created offline; Blackwall returns a session with the proxy forced off)*. WinHttpConnect
;;;; is then always 12029 and WinHttpSetOption, given any handle, is ERROR_INVALID_HANDLE (6), since no handle is valid.
;;;;
;;;; xwnet-reset clears the last error and the said-once bits (dispatch.lisp).

(in-package :os.xbox)

(defconstant +wsa-efault+ 10014)
(defconstant +wsa-einval+ 10022)
(defconstant +wsa-enotsock+ 10038)
(defconstant +wsa-eafnosupport+ 10047)
(defconstant +wsa-eaddrnotavail+ 10049)
(defconstant +wsa-enetunreach+ 10051)
(defconstant +wsa-econnrefused+ 10061)
(defconstant +wsa-service-not-found+ 10108)
(defconstant +wsa-host-not-found+ 11001)
(defconstant +werr-invalid-handle+ 6)
(defconstant +werr-not-supported+ 50)
(defconstant +werr-winhttp-cannot-connect+ 12029)
(defconstant +werr-winhttp-autodetect+ 12180)

(declaim (type u32 *xwnet-err* *xwnet-noted*) (type (simple-array u8 (64)) *xwnet-txt*))
(defparameter *xwnet-err* 0)
(defparameter *xwnet-noted* 0)
(defparameter *xwnet-txt* (make-array 64 :element-type 'u8 :initial-element 0))

(defun xwnet-reset ()
  (setq *xwnet-err* 0 *xwnet-noted* 0)
  nil)

(defmacro xwnet-once (bit text)
  "TEXT said on stdout the first time BIT is set in *XWNET-NOTED*"
  `(when (= (logand *xwnet-noted* ,bit) 0)
     (setq *xwnet-noted* (logior *xwnet-noted* ,bit))
     (say 0 ,text)))

(defun xwnet-set-error (code)
  "the thread's last error becomes CODE, which is returned"
  (declare (type u32 code))
  (setq *xwnet-err* code)
  code)

(defun xwnet-refuse (err)
  "a call refused with ERR: said once, the last error set, ERR returned"
  (declare (type u32 err))
  (xwnet-once 1 "xwnet: a socket or name call refused offline (no socket layer, no resolver)")
  (xwnet-set-error err))

;;; ---- the characters of a guest text (8-bit, or 16-bit when WIDE is 1) ---------------------------

(defun xwnet-unit (ea wide k)
  "character K of the text at EA"
  (declare (type u64 ea k) (type u8 wide))
  (if (= wide 1) (mem-read 16 (+ ea (* 2 k)) :le) (mem-read 8 (+ ea k))))

(defun xwnet-lower (u)
  "the ASCII letter U in lower case"
  (declare (type u64 u))
  (if (and (>= u 65) (<= u 90)) (+ u 32) u))

(defmacro xwnet-text-at (ea wide text ci whole)
  "t when the characters at EA spell TEXT (lower case; ASCII case folded when CI), and a NUL follows when WHOLE"
  (let ((e (gensym "EA")) (w (gensym "W")))
    `(let ((,e ,ea) (,w ,wide))
       (and ,@(loop for ch across text for k from 0
                    collect `(= ,(if ci `(xwnet-lower (xwnet-unit ,e ,w ,k)) `(xwnet-unit ,e ,w ,k))
                                ,(char-code ch)))
            ,@(when whole `((= (xwnet-unit ,e ,w ,(length text)) 0)))))))

(defun xwnet-text-len (ea wide)
  "the characters before the NUL at EA, at most 256 (256 when there is none)"
  (declare (type u64 ea) (type u8 wide))
  (let ((n 0))
    (declare (type u64 n))
    (loop while (and (< n 256) (/= (xwnet-unit ea wide n) 0)) do (setq n (+ n 1)))
    n))

(defun xwnet-plain-p (ea wide)
  "t when the text at EA is not empty and holds only digits and dots"
  (declare (type u64 ea) (type u8 wide))
  (let ((n (xwnet-text-len ea wide)) (ok t))
    (declare (type u64 n))
    (dotimes (k n)
      (let ((u (xwnet-unit ea wide k)))
        (unless (or (and (>= u 48) (<= u 57)) (= u 46)) (setq ok nil))))
    (and ok (> n 0))))

(defun xwnet-colon-p (ea wide)
  "t when the text at EA holds a colon (an IPv6 literal's form)"
  (declare (type u64 ea) (type u8 wide))
  (let ((n (xwnet-text-len ea wide)) (found nil))
    (declare (type u64 n))
    (dotimes (k n)
      (when (= (xwnet-unit ea wide k) 58) (setq found t)))
    found))

(defun xwnet-name-kind (ea wide)
  "the host name at EA: 0 none (null or empty), 1 loopback (localhost, 127/8, ::1), 2 an IP literal off the machine,
   3 any other name"
  (declare (type u64 ea) (type u8 wide))
  (cond ((= ea 0) 0)
        ((= (xwnet-text-len ea wide) 0) 0)
        ((or (xwnet-text-at ea wide "localhost" t t)
             (xwnet-text-at ea wide "::1" nil t)
             (and (xwnet-plain-p ea wide) (xwnet-text-at ea wide "127." nil nil)))
         1)
        ((or (xwnet-plain-p ea wide) (xwnet-colon-p ea wide)) 2)
        (t 3)))

(defun xwnet-name-error (kind)
  "the error of a connect to a name of KIND"
  (declare (type u32 kind))
  (cond ((= kind 0) +wsa-einval+)
        ((= kind 1) +wsa-econnrefused+)
        ((= kind 2) +wsa-enetunreach+)
        (t +wsa-host-not-found+)))

;;; ---- socket addresses ----------------------------------------------------------------------------

(defun xwnet-zero-p (ea n)
  "t when the N bytes at EA are all zero"
  (declare (type u64 ea n))
  (let ((ok t))
    (dotimes (i n)
      (unless (= (mem-read 8 (+ ea i)) 0) (setq ok nil)))
    ok))

(defun xwnet-v6-loopback-p (sa)
  "t when the sockaddr_in6 at SA is ::1"
  (declare (type u64 sa))
  (and (xwnet-zero-p (+ sa 8) 15) (= (mem-read 8 (+ sa 23)) 1)))

(defun xwnet-addr-class (sa len)
  "the class of the socket address of LEN bytes at SA: 0 none, 1 another family, 2 off the machine, 3 loopback,
   4 unspecified (see the header)"
  (declare (type u64 sa len))
  (let ((fam (if (or (= sa 0) (>= len #x80000000) (< len 2)) 0 (mem-read 16 sa :le))))
    (declare (type u64 fam))
    (cond ((or (= sa 0) (>= len #x80000000) (< len 2)) 0)
          ((and (= fam 2) (>= len 16))
           (cond ((= (mem-read 8 (+ sa 4)) 127) 3)
                 ((xwnet-zero-p (+ sa 4) 4) 4)
                 (t 2)))
          ((and (= fam 23) (>= len 28))
           (cond ((xwnet-v6-loopback-p sa) 3)
                 ((xwnet-zero-p (+ sa 8) 16) 4)
                 (t 2)))
          ((or (= fam 2) (= fam 23)) 0)
          (t 1))))

(defun xwnet-connect-error (class)
  "the error of an address of CLASS in connect, WSAConnect, WSAJoinLeaf, sendto and WSASendTo"
  (declare (type u32 class))
  (cond ((= class 0) +wsa-efault+)
        ((= class 1) +wsa-eafnosupport+)
        ((= class 3) +wsa-econnrefused+)
        (t +wsa-enetunreach+)))

(defun xwnet-bind-error (class)
  "the error of an address of CLASS in bind"
  (declare (type u32 class))
  (cond ((= class 0) +wsa-efault+)
        ((= class 1) +wsa-eafnosupport+)
        ((= class 2) +wsa-eaddrnotavail+)
        (t +wsa-enotsock+)))

(defun xwnet-send-error (to len)
  "the error of sendto to the address TO (a null TO has no socket to send from: WSAENOTSOCK)"
  (declare (type u64 to len))
  (if (= to 0)
      (xwnet-refuse +wsa-enotsock+)
      (xwnet-refuse (xwnet-connect-error (xwnet-addr-class to len)))))

(defun xwnet-list-connect (list-ea)
  "WSAConnectByList: FALSE. The error is the last address's. A SOCKET_ADDRESS_LIST is a count (int) then 16-byte
   entries from offset 8: the address pointer and its int length."
  (declare (type u64 list-ea))
  (cond ((= list-ea 0) (xwnet-refuse +wsa-efault+) 0)
        (t (let ((n (mem-read 32 list-ea :le)))
             (declare (type u64 n))
             (cond ((or (= n 0) (>= n #x80000000)) (xwnet-refuse +wsa-einval+) 0)
                   (t (let* ((tail (+ list-ea 8 (* 16 (- n 1))))
                             (class (xwnet-addr-class (mem-read 64 tail :le) (mem-read 32 (+ tail 8) :le))))
                        (xwnet-refuse (xwnet-connect-error class))
                        0)))))))

(defun xwnet-lookup-refused (result)
  "a name lookup: no resolver offline; the result pointer, when given, is NULL; WSAHOST_NOT_FOUND"
  (declare (type u64 result))
  (when (/= result 0) (mem-write 64 result 0 :le))
  (xwnet-refuse +wsa-host-not-found+))

;;; ---- the numeric text of getnameinfo ---------------------------------------------------------------

(defun xwnet-dec-count (v)
  "the decimal digits of V (1 to 5)"
  (declare (type u64 v))
  (cond ((>= v 10000) 5) ((>= v 1000) 4) ((>= v 100) 3) ((>= v 10) 2) (t 1)))

(defun xwnet-fmt-dec (v base)
  "the decimal digits of V in the text buffer from BASE -> their count"
  (declare (type u64 v) (type u32 base))
  (let* ((nd (xwnet-dec-count v)) (x v))
    (declare (type u32 nd) (type u64 x))
    (dotimes (i nd)
      (setf (aref *xwnet-txt* (+ base (- nd 1 i))) (wrap 8 (+ 48 (mod x 10))))
      (setq x (floor x 10)))
    nd))

(defun xwnet-fmt-ipv4 (sa)
  "the dotted address of the sockaddr_in at SA in the text buffer from 0 -> its length"
  (declare (type u64 sa))
  (let ((pos 0))
    (declare (type u32 pos))
    (dotimes (i 4)
      (when (> i 0)
        (setf (aref *xwnet-txt* pos) 46)
        (setq pos (+ pos 1)))
      (setq pos (+ pos (xwnet-fmt-dec (mem-read 8 (+ sa 4 i)) pos))))
    pos))

(defun xwnet-fmt-port (sa)
  "the port of the sockaddr_in at SA (network order) in decimal in the text buffer from 32 -> its length"
  (declare (type u64 sa))
  (xwnet-fmt-dec (+ (* 256 (mem-read 8 (+ sa 2))) (mem-read 8 (+ sa 3))) 32))

(defun xwnet-put-txt (ea wide base n)
  "the N characters of the text buffer from BASE at EA (WIDE 1: 16-bit), then a NUL"
  (declare (type u64 ea n) (type u8 wide) (type u32 base))
  (dotimes (i n)
    (let ((c (aref *xwnet-txt* (+ base i))))
      (if (= wide 1)
          (mem-write 16 (+ ea (* 2 i)) (wrap 16 c) :le)
          (mem-write 8 (+ ea i) c))))
  (let ((z (+ ea (if (= wide 1) (* 2 n) n))))
    (if (= wide 1)
        (mem-write 16 z 0 :le)
        (mem-write 8 z 0))))

(defun xwnet-nameinfo (sa sa-len host host-len serv serv-len flags wide)
  "getnameinfo (WIDE 0) and GetNameInfoW (WIDE 1): the numeric host and port, or the error (set too)"
  (declare (type u64 sa sa-len host host-len serv serv-len flags) (type u8 wide))
  (let* ((class (xwnet-addr-class sa sa-len))
         (fail (cond ((and (= host 0) (= serv 0)) +wsa-einval+)
                     ((= class 0) +wsa-efault+)
                     ((= class 1) +wsa-eafnosupport+)
                     ((/= (mem-read 16 sa :le) 2) +wsa-eafnosupport+)
                     ((and (/= host 0) (/= (logand flags 4) 0) (= (logand flags 2) 0)) +wsa-host-not-found+)
                     (t 0))))
    (declare (type u32 class fail))
    (cond ((/= fail 0) (xwnet-set-error fail))
          (t (let ((hn (if (= host 0) 0 (xwnet-fmt-ipv4 sa)))
                   (sn (if (= serv 0) 0 (xwnet-fmt-port sa))))
               (declare (type u32 hn sn))
               (cond ((and (/= host 0) (< host-len (+ hn 1))) (xwnet-set-error +wsa-efault+))
                     ((and (/= serv 0) (< serv-len (+ sn 1))) (xwnet-set-error +wsa-efault+))
                     (t (when (/= host 0) (xwnet-put-txt host wide 0 hn))
                        (when (/= serv 0) (xwnet-put-txt serv wide 32 sn))
                        0)))))))

;;; ---- ws2_32.dll -----------------------------------------------------------------------------------------

(defxhle "ws2_32.dll" "connect" :ret :i32 :args ((sock :u64) (sa :addr) (sa-len :i32))
  (progn (xwnet-refuse (xwnet-connect-error (xwnet-addr-class sa sa-len))) -1))

(defxhle "ws2_32.dll" "WSAConnect" :ret :i32
  :args ((sock :u64) (sa :addr) (sa-len :i32) (caller :addr) (callee :addr) (sqos :addr) (gqos :addr))
  (progn (xwnet-refuse (xwnet-connect-error (xwnet-addr-class sa sa-len))) -1))

(defxhle "ws2_32.dll" "WSAConnectByNameA" :ret :i32
  :args ((sock :u64) (node :addr) (service :addr) (local-len :addr) (local :addr) (remote-len :addr)
         (remote :addr) (timeout :addr) (reserved :addr))
  (progn (xwnet-refuse (xwnet-name-error (xwnet-name-kind node 0))) 0))

(defxhle "ws2_32.dll" "WSAConnectByNameW" :ret :i32
  :args ((sock :u64) (node :addr) (service :addr) (local-len :addr) (local :addr) (remote-len :addr)
         (remote :addr) (timeout :addr) (reserved :addr))
  (progn (xwnet-refuse (xwnet-name-error (xwnet-name-kind node 1))) 0))

(defxhle "ws2_32.dll" "WSAConnectByList" :ret :i32
  :args ((sock :u64) (addr-list :addr) (local-len :addr) (local :addr) (remote-len :addr) (remote :addr)
         (timeout :addr) (reserved :addr))
  (xwnet-list-connect addr-list))

(defxhle "ws2_32.dll" "WSAJoinLeaf" :ret :u64
  :args ((sock :u64) (sa :addr) (sa-len :i32) (caller :addr) (callee :addr) (sqos :addr) (gqos :addr) (flags :u32))
  (progn (xwnet-refuse (xwnet-connect-error (xwnet-addr-class sa sa-len))) #xFFFFFFFFFFFFFFFF))

(defxhle "ws2_32.dll" "WSAIoctl" :ret :i32
  :args ((sock :u64) (code :u32) (in-buf :addr) (in-len :u32) (out-buf :addr) (out-len :u32)
         (returned :addr) (overlapped :addr) (completion :addr))
  (progn (if (= code #xC8000024) (xwnet-refuse +wsa-einval+) (xwnet-refuse +wsa-enotsock+)) -1))

(defxhle "ws2_32.dll" "sendto" :ret :i32
  :args ((sock :u64) (buf :addr) (buf-len :i32) (flags :i32) (to :addr) (to-len :i32))
  (progn (xwnet-send-error to to-len) -1))

(defxhle "ws2_32.dll" "WSASendTo" :ret :i32
  :args ((sock :u64) (buffers :addr) (buf-count :u32) (sent :addr) (flags :u32) (to :addr) (to-len :i32)
         (overlapped :addr) (completion :addr))
  (progn (xwnet-send-error to to-len) -1))

(defxhle "ws2_32.dll" "bind" :ret :i32 :args ((sock :u64) (sa :addr) (sa-len :i32))
  (progn (xwnet-refuse (xwnet-bind-error (xwnet-addr-class sa sa-len))) -1))

(defxhle "ws2_32.dll" "getaddrinfo" :ret :i32 :args ((node :addr) (service :addr) (hints :addr) (result :addr))
  (xwnet-lookup-refused result))

(defxhle "ws2_32.dll" "GetAddrInfoW" :ret :i32 :args ((node :addr) (service :addr) (hints :addr) (result :addr))
  (xwnet-lookup-refused result))

(defxhle "ws2_32.dll" "gethostbyname" :ret :addr :args ((name :addr))
  (progn (xwnet-lookup-refused 0) 0))

(defxhle "ws2_32.dll" "gethostbyaddr" :ret :addr :args ((addr :addr) (addr-len :i32) (family :i32))
  (progn (xwnet-lookup-refused 0) 0))

(defxhle "ws2_32.dll" "getnameinfo" :ret :i32
  :args ((sa :addr) (sa-len :i32) (host :addr) (host-len :u32) (serv :addr) (serv-len :u32) (flags :i32))
  (xwnet-nameinfo sa sa-len host host-len serv serv-len flags 0))

(defxhle "ws2_32.dll" "GetNameInfoW" :ret :i32
  :args ((sa :addr) (sa-len :i32) (host :addr) (host-len :u32) (serv :addr) (serv-len :u32) (flags :i32))
  (xwnet-nameinfo sa sa-len host host-len serv serv-len flags 1))

(defxhle "ws2_32.dll" "WSALookupServiceBeginA" :ret :i32 :args ((restrictions :addr) (flags :u32) (lookup :addr))
  (progn (xwnet-refuse +wsa-service-not-found+) -1))

(defxhle "ws2_32.dll" "WSALookupServiceBeginW" :ret :i32 :args ((restrictions :addr) (flags :u32) (lookup :addr))
  (progn (xwnet-refuse +wsa-service-not-found+) -1))

;;; ---- winhttp.dll ----------------------------------------------------------------------------------------

(defxhle "winhttp.dll" "WinHttpConnect" :ret :addr
  :args ((session :addr) (server :addr) (port :u16) (reserved :u32))
  (progn (xwnet-once 2 "xwnet: an HTTP connection refused offline (WinHTTP: cannot connect, ERROR_WINHTTP_CANNOT_CONNECT)")
         (xwnet-set-error +werr-winhttp-cannot-connect+)
         0))

(defxhle "winhttp.dll" "WinHttpOpen" :ret :addr
  :args ((agent :addr) (access :u32) (proxy :addr) (bypass :addr) (flags :u32))
  (progn (xwnet-once 4 "xwnet: no WinHTTP session offline (WinHttpOpen fails with ERROR_NOT_SUPPORTED)")
         (xwnet-set-error +werr-not-supported+)
         0))

(defxhle "winhttp.dll" "WinHttpSetOption" :ret :i32
  :args ((handle :addr) (option :u32) (buffer :addr) (buffer-len :u32))
  (progn (xwnet-set-error +werr-invalid-handle+) 0))

(defxhle "winhttp.dll" "WinHttpDetectAutoProxyConfigUrl" :ret :i32 :args ((flags :u32) (url :addr))
  (progn (xwnet-once 8 "xwnet: proxy auto-detection refused offline (WPAD)")
         (xwnet-set-error +werr-winhttp-autodetect+)
         0))

(defxhle "winhttp.dll" "WinHttpGetProxyForUrl" :ret :i32
  :args ((session :addr) (url :addr) (options :addr) (info :addr))
  (progn (xwnet-once 8 "xwnet: proxy auto-detection refused offline (WPAD)")
         (xwnet-set-error +werr-winhttp-autodetect+)
         0))

(defxhle "winhttp.dll" "WinHttpGetProxyForUrlEx" :ret :u32
  :args ((resolver :addr) (url :addr) (options :addr) (context :addr))
  (progn (xwnet-once 8 "xwnet: proxy auto-detection refused offline (WPAD)")
         +werr-winhttp-autodetect+))
