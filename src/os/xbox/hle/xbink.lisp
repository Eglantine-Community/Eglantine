;;;; xbink.lisp - Bink 2: the settings, the async pool, the frame buffers and the stream state (Bink2Scarlett.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3): src/shims/bink2_scarlett_shim.cpp (the exports' behaviour, the
;;;; null and range checks, the settings pairs, the async pool masks, the frame buffer and platform records, the
;;;; last-error texts) and include/blackwall/middleware/bink2_abi.h (the BINK, BINKSUMMARY, BINKFRAMEBUFFERS,
;;;; BINKPLATFORMINFO and BINKAUDIOTRACK layouts, the flags).
;;;;
;;;; Facts used, in short:
;;;; - BINK is 56 bytes in the title's memory: Width 0, Height 4, Frames 8, FrameNum 12 (1-based), LastFrameNum 16,
;;;;   FrameRate 20, FrameRateDiv 24, ReadError 28, OpenFlags 32, Paused 36, SoundOn 40, Volume 44 (i32), InternalId 48.
;;;;   The title reads and writes the fields directly, so the state is kept in the guest's struct.
;;;; - The file callbacks (open, read, close) are set as a triple, else all three are cleared. The seek callback is
;;;;   unused. The malloc and free callbacks are set as a pair, else both are cleared.
;;;; - BinkSetSoundSystem returns the sound system open function that was in force (0 at first).
;;;; - The async pool is eight threads. An index of 8 or more is refused with a last-error text. Start sets the thread's
;;;;   running bit, Request-Stop sets the stopping bit for running threads, Wait-Stop clears both at once.
;;;; - BinkGetFrameBuffersInfo writes the total (3), the luma and chroma sizes and the 3 x 5 plane descriptors (no buffer,
;;;;   allocate 1, pitch 0). BinkRegisterFrameBuffers takes a total of 1 to 3 and allocates the planes it may (Y and A at
;;;;   w x h, Cr and Cb at (w+1)/2 x (h+1)/2, H none), zeroed; a plane with a buffer keeps it and gets a pitch if it had
;;;;   none.
;;;; - BinkGetPlatformInfo writes 40 bytes: width, height, pitches, the sets, 5 planes, the running threads, the open
;;;;   flags and the luma buffer address of set 0.
;;;; - BinkGetSummary writes 44 bytes. Its TotalTime is Frames*1000*max(1,Div) / max(1,Rate), in 32 bits.
;;;; - BinkGetFrameDurationMicros: 1000000 * max(1,Div) / max(1,Rate), 64 bits.
;;;; - BinkNextFrame, BinkGoto, BinkPause, SetSoundOnOff, SetVolume (clamped 0..65536), SetWillLoop (the BINKWILLLOOP
;;;;   flag, 80h), ShouldSkip, Wait, Get/SetSoundTrack (0xFFFFFFFF is all tracks) act on the struct's fields.
;;;;
;;;; Ours:
;;;; - BinkOpen and BinkOpenWithOptions refuse: a stream is opened from a file, and no file layer exists in
;;;;   src/os/xbox yet. The shim's own open of a missing file (a 320x180 stream of 60 frames) is not replicated. The
;;;;   last-error text says so. The stream table below is therefore empty until an open path is connected.
;;;; - Decoding is not described here: the frame decode (BinkDoFrame, BinkDoFrameAsyncMulti), the picture copy
;;;;   (BinkCopyToBuffer) and the audio packets (the track list, BinkReadAudioFrames) need the container and the
;;;;   bitstream decoder. The shim's synthesised picture is a fallback of its own, not a result of the file; it is not
;;;;   copied. These return the failure values of a stream with no decoded picture and count in *BK-UNDECODED*.
;;;; - The shim's header reads (BIK, KB2 with its revision letters) are the shim's own clean-room reading, not the
;;;;   console's, so they are not implemented from these facts.
;;;; - At most 4 streams, 16 owned planes each. More are refused.

(in-package :os.xbox)

(defconstant +bk-max+ 4)
(defconstant +bk-async+ 8)
(defconstant +bk-owned-max+ 16)
(defconstant +bk-loop-flag+ #x80)
(defconstant +bk-all-tracks+ #xFFFFFFFF)
(defconstant +bk-err-none+ 0)
(defconstant +bk-err-open-refused+ 1)
(defconstant +bk-err-empty-name+ 2)
(defconstant +bk-err-ring+ 3)
(defconstant +bk-err-thread+ 4)
(defconstant +bk-err-alloc+ 5)
(defconstant +bk-err-no-track+ 6)

(declaim (type (simple-array u64 (4)) *bk-id* *bk-ptr* *bk-fbset*)
         (type (simple-array u32 (4)) *bk-sel* *bk-played* *bk-skipped* *bk-inflight* *bk-owned-n*)
         (type (simple-array u8 (4)) *bk-expired* *bk-loop*)
         (type (simple-array u64 (64)) *bk-owned* *bk-owned-free*)
         (type u64 *bk-malloc* *bk-free* *bk-fopen* *bk-fread* *bk-fclose* *bk-snd-open* *bk-snd-param*
                   *bk-next-id* *bk-errbuf* *bk-undecoded*)
         (type u32 *bk-err* *bk-run* *bk-stop*))
(defparameter *bk-id* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *bk-ptr* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *bk-fbset* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *bk-sel* (make-array 4 :element-type 'u32 :initial-element #xFFFFFFFF))
(defparameter *bk-played* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *bk-skipped* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *bk-inflight* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *bk-owned-n* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *bk-expired* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *bk-loop* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *bk-owned* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *bk-owned-free* (make-array 64 :element-type 'u64 :initial-element 0))
(defparameter *bk-malloc* 0)
(defparameter *bk-free* 0)
(defparameter *bk-fopen* 0)
(defparameter *bk-fread* 0)
(defparameter *bk-fclose* 0)
(defparameter *bk-snd-open* 0)
(defparameter *bk-snd-param* 0)
(defparameter *bk-next-id* 1)
(defparameter *bk-errbuf* 0)
(defparameter *bk-undecoded* 0)
(defparameter *bk-err* 0)
(defparameter *bk-run* 0)
(defparameter *bk-stop* 0)

(defun xbink-reset ()
  (dotimes (i +bk-max+)
    (setf (aref *bk-id* i) 0 (aref *bk-ptr* i) 0 (aref *bk-fbset* i) 0 (aref *bk-owned-n* i) 0))
  (setq *bk-malloc* 0 *bk-free* 0 *bk-fopen* 0 *bk-fread* 0 *bk-fclose* 0 *bk-snd-open* 0 *bk-snd-param* 0
        *bk-next-id* 1 *bk-errbuf* 0 *bk-undecoded* 0 *bk-err* 0 *bk-run* 0 *bk-stop* 0)
  nil)

(defun bk-slot (bnk)
  "the stream slot of the BINK at BNK (its InternalId names it), -1 when there is none"
  (declare (type u64 bnk))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (when (/= bnk 0)
      (let ((id (mem-read 64 (+ bnk 48) :le)))
        (declare (type u64 id))
        (when (/= id 0)
          (dotimes (i +bk-max+) (when (= (aref *bk-id* i) id) (setq r i))))))
    r))

(defun bk-set-error (code)
  (declare (type u32 code))
  (setq *bk-err* code)
  nil)

(defun bk-release (s)
  "the planes stream S allocated are given back (its callers' free, else the heap's)"
  (declare (type u32 s))
  (dotimes (j (aref *bk-owned-n* s))
    (let ((k (+ (* s +bk-owned-max+) j)))
      (if (/= (aref *bk-owned-free* k) 0)
          (guest-call (aref *bk-owned-free* k) (aref *bk-owned* k) 0 0 0)
          (heap-free (aref *bk-owned* k)))))
  (setf (aref *bk-owned-n* s) 0)
  nil)

(defun bk-fbset-count (s)
  "the frame buffer sets stream S has: 0 with none registered, else the declared total (1 to 3)"
  (declare (type u32 s))
  (let ((fb (aref *bk-fbset* s)))
    (declare (type u64 fb))
    (if (= fb 0)
        0
        (let ((total (mem-read 32 fb :le)))
          (declare (type u32 total))
          (cond ((or (= total 0) (>= total #x80000000)) 1)
                ((>= total 3) 3)
                (t total))))))

(defun bk-rate (bnk)
  "max(1, FrameRate) of the stream struct BNK"
  (max 1 (mem-read 32 (+ bnk 20) :le)))

(defun bk-div (bnk)
  "max(1, FrameRateDiv) of the stream struct BNK"
  (max 1 (mem-read 32 (+ bnk 24) :le)))

(defun bk-advance (bnk)
  "BinkNextFrame's state: the frame counter moves on, or wraps to 1 when the stream loops"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (when (and (>= s 0) (= (mem-read 32 (+ bnk 36) :le) 0))
      (let ((total (max 1 (mem-read 32 (+ bnk 8) :le)))
            (cur (mem-read 32 (+ bnk 12) :le)))
        (declare (type u32 total cur))
        (cond ((>= cur total)
               (if (= (aref *bk-loop* s) 1)
                   (mem-write 32 (+ bnk 12) 1 :le)
                   (mem-write 32 (+ bnk 12) total :le)))
              (t (mem-write 32 (+ bnk 12) (+ cur 1) :le)))))
    nil))

(defun bk-decode-refused ()
  "a frame that needs the bitstream decoder: none is described, so no picture (see the header)"
  (setq *bk-undecoded* (+ *bk-undecoded* 1))
  -1)

;;; ---- opening (refused: no file layer) and closing -------------------------------------------

(defun bk-open (name)
  (declare (type u64 name))
  (if (or (= name 0) (= (mem-read 8 name :le) 0))
      (progn (bk-set-error +bk-err-empty-name+) 0)
      (progn (bk-set-error +bk-err-open-refused+) 0)))

(defxhle "Bink2Scarlett.dll" "BinkOpen"
  (bk-open name))

(defxhle "Bink2Scarlett.dll" "BinkOpenWithOptions"
  ;; the options are a structure the shim does not read: the same refusal as BinkOpen
  (bk-open name))

(defxhle "Bink2Scarlett.dll" "BinkClose"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (when (>= s 0)
      (bk-release s)
      (setf (aref *bk-id* s) 0 (aref *bk-ptr* s) 0 (aref *bk-fbset* s) 0))
    0))

(defxhle "Bink2Scarlett.dll" "BinkFreeGlobals"
  (dotimes (s +bk-max+)
    (when (/= (aref *bk-id* s) 0)
      (bk-release s)
      (setf (aref *bk-id* s) 0 (aref *bk-ptr* s) 0 (aref *bk-fbset* s) 0)))
  (setq *bk-malloc* 0 *bk-free* 0 *bk-fopen* 0 *bk-fread* 0 *bk-fclose* 0 *bk-snd-open* 0 *bk-snd-param* 0
        *bk-run* 0 *bk-stop* 0)
  (bk-set-error +bk-err-none+)
  0)

;;; ---- the frame loop ---------------------------------------------------------------------------

(defxhle "Bink2Scarlett.dll" "BinkDoFrame"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (cond ((< s 0) -1)
          ((/= (mem-read 32 (+ bnk 36) :le) 0) 0)
          (t (bk-decode-refused)))))

(defxhle "Bink2Scarlett.dll" "BinkNextFrame"
  (progn (bk-advance bnk) 0))

(defxhle "Bink2Scarlett.dll" "BinkWait"
  (if (= bnk 0) 0 (if (/= (mem-read 32 (+ bnk 36) :le) 0) 1 0)))

(defxhle "Bink2Scarlett.dll" "BinkCopyToBuffer"
  ;; the picture of the last decode is not kept (no decoder): the copy has nothing to give
  (progn (setq *bk-undecoded* (+ *bk-undecoded* 1)) -1))

(defxhle "Bink2Scarlett.dll" "BinkPause"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        0
        (let ((p (if (/= pause 0) 1 0)))
          (mem-write 32 (+ bnk 36) p :le)
          p))))

(defxhle "Bink2Scarlett.dll" "BinkGoto"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (when (>= s 0)
      ;; the target frame is set; its picture needs the decoder, so no decode runs here
      (let* ((total (max 1 (mem-read 32 (+ bnk 8) :le)))
             (clamped (min (max frame 1) total))
             (cur (mem-read 32 (+ bnk 12) :le)))
        (declare (type u32 total clamped cur))
        (when (< clamped cur) (setf (aref *bk-skipped* s) (+ (aref *bk-skipped* s) 1)))
        (mem-write 32 (+ bnk 12) clamped :le)))
    0))

(defxhle "Bink2Scarlett.dll" "BinkSetSoundOnOff"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (when (>= s 0) (mem-write 32 (+ bnk 40) (if (/= onoff 0) 1 0) :le))
    0))

(defxhle "Bink2Scarlett.dll" "BinkSetVolume"
  ;; the track id is not used by the shim: the stream has one volume
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (when (>= s 0)
      ;; an i32 argument arrives sign-extended: its low 32 bits, negative (high bit) clamped to 0
      (let ((v (logand volume #xFFFFFFFF)))
        (mem-write 32 (+ bnk 44) (cond ((>= v #x80000000) 0) ((> v 65536) 65536) (t v)) :le)))
    0))

(defxhle "Bink2Scarlett.dll" "BinkSetWillLoop"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        0
        (let ((on (if (/= will-loop 0) 1 0)))
          (setf (aref *bk-loop* s) on)
          (mem-write 32 (+ bnk 32)
                     (if (= on 1)
                         (logior (mem-read 32 (+ bnk 32) :le) +bk-loop-flag+)
                         (logand (mem-read 32 (+ bnk 32) :le) (logxor #xFFFFFFFF +bk-loop-flag+)))
                     :le)
          on))))

(defxhle "Bink2Scarlett.dll" "BinkIsLooping"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (if (< s 0) 0 (aref *bk-loop* s))))

(defxhle "Bink2Scarlett.dll" "BinkShouldSkip"
  ;; the last wait unanswered, the last read failed, or the last frame was a skip packet (none without a decoder)
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        0
        (if (or (= (aref *bk-expired* s) 1) (/= (mem-read 32 (+ bnk 28) :le) 0)) 1 0))))

(defxhle "Bink2Scarlett.dll" "BinkGetKeyFrame"
  ;; a stream's frame table is read by the container: with none, the shim answers frame 1
  (if (< (bk-slot bnk) 0) 0 1))

(defxhle "Bink2Scarlett.dll" "BinkDoFrameAsyncMulti"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (cond ((or (= bnk 0) (= frames 0) (= num-frames 0)) -1)
          ((< s 0) -1)
          (t (let ((result 0) (total (max 1 (mem-read 32 (+ bnk 8) :le))))
               (declare (type (signed-byte 32) result) (type u32 total))
               (dotimes (i num-frames)
                 (let ((f (mem-read 32 (+ frames (* 4 i)) :le)))
                   (declare (type u32 f))
                   (mem-write 32 (+ bnk 12) (min (max f 1) total) :le)
                   (progn (bk-decode-refused) (setq result -1))))
               (setf (aref *bk-inflight* s) 0 (aref *bk-expired* s) 0)
               result)))))

(defxhle "Bink2Scarlett.dll" "BinkDoFrameAsyncWait"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (cond ((= bnk 0) 0)
          ((< s 0) 0)
          (t (setf (aref *bk-expired* s) (if (/= (aref *bk-inflight* s) 0) 1 0))
             (if (= (aref *bk-expired* s) 1) 0 1)))))

;;; ---- summary, timing, memory and sound system ------------------------------------------------

(defxhle "Bink2Scarlett.dll" "BinkGetSummary"
  (if (or (= bnk 0) (= sum 0))
      0
      (progn
        (dotimes (i 44) (mem-write 8 (+ sum i) 0 :le))
        (let ((s (bk-slot bnk)))
          (declare (type (signed-byte 32) s))
          (when (>= s 0)
            (let ((rate (bk-rate bnk)) (div (bk-div bnk)))
              (declare (type u32 rate div))
              (let ((frames (mem-read 32 (+ bnk 8) :le)))
                (declare (type u32 frames))
                (mem-write 32 sum (mem-read 32 bnk :le) :le)
                (mem-write 32 (+ sum 4) (mem-read 32 (+ bnk 4) :le) :le)
                (mem-write 32 (+ sum 8) (floor (logand (* frames 1000 div) #xFFFFFFFF) rate) :le)
                (mem-write 32 (+ sum 12) (mem-read 32 (+ bnk 20) :le) :le)
                (mem-write 32 (+ sum 16) (mem-read 32 (+ bnk 24) :le) :le)
                (mem-write 32 (+ sum 20) (mem-read 32 (+ bnk 20) :le) :le)
                (mem-write 32 (+ sum 24) (mem-read 32 (+ bnk 24) :le) :le)
                (mem-write 32 (+ sum 32) frames :le)
                (mem-write 32 (+ sum 36) (aref *bk-played* s) :le)
                (mem-write 32 (+ sum 40) (aref *bk-skipped* s) :le)))))
        0)))

(defxhle "Bink2Scarlett.dll" "BinkGetFrameDurationMicros"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (if (< s 0)
        0
        (let ((rate (bk-rate bnk)) (div (bk-div bnk)))
          (declare (type u32 rate div))
          (floor (* 1000000 div) rate)))))

(defxhle "Bink2Scarlett.dll" "BinkSetMemory"
  (if (and (/= malloc-fn 0) (/= free-fn 0))
      (progn (setq *bk-malloc* malloc-fn *bk-free* free-fn) 0)
      (progn (setq *bk-malloc* 0 *bk-free* 0) 0)))

(defxhle "Bink2Scarlett.dll" "BinkSetOSFileCallbacks"
  ;; the seek callback is not used: every read names its offset
  (if (and (/= open-fn 0) (/= read-fn 0) (/= close-fn 0))
      (progn (setq *bk-fopen* open-fn *bk-fread* read-fn *bk-fclose* close-fn) 0)
      (progn (setq *bk-fopen* 0 *bk-fread* 0 *bk-fclose* 0) 0)))

(defxhle "Bink2Scarlett.dll" "BinkSetSoundSystem"
  (let ((previous *bk-snd-open*))
    (declare (type u64 previous))
    (setq *bk-snd-open* open-fn *bk-snd-param* param)
    previous))

(defxhle "Bink2Scarlett.dll" "BinkGetError"
  (progn
    (when (= *bk-errbuf* 0) (setq *bk-errbuf* (heap-alloc 128)))
    (if (= *bk-errbuf* 0)
        0
        (progn
              (guest-zero (wrap 32 *bk-errbuf*) 128)
              (case *bk-err*
                (1 (put-literal *bk-errbuf* "BinkOpen: the file layer is not connected yet"))
                (2 (put-literal *bk-errbuf* "BinkOpen: empty filename"))
                (3 (put-literal *bk-errbuf* "BinkRegisterFrameBuffers: the frame buffer ring is not between 1 and BINKFRAMEBUFFER_SETS frames"))
                (4 (put-literal *bk-errbuf* "BinkStartAsyncThread: thread index is out of range"))
                (5 (put-literal *bk-errbuf* "BinkRegisterFrameBuffers: plane allocation failed"))
                (6 (put-literal *bk-errbuf* "BinkGetAudioTrackInfo: the stream has no such audio track"))
                (t (when (/= *bk-err* +bk-err-none+) (put-literal *bk-errbuf* "Bink: error"))))
              *bk-errbuf*))))

;;; ---- frame buffers and platform info ---------------------------------------------------------

(defxhle "Bink2Scarlett.dll" "BinkGetFrameBuffersInfo"
  (if (= fbset 0)
      0
      (let ((s (bk-slot bnk)))
        (declare (type (signed-byte 32) s))
        (let ((w (if (>= s 0) (mem-read 32 bnk :le) 0))
              (h (if (>= s 0) (mem-read 32 (+ bnk 4) :le) 0)))
          (declare (type u32 w h))
          (mem-write 32 fbset 3 :le)
          (mem-write 32 (+ fbset 4) w :le)
          (mem-write 32 (+ fbset 8) h :le)
          (mem-write 32 (+ fbset 12) (floor (+ w 1) 2) :le)
          (mem-write 32 (+ fbset 16) (floor (+ h 1) 2) :le)
          (dotimes (set 3)
            (dotimes (p 5)
              (let ((pl (+ fbset 24 (* set 80) (* p 16))))
                (mem-write 64 pl 0 :le)
                (mem-write 32 (+ pl 8) 1 :le)
                (mem-write 32 (+ pl 12) 0 :le))))
          0))))

(defun bk-plane-bytes (plane w h cw ch)
  "the bytes of plane PLANE (Y 0, Cr 1, Cb 2, A 3; H 4 is none)"
  (declare (type u32 plane w h cw ch))
  (case plane
    ((0 3) (* w h))
    ((1 2) (* cw ch))
    (t 0)))

(defun bk-plane-pitch (plane w cw)
  "the pitch of plane PLANE (0 for H)"
  (declare (type u32 plane w cw))
  (case plane
    ((0 3) w)
    ((1 2) cw)
    (t 0)))

(defun bk-alloc-plane (s pl bytes pitch)
  "the plane descriptor PL of stream S: a buffer of BYTES when it has none and may allocate -> 1 (done or not needed), 0 when the allocation failed"
  (declare (type (signed-byte 32) s) (type u64 pl) (type u32 bytes pitch))
  (let ((buf (mem-read 64 pl :le)) (alloc (mem-read 32 (+ pl 8) :le)))
    (declare (type u64 buf) (type u32 alloc))
    (cond ((/= buf 0)
           (when (= (mem-read 32 (+ pl 12) :le) 0) (mem-write 32 (+ pl 12) pitch :le))
           (mem-write 32 (+ pl 8) 0 :le)
           1)
          ((= alloc 0) 1)
          ((>= (aref *bk-owned-n* s) +bk-owned-max+) 0)
          (t
           (let* ((caller (and (/= *bk-malloc* 0) (/= *bk-free* 0)))
                  (mem (if caller (guest-call *bk-malloc* bytes 0 0 0) (heap-alloc bytes)))
                  (n (aref *bk-owned-n* s))
                  (k (+ (* s +bk-owned-max+) n)))
             (declare (type u64 mem) (type u32 n k))
             (cond ((= mem 0) 0)
                   (t (when caller (guest-zero (wrap 32 mem) bytes))
                      (mem-write 64 pl mem :le)
                      (mem-write 32 (+ pl 12) pitch :le)
                      (setf (aref *bk-owned* k) mem
                            (aref *bk-owned-free* k) (if caller *bk-free* 0)
                            (aref *bk-owned-n* s) (+ n 1))
                      1)))))))

(defun bk-register (s bnk fbset)
  "BinkRegisterFrameBuffers of stream S (its struct BNK, the set FBSET) -> 1, or 0 with the last error set"
  (declare (type (signed-byte 32) s) (type u64 bnk fbset))
  (let ((w (mem-read 32 bnk :le)) (h (mem-read 32 (+ bnk 4) :le)) (declared (mem-read 32 fbset :le)))
    (declare (type u32 w h declared))
    (cond ((or (= w 0) (= h 0)) 0)
          ((or (< declared 1) (> declared 3)) (bk-set-error +bk-err-ring+) 0)
          (t
           (bk-release s)
           (setf (aref *bk-fbset* s) fbset)
           (let ((cw (floor (+ w 1) 2)) (ch (floor (+ h 1) 2)) (ok 1))
             (declare (type u32 cw ch ok))
             (dotimes (st declared)
               (dotimes (p 5)
                 (let ((bytes (bk-plane-bytes p w h cw ch)) (pitch (bk-plane-pitch p w cw)))
                   (declare (type u32 bytes pitch))
                   (when (and (/= bytes 0) (= ok 1))
                     (when (= (bk-alloc-plane s (+ fbset 24 (* st 80) (* p 16)) bytes pitch) 0)
                       (setq ok 0))))))
             (cond ((= ok 0)
                    (bk-release s)
                    (setf (aref *bk-fbset* s) 0)
                    (bk-set-error +bk-err-alloc+)
                    0)
                   (t (bk-set-error +bk-err-none+) 1)))))))

(defxhle "Bink2Scarlett.dll" "BinkRegisterFrameBuffers"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (cond ((or (= bnk 0) (= fbset 0)) 0)
          ((< s 0) 0)
          (t (bk-register s bnk fbset)))))

(defxhle "Bink2Scarlett.dll" "BinkGetPlatformInfo"
  (if (= info 0)
      0
      (progn
        (dotimes (i 40) (mem-write 8 (+ info i) 0 :le))
        (let ((s (bk-slot bnk)))
          (declare (type (signed-byte 32) s))
          (if (< s 0)
              0
              (let* ((w (mem-read 32 bnk :le)) (h (mem-read 32 (+ bnk 4) :le))
                     (sets (bk-fbset-count s))
                     (running 0))
                (declare (type u32 w h sets running))
                (dotimes (i +bk-async+)
                  (when (/= (logand *bk-run* (ash 1 i)) 0) (setq running (+ running 1))))
                (mem-write 32 info w :le)
                (mem-write 32 (+ info 4) h :le)
                (mem-write 32 (+ info 8) w :le)
                (mem-write 32 (+ info 12) (floor (+ w 1) 2) :le)
                (mem-write 32 (+ info 16) sets :le)
                (mem-write 32 (+ info 20) 5 :le)
                (mem-write 32 (+ info 24) running :le)
                (mem-write 32 (+ info 28) (mem-read 32 (+ bnk 32) :le) :le)
                (when (and (> sets 0) (/= (aref *bk-fbset* s) 0))
                  (let ((fb (aref *bk-fbset* s)))
                    (declare (type u64 fb))
                    (mem-write 64 (+ info 32) (mem-read 64 (+ fb 24) :le) :le)
                    (let ((ypitch (mem-read 32 (+ fb 36) :le)) (cpitch (mem-read 32 (+ fb 52) :le)))
                      (declare (type u32 ypitch cpitch))
                      (when (/= ypitch 0) (mem-write 32 (+ info 8) ypitch :le))
                      (when (/= cpitch 0) (mem-write 32 (+ info 12) cpitch :le)))))
                1))))))

;;; ---- the async pool ---------------------------------------------------------------------------

(defxhle "Bink2Scarlett.dll" "BinkStartAsyncThread"
  (if (>= thread-num +bk-async+)
      (progn (bk-set-error +bk-err-thread+) 0)
      (let ((bit (ash 1 thread-num)))
        (declare (type u32 bit))
        (setq *bk-run* (logior *bk-run* bit) *bk-stop* (logand *bk-stop* (logxor #xFFFFFFFF bit)))
        0)))

(defxhle "Bink2Scarlett.dll" "BinkRequestStopAsyncThreadsMulti"
  (if (>= thread-num +bk-async+)
      (progn (bk-set-error +bk-err-thread+) 0)
      (let ((count (max 1 (min thread-count (- +bk-async+ thread-num)))))
        (declare (type u32 count))
        (dotimes (i count)
          (let ((bit (ash 1 (+ thread-num i))))
            (declare (type u32 bit))
            (when (/= (logand *bk-run* bit) 0) (setq *bk-stop* (logior *bk-stop* bit)))))
        0)))

(defxhle "Bink2Scarlett.dll" "BinkWaitStopAsyncThreadsMulti"
  (if (>= thread-num +bk-async+)
      (progn (bk-set-error +bk-err-thread+) 0)
      (let ((count (max 1 (min thread-count (- +bk-async+ thread-num)))))
        (declare (type u32 count))
        (dotimes (i count)
          (let ((mask (logxor #xFFFFFFFF (ash 1 (+ thread-num i)))))
            (declare (type u32 mask))
            (setq *bk-run* (logand *bk-run* mask) *bk-stop* (logand *bk-stop* mask))))
        0)))

;;; ---- audio: no track list until a container is read (see the header) ------------------------

(defxhle "Bink2Scarlett.dll" "BinkGetAudioTrackCount"
  0)

(defxhle "Bink2Scarlett.dll" "BinkGetAudioTrackInfo"
  (if (or (= bnk 0) (= info 0))
      0
      (progn
        (dotimes (i 40) (mem-write 8 (+ info i) 0 :le))
        (if (< (bk-slot bnk) 0)
            0
            (progn (bk-set-error +bk-err-no-track+) 0)))))

(defxhle "Bink2Scarlett.dll" "BinkReadAudioFrames"
  0)

(defxhle "Bink2Scarlett.dll" "BinkSetSoundTrack"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (cond ((< s 0) +bk-all-tracks+)
          (t (let ((previous (aref *bk-sel* s)))
               (declare (type u32 previous))
               (if (/= track +bk-all-tracks+)
                   (progn (bk-set-error +bk-err-no-track+) previous)
                   (progn (setf (aref *bk-sel* s) track) previous)))))))

(defxhle "Bink2Scarlett.dll" "BinkGetSoundTrack"
  (let ((s (bk-slot bnk)))
    (declare (type (signed-byte 32) s))
    (if (< s 0) +bk-all-tracks+ (aref *bk-sel* s))))

(defxhle "Bink2Scarlett.dll" "BinkGetAudioTimestampMicros"
  0)
