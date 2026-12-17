;;;; xapush.lisp - xapu.dll's connections: a command queue whose results are read back in order, and the Opus and XMA2 decodes.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3: src/shims/xapu_shim.cpp, include/blackwall/audio/xapu_abi.h,
;;;; src/shims/xma2_decoder.h, src/shims/opus_packet.cpp). The structs are the shim's C ABI with natural alignment:
;;;; XAPU_COMMAND_ID is 48 bytes (CommandType 0, StreamId 4, UserContext 8, InputBuffer 16, InputSize 24,
;;;; OutputBuffer 32, OutputSize 40, Flags 44), XAPU_RESULT is 24 bytes (StreamId 0, Status 4, UserContext 8,
;;;; BytesWritten 16), XAPU_CONNECT_INPUT's MaxPendingCommands is at 8, XAPU_CONNECT_OUTPUT is 16 bytes (Size 0,
;;;; MaxCommands 4, Capabilities 8, Reserved 12), XAPU_OPUS_INFO is 428 bytes: Config 0, Frames 4, SamplesPerFrame 8,
;;;; Samples 12, Channels 16, Padding 20, Stereo 24, Vbr 28, DecodedFrames 32, UnsupportedFrames 36, Status 40,
;;;; FrameSamples 44 (48 words), FrameSizes 236 (48 words).
;;;; - XApuConnect: out handle null -> E_INVALIDARG. MaxPendingCommands 0 -> 256. The output is written when given
;;;;   (Size 16, MaxCommands, Capabilities 1, Reserved 0). The handle is an id.
;;;; - XApuDisconnect: an unknown handle or null -> E_INVALIDARG; else 0. The connection's stream decoders are freed.
;;;; - XApuEnqueueCommand: handle or command null -> E_INVALIDARG. The command runs at once and its result is queued
;;;;   in order; a full result queue -> E_OUTOFMEMORY with the count in out_total. out_total, when given, is the
;;;;   count of queued results.
;;;;   NOP (0) and any other type: the output, when given, is zero and BytesWritten is its size.
;;;;   PCM_COPY (1): the output takes min(output, input) bytes of the input, then zeros. An input that overlaps the
;;;;   output -> INVALID_PACKET with BytesWritten 0.
;;;;   DECODE_OPUS (2): see below. BytesWritten is min(output, samples * channels * 4).
;;;;   DECODE_XMA2 (3): channels = low 16 bits of Flags (0 -> 2); above 8 -> E_INVALIDARG; input null or under
;;;;   2048 bytes, or an overlap -> INVALID_PACKET; BytesWritten is the output size on these errors.
;;;; - XApuDequeueResult: handle or out null, or an unknown handle -> E_INVALIDARG; no result -> 1 (S_FALSE);
;;;;   else the oldest result, and 0.
;;;; - XApuGetResultCount: an unknown or null handle -> 0; out_total, when given, is the count.
;;;; - XApuDecodeOpusPacket: a null packet with a size -> E_INVALIDARG; else as DECODE_OPUS, with a decoder of its own.
;;;;
;;;; Ours, Opus: the packet is decoded by LIB.OPUS ([RFC6716], src/lib/opus/README.md) at 48 kHz, into 16-bit
;;;; samples that this file turns into float32 by dividing by 32768 (the shim's PCM is float; the range is [-1, 1)).
;;;; The decoder is LIB.OPUS's, not the shim's reconstruction, so no frame reports UNSUPPORTED_FRAME. The state:
;;;; - XApuDecodeOpusPacket decodes through one scratch decoder, initialised for each packet (the shim's fresh one).
;;;; - DECODE_OPUS keeps one decoder per (connection, stream), as the shim does. The pool holds 8 decoders for all the
;;;;   connections together. When the pool has none free, the result is E_OUTOFMEMORY, counted in xapush-refused.
;;;; - A packet with no output room (null output, or room for fewer samples than the packet has) is refused with
;;;;   BUFFER_TOO_SMALL before it is decoded, so the stream's state does not advance. The shim advances it.
;;;; - The overlap check uses the packet's own channel count. In the shim, the same check runs before the channel
;;;;   count is set, so it never sees an overlap for Opus. The check is applied here as the shim means it.
;;;; - XAPU_OPUS_INFO: Padding is 0 (LIB.OPUS keeps no padding count) and Vbr is the count byte's flag of code 3.
;;;;
;;;; Ours, XMA2: the packet is decoded by LIB::XMA2-DECODE (src/lib/mediafmt/xma2.lisp), with the contract
;;;; (ea len channels out max-floats) -> the samples a channel decoded (0 when malformed), interleaved float32
;;;; little-endian at OUT. The shim decodes first, then copies into the output; a result of more floats than the
;;;; output holds is BUFFER_TOO_SMALL, and the rest of the output is zeroed.
;;;;
;;;; Refused, counted in xapush-refused, and named: none of the Opus or XMA2 packets. A stream's decoder when the pool
;;;; is full (above). The commands run synchronously: there is no worker thread.
;;;;
;;;; Ours: a connection holds 64 results at most, and MaxCommands reports that bound (min of the request and 64),
;;;; where the shim has a ring of 1024 or more. 4 connections at most (more -> E_OUTOFMEMORY, counted).

(in-package :os.xbox)

(defconstant +xp-conns+ 4)
(defconstant +xp-ring+ 64)
(defconstant +xp-decs+ 8)                       ; the stream decoders of all connections together (Opus)
(defconstant +xp-opus-rate+ 48000)              ; kOutputSampleRate
(defconstant +xp-info-size+ 428)                ; sizeof XAPU_OPUS_INFO
(defconstant +xp-st-invalid+ #x8A100001)        ; XAPU_STATUS_INVALID_PACKET
(defconstant +xp-st-bts+ #x8007007A)            ; XAPU_STATUS_BUFFER_TOO_SMALL

(declaim (type (simple-array u8 (4)) *xp-used*)
         (type (simple-array u64 (4)) *xp-id*)
         (type (simple-array u32 (4)) *xp-max* *xp-head* *xp-count*)
         (type (simple-array u32 (256)) *xp-stream* *xp-status* *xp-bytes*)
         (type (simple-array u64 (256)) *xp-ctx*)
         (type (simple-array lib.opus:opus-dec (8)) *xp-dec*)
         (type (simple-array u8 (8)) *xp-dused*)
         (type (simple-array u64 (8)) *xp-dkey*)
         (type (simple-array u32 (8)) *xp-dstream* *xp-dch*)
         (type lib.opus:opus-dec *xp-scratch*)
         (type lib.opus:opkt *xp-pk*)
         (type u64 *xp-next* *xp-refused* *xp-ds* *xp-dc*))
(defparameter *xp-used* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *xp-id* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *xp-max* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xp-head* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xp-count* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xp-stream* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *xp-status* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *xp-bytes* (make-array 256 :element-type 'u32 :initial-element 0))
(defparameter *xp-ctx* (make-array 256 :element-type 'u64 :initial-element 0))
(defparameter *xp-dec* (let ((v (make-array 8))) (dotimes (i 8 v) (setf (aref v i) (lib.opus:make-opus-dec)))))
(defparameter *xp-dused* (make-array 8 :element-type 'u8 :initial-element 0))
(defparameter *xp-dkey* (make-array 8 :element-type 'u64 :initial-element 0))
(defparameter *xp-dstream* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xp-dch* (make-array 8 :element-type 'u32 :initial-element 0))
(defparameter *xp-scratch* (lib.opus:make-opus-dec))
(defparameter *xp-pk* (lib.opus:make-opkt))
(defparameter *xp-next* 1)
(defparameter *xp-refused* 0)
(defparameter *xp-ds* 0)                        ; the samples a channel of the last Opus decode (the shim's info)
(defparameter *xp-dc* 0)                        ; and its channels

(defun xapush-reset ()
  (dotimes (c +xp-conns+)
    (setf (aref *xp-used* c) 0 (aref *xp-id* c) 0 (aref *xp-max* c) 0 (aref *xp-head* c) 0 (aref *xp-count* c) 0))
  (dotimes (r 256)
    (setf (aref *xp-stream* r) 0 (aref *xp-status* r) 0 (aref *xp-bytes* r) 0 (aref *xp-ctx* r) 0))
  (dotimes (i +xp-decs+) (setf (aref *xp-dused* i) 0))
  (setq *xp-next* 1 *xp-refused* 0 *xp-ds* 0 *xp-dc* 0)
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

(defun xapush-dec-free (h)
  "frees the stream decoders of connection handle H"
  (declare (type u64 h))
  (dotimes (i +xp-decs+)
    (when (and (= (aref *xp-dused* i) 1) (= (aref *xp-dkey* i) h)) (setf (aref *xp-dused* i) 0)))
  nil)

(defun xapush-dec-slot (h stream ch)
  "the decoder of connection handle H and stream STREAM, initialised for CH channels (a new one, or one the
   stream had with another count, is initialised again): its index in *XP-DEC*, -1 when the pool has none free"
  (declare (type u64 h ch) (type u32 stream))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i +xp-decs+)
      (when (and (< r 0) (= (aref *xp-dused* i) 1) (= (aref *xp-dkey* i) h) (= (aref *xp-dstream* i) stream))
        (setq r i)))
    (when (< r 0)
      (dotimes (i +xp-decs+)
        (when (and (< r 0) (= (aref *xp-dused* i) 0)) (setq r i)))
      (when (>= r 0)
        (setf (aref *xp-dused* r) 1 (aref *xp-dkey* r) h (aref *xp-dstream* r) stream (aref *xp-dch* r) 0)))
    (when (and (>= r 0) (/= (aref *xp-dch* r) ch))
      (lib.opus:opus-init (aref *xp-dec* r) +xp-opus-rate+ ch)
      (setf (aref *xp-dch* r) ch))
    r))

;;; The wide space. xsx reserves it at boot (src/sys/xsx/main.lisp: host-wmem-reserve 32, mmap with no memory until
;;; a page is touched). The LIB.OPUS and LIB::XMA2 decoders read and write it (wmem-read, wmem-write), while the
;;; guest's packets and PCM are flat guest memory (mem-read, mem-write). So each call stages its input into the
;;; fixed scratch ranges below, decodes there, and copies the PCM back to flat memory.
(defconstant +xp-w-opus-in+ #x10000000)         ; a staged Opus packet, 64 KiB
(defconstant +xp-w-opus-max+ 65536)             ; the largest packet staged: 48 frames of 1275 bytes is 61200
(defconstant +xp-w-opus-out+ #x10010000)        ; the decoder's 16-bit samples, 64 KiB (5760 a channel, 2 channels)
(defconstant +xp-w-xma-in+ #x10100000)          ; a staged XMA2 input, 2 MiB
(defconstant +xp-w-xma-max+ 2097152)
(defconstant +xp-w-xma-out+ #x10300000)         ; the XMA2 output, float32, 2 MiB
(defconstant +xp-w-bits+ 32)                    ; the wide space reserved: 2^32 bytes, above every range here

(defun xapush-copy-in (src n dst)
  "N bytes of the flat guest memory at SRC into the wide scratch at DST"
  (declare (type u64 src n dst))
  (dotimes (i n) (wmem-write 8 (+ dst i) (mem-read 8 (+ src i) :le) :le))
  nil)

(defun xapush-stage-packet (data size)
  "the Opus packet at DATA of SIZE bytes copied into the wide scratch -> its wide address; 0 when there is no packet
   or it is larger than 64 KiB (a valid packet is at most 61200 bytes: 48 frames of 1275)"
  (declare (type u64 data) (type u32 size))
  (if (or (= data 0) (= size 0) (> size +xp-w-opus-max+))
      0
      (progn (xapush-copy-in data size +xp-w-opus-in+) +xp-w-opus-in+)))

(defun xapush-parse (win size)
  "the frames of the packet at the wide address WIN of SIZE bytes into *XP-PK* -> the frame count, or -1 for a packet
   that the shim refuses (no bytes, a malformed packet, or a packet with no samples at 48 kHz)"
  (declare (type u64 win) (type u32 size))
  (if (or (= win 0) (= size 0))
      -1
      (let ((n (lib.opus:opus-parse *xp-pk* win size 0)))
        (declare (type (signed-byte 32) n))
        (if (or (< n 1) (= (lib.opus:opus-samples win size +xp-opus-rate+) 0)) -1 n))))

(defun xapush-f32-out (dst src n)
  "the N 16-bit little-endian samples at the wide address SRC as N float32 at the flat guest address DST, the
   samples over 32768"
  (declare (type u64 dst src n))
  (dotimes (i n)
    (let* ((s (wmem-read 16 (+ src (* 2 i)) :le))
           (v (if (>= s 32768) (- s 65536) s)))
      (declare (type (signed-byte 32) s v))
      (mem-write 32 (+ dst (* 4 i)) (f32-bits (/ (float v 1.0) 32768.0)) :le)))
  nil)

(defun xapush-channels (data size)
  "the channels of the packet at DATA of SIZE bytes from its TOC stereo flag, 1 when it has no valid packet"
  (declare (type u64 data) (type u32 size))
  (let ((win (xapush-stage-packet data size)))
    (declare (type u64 win))
    (if (or (< (xapush-parse win size) 0) (not (logbitp 2 (wmem-read 8 win :le)))) 1 2)))

(defun xapush-opus-into (data size pcm cap info dec)
  "DecodeOpusInto: the packet at DATA of SIZE bytes through DEC (initialised for its channels) into the float PCM at
   PCM, room for CAP samples a channel. INFO is the XAPU_OPUS_INFO at that address (0: none). -> the status.
   *XP-DS* and *XP-DC* get the samples and the channels that the shim reports."
  (declare (type u64 data pcm cap info) (type u32 size) (type lib.opus:opus-dec dec))
  (let* ((win (xapush-stage-packet data size))
         (count (xapush-parse win size))
         (ch (if (< count 0) 1 (if (logbitp 2 (wmem-read 8 win :le)) 2 1)))
         (samples (if (< count 0) 0 (lib.opus:opus-samples win size +xp-opus-rate+)))
         (status 0) (decoded 0) (full 0))
    (declare (type u64 win) (type (signed-byte 32) count) (type u64 ch samples status decoded full))
    (setq *xp-ds* 0 *xp-dc* 0)
    (cond ((< count 0) (setq status +xp-st-invalid+))
          ((= (xapush-overlap data size pcm (* cap ch 4)) 1) (setq status +xp-st-invalid+))
          (t (setq full 1 *xp-ds* samples *xp-dc* ch)
             (if (or (= pcm 0) (< cap samples))
                 (setq status +xp-st-bts+)
                 (let ((r (lib.opus:opus-decode dec win size +xp-w-opus-out+ (min cap 5760))))
                   (declare (type (signed-byte 32) r))
                   (cond ((= r lib.opus:opus-e-invalid-packet) (setq status +xp-st-invalid+))
                         ((= r lib.opus:opus-e-buffer-too-small) (setq status +xp-st-bts+))
                         ((< r 0)
                          (setq *xp-refused* (+ *xp-refused* 1) status +e-notimpl+))
                         (t (setq *xp-ds* r decoded count)
                            (xapush-f32-out pcm +xp-w-opus-out+ (* r ch))
                            (setq status 0)))))))
    (when (/= info 0)
      (guest-zero info +xp-info-size+)
      (mem-write 32 (+ info 40) status :le)
      (when (= full 1)
        (let ((toc (wmem-read 8 win :le))
              (fs (lib.opus:toc-frame-samples (wmem-read 8 win :le) +xp-opus-rate+)))
          (declare (type u64 toc fs))
          (mem-write 32 info (ash (logand toc #xF8) -3) :le)
          (mem-write 32 (+ info 4) count :le)
          (mem-write 32 (+ info 8) fs :le)
          (mem-write 32 (+ info 12) *xp-ds* :le)
          (mem-write 32 (+ info 16) ch :le)
          (mem-write 32 (+ info 24) (if (= ch 2) 1 0) :le)
          (mem-write 32 (+ info 28)
                     (if (and (= (logand toc 3) 3) (logbitp 7 (wmem-read 8 (+ win 1) :le))) 1 0) :le)
          (mem-write 32 (+ info 32) decoded :le)
          (dotimes (i count)
            (mem-write 32 (+ info 44 (* 4 i)) fs :le)
            (mem-write 32 (+ info 236 (* 4 i)) (aref (lib.opus:opkt-size *xp-pk*) i) :le)))))
    status))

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
        (progn (xapush-dec-free (aref *xp-id* c))
               (setf (aref *xp-used* c) 0 (aref *xp-count* c) 0 (aref *xp-head* c) 0) 0))))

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
                        ((= (xapush-overlap inbuf insize outbuf outsize) 1) (setq st +xp-st-invalid+))
                        (t (let ((n (if (= inbuf 0) 0 (min outsize insize))))
                             (declare (type u64 n))
                             (when (> n 0) (guest-move outbuf inbuf n))
                             (when (< n outsize) (guest-zero (+ outbuf n) (- outsize n)))
                             (setq by outsize)))))
                 ((= ctype 2)
                  ;; DECODE_OPUS: the stream's decoder of this connection, initialised for the packet's channels
                  (let ((d -1))
                    (declare (type (signed-byte 32) d))
                    (setq ch (xapush-channels inbuf insize))
                    (setq d (xapush-dec-slot (aref *xp-id* c) stream ch))
                    (cond ((< d 0)
                           (setq *xp-refused* (+ *xp-refused* 1) st +e-outofmemory+))
                          (t (setq st (xapush-opus-into inbuf insize outbuf
                                                        (if (= outbuf 0) 0 (floor outsize (* 4 ch)))
                                                        0 (aref *xp-dec* d)))
                             (setq by (min outsize (* *xp-ds* *xp-dc* 4)))))))
                 ((= ctype 3)
                  ;; DECODE_XMA2: the argument checks, then the decoder of LIB::XMA2-DECODE
                  (setq ch (if (= (logand flags #xFFFF) 0) 2 (logand flags #xFFFF)))
                  (cond ((> ch 8) (setq st +e-invalidarg+ by outsize))
                        ((or (= inbuf 0) (< insize 2048)) (setq st +xp-st-invalid+ by outsize))
                        ((= (xapush-overlap inbuf insize outbuf outsize) 1) (setq st +xp-st-invalid+ by outsize))
                        ((or (> insize +xp-w-xma-max+) (> (floor outsize 4) (floor +xp-w-xma-max+ 4)))
                         ;; a packet stream or an output past the staging ranges: refused, counted, named
                         (setq *xp-refused* (+ *xp-refused* 1) st +e-notimpl+ by outsize))
                        (t (xapush-copy-in inbuf insize +xp-w-xma-in+)
                           (let* ((max (if (= outbuf 0) 0 (floor outsize 4)))
                                  (n (lib::xma2-decode +xp-w-xma-in+ insize ch +xp-w-xma-out+ max))
                                  (fl (* n ch)))
                             (declare (type u64 max n fl))
                             (setq by outsize)
                             (cond ((= n 0) (setq st +xp-st-invalid+))
                                   ((= max 0) nil)
                                   ((> fl max) (setq st +xp-st-bts+))
                                   (t (dotimes (i fl)
                                        (mem-write 32 (+ outbuf (* 4 i)) (wmem-read 32 (+ +xp-w-xma-out+ (* 4 i)) :le) :le))
                                      (guest-zero (+ outbuf (* 4 fl)) (* 4 (- max fl)))))))))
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
        (t (let ((ch (xapush-channels packet packet-size)))
             (declare (type u64 ch))
             (lib.opus:opus-init *xp-scratch* +xp-opus-rate+ ch)
             (xapush-opus-into packet packet-size pcm pcm-capacity-frames info *xp-scratch*)))))
