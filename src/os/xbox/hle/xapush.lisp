;;;; xapush.lisp - xapu.dll's connections: a command queue whose results are read back in order (no decoder).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3: src/shims/xapu_shim.cpp, include/blackwall/audio/xapu_abi.h). The
;;;; structs are the shim's C ABI with natural alignment: XAPU_COMMAND_ID is 48 bytes (CommandType 0, StreamId 4,
;;;; UserContext 8, InputBuffer 16, InputSize 24, OutputBuffer 32, OutputSize 40, Flags 44), XAPU_RESULT is 24 bytes
;;;; (StreamId 0, Status 4, UserContext 8, BytesWritten 16), XAPU_CONNECT_INPUT's MaxPendingCommands is at 8,
;;;; XAPU_CONNECT_OUTPUT is 16 bytes (Size 0, MaxCommands 4, Capabilities 8, Reserved 12), XAPU_OPUS_INFO is 428
;;;; bytes with Status at 40.
;;;; - XApuConnect: out handle null -> E_INVALIDARG. MaxPendingCommands 0 -> 256. The output is written when given
;;;;   (Size 16, MaxCommands, Capabilities 1, Reserved 0). The handle is an id.
;;;; - XApuDisconnect: an unknown handle or null -> E_INVALIDARG; else 0.
;;;; - XApuEnqueueCommand: handle or command null -> E_INVALIDARG. The command runs at once and its result is queued
;;;;   in order; a full result queue -> E_OUTOFMEMORY with the count in out_total. out_total, when given, is the
;;;;   count of queued results.
;;;;   NOP (0) and any other type: the output, when given, is zero and BytesWritten is its size.
;;;;   PCM_COPY (1): the output takes min(output, input) bytes of the input, then zeros. An input that overlaps the
;;;;   output -> INVALID_PACKET with BytesWritten 0.
;;;;   DECODE_XMA2 (3): channels = low 16 bits of Flags (0 -> 2); above 8 -> E_INVALIDARG; input null or under
;;;;   2048 bytes, or an overlap -> INVALID_PACKET; BytesWritten is the output size on these errors.
;;;; - XApuDequeueResult: handle or out null, or an unknown handle -> E_INVALIDARG; no result -> 1 (S_FALSE);
;;;;   else the oldest result, and 0.
;;;; - XApuGetResultCount: an unknown or null handle -> 0; out_total, when given, is the count.
;;;; - XApuDecodeOpusPacket: a null packet with a size -> E_INVALIDARG.
;;;;
;;;; Ours: a connection holds 64 results at most, and MaxCommands reports that bound (min of the request and 64),
;;;; where the shim has a ring of 1024 or more. 4 connections at most (more -> E_OUTOFMEMORY, counted).
;;;; Refused, counted in xapush-refused, and named: the Opus decoder (XApuDecodeOpusPacket and DECODE_OPUS:
;;;; E_NOTIMPL, the CELT spectral layer is not described here), and the XMA2 decoder (DECODE_XMA2 after its argument
;;;; checks: E_NOTIMPL, the WMA Pro decoder is not described here). The commands run synchronously: there is no
;;;; worker thread.

(in-package :os.xbox)

(defconstant +xp-conns+ 4)
(defconstant +xp-ring+ 64)

(declaim (type (simple-array u8 (4)) *xp-used*)
         (type (simple-array u64 (4)) *xp-id*)
         (type (simple-array u32 (4)) *xp-max* *xp-head* *xp-count*)
         (type (simple-array u32 (256)) *xp-stream* *xp-status* *xp-bytes*)
         (type (simple-array u64 (256)) *xp-ctx*)
         (type u64 *xp-next* *xp-refused*))
(defparameter *xp-used* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *xp-id* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *xp-max* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xp-head* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xp-count* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xp-stream* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *xp-status* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *xp-bytes* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *xp-ctx* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *xp-next* 1)
(defparameter *xp-refused* 0)

(defun xapush-reset ()
  (dotimes (c +xp-conns+)
    (setf (aref *xp-used* c) 0 (aref *xp-id* c) 0 (aref *xp-max* c) 0 (aref *xp-head* c) 0 (aref *xp-count* c) 0))
  (dotimes (r 256)
    (setf (aref *xp-stream* r) 0 (aref *xp-status* r) 0 (aref *xp-bytes* r) 0 (aref *xp-ctx* r) 0))
  (setq *xp-next* 1 *xp-refused* 0)
  nil)

(defun xapush-conn (h)
  "the index of the connection with handle H, -1 when none"
  (declare (type u64 h))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (c +xp-conns+)
      (when (and (= (aref *xp-used* c) 1) (= (aref *xp-id* c) h)) (setq r c)))
    r))

(defun xapush-free-conn ()
  "a free connection slot, -1 when none"
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (c +xp-conns+)
      (when (and (< r 0) (= (aref *xp-used* c) 0)) (setq r c)))
    r))

(defun xapush-overlap (a an b bn)
  "1 when the byte ranges [A, A+AN) and [B, B+BN) share a byte; a null or empty range overlaps nothing"
  (declare (type u64 a an b bn))
  (if (or (= a 0) (= b 0) (= an 0) (= bn 0))
      0
      (if (and (< a (+ b bn)) (< b (+ a an))) 1 0)))

(defun xapush-push (c stream status ctx bytes)
  "the result of one command on connection C, in order at the back of its queue"
  (declare (type (signed-byte 32) c) (type u32 stream status bytes) (type u64 ctx))
  (let ((r (+ (* c +xp-ring+) (mod (+ (aref *xp-head* c) (aref *xp-count* c)) +xp-ring+))))
    (declare (type u32 r))
    (setf (aref *xp-stream* r) stream (aref *xp-status* r) status (aref *xp-ctx* r) ctx (aref *xp-bytes* r) bytes)
    (setf (aref *xp-count* c) (+ (aref *xp-count* c) 1))
    nil))

(defxhle "xapu.dll" "XApuConnect"
  (let ((c (xapush-free-conn)) (req 256) (h 0))
    (declare (type (signed-byte 32) c) (type u64 req h))
    (cond ((= out-handle 0) +e-invalidarg+)
          ((< c 0) (setq *xp-refused* (+ *xp-refused* 1)) +e-outofmemory+)
          (t (when (and (/= input 0) (> (mem-read 32 (+ input 8) :le) 0))
               (setq req (mem-read 32 (+ input 8) :le)))
             (setq h *xp-next*)
             (setq *xp-next* (+ h 1))
             (setf (aref *xp-used* c) 1 (aref *xp-id* c) h
                   (aref *xp-max* c) (if (> req +xp-ring+) +xp-ring+ req)
                   (aref *xp-head* c) 0 (aref *xp-count* c) 0)
             (when (/= output 0)
               (mem-write 32 output 16 :le)
               (mem-write 32 (+ output 4) (aref *xp-max* c) :le)
               (mem-write 32 (+ output 8) 1 :le)
               (mem-write 32 (+ output 12) 0 :le))
             (mem-write 64 out-handle h :le)
             0))))

(defxhle "xapu.dll" "XApuDisconnect"
  (let ((c (xapush-conn handle)))
    (declare (type (signed-byte 32) c))
    (if (< c 0)
        +e-invalidarg+
        (progn (setf (aref *xp-used* c) 0 (aref *xp-count* c) 0 (aref *xp-head* c) 0) 0))))

(defxhle "xapu.dll" "XApuEnqueueCommand"
  (let ((c (xapush-conn handle))
        (ctype 0) (stream 0) (uctx 0) (inbuf 0) (insize 0) (outbuf 0) (outsize 0) (flags 0)
        (st 0) (by 0) (ch 0))
    (declare (type (signed-byte 32) c) (type u64 ctype stream uctx inbuf insize outbuf outsize flags st by ch))
    (cond ((or (= handle 0) (= command 0)) +e-invalidarg+)
          ((< c 0) +e-invalidarg+)
          ((>= (aref *xp-count* c) +xp-ring+)
           (setq *xp-refused* (+ *xp-refused* 1))
           (when (/= out-total 0) (mem-write 32 out-total (aref *xp-count* c) :le))
           +e-outofmemory+)
          (t
           (setq ctype (mem-read 32 command :le) stream (mem-read 32 (+ command 4) :le)
                 uctx (mem-read 64 (+ command 8) :le) inbuf (mem-read 64 (+ command 16) :le)
                 insize (mem-read 32 (+ command 24) :le) outbuf (mem-read 64 (+ command 32) :le)
                 outsize (mem-read 32 (+ command 40) :le) flags (mem-read 32 (+ command 44) :le))
           (cond ((= ctype 1)
                  ;; PCM_COPY
                  (cond ((or (= outbuf 0) (= outsize 0)) nil)
                        ((= (xapush-overlap inbuf insize outbuf outsize) 1) (setq st #x8A100001))
                        (t (let ((n (if (= inbuf 0) 0 (min outsize insize))))
                             (declare (type u64 n))
                             (when (> n 0) (guest-move outbuf inbuf n))
                             (when (< n outsize) (guest-zero (+ outbuf n) (- outsize n)))
                             (setq by outsize)))))
                 ((= ctype 2)
                  ;; DECODE_OPUS: refused (no CELT decoder)
                  (setq *xp-refused* (+ *xp-refused* 1) st +e-notimpl+))
                 ((= ctype 3)
                  ;; DECODE_XMA2: the argument checks, then refused (no WMA Pro decoder)
                  (setq ch (if (= (logand flags #xFFFF) 0) 2 (logand flags #xFFFF)))
                  (cond ((> ch 8) (setq st +e-invalidarg+ by outsize))
                        ((or (= inbuf 0) (< insize 2048)) (setq st #x8A100001 by outsize))
                        ((= (xapush-overlap inbuf insize outbuf outsize) 1) (setq st #x8A100001 by outsize))
                        (t (setq *xp-refused* (+ *xp-refused* 1) st +e-notimpl+))))
                 (t
                  ;; NOP and anything else: silence of the output's size
                  (when (and (/= outbuf 0) (> outsize 0))
                    (guest-zero outbuf outsize)
                    (setq by outsize))))
           (xapush-push c stream st uctx by)
           (when (/= out-total 0) (mem-write 32 out-total (aref *xp-count* c) :le))
           0))))

(defxhle "xapu.dll" "XApuDequeueResult"
  (let ((c (xapush-conn handle)))
    (declare (type (signed-byte 32) c))
    (cond ((or (= handle 0) (= out-result 0)) +e-invalidarg+)
          ((< c 0) +e-invalidarg+)
          ((= (aref *xp-count* c) 0) 1)
          (t (let ((r (+ (* c +xp-ring+) (aref *xp-head* c))))
               (declare (type u32 r))
               (mem-write 32 out-result (aref *xp-stream* r) :le)
               (mem-write 32 (+ out-result 4) (aref *xp-status* r) :le)
               (mem-write 64 (+ out-result 8) (aref *xp-ctx* r) :le)
               (mem-write 32 (+ out-result 16) (aref *xp-bytes* r) :le)
               (mem-write 32 (+ out-result 20) 0 :le)
               (setf (aref *xp-head* c) (mod (+ (aref *xp-head* c) 1) +xp-ring+))
               (setf (aref *xp-count* c) (- (aref *xp-count* c) 1))
               0)))))

(defxhle "xapu.dll" "XApuGetResultCount"
  (let* ((c (xapush-conn handle))
         (n (if (< c 0) 0 (aref *xp-count* c))))
    (declare (type (signed-byte 32) c) (type u32 n))
    (when (/= out-total 0) (mem-write 32 out-total n :le))
    n))

(defxhle "xapu.dll" "XApuDecodeOpusPacket"
  (cond ((and (= packet 0) (> packet-size 0)) +e-invalidarg+)
        (t (setq *xp-refused* (+ *xp-refused* 1))
           (when (/= info 0)
             (guest-zero info 428)
             (mem-write 32 (+ info 40) +e-notimpl+ :le))
           +e-notimpl+)))
