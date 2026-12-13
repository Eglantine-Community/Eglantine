;;;; ssl.lisp - the rest of libSceSsl: contexts, connections that never shake hands, key stubs.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Contexts (1..8) are http.lisp's. A connection (ids from 9, 32 at most) keeps its context, socket,
;;;; verify options (#x3F) and least version (2 SSL 3.0 .. 5 TLS 1.2); one context's end takes its
;;;; connections. No TLS handshake is made here (no server is reached): a connect, read or write on a
;;;; connection whose descriptor is no socket gives the network's EBADF (#x80410109), else
;;;; SOCKET_CLOSED (#x8095170D); a close is 0, the ALPN chosen NULL. Certificates loaded are checked for
;;;; their pointers but not kept, so the CA list stays empty (NOT_FOUND) and a certificate named is
;;;; never known (INVALID_CERT). Facts: [ANYPS5] core/libs/prx/libSceSsl (Export.cpp, SslTypes.hpp): the
;;;; codes, checks and layouts.

(in-package :os.orbis)

(defconstant +ssl-net-badf+ #x80410109)
(defconstant +ssl-socket-closed+ #x8095170D)
(defconstant +ssl-bad-length+ #x80951773)
(defconstant +ssl-no-data+ #x80951771)
(defconstant +sslc-max+ 32)
(defconstant +sslc-base+ 9)
(declaim (type (simple-array u64 (32)) *sslc-ctx* *sslc-sock* *sslc-verify* *sslc-min*))
(defparameter *sslc-ctx* (make-array 32 :element-type 'u64 :initial-element 0))     ; 0 free, else the context id
(defparameter *sslc-sock* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *sslc-verify* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *sslc-min* (make-array 32 :element-type 'u64 :initial-element 0))

(defun sslc-of (id)
  "connection ID's slot, or +sslc-max+"
  (declare (type u64 id))
  (if (and (>= id +sslc-base+) (< id (+ +sslc-base+ +sslc-max+)) (/= (aref *sslc-ctx* (- id +sslc-base+)) 0)) (- id +sslc-base+) +sslc-max+))
(defmacro with-sslc ((id) &body body)
  `(let ((c (sslc-of ,id))) (declare (type u64 c)) (if (= c +sslc-max+) +ssl-error-invalid-id+ (progn ,@body))))

;; (poolSize): 0 is EINVAL (the kernel's code)
(defun ssl-init (size)
  (declare (type u64 size))
  (let ((free +ssl-contexts+))
    (declare (type u64 free))
    (dotimes (i +ssl-contexts+) (when (and (= free +ssl-contexts+) (= (aref *ssl-pool* i) 0)) (setq free i)))
    (cond ((= size 0) (kerr -22))
          ((= free +ssl-contexts+) +ssl-error-out-of-memory+)
          (t (setf (aref *ssl-pool* free) size) (+ free 1)))))
(defun ssl-term (ctx)
  (declare (type u64 ctx))
  (let ((s (ssl-of ctx)))
    (if (= s +ssl-contexts+)
        +ssl-error-invalid-id+
        (progn (setf (aref *ssl-pool* s) 0)
               (dotimes (c +sslc-max+) (when (= (aref *sslc-ctx* c) ctx) (setf (aref *sslc-ctx* c) 0)))
               0))))
(defhle "libSceSsl" "sceSslInit" :ret :i32 :args ((size :u64)) (ssl-init size))
(defhle "libSceSsl" "sceSslTerm" :ret :i32 :args ((ctx :i32)) (ssl-term ctx))
(defhle "libSceSsl" "#tQIhMZwetuI" :ret :u64 :args ((size :u64)) (ssl-init size))
(defhle "libSceSsl" "#I5nuBnLrxT8" :ret :u64 :args ((ctx :u64)) (ssl-term ctx))

;; (ctx socket host) -> a connection id
(defhle "libSceSsl" "sceSslCreateConnection" :ret :i32 :args ((ctx :i32) (sock :i32) (host :addr))
  (cond ((= host 0) +ssl-error-invalid-value+)
        ((= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+)
        (t (let ((free +sslc-max+))
             (declare (type u64 free))
             (dotimes (c +sslc-max+) (when (and (= free +sslc-max+) (= (aref *sslc-ctx* c) 0)) (setq free c)))
             (if (= free +sslc-max+)
                 +ssl-error-out-of-memory+
                 (progn (setf (aref *sslc-ctx* free) (wrap 32 ctx) (aref *sslc-sock* free) (wrap 32 sock)
                              (aref *sslc-verify* free) 0 (aref *sslc-min* free) 2)
                        (+ free +sslc-base+)))))))
(defhle "libSceSsl" "sceSslDeleteConnection" :ret :i32 :args ((id :i32)) (with-sslc (id) (setf (aref *sslc-ctx* c) 0) 0))
(defhle "libSceSsl" "sceSslEnableVerifyOption" :ret :i32 :args ((id :i32) (opt :u32))
  (with-sslc (id) (if (/= (logand opt (lognot #x3F)) 0) +ssl-error-invalid-value+ (progn (setf (aref *sslc-verify* c) (logior (aref *sslc-verify* c) opt)) 0))))
(defhle "libSceSsl" "sceSslDisableVerifyOption" :ret :i32 :args ((id :i32) (opt :u32))
  (with-sslc (id) (if (/= (logand opt (lognot #x3F)) 0) +ssl-error-invalid-value+ (progn (setf (aref *sslc-verify* c) (logand (aref *sslc-verify* c) (lognot opt))) 0))))
(defhle "libSceSsl" "sceSslSetMinSslVersion" :ret :i32 :args ((id :i32) (v :i32))
  (with-sslc (id) (if (or (logbitp 31 v) (< (wrap 32 v) 2) (> (wrap 32 v) 5)) +ssl-error-invalid-value+ (progn (setf (aref *sslc-min* c) (wrap 32 v)) 0))))
(defhle "libSceSsl" "sceSslSetVerifyCallback" :ret :i32 :args ((id :i32) (cb :addr) (arg :addr)) (with-sslc (id) 0))
;; (id protocols): comma-separated names of 1..255 bytes, under 65535 in all; NULL for none
(defhle "libSceSsl" "sceSslSetAlpn" :ret :i32 :args ((id :i32) (proto :addr))
  (with-sslc (id)
    (if (= proto 0)
        0
        (let ((n (cstr-len (wrap 32 proto) 65535)) (tok 0) (bad 0))
          (declare (type u64 n tok bad))
          (when (>= n 65535) (setq bad 1))
          (dotimes (i (+ n 1))
            (if (or (= i n) (= (mem-read 8 (+ proto i)) 44))
                (progn (when (or (= tok 0) (> tok 255)) (setq bad 1)) (setq tok 0))
                (setq tok (+ tok 1))))
          (if (= bad 1) +ssl-bad-length+ 0)))))
(defhle "libSceSsl" "sceSslGetAlpnSelected" :ret :addr :args ((id :i32)) 0)
;; the handshake that cannot be made
(defun ssl-no-session (c) (declare (type u64 c)) (if (= (sock-of (aref *sslc-sock* c)) +net-sockets+) +ssl-net-badf+ +ssl-socket-closed+))
(defhle "libSceSsl" "sceSslConnect" :ret :i32 :args ((id :i32)) (with-sslc (id) (ssl-no-session c)))
(defhle "libSceSsl" "sceSslClose" :ret :i32 :args ((id :i32)) (with-sslc (id) 0))
;; (id buf len flags): flags 0..3
(defun ssl-read (id flags)
  (declare (type u64 id flags))
  (if (> (wrap 32 flags) 3) +ssl-error-invalid-value+ (with-sslc (id) (ssl-no-session c))))
(defun ssl-write (id flags)
  (declare (type u64 id flags))
  (if (/= (wrap 32 flags) 0) +ssl-error-invalid-value+ (with-sslc (id) (ssl-no-session c))))
(defhle "libSceSsl" "sceSslRead" :ret :i32 :args ((id :i32) (buf :addr) (len :usize) (flags :i32)) (ssl-read id flags))
(defhle "libSceSsl" "sceSslRecv" :ret :i32 :args ((id :i32) (buf :addr) (len :usize)) (ssl-read id 0))
(defhle "libSceSsl" "sceSslWrite" :ret :i32 :args ((id :i32) (buf :addr) (len :usize) (flags :i32)) (ssl-write id flags))
(defhle "libSceSsl" "sceSslSend" :ret :i32 :args ((id :i32) (buf :addr) (len :usize)) (ssl-write id 0))

;; (ctx num **caList *cert *key): SceSslData {ptr, size}; a cert or key with no data #x80951771
(defhle "libSceSsl" "sceSslLoadCert" :ret :i32 :args ((ctx :i32) (num :i32) (ca :addr) (cert :addr) (key :addr))
  (cond ((= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+)
        ((and (/= cert 0) (= (mem-read 64 cert :le) 0)) +ssl-no-data+)
        ((and (/= key 0) (= (mem-read 64 key :le) 0)) +ssl-no-data+)
        (t 0)))
;; an unknown context is 0 for an SDK before 7.50
(defhle "libSceSsl" "sceSslUnloadCert" :ret :i32 :args ((ctx :i32))
  (if (and (= (ssl-of ctx) +ssl-contexts+) (>= (procparam-sdk) #x07500000)) +ssl-error-invalid-id+ 0))
;; (ctx *list): SceSslCaList {certs, num s32}
(defhle "libSceSsl" "sceSslGetCaList" :ret :i32 :args ((ctx :i32) (out :addr))
  (cond ((= out 0) +ssl-error-invalid-value+)
        ((= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+)
        (t (guest-zero (wrap 32 out) 16) +ssl-error-not-found+)))
(defhle "libSceSsl" "sceSslFreeCaList" :ret :i32 :args ((ctx :i32) (out :addr))
  (cond ((= out 0) +ssl-error-invalid-arg+)
        ((= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+)
        ((or (/= (mem-read 64 out :le) 0) (/= (mem-read 32 (+ out 8) :le) 0)) +ssl-error-invalid-cert+)
        (t (guest-zero (wrap 32 out) 16) 0)))
;; (ctx cert hashType *fingerprint): hash 0 MD5 .. 5 SHA-512
(defhle "libSceSsl" "sceSslGetFingerprint" :ret :i32 :args ((ctx :i32) (cert :addr) (hash :i32) (out :addr))
  (cond ((= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+)
        ((or (= cert 0) (= out 0)) +ssl-error-invalid-value+)
        ((> (wrap 32 hash) 5) +ssl-error-invalid-arg+)
        (t +ssl-error-invalid-cert+)))
;; (ctx cert *tick)
(defun ssl-cert-time (ctx cert out)
  (declare (type u64 ctx cert out))
  (cond ((= (ssl-of ctx) +ssl-contexts+) +ssl-error-invalid-id+)
        ((or (= cert 0) (= out 0)) +ssl-error-invalid-value+)
        (t +ssl-error-invalid-cert+)))
(defhle "libSceSsl" "sceSslGetNotAfter" :ret :i32 :args ((ctx :i32) (cert :addr) (out :addr)) (ssl-cert-time ctx cert out))
(defhle "libSceSsl" "sceSslGetNotBefore" :ret :i32 :args ((ctx :i32) (cert :addr) (out :addr)) (ssl-cert-time ctx cert out))
;; (ctx *moduleId): the context id
(defhle "libSceSsl" "sceSslGetNanoSSLModuleId" :ret :i32 :args ((ctx :i32) (out :addr)) (unless (= out 0) (mem-write 32 out ctx :le)) 0)

;; NanoSSL's key calls: (index *keyBlob length *key): the blob's address at key + 8
(defhle "libSceSsl" "CA_MGMT_extractKeyBlobEx" :ret :i32 :args ((i :i32) (blob :addr) (len :u32) (key :addr))
  (if (or (= key 0) (= blob 0)) +ssl-error-invalid-arg+ (progn (mem-write 64 (+ key 8) blob :le) 0)))
(defhle "libSceSsl" "CRYPTO_initAsymmetricKey" :ret :i32 :args ((key :addr)) (if (= key 0) +ssl-error-invalid-arg+ (progn (mem-write 32 key 1 :le) 0)))
(defhle "libSceSsl" "CRYPTO_uninitAsymmetricKey" :ret :i32 :args () 0)
(defhle "libSceSsl" "VLONG_freeVlongQueue" :ret :i32 :args () 0)

;; no known behaviour (AnyPS5 says NotImplemented)
(defhle-todo "libSceSsl"
  "CA_MGMT_extractPublicKeyInfo" :ret :i32 :args ()
  "CA_MGMT_freeKeyBlob" :ret :i32 :args ()
  "RSA_verifySignature" :ret :i32 :args ()
  "sceSslCheckRecvPending" :ret :i32 :args ()
  "sceSslCreateSslConnection" :ret :i32 :args ()
  "sceSslDeleteSslConnection" :ret :i32 :args ()
  "sceSslDisableOption" :ret :i32 :args ()
  "sceSslDisableOptionInternal" :ret :i32 :args ()
  "sceSslDisableOptionInternalInsecure" :ret :i32 :args ()
  "sceSslEnableOption" :ret :i32 :args ()
  "sceSslEnableOptionInternal" :ret :i32 :args ()
  "sceSslGetPeerCert" :ret :i32 :args ()
  "sceSslGetSslError" :ret :i32 :args ()
  "sceSslLoadRootCACert" :ret :i32 :args ()
  "sceSslReuseConnection" :ret :i32 :args ((ssl-connection-id :i32) (sock-id :i32))
  "sceSslSetServerName" :ret :i32 :args ()
  "sceSslSetSslVersion" :ret :i32 :args ())
