;;;; xchad.lisp - chad.dll's DSP instances and streams: the command queue, the tickets and the impulse response state.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3: src/shims/chad_shim.cpp, chad_convolver.cpp, include/blackwall/
;;;; audio/chad_abi.h). The structs are the shim's C ABI with natural alignment: XDSP_STREAM_DESC is 16 bytes
;;;; (ChannelCount 0, SampleRate 4, BlockSamples 8, Flags 12), XDSP_STREAM_STATUS is 16 bytes (CompletedTicket 0,
;;;; Active 4, SubmittedCommands 8), XDSP_COMMAND is 32 bytes (CommandType 0, Flags 4, InputBuffer 8, OutputBuffer
;;;; 16, SampleCount 24).
;;;; - XDspConnectWithMaximumStreamLimit: out null -> E_INVALIDARG. max streams 0 -> 32, max channels 0 -> 8. The
;;;;   base response is adopted: its frames are base_length / 4, cut to ir_seconds * 48000 when ir_seconds is set;
;;;;   zero frames -> no response (pass-through); otherwise one channel.
;;;; - XDspDisconnect: an unknown or null handle -> E_INVALIDARG; else 0.
;;;; - XDspActivate: out stream null or dsp unknown -> E_INVALIDARG. A stream's channels 0 -> 1, block 0 -> 256. The
;;;;   status is a 16-byte block of the title's heap with Active 1; out_status, when given, receives its address.
;;;; - XDspDeactivate: an unknown or null stream -> E_INVALIDARG; else the status goes Active 0, its block is freed,
;;;;   and 0.
;;;; - XDspSetImpulseResponse: an unknown dsp -> E_INVALIDARG. A null response or 0 frames clears it. Otherwise
;;;;   frames * channels (0 -> 1) above 2^32 - 1 -> E_INVALIDARG; frames and channels are kept, one generation more.
;;;; - XDspSubmitCommand: stream or command null, or an unknown stream -> E_INVALIDARG. COPY (0), and any type other
;;;;   than CONVOLVE: with an output and frames, the output takes frames floats of the input (zero without one).
;;;;   CONVOLVE (1): with an output and frames, an input is needed (else E_INVALIDARG); with no response loaded it is
;;;;   a pass-through of frames * channels floats (the convolver's pass-through). A ticket is taken after each
;;;;   command that succeeds: CompletedTicket and SubmittedCommands are written to the status.
;;;; - XDspConvolve: an unknown stream -> E_INVALIDARG; frames 0 -> 0; an input or output null with frames -> E_INVALIDARG;
;;;;   else the same CONVOLVE path, with no ticket.
;;;;
;;;; Ours: 4 instances and 32 streams at most (more -> E_OUTOFMEMORY, counted). XDspDisconnect deactivates the
;;;; instance's streams (the shim leaves them dangling). The impulse response's samples are not kept: the
;;;; response is counted by frames and channels only (null sink).
;;;; Refused, counted in xchad-refused, and named: a CONVOLVE with a response loaded (E_NOTIMPL). The FFT partitioned
;;;; convolver (chad_convolver.cpp: radix-2 FFT, overlap-save over up to 512 partitions) is left: it needs a float
;;;; FFT and sine tables in the static subset, and nothing here checks its float output yet.

(in-package :os.xbox)

(defconstant +xc-insts+ 4)
(defconstant +xc-streams+ 32)

(declaim (type (simple-array u8 (4)) *xc-i-used*)
         (type (simple-array u64 (4)) *xc-i-id* *xc-i-base*)
         (type (simple-array u32 (4)) *xc-i-blen* *xc-i-secs* *xc-i-maxs* *xc-i-maxc* *xc-i-active*
                                       *xc-i-irf* *xc-i-irc* *xc-i-gen*)
         (type (simple-array u8 (32)) *xc-s-used*)
         (type (simple-array u64 (32)) *xc-s-id* *xc-s-owner* *xc-s-status*)
         (type (simple-array u32 (32)) *xc-s-chn* *xc-s-rate* *xc-s-block* *xc-s-flags* *xc-s-next*)
         (type u64 *xc-next* *xc-refused*))
(defparameter *xc-i-used* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *xc-i-id* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *xc-i-base* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *xc-i-blen* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xc-i-secs* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xc-i-maxs* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xc-i-maxc* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xc-i-active* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xc-i-irf* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xc-i-irc* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xc-i-gen* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *xc-s-used* (make-array 32 :element-type 'u8 :initial-element 0))
(defparameter *xc-s-id* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *xc-s-owner* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *xc-s-status* (make-array 32 :element-type 'u64 :initial-element 0))
(defparameter *xc-s-chn* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *xc-s-rate* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *xc-s-block* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *xc-s-flags* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *xc-s-next* (make-array 32 :element-type 'u32 :initial-element 0))
(defparameter *xc-next* 1)
(defparameter *xc-refused* 0)

(defun xchad-reset ()
  (dotimes (i +xc-insts+)
    (setf (aref *xc-i-used* i) 0 (aref *xc-i-id* i) 0 (aref *xc-i-base* i) 0 (aref *xc-i-blen* i) 0
          (aref *xc-i-secs* i) 0 (aref *xc-i-maxs* i) 0 (aref *xc-i-maxc* i) 0 (aref *xc-i-active* i) 0
          (aref *xc-i-irf* i) 0 (aref *xc-i-irc* i) 1 (aref *xc-i-gen* i) 0))
  (dotimes (s +xc-streams+)
    (setf (aref *xc-s-used* s) 0 (aref *xc-s-id* s) 0 (aref *xc-s-owner* s) 0 (aref *xc-s-status* s) 0
          (aref *xc-s-chn* s) 0 (aref *xc-s-rate* s) 0 (aref *xc-s-block* s) 0 (aref *xc-s-flags* s) 0
          (aref *xc-s-next* s) 1))
  (setq *xc-next* 1 *xc-refused* 0)
  nil)

(defun xchad-inst (h)
  "the index of the instance with handle H, -1 when none"
  (declare (type u64 h))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (i +xc-insts+)
      (when (and (= (aref *xc-i-used* i) 1) (= (aref *xc-i-id* i) h)) (setq r i)))
    r))

(defun xchad-stream (h)
  "the index of the stream with handle H, -1 when none"
  (declare (type u64 h))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (dotimes (s +xc-streams+)
      (when (and (= (aref *xc-s-used* s) 1) (= (aref *xc-s-id* s) h)) (setq r s)))
    r))

(defun xchad-free-of (kind)
  "a free instance (KIND 0) or stream (KIND 1) slot, -1 when none"
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (if (= kind 0)
        (dotimes (i +xc-insts+) (when (and (< r 0) (= (aref *xc-i-used* i) 0)) (setq r i)))
        (dotimes (s +xc-streams+) (when (and (< r 0) (= (aref *xc-s-used* s) 0)) (setq r s))))
    r))

(defun xchad-adopt (i base blen secs)
  "the instance I's base response: its frames are BLEN / 4, cut to SECS seconds at 48000 Hz when SECS is set"
  (declare (type (signed-byte 32) i) (type u64 base blen) (type u32 secs))
  (let ((frames (floor blen 4)))
    (declare (type u64 frames))
    (when (and (/= base 0) (>= blen 4))
      (when (> secs 0) (setq frames (min frames (* secs 48000))))
      (when (> frames 0)
        (setf (aref *xc-i-irf* i) frames (aref *xc-i-irc* i) 1)
        (setf (aref *xc-i-gen* i) (+ (aref *xc-i-gen* i) 1))))
    nil))

(defun xchad-deactivate (s)
  "stream S goes: its status reads inactive, its block goes back to the heap, its instance loses an active stream"
  (declare (type (signed-byte 32) s))
  (let ((i (xchad-inst (aref *xc-s-owner* s))))
    (declare (type (signed-byte 32) i))
    (when (>= i 0) (setf (aref *xc-i-active* i) (- (aref *xc-i-active* i) 1))))
  (mem-write 32 (+ (aref *xc-s-status* s) 4) 0 :le)
  (heap-free (aref *xc-s-status* s))
  (setf (aref *xc-s-used* s) 0 (aref *xc-s-status* s) 0)
  nil)

(defun xchad-move (dst src n)
  "N bytes from SRC to DST, as memmove: the overlapping case copies from the end"
  (declare (type u64 dst src n))
  (if (<= dst src)
      (dotimes (k n) (mem-write 8 (+ dst k) (mem-read 8 (+ src k))))
      (loop for k from (- n 1) downto 0 do (mem-write 8 (+ dst k) (mem-read 8 (+ src k)))))
  nil)

(defun xchad-convolve (s input output frames)
  "CONVOLVE on stream S: a pass-through without a response, refused with one. -> an HRESULT"
  (declare (type (signed-byte 32) s) (type u64 input output frames))
  (let ((i (xchad-inst (aref *xc-s-owner* s))))
    (declare (type (signed-byte 32) i))
    (cond ((= frames 0) 0)
          ((or (= input 0) (= output 0)) +e-invalidarg+)
          ((and (>= i 0) (> (aref *xc-i-irf* i) 0))
           (setq *xc-refused* (+ *xc-refused* 1))
           +e-notimpl+)
          (t (xchad-move output input (* 4 frames (aref *xc-s-chn* s)))
             0))))

(defxhle "chad.dll" "XDspConnectWithMaximumStreamLimit"
  (let ((i (xchad-free-of 0)) (h 0))
    (declare (type (signed-byte 32) i) (type u64 h))
    (cond ((= out-dsp 0) +e-invalidarg+)
          ((< i 0) (setq *xc-refused* (+ *xc-refused* 1)) +e-outofmemory+)
          (t (setq h *xc-next*)
             (setq *xc-next* (+ h 1))
             (setf (aref *xc-i-used* i) 1 (aref *xc-i-id* i) h (aref *xc-i-base* i) base
                   (aref *xc-i-blen* i) base-length (aref *xc-i-secs* i) ir-seconds
                   (aref *xc-i-maxs* i) (if (= max-streams 0) 32 max-streams)
                   (aref *xc-i-maxc* i) (if (= max-channels 0) 8 max-channels)
                   (aref *xc-i-active* i) 0 (aref *xc-i-irf* i) 0 (aref *xc-i-irc* i) 1 (aref *xc-i-gen* i) 0)
             (xchad-adopt i base base-length ir-seconds)
             (mem-write 64 out-dsp h :le)
             0))))

(defxhle "chad.dll" "XDspDisconnect"
  (let ((i (xchad-inst dsp)))
    (declare (type (signed-byte 32) i))
    (cond ((= dsp 0) +e-invalidarg+)
          ((< i 0) +e-invalidarg+)
          (t (dotimes (s +xc-streams+)
               (when (and (= (aref *xc-s-used* s) 1) (= (aref *xc-s-owner* s) dsp))
                 (xchad-deactivate s)))
             (setf (aref *xc-i-used* i) 0 (aref *xc-i-active* i) 0)
             0))))

(defxhle "chad.dll" "XDspActivate"
  (let ((i (xchad-inst dsp)) (s (xchad-free-of 1)) (st 0) (id 0)
        (chn 1) (rate 0) (block 256) (flags 0))
    (declare (type (signed-byte 32) i s) (type u64 st id chn rate block flags))
    (when (and (/= desc 0) (/= dsp 0))
      (setq chn (mem-read 32 desc :le) rate (mem-read 32 (+ desc 4) :le)
            block (mem-read 32 (+ desc 8) :le) flags (mem-read 32 (+ desc 12) :le)))
    (cond ((or (= dsp 0) (= out-stream 0)) +e-invalidarg+)
          ((< i 0) +e-invalidarg+)
          ((< s 0) (setq *xc-refused* (+ *xc-refused* 1)) +e-outofmemory+)
          (t (when (= chn 0) (setq chn 1))
             (when (= block 0) (setq block 256))
             (setq st (heap-alloc 16))
             (cond ((= st 0) (setq *xc-refused* (+ *xc-refused* 1)) +e-outofmemory+)
                   (t (setq id *xc-next*)
                      (setq *xc-next* (+ id 1))
                      (mem-write 32 (+ st 4) 1 :le)
                      (setf (aref *xc-s-used* s) 1 (aref *xc-s-id* s) id (aref *xc-s-owner* s) dsp
                            (aref *xc-s-status* s) st (aref *xc-s-chn* s) chn (aref *xc-s-rate* s) rate
                            (aref *xc-s-block* s) block (aref *xc-s-flags* s) flags (aref *xc-s-next* s) 1)
                      (setf (aref *xc-i-active* i) (+ (aref *xc-i-active* i) 1))
                      (unless (= out-status 0) (mem-write 64 out-status st :le))
                      (mem-write 64 out-stream id :le)
                      0))))))

(defxhle "chad.dll" "XDspDeactivate"
  (let ((s (xchad-stream stream)))
    (declare (type (signed-byte 32) s))
    (cond ((= stream 0) +e-invalidarg+)
          ((< s 0) +e-invalidarg+)
          (t (xchad-deactivate s) 0))))

(defxhle "chad.dll" "XDspSubmitCommand"
  (let ((s (xchad-stream stream)) (ctype 0) (inbuf 0) (outbuf 0) (frames 0) (st 0) (tk 0))
    (declare (type (signed-byte 32) s) (type u64 ctype inbuf outbuf frames st tk))
    (cond ((or (= stream 0) (= command 0)) +e-invalidarg+)
          ((< s 0) +e-invalidarg+)
          (t (setq ctype (mem-read 32 command :le) inbuf (mem-read 64 (+ command 8) :le)
                   outbuf (mem-read 64 (+ command 16) :le) frames (mem-read 32 (+ command 24) :le))
             (cond ((and (/= outbuf 0) (> frames 0) (= ctype 1))
                    (setq st (xchad-convolve s inbuf outbuf frames)))
                   ((and (/= outbuf 0) (> frames 0))
                    (if (= inbuf 0)
                        (guest-zero outbuf (* 4 frames))
                        (xchad-move outbuf inbuf (* 4 frames))))
                   (t nil))
             (when (= st 0)
               (setq tk (aref *xc-s-next* s))
               (setf (aref *xc-s-next* s) (+ tk 1))
               (mem-write 32 (aref *xc-s-status* s) tk :le)
               (mem-write 32 (+ (aref *xc-s-status* s) 8)
                          (+ (mem-read 32 (+ (aref *xc-s-status* s) 8) :le) 1) :le)
               (unless (= out-ticket 0) (mem-write 32 out-ticket tk :le)))
             st))))

(defxhle "chad.dll" "XDspSetImpulseResponse"
  (let ((i (xchad-inst dsp)) (ch (if (= ir-channels 0) 1 ir-channels)))
    (declare (type (signed-byte 32) i) (type u64 ch))
    (cond ((= dsp 0) +e-invalidarg+)
          ((< i 0) +e-invalidarg+)
          ((or (= ir 0) (= ir-frames 0))
           (setf (aref *xc-i-irf* i) 0 (aref *xc-i-irc* i) 1 (aref *xc-i-gen* i) (+ (aref *xc-i-gen* i) 1))
           0)
          ((> (* ir-frames ch) #xFFFFFFFF) +e-invalidarg+)
          (t (setf (aref *xc-i-irf* i) ir-frames (aref *xc-i-irc* i) ch (aref *xc-i-gen* i) (+ (aref *xc-i-gen* i) 1))
             0))))

(defxhle "chad.dll" "XDspConvolve"
  (let ((s (xchad-stream stream)))
    (declare (type (signed-byte 32) s))
    (cond ((= stream 0) +e-invalidarg+)
          ((< s 0) +e-invalidarg+)
          (t (xchad-convolve s input output frame-count)))))
