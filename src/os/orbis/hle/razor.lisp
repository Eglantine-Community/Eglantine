;;;; razor.lisp - libSceRazorCpu: the profiler's CPU markers, with no profiler attached.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Razor CPU is the SDK's CPU profiler. A game pushes and pops named
;;;; markers, tags its buffers, plots values and writes bookmarks; with no
;;;; capture running (none is ever started: sceRazorCpuIsCapturing 0) each
;;;; of these is accepted and has no visible effect, and its result is 0.
;;;; What is visible: the library's initialisation (sceRazorCpuInitializeInternal,
;;;; once), the data-tag storage (96 bytes a tag, zeroed by InitDataTags), a
;;;; flush that never occurred, the GPU marker context's version byte (1) and
;;;; a capture that cannot start. Results, checks and error codes as
;;;; [KYTYPS5] src/libs/libRazorCpu.cpp (the markers, Sync, IsCapturing) and
;;;; [ANYPS5] core/libs/prx/libSceRazorCpu/Export.cpp (the rest). The marker
;;;; callbacks a game sets are kept nowhere: no capture calls them.

(in-package :os.orbis)

(defconstant +razor-not-initialized+ #x80580000)
(defconstant +razor-already-initialized+ #x80580001)
(defconstant +razor-invalid-argument+ #x80580004)
(defconstant +razor-insufficient-buffer+ #x80580005)
(defconstant +razor-capture-not-enabled+ #x8058000C)
(defconstant +razor-tag-bytes+ 96)                 ; the storage of one data tag
(defconstant +razor-einval+ 22)                    ; InitializeGpuMarkerContext's answer: an errno, not a code

(declaim (type u8 *razor-init*))
(defparameter *razor-init* 0)

;; [KYTYPS5] LibRazorCpu: RazorCpuIsCapturing, RazorCpuPushMarker, RazorCpuPopMarker,
;; RazorCpuNamedSync, RazorCpuSync, sceRazorCpuPushMarkerStatic: 0, no capture
(defhle "libSceRazorCpu" "sceRazorCpuIsCapturing" :ret :u32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuPushMarker" :ret :i32 :args ((label :addr) (color :u32) (flags :u32)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuPushMarkerStatic" :ret :i32 :args ((name-arg :addr) (color :u32) (flags :u32)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuPopMarker" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuNamedSync" :ret :i32 :args ((label :addr)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuSync" :ret :i32 :args () 0)
;; [ANYPS5] Export.cpp: the same answer for the rest of the markers and the tags
(defhle "libSceRazorCpu" "sceRazorCpuJobManagerDispatch" :ret :i32 :args ((label :addr) (first-id :u16) (second-id :u16) (first-count :u16) (second-count :u16) (first-value :u64) (second-value :u64)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuJobManagerJob" :ret :i32 :args ((first-id :u16) (second-id :u16) (third-id :u16) (event :u16)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuJobManagerSequence" :ret :i32 :args ((label :addr) (first-id :u16) (second-id :u16) (event :u16)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuPlotValue" :ret :i32 :args ((series :addr) (value :f32)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuWriteBookmark" :ret :i32 :args ((label :addr) (description :addr)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuWriteBookmarkEnd" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuDisableFiberUserMarkers" :ret :void :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuShutdownDataTags" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuTagArray" :ret :i32 :args ((label :addr) (category :u32) (array :addr) (buffer-size :usize) (element-size :usize)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuTagBuffer" :ret :i32 :args ((label :addr) (category :u32) (buffer :addr) (buffer-size :usize)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuResizeTaggedBuffer" :ret :i32 :args ((category :u32) (buffer :addr) (new-buffer-size :usize)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuUnTagBuffer" :ret :i32 :args ((category :u32) (buffer :addr)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuBeginLogicalFileAccess" :ret :i32 :args ((filename :addr) (tag :u64) (size :u64) (operation :u8)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuEndLogicalFileAccess" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuFiberLogNameChange" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuFiberSwitch" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuGpuMarkerSync" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuSetPopMarkerCallback" :ret :void :args ((callback :addr)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuSetPushMarkerCallback" :ret :void :args ((callback :addr)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuSetPushMarkerStaticCallback" :ret :void :args ((callback :addr)) 0)
(defhle "libSceRazorCpu" "sceRazorCpuWorkloadRunBegin" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuWorkloadRunBeginEx" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuWorkloadRunEnd" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuWorkloadSubmit" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuUserSignalWaitBegin" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuUserSignalWaitBeginEx" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuUserSignalWaitEnd" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuUserSignalPost" :ret :i32 :args () 0)
(defhle "libSceRazorCpu" "sceRazorCpuUserSignalPostEx" :ret :i32 :args () 0)

;; (void *context) -> 0, once: the context's callback at #x48 must be null ([ANYPS5]
;; sceRazorCpuInitializeInternal stops on another; here it is said and not called)
(defhle "libSceRazorCpu" "sceRazorCpuInitializeInternal" :ret :i32 :args ((ctx :addr))
  (cond ((= *razor-init* 1) +razor-already-initialized+)
        ((= ctx 0) +razor-invalid-argument+)
        (t (unless (= (mem-read 64 (+ ctx #x48) :le) 0)
             (say 1 "razor: sceRazorCpuInitializeInternal's callback is not called"))
           (setq *razor-init* 1)
           0)))

;; (void *buffer, size_t bytes) -> 0: the buffer zeroed; before the initialisation 0 and nothing done
(defhle "libSceRazorCpu" "sceRazorCpuInitDataTags" :ret :i32 :args ((buf :addr) (size :usize))
  (cond ((= *razor-init* 0) 0)
        ((= buf 0) +razor-invalid-argument+)
        ((< size +razor-tag-bytes+) +razor-insufficient-buffer+)
        ((< (- #xFFFFFFFFFFFFFFFF buf) size) +razor-invalid-argument+)
        (t (dotimes (i size) (mem-write 8 (+ buf i) 0 :le)) 0)))

;; (u32 tags) -> bytes: 96 a tag, 0 before the initialisation
(defhle "libSceRazorCpu" "sceRazorCpuGetDataTagStorageSize" :ret :usize :args ((n :u32))
  (if (= *razor-init* 0) 0 (* n +razor-tag-bytes+)))

;; (u64 *time spent) -> false: no flush; the time 0 once initialised
(defhle "libSceRazorCpu" "sceRazorCpuFlushOccurred" :ret :bool :args ((out :addr))
  (progn (unless (or (= *razor-init* 0) (= out 0)) (mem-write 64 out 0 :le)) 0))

;; (const u8 *context) -> 0 when its first byte (the version) is 1, else EINVAL (22)
(defhle "libSceRazorCpu" "sceRazorCpuInitializeGpuMarkerContext" :ret :i32 :args ((ctx :addr))
  (if (or (= ctx 0) (/= (mem-read 8 ctx :le) 1)) +razor-einval+ 0))

;; a capture is never enabled
(defhle "libSceRazorCpu" "sceRazorCpuStartCaptureInternal" :ret :i32 :args ()
  (if (= *razor-init* 0) +razor-not-initialized+ +razor-capture-not-enabled+))
(defhle "libSceRazorCpu" "sceRazorCpuStopCaptureInternal" :ret :i32 :args ()
  (if (= *razor-init* 0) +razor-not-initialized+ +razor-capture-not-enabled+))
