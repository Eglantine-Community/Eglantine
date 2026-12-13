;;;; videoout.lisp - libSceVideoOut's functions the PS5 adds: buffer attributes and registration, version 2.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The rest of the library is the Orbis HLE's (src/os/orbis/hle/videoout.lisp),
;;;; whose port, flips and events these buffers go through. The PS5's buffer
;;;; attribute has a 64-bit pixel format and DCC fields:
;;;;
;;;;   SceVideoOutBufferAttribute2 (#x50 bytes) {u32 reserved0, tiling_mode,
;;;;     aspect_ratio, width, height, pitch_in_pixel; u64 option, pixel_format,
;;;;     dcc_cb_register_clear_color; u32 dcc_control, pad0; u64 reserved1[3]}
;;;;   SceVideoOutBuffers (#x20 bytes) {void *data, *metadata, *reserved[2]}
;;;;
;;;; and registration takes a set (an attribute group, 0-3) and a category
;;;; (0 uncompressed, 1 compressed: DCC; #x10, a headset's, is not
;;;; described). Layouts, arguments, checks and error codes as KytyPS5's
;;;; src/graphics/presentation/videoOut.cpp (VideoOutSetBufferAttribute2,
;;;; VideoOutRegisterBuffers2) and src/libs/errno.h have them [KYTYPS5]. A
;;;; registered buffer is the render-target tile mode's whatever its
;;;; attribute (src/sys/ps5/display.lisp).
;;;;
;;;; The output is the port's one display: 1920x1080 (resolution 1), SDR
;;;; (dynamic range 1), 59.94 Hz (refresh 3), no headset. SceVideoOutOutputStatus
;;;; (#x30 bytes) {u32 resolution, dynamic_range; u64 refresh_rate, flags,
;;;; reserved[3]}; SceVideoOutOutputOptions: 16 u32 that must be 0; the
;;;; output modes 1 (default), #xF (119.88 Hz), #x2000C and #x2000F (a
;;;; headset's): the default only is supported. Arguments, checks and codes
;;;; as [KYTYPS5] videoOut.cpp (VideoOutGetOutputStatus, ValidateOutputConfig,
;;;; VideoOutIsOutputSupported, VideoOutConfigureOutput,
;;;; VideoOutSubmitChangeBufferAttribute2); KytyPS5 reports a 4K output and
;;;; supports the headset modes, this port neither.

(in-package :sys.ps5)

(defconstant +vo-error-invalid-value+ #x80290001)
(defconstant +vo-error-invalid-address+ #x80290002)
(defconstant +vo-error-invalid-index+ #x8029000A)
(defconstant +vo-error-invalid-handle+ #x8029000B)
(defconstant +vo-error-slot-occupied+ #x80290010)
(defconstant +vo-error-invalid-option+ #x8029001A)
(defconstant +vo-error-invalid-category+ #x8029001D)
(defconstant +vo-error-unsupported-output-mode+ #x80290016)
(defconstant +vo-error-unavailable-output-mode+ #x80290019)
(defconstant +vo-groups-max+ 4)

;; per buffer: registered, its group (set), its address
(declaim (type (simple-array u8 (4)) *vo2-group-used*) (type (simple-array u8 (16)) *vo2-buffer-used*)
         (type (simple-array u8 (16)) *vo2-buffer-set*) (type (simple-array u32 (16)) *vo2-buffer-addr*)
         (type u64 *vo2-output-mode*))
(defparameter *vo2-group-used* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *vo2-buffer-used* (make-array 16 :element-type 'u8 :initial-element 0))
(defparameter *vo2-buffer-set* (make-array 16 :element-type 'u8 :initial-element 0))
(defparameter *vo2-buffer-addr* (make-array 16 :element-type 'u32 :initial-element 0))
(defparameter *vo2-output-mode* 1)

;; (*attr pixel_format tiling_mode width height option [stack] dcc_control dcc_clear_color)
(defhle "libSceVideoOut" "sceVideoOutSetBufferAttribute2" :ret :void :args ((attr :addr) (format :u64) (tiling :u32) (width :u32) (height :u32) (option :u64) (dcc-control :u32) (dcc-cb-register-clear-color :u64))
  (dotimes (i 10) (mem-write 64 (+ attr (* 8 i)) 0 :le))
  (mem-write 32 (+ attr 4) tiling :le) (mem-write 32 (+ attr 12) width :le)
  (mem-write 32 (+ attr 16) height :le) (mem-write 64 (+ attr 24) option :le)
  (mem-write 64 (+ attr 32) format :le) (mem-write 64 (+ attr 40) (stack-arg 1) :le)
  (mem-write 32 (+ attr 48) (stack-arg 0) :le)
  0)

(defun vo2-register (set start buffers count attr category)
  "register COUNT buffers from BUFFERS at START with the attribute ATTR as group SET -> 0 or an error"
  (declare (type u64 set start buffers count attr category))
  (cond ((= buffers 0) +vo-error-invalid-address+)
        ((= attr 0) +vo-error-invalid-option+)
        ((or (>= set +vo-groups-max+) (>= start +display-buffers+) (< count 1) (> count +display-buffers+)
             (> (+ start count) +display-buffers+))
         +vo-error-invalid-value+)
        ((and (/= category 0) (/= category 1)) +vo-error-invalid-category+)
        ((= (aref *vo2-group-used* set) 1) +vo-error-invalid-index+)
        (t (let ((busy 0))
             (dotimes (i count) (when (= (aref *vo2-buffer-used* (+ start i)) 1) (setq busy 1)))
             (if (= busy 1)
                 +vo-error-slot-occupied+
                 (let ((format (mem-read 64 (+ attr 32) :le)) (w (mem-read 32 (+ attr 12) :le))
                       (h (mem-read 32 (+ attr 16) :le)))
                   (setf (aref *vo2-group-used* set) 1)
                   (dotimes (i count)
                     (let ((a (mem-read 64 (+ buffers (* 32 i)) :le)) (k (wrap 32 (+ start i))))
                       (setf (aref *vo2-buffer-used* k) 1 (aref *vo2-buffer-set* k) set
                             (aref *vo2-buffer-addr* k) (wrap 32 a))
                       (display-register k (wrap 32 a) format (mem-read 32 (+ attr 4) :le) w h w)
                       (say 1 "videoout: buffer " (udec k) " at " (hex a 8) " " (udec w) "x" (udec h)
                            " format " (hex format 16) " category " (udec category))))
                   0))))))

;; (handle set_index buffer_index_start *buffers buffer_num *attr [stack] category option)
(defhle "libSceVideoOut" "sceVideoOutRegisterBuffers2" :ret :i32 :args ((handle :i32) (set :i32) (start :i32) (buffers :addr) (count :i32) (attr :addr) (category :i32) (option :addr))
  (cond ((/= handle 1) +vo-error-invalid-handle+)
        ((/= (stack-arg 1) 0) +vo-error-invalid-option+)
        (t (vo2-register set start buffers count attr (wrap 32 (stack-arg 0))))))
;; (handle set_index *attr *option): the set's buffers take the attribute from their next flip
(defhle "libSceVideoOut" "sceVideoOutSubmitChangeBufferAttribute2" :ret :i32 :args ((handle :i32) (set :i32) (attr :addr) (option :addr))
  (let ((set (wrap 32 set)))
    (cond ((/= handle 1) +vo-error-invalid-handle+)
          ((= attr 0) +vo-error-invalid-option+)
          ((>= set +vo-groups-max+) +vo-error-invalid-index+)
          ((/= option 0) +vo-error-invalid-option+)
          ((= (aref *vo2-group-used* set) 0) +vo-error-invalid-index+)
          (t (let ((format (mem-read 64 (+ attr 32) :le)) (w (mem-read 32 (+ attr 12) :le))
                   (h (mem-read 32 (+ attr 16) :le)))
               (dotimes (k +display-buffers+)
                 (when (and (= (aref *vo2-buffer-used* k) 1) (= (aref *vo2-buffer-set* k) set))
                   (display-register k (aref *vo2-buffer-addr* k) format (mem-read 32 (+ attr 4) :le) w h w)))
               (say 1 "videoout: set " (udec set) " now " (udec w) "x" (udec h) " format " (hex format 16))
               0)))))

(defhle "libSceVideoOut" "sceVideoOutGetOutputStatus" :ret :i32 :args ((handle :i32) (status :addr))
  (cond ((= status 0) +vo-error-invalid-address+)
        ((/= handle 1) +vo-error-invalid-handle+)
        (t (dotimes (i 6) (mem-write 64 (+ status (* 8 i)) 0 :le))
           (mem-write 32 status 1 :le)              ; 1920x1080
           (mem-write 32 (+ status 4) 1 :le)        ; SDR
           (mem-write 64 (+ status 8) 3 :le)        ; 59.94 Hz
           0)))

(defun vo2-output-check (handle mode options reserved-ptr reserved)
  "an output mode request's arguments -> 0, 1 (supported) or an error"
  (declare (type u64 handle mode options reserved-ptr reserved))
  (cond ((/= handle 1) +vo-error-invalid-handle+)
        ((or (/= reserved-ptr 0) (/= reserved 0)) +vo-error-invalid-value+)
        ((and (/= options 0)
              (let ((set 0)) (dotimes (i 8) (when (/= (mem-read 64 (+ options (* 8 i)) :le) 0) (setq set 1)))
                (= set 1)))
         +vo-error-invalid-option+)
        ((= mode 1) 1)
        ((or (= mode #xF) (= mode #x2000C) (= mode #x2000F)) 0)
        (t +vo-error-unsupported-output-mode+)))
;; (handle mode *options reserved_ptr reserved): 1 when the display takes the mode, 0 when not
(defhle "libSceVideoOut" "sceVideoOutIsOutputSupported" :ret :i32 :args ((handle :i32) (mode :u64) (options :addr) (reserved-ptr :addr) (reserved :u64))
  (vo2-output-check (wrap 32 handle) mode options reserved-ptr reserved))
(defhle "libSceVideoOut" "sceVideoOutConfigureOutput" :ret :i32 :args ((handle :i32) (mode :u64) (options :addr) (reserved-ptr :addr) (reserved :u64))
  (let ((r (vo2-output-check (wrap 32 handle) mode options reserved-ptr reserved)))
    (cond ((= r 0) +vo-error-unavailable-output-mode+)
          ((= r 1) (setq *vo2-output-mode* mode) 0)
          (t r))))
;; variable refresh: the display is a fixed 59.94 Hz one, pegged or not
(defhle "libSceVideoOut" "sceVideoOutVrrPegToFixedRate" :ret :i32 :args ((handle :i32) (a :u64) (b :u64))
  (if (/= (wrap 32 handle) 1) +vo-error-invalid-handle+ 0))
(defhle "libSceVideoOut" "sceVideoOutVrrUnpegFromFixedRate" :ret :i32 :args ((handle :i32))
  (if (/= (wrap 32 handle) 1) +vo-error-invalid-handle+ 0))
