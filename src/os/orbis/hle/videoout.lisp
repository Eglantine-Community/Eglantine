;;;; videoout.lisp - libSceVideoOut's HLE: the main port, its buffers, flips, vblanks and their events.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The PS4's and the PS5's library alike (the PS5's own functions are
;;;; src/sys/ps5/hle/videoout.lisp's). One port (the main bus, handle 1) at
;;;; 1920 x 1080, 59.94 Hz. Buffers and flips go to the Orbis display
;;;; (src/os/orbis/display.lisp; the machine's display shows them),
;;;; which queues a flip and does it at a vblank (1/60 s of the guest's
;;;; clock); the flip's event (ident 6, filter VideoOut, data: the flip
;;;; argument << 16) at that vblank, and each vblank's event (ident 7), are
;;;; triggered on the event queues that asked for them
;;;; (src/os/orbis/hle/equeue.lisp). Waiting for a vblank moves the
;;;; guest's clock to it.
;;;;
;;;; Structures (SceVideoOutBufferAttribute, FlipStatus, VblankStatus,
;;;; ResolutionStatus), names, NIDs and error codes as shadPS4's
;;;; src/core/libraries/videoout/{video_out,buffer,driver}.{h,cpp} declare
;;;; them [SHADPS4].

(in-package :os.orbis)

(defconstant +vo-handle+ 1)
(defconstant +vo-error-invalid-handle+ #x8029000B)
(defconstant +vo-error-invalid-event+ #x80290009)
(defconstant +vo-flip-ident+ 6)
(defconstant +vo-vblank-ident+ 7)
(defconstant +vo-filter+ #xFFF3)            ; -13

(declaim (type u32 *vo-groups*))
(defparameter *vo-groups* 0)

(defhle "libSceVideoOut" "sceVideoOutOpen" :ret :i32 :args ((user :i32) (bus :i32) (index :i32) (param :addr))
  (if (= bus 0) +vo-handle+ #x80290002))
(defhle "libSceVideoOut" "sceVideoOutClose" :ret :i32 :args ((handle :i32)) 0)

;; (*attr format tiling aspect width height [stack] pitch): SceVideoOutBufferAttribute {u32 format;
;; s32 tiling; s32 aspect; u32 width, height, pitch; u32 option, reserved0; u64 reserved1}
(defhle "libSceVideoOut" "sceVideoOutSetBufferAttribute" :ret :void :args ((attr :addr) (format :u32) (tiling :u32) (aspect :u32) (width :u32) (height :u32) (pitch-in-pixel :u32))
  (mem-write 32 attr format :le) (mem-write 32 (+ attr 4) tiling :le) (mem-write 32 (+ attr 8) aspect :le)
  (mem-write 32 (+ attr 12) width :le) (mem-write 32 (+ attr 16) height :le)
  (mem-write 32 (+ attr 20) (stack-arg 0) :le) (mem-write 32 (+ attr 24) 0 :le)
  (mem-write 32 (+ attr 28) 0 :le) (mem-write 64 (+ attr 32) 0 :le)
  0)

;; (handle start *addresses count *attr) -> the attribute group's index
(defhle "libSceVideoOut" "sceVideoOutRegisterBuffers" :ret :i32 :args ((handle :i32) (start :i32) (addresses :addr) (count :i32) (attr :addr))
  (if (/= handle +vo-handle+)
      +vo-error-invalid-handle+
      (progn
        (dotimes (i (min count 16))
          (let ((a (mem-read 64 (+ addresses (* 8 i)) :le)))
            (display-register (wrap 32 (+ start i)) (wrap 32 a) (mem-read 32 attr :le) (mem-read 32 (+ attr 4) :le)
                              (mem-read 32 (+ attr 12) :le) (mem-read 32 (+ attr 16) :le)
                              (mem-read 32 (+ attr 20) :le))
            (say 1 "videoout: buffer " (udec (+ start i)) " at " (hex a 8) " " (udec (mem-read 32 (+ attr 12) :le))
                 "x" (udec (mem-read 32 (+ attr 16) :le)) " format " (hex (mem-read 32 attr :le) 8)
                 " tiling " (udec (mem-read 32 (+ attr 4) :le)))))
        (let ((g *vo-groups*))
          (setq *vo-groups* (min 3 (+ g 1)))
          g))))
(defhle "libSceVideoOut" "sceVideoOutUnregisterBuffers" :ret :i32 :args ((handle :i32) (group :i32)) 0)
(defhle "libSceVideoOut" "sceVideoOutSetFlipRate" :ret :i32 :args ((handle :i32) (rate :i32))
  (if (> rate 2) #x80290010 (progn (setq *dsp-rate* (wrap 32 rate)) 0)))       ; 60, 30, 20 Hz
(defhle "libSceVideoOut" "sceVideoOutSetWindowModeMargins" :ret :i32 :args ((handle :i32) (top :i32) (bottom :i32)) 0)
(defhle "libSceVideoOut" "sceVideoOutAdjustColor" :ret :i32 :args ((handle :i32) (settings :addr)) 0)
(defhle "libSceVideoOut" "sceVideoOutColorSettingsSetGamma" :ret :i32 :args ((settings :addr) (gamma :f32))
  (mem-write 32 settings #x3F800000 :le)     ; the gamma, a float argument (XMM0), taken as 1.0
  0)
(defhle "libSceVideoOut" "sceVideoOutGetDeviceCapabilityInfo" :ret :u64 :args ((handle :u64) (info :u64))
  (mem-write 64 info 0 :le)
  0)

(defhle "libSceVideoOut" "sceVideoOutAddFlipEvent" :ret :i32 :args ((eq :i64) (handle :i32) (udata :addr))
  (equeue-add eq +vo-flip-ident+ +vo-filter+ #x21 udata))     ; EV_ADD | EV_CLEAR
(defhle "libSceVideoOut" "sceVideoOutAddVblankEvent" :ret :i32 :args ((eq :i64) (handle :i32) (udata :addr))
  (equeue-add eq +vo-vblank-ident+ +vo-filter+ #x21 udata))
(defhle "libSceVideoOut" "sceVideoOutDeleteFlipEvent" :ret :i32 :args ((eq :i64) (handle :i32))
  (equeue-delete eq +vo-flip-ident+ +vo-filter+))
(defhle "libSceVideoOut" "sceVideoOutDeleteVblankEvent" :ret :i32 :args ((eq :i64) (handle :i32))
  (equeue-delete eq +vo-vblank-ident+ +vo-filter+))

(defun vo-flip (index arg)
  "flip to buffer INDEX with argument ARG at a coming vblank (its event then: display-tick)"
  (declare (type u64 index arg))
  (display-queue-flip (wrap 32 index) arg)
  0)

;; (handle index mode arg)
(defhle "libSceVideoOut" "sceVideoOutSubmitFlip" :ret :i32 :args ((handle :i32) (index :i32) (mode :i32) (arg :i64))
  (if (/= handle +vo-handle+) +vo-error-invalid-handle+ (vo-flip index arg)))

;; FlipStatus {u64 count, process_time, tsc; s64 flip_arg; u64 submit_tsc, reserved0;
;;             s32 gc_queue_num, flip_pending_num, current_buffer; u32 reserved1}
(defhle "libSceVideoOut" "sceVideoOutGetFlipStatus" :ret :i32 :args ((handle :i32) (status :addr))
  (mem-write 64 status *dsp-flips* :le) (mem-write 64 (+ status 8) (floor *cpu-insns* 1600) :le)
  (mem-write 64 (+ status 16) *cpu-insns* :le) (mem-write 64 (+ status 24) *dsp-flip-arg* :le)
  (mem-write 64 (+ status 32) *cpu-insns* :le) (mem-write 64 (+ status 40) 0 :le)
  (mem-write 32 (+ status 48) 0 :le) (mem-write 32 (+ status 52) *dsp-q-count* :le)
  (mem-write 32 (+ status 56) *dsp-current* :le) (mem-write 32 (+ status 60) 0 :le)
  0)
(defhle "libSceVideoOut" "sceVideoOutIsFlipPending" :ret :i32 :args ((handle :i32)) *dsp-q-count*)

;; VblankStatus {u64 count, process_time, tsc, reserved; u8 flags}
(defhle "libSceVideoOut" "sceVideoOutGetVblankStatus" :ret :i32 :args ((handle :i32) (status :addr))
  (mem-write 64 status *dsp-vblanks* :le) (mem-write 64 (+ status 8) (floor *cpu-insns* 1600) :le)
  (mem-write 64 (+ status 16) *cpu-insns* :le) (mem-write 64 (+ status 24) 0 :le)
  (mem-write 8 (+ status 32) 0 :le)
  0)
(defhle "libSceVideoOut" "sceVideoOutWaitVblank" :ret :i32 :args ((handle :i32))
  (setq *cpu-insns* (max *cpu-insns* *dsp-next-vblank*))
  (display-tick)
  0)

;; ResolutionStatus {s32 full_width, full_height, pane_width, pane_height; u64 refresh_rate;
;;                   f32 screen_size_in_inch; u16 flags, reserved0; u32 reserved1[3]}
(defhle "libSceVideoOut" "sceVideoOutGetResolutionStatus" :ret :i32 :args ((handle :i32) (status :addr))
  (mem-write 32 status 1920 :le) (mem-write 32 (+ status 4) 1080 :le)
  (mem-write 32 (+ status 8) 1920 :le) (mem-write 32 (+ status 12) 1080 :le)
  (mem-write 64 (+ status 16) 3 :le)                  ; 59.94 Hz
  (mem-write 32 (+ status 24) #x42480000 :le)         ; 50.0 inches
  (mem-write 32 (+ status 28) 0 :le) (mem-write 64 (+ status 32) 0 :le) (mem-write 32 (+ status 40) 0 :le)
  0)

;; (handle *label_addr) -> the number of labels
(defhle "libSceVideoOut" "sceVideoOutGetBufferLabelAddress" :ret :i32 :args ((handle :i32) (out :addr))
  (mem-write 64 out +display-labels+ :le)
  16)

(defhle "libSceVideoOut" "sceVideoOutGetEventId" :ret :i32 :args ((ev :addr))
  (if (/= (mem-read 16 (+ ev 8) :le) +vo-filter+)
      +vo-error-invalid-event+
      (case (mem-read 64 ev :le) (6 0) (7 1) (otherwise +vo-error-invalid-event+))))
(defhle "libSceVideoOut" "sceVideoOutGetEventData" :ret :i32 :args ((ev :addr) (out :addr))
  (if (/= (mem-read 16 (+ ev 8) :le) +vo-filter+)
      +vo-error-invalid-event+
      (let ((d (mem-read 64 (+ ev 16) :le)))
        (mem-write 64 out (if (logbitp 63 d) (logior (ash d -16) #xFFFF000000000000) (ash d -16)) :le)
        0)))
(defhle "libSceVideoOut" "sceVideoOutGetEventCount" :ret :i32 :args ((ev :addr))
  (if (/= (mem-read 16 (+ ev 8) :le) +vo-filter+)
      +vo-error-invalid-event+
      (ldb (byte 4 12) (mem-read 64 (+ ev 16) :le))))

;; Mode {u32 size; u8 encoding, range, colorimetry, depth; u64 refresh_rate, resolution; u8 reserved[8]}:
;; "any" is every byte all ones but the size [SHADPS4] (video_out.cpp)
(defhle "libSceVideoOut" "sceVideoOutModeSetAny_" :ret :void :args ((mode :addr) (size :u32))
  (dotimes (i (min size 64)) (mem-write 8 (+ mode i) #xFF :le))
  (mem-write 32 mode size :le)
  0)
;; (handle reserved *mode *options size-mode size-options): the one port takes any mode (SDR)
(defhle "libSceVideoOut" "sceVideoOutConfigureOutputMode_" :ret :i32 :args ((handle :i32) (reserved :u32) (mode :addr) (options :u64) (unused :u64) (size :u32))
  (cond ((/= handle +vo-handle+) +vo-error-invalid-handle+)
        ((/= reserved 0) #x80290001)
        (t 0)))

;; the display's refresh (display.lisp's vblank every 1/60 s of the guest's clock, from the run loop
;; and the scheduler's timer): the vblank event, and the flip event of a flip done at it
(defun display-tick ()
  "a vblank when its time has come, and its events"
  (let ((r (display-vblank-due)))
    (unless (= r 0)
      (equeue-trigger +vo-vblank-ident+ +vo-filter+ 0))
    (when (= r 3)
      (equeue-trigger +vo-flip-ident+ +vo-filter+ (wrap 64 (ash *dsp-flip-arg* 16)))))
  nil)
