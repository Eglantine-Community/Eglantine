;;;; xffx.lisp - FidelityFX upscaling: the contexts, the queries and the jitter (amd_fidelityfx_upscaler_xbox.dll, amd_fidelityfx_loader_xbox.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (commit 04b83c3): src/shims/ffx_upscaler_shim.cpp (the contexts, the descriptor checks and
;;;; return codes, the quality-mode ratios, the jitter sequence, the query answers), src/shims/ffx_loader_shim.cpp (the
;;;; loader forwards to the upscaler, except the swap device check), src/shims/ffx_fsr_temporal.h (kMaxHistorySamples 8),
;;;; include/blackwall/middleware/ffx_abi.h (the return codes, the description types, the quality modes, the layouts).
;;;;
;;;; Facts used, in short:
;;;; - Return codes: OK 0, ERROR 1, UNKNOWN_DESCTYPE 2, RUNTIME_ERROR 3, NO_PROVIDER 4, MEMORY 5, PARAMETER 6.
;;;; - Quality modes 0 to 4 are the ratios 1.0, 1.5, 1.7, 2.0, 3.0 (any other mode: 1.5).
;;;; - Render size: round(display / ratio), at least 1, for each of the two dimensions (float arithmetic, round half
;;;;   away from zero).
;;;; - Jitter phase count: ceil(8 * ratio * ratio) with ratio = display / render (float). Jitter offset: the Halton
;;;;   sequence of base 2 (x) and base 3 (y) at index (index mod count) + 1, minus 0.5.
;;;; - Create: the description type UPSCALE_CREATE, a non-null context and description, and all four sizes non-zero;
;;;;   a DX12 backend in the pNext chain gives the device. Destroy: a live context (E_PARAMETER else). Configure: the
;;;;   sharpness clamped to 0..1 and the sharpening flag. SwapDevice: a non-null device on a live context.
;;;; - Query: the provider version id 00030102h; the ratio, the render size, the phase count and the offset with their
;;;;   null and sign checks; the temporal counters of a context. Dispatch: a non-null colour and output of non-zero sizes
;;;;   (the generic type), a count of dispatches on the context.
;;;; - The loader's SwapDevice takes a description of type SWAP_DEVICE with a non-null device, else UNKNOWN_DESCTYPE or
;;;;   PARAMETER.
;;;;
;;;; Ours:
;;;; - Floats are IEEE binary32 bit patterns, computed with the core primitives (fdiv, fmul, fadd, fsub, fround-int,
;;;;   int-to-f, fcvt-to-int, all in :rne unless said) as docs/float.md asks. The shim's C float arithmetic is the same
;;;;   binary32 in round-to-nearest.
;;;; - The generic dispatch runs the shim's CPU passes (src/lib/fxup.lisp, the facts of its header): the 4x4 Lanczos
;;;;   upscale with the jitter (sin is core's fsin), then RCAS when the context asks and its sharpness is above 0, then
;;;;   the FNV-1a frame hash. The shim's RCAS has no square root (an earlier note here said sqrt of the luma: it is not
;;;;   in the shim at 04b83c3).
;;;; - Refused, each counted in *FX-REFUSED* and returned as RUNTIME_ERROR: code 1, the DX12 dispatch (it needs a D3D12
;;;;   device, which is not connected); code 2, the temporal dispatch (FSR 2 and 3 history: the shim's CPU accumulation,
;;;;   ffx_fsr_temporal.h, is not described here yet); code 3, the generic dispatch with sharpening on and a sharpness
;;;;   of 1.0 (RCAS divides 0 by 0 on a flat area: no defined result, refused before any output is written). Code 0
;;;;   (the generic pass) is no longer refused. The context's dispatch count moves as the shim's does.
;;;; - The temporal counters stay 0 and the max is 8: no temporal dispatch can succeed (above).
;;;; - Contexts: 4 at most (more: MEMORY). A context's handle is a 16-byte block of the title's heap.
;;;; - The provider name is our text, not the shim's: "FidelityFX Upscaler 3.1.2 (xspe HLE)".
;;;; - The SwapDevice keeps the device pointer on every platform (the shim keeps it on Windows only); no AddRef.

(in-package :os.xbox)

(defconstant +fx-ok+ 0)
(defconstant +fx-unknown-desc+ 2)
(defconstant +fx-runtime+ 3)
(defconstant +fx-memory+ 5)
(defconstant +fx-parameter+ 6)

(defconstant +fx-max-ctx+ 4)
(defconstant +fx-ver-id+ #x00030102)
(defconstant +fx-max-history+ 8)

(defconstant +fx-desc-query-version+ #x00000001)
(defconstant +fx-desc-create+ #x00010000)
(defconstant +fx-desc-dispatch+ #x00010001)
(defconstant +fx-desc-ratio+ #x00010002)
(defconstant +fx-desc-render-res+ #x00010003)
(defconstant +fx-desc-phase-count+ #x00010004)
(defconstant +fx-desc-offset+ #x00010005)
(defconstant +fx-desc-configure+ #x00010006)
(defconstant +fx-desc-dispatch-temporal+ #x00010007)
(defconstant +fx-desc-temporal-stats+ #x00010008)
(defconstant +fx-desc-dispatch-dx12+ #x00010009)
(defconstant +fx-desc-backend-dx12+ #x00020001)
(defconstant +fx-desc-swap-device+ #x00020002)

(defconstant +fx-f-one+ #x3F800000)
(defconstant +fx-f-max-finite+ #x7F800000)

(declaim (type (simple-array u64 (4)) *fx-addr* *fx-disp* *fx-dev*)
         (type (simple-array u32 (4)) *fx-flags* *fx-mrw* *fx-mrh* *fx-muw* *fx-muh* *fx-sharp* *fx-major*)
         (type (simple-array u8 (4)) *fx-sharpen*)
         (type (simple-array u32 (5)) *fx-refused*)
         (type u64 *fx-vername*))
(defparameter *fx-addr* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *fx-flags* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *fx-mrw* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *fx-mrh* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *fx-muw* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *fx-muh* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *fx-sharp* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *fx-sharpen* (make-array 4 :element-type 'u8 :initial-element 0))
(defparameter *fx-disp* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *fx-major* (make-array 4 :element-type 'u32 :initial-element 0))
(defparameter *fx-dev* (make-array 4 :element-type 'u64 :initial-element 0))
(defparameter *fx-refused* (make-array 5 :element-type 'u32 :initial-element 0))
(defparameter *fx-vername* 0)

(defun xffx-reset ()
  (dotimes (i +fx-max-ctx+)
    (setf (aref *fx-addr* i) 0 (aref *fx-disp* i) 0 (aref *fx-dev* i) 0))
  (dotimes (i 5) (setf (aref *fx-refused* i) 0))
  (setq *fx-vername* 0)
  nil)

(defun fx-s32 (v)
  "the low 32 bits of V read as a signed integer (an i32 argument, sign-extended by the ABI)"
  (let ((u (logand v #xFFFFFFFF)))
    (declare (type u32 u))
    (if (>= u #x80000000) (- u #x100000000) u)))

(defun fx-find (ctx)
  "the context slot of the handle CTX, -1 when there is none"
  (declare (type u64 ctx))
  (let ((r -1))
    (declare (type (signed-byte 32) r))
    (when (/= ctx 0) (dotimes (i +fx-max-ctx+) (when (= (aref *fx-addr* i) ctx) (setq r i))))
    r))

(defun fx-refuse (code)
  (declare (type u32 code))
  (setf (aref *fx-refused* code) (+ (aref *fx-refused* code) 1))
  +fx-runtime+)

;;; ---- the float arithmetic (binary32 bit patterns) ------------------------------------------

(defun fx-ratio-bits (mode)
  "the quality mode's ratio as binary32 bits: 1.0, 1.5, 1.7, 2.0, 3.0 (1.5 for the others)"
  (declare (type u32 mode))
  (case mode
    (0 #x3F800000)
    (1 #x3FC00000)
    (2 #x3FD9999A)
    (3 #x40000000)
    (4 #x40400000)
    (t #x3FC00000)))

(defun fx-render-dim (display ratio)
  "max(1, round(display / ratio)) with DISPLAY a u32 and RATIO binary32 bits"
  (declare (type u32 display) (type u32 ratio))
  (let* ((q (fdiv :f32 :rne (int-to-f :f32 :rne display) ratio))
         (r (fround-int :f32 :rna q))
         (n (fcvt-to-int :f32 :rtz r 0 #xFFFFFFFF)))
    (declare (type u32 q r))
    (max 1 n)))

(defun fx-phase-count (render display)
  "ceil(8 * ratio * ratio), ratio = display / render (both positive i32 values)"
  (declare (type u32 render display))
  (let* ((ratio (fdiv :f32 :rne (int-to-f :f32 :rne display) (int-to-f :f32 :rne render)))
         (sq (fmul :f32 :rne (fmul :f32 :rne #x41000000 ratio) ratio))
         (c (fround-int :f32 :rup sq)))
    (declare (type u32 ratio sq c))
    (fcvt-to-int :f32 :rtz c 0 #x7FFFFFFF)))

(defun fx-halton (idx base)
  "the Halton value of IDX (a signed i32 index >= 0 when used) in BASE (2 or 3), binary32 bits"
  (declare (type (signed-byte 32) idx) (type u32 base))
  (let ((f #x3F800000) (r 0) (i idx) (bf (int-to-f :f32 :rne base)))
    (declare (type u32 f r bf) (type (signed-byte 32) i))
    (loop while (> i 0)
          do (setq f (fdiv :f32 :rne f bf))
             (setq r (fadd :f32 :rne r (fmul :f32 :rne f (int-to-f :f32 :rne (rem i base)))))
             (setq i (floor i base)))
    r))

(defun fx-jitter-x (index phase)
  "the jitter x of INDEX in a sequence of PHASE phases: Halton base 2 minus 0.5, binary32 bits"
  (declare (type (signed-byte 32) index phase))
  (fsub :f32 :rne (fx-halton (+ (rem index phase) 1) 2) #x3F000000))

(defun fx-jitter-y (index phase)
  "the jitter y of INDEX in a sequence of PHASE phases: Halton base 3 minus 0.5, binary32 bits"
  (declare (type (signed-byte 32) index phase))
  (fsub :f32 :rne (fx-halton (+ (rem index phase) 1) 3) #x3F000000))

(defun fx-clamp01 (b)
  "std::clamp(v, 0, 1) of binary32 bits B (NaN and -0 kept)"
  (declare (type u32 b))
  (let ((m (logand b #x7FFFFFFF)) (neg (logand b #x80000000)))
    (declare (type u32 m neg))
    (cond ((and (/= neg 0) (/= m 0) (<= m +fx-f-max-finite+)) 0)
          ((and (= neg 0) (> m +fx-f-one+) (<= m +fx-f-max-finite+)) +fx-f-one+)
          (t b))))

;;; ---- the context ------------------------------------------------------------------------------

(defun fx-create (context desc major)
  (declare (type u64 context desc) (type u32 major))
  (cond ((or (= context 0) (= desc 0) (/= (mem-read 64 desc :le) +fx-desc-create+)) +fx-parameter+)
        ((or (= (mem-read 32 (+ desc 20) :le) 0) (= (mem-read 32 (+ desc 24) :le) 0)
             (= (mem-read 32 (+ desc 28) :le) 0) (= (mem-read 32 (+ desc 32) :le) 0))
         +fx-parameter+)
        (t
         (let ((s -1) (blk 0))
           (declare (type (signed-byte 32) s) (type u64 blk))
           (dotimes (i +fx-max-ctx+) (when (and (< s 0) (= (aref *fx-addr* i) 0)) (setq s i)))
           (setq blk (if (< s 0) 0 (heap-alloc 16)))
           (cond ((or (< s 0) (= blk 0)) +fx-memory+)
                 (t
                  (setf (aref *fx-addr* s) blk
                        (aref *fx-flags* s) (mem-read 32 (+ desc 16) :le)
                        (aref *fx-mrw* s) (mem-read 32 (+ desc 20) :le)
                        (aref *fx-mrh* s) (mem-read 32 (+ desc 24) :le)
                        (aref *fx-muw* s) (mem-read 32 (+ desc 28) :le)
                        (aref *fx-muh* s) (mem-read 32 (+ desc 32) :le)
                        (aref *fx-major* s) major
                        (aref *fx-sharp* s) 0
                        (aref *fx-sharpen* s) 0
                        (aref *fx-disp* s) 0
                        (aref *fx-dev* s) 0)
                  ;; the DX12 backend in the pNext chain names the device (up to 8 links)
                  (let ((ext (mem-read 64 (+ desc 8) :le)) (k 0))
                    (declare (type u64 ext) (type u32 k))
                    (loop while (and (/= ext 0) (< k 8))
                          do (when (and (= (mem-read 64 ext :le) +fx-desc-backend-dx12+)
                                        (/= (mem-read 64 (+ ext 16) :le) 0))
                               (setf (aref *fx-dev* s) (mem-read 64 (+ ext 16) :le)))
                             (setq ext (mem-read 64 (+ ext 8) :le) k (+ k 1))))
                  (mem-write 64 context blk :le)
                  +fx-ok+))))))

(defun fx-destroy (context)
  (declare (type u64 context))
  (if (= context 0)
      +fx-parameter+
      (let* ((h (mem-read 64 context :le)) (s (fx-find h)))
        (declare (type u64 h) (type (signed-byte 32) s))
        (cond ((= h 0) +fx-parameter+)
              ((< s 0) +fx-parameter+)
              (t (heap-free h)
                 (setf (aref *fx-addr* s) 0)
                 (mem-write 64 context 0 :le)
                 +fx-ok+)))))

(defun fx-configure (context desc)
  (declare (type u64 context desc))
  (let* ((h (if (= context 0) 0 (mem-read 64 context :le))) (s (fx-find h)))
    (declare (type u64 h) (type (signed-byte 32) s))
    (cond ((or (= context 0) (= h 0) (= desc 0)) +fx-parameter+)
          ((< s 0) +fx-parameter+)
          ((/= (mem-read 64 desc :le) +fx-desc-configure+) +fx-unknown-desc+)
          (t (setf (aref *fx-sharp* s) (fx-clamp01 (mem-read 32 (+ desc 16) :le))
                   (aref *fx-sharpen* s) (if (/= (mem-read 32 (+ desc 20) :le) 0) 1 0))
             +fx-ok+))))

(defun fx-swap-device (context device)
  (declare (type u64 context device))
  (let* ((h (if (= context 0) 0 (mem-read 64 context :le))) (s (fx-find h)))
    (declare (type u64 h) (type (signed-byte 32) s))
    (cond ((or (= context 0) (= h 0) (= device 0)) +fx-parameter+)
          ((< s 0) +fx-parameter+)
          (t (setf (aref *fx-dev* s) device) +fx-ok+))))

(defun fx-spatial (s desc)
  "the generic dispatch's pixel passes, as the shim runs them on the Xbox: the upscale of the colour at DESC+16 into
   the output at DESC+24 with the jitter at DESC+48 and DESC+52, then the sharpening when the context asks and its
   sharpness is above 0, then the frame hash at DESC+64 when the title named one (src/lib/fxup.lisp)"
  (declare (type (signed-byte 32) s) (type u64 desc))
  (let* ((src (mem-read 64 (+ desc 16) :le)) (out (mem-read 64 (+ desc 24) :le))
         (rw (mem-read 32 (+ desc 32) :le)) (rh (mem-read 32 (+ desc 36) :le))
         (uw (mem-read 32 (+ desc 40) :le)) (uh (mem-read 32 (+ desc 44) :le))
         (jx (mem-read 32 (+ desc 48) :le)) (jy (mem-read 32 (+ desc 52) :le))
         (hash (mem-read 64 (+ desc 64) :le))
         (sharp (aref *fx-sharp* s))
         (pixels (* (wrap 64 uw) uh)))
    (declare (type u64 src out hash pixels) (type u32 rw rh uw uh jx jy sharp))
    (cond ((and (= (aref *fx-sharpen* s) 1) (= sharp +fx-f-one+))
           ;; RCAS at sharpness 1.0 divides 0 by 0 on a flat area (den = 1 + 4 * lobe = 0): no defined result,
           ;; so the dispatch is refused before any output is written (code 3)
           (fx-refuse 3))
          (t
           (lib::fxu-spatial src rw rh uw uh jx jy out)
           (when (and (= (aref *fx-sharpen* s) 1) (= (flt :f32 0 sharp) 1))
             (lib::fxu-rcas out uw uh sharp))
           (unless (= hash 0)
             (mem-write 64 hash (lib::fxu-fnv out (* 4 pixels)) :le))
           +fx-ok+))))

(defun fx-dispatch (context desc)
  (declare (type u64 context desc))
  (let* ((h (if (= context 0) 0 (mem-read 64 context :le))) (s (fx-find h)) (ty (if (= desc 0) 0 (mem-read 64 desc :le))))
    (declare (type u64 h ty) (type (signed-byte 32) s))
    (cond ((or (= context 0) (= h 0) (= desc 0)) +fx-parameter+)
          ((= ty +fx-desc-dispatch-dx12+) (if (< s 0) +fx-parameter+ (fx-refuse 1)))
          ((= ty +fx-desc-dispatch-temporal+) (if (< s 0) +fx-parameter+ (fx-refuse 2)))
          ((/= ty +fx-desc-dispatch+) +fx-unknown-desc+)
          ((or (= (mem-read 64 (+ desc 16) :le) 0) (= (mem-read 64 (+ desc 24) :le) 0)
               (= (mem-read 32 (+ desc 32) :le) 0) (= (mem-read 32 (+ desc 36) :le) 0)
               (= (mem-read 32 (+ desc 40) :le) 0) (= (mem-read 32 (+ desc 44) :le) 0))
           +fx-parameter+)
          ((< s 0) +fx-parameter+)
          (t (setf (aref *fx-disp* s) (+ (aref *fx-disp* s) 1))
             (fx-spatial s desc)))))

(defun fx-zero-q (p)
  "a u64 out pointer P (0: none) gets 0"
  (declare (type u64 p))
  (unless (= p 0) (mem-write 64 p 0 :le))
  nil)

(defun fx-zero-d (p)
  "a u32 out pointer P (0: none) gets 0"
  (declare (type u64 p))
  (unless (= p 0) (mem-write 32 p 0 :le))
  nil)

(defun fx-query (context desc)
  (declare (type u64 context desc))
  (if (= desc 0)
      +fx-parameter+
      (let ((ty (mem-read 64 desc :le)))
        (declare (type u64 ty))
        (cond
          ((= ty +fx-desc-query-version+)
           (mem-write 64 (+ desc 16) +fx-ver-id+ :le)
           (when (= *fx-vername* 0) (setq *fx-vername* (heap-alloc 64)))
           (if (= *fx-vername* 0)
               5
               (progn (put-literal *fx-vername* "FidelityFX Upscaler 3.1.2 (xspe HLE)")
                      (mem-write 64 (+ desc 24) *fx-vername* :le)
                      +fx-ok+)))
          ((= ty +fx-desc-ratio+)
           (let ((out (mem-read 64 (+ desc 24) :le)))
             (declare (type u64 out))
             (if (= out 0)
                 +fx-parameter+
                 (progn (mem-write 32 out (fx-ratio-bits (mem-read 32 (+ desc 16) :le)) :le) +fx-ok+))))
          ((= ty +fx-desc-render-res+)
           (let ((dw (mem-read 32 (+ desc 16) :le)) (dh (mem-read 32 (+ desc 20) :le))
                 (ratio (fx-ratio-bits (mem-read 32 (+ desc 24) :le)))
                 (ow (mem-read 64 (+ desc 32) :le)) (oh (mem-read 64 (+ desc 40) :le)))
             (declare (type u32 dw dh ratio))
             (if (or (= ow 0) (= oh 0) (= dw 0) (= dh 0))
                 +fx-parameter+
                 (progn (mem-write 32 ow (fx-render-dim dw ratio) :le)
                        (mem-write 32 oh (fx-render-dim dh ratio) :le)
                        +fx-ok+))))
          ((= ty +fx-desc-phase-count+)
           (let ((rw (fx-s32 (mem-read 32 (+ desc 16) :le))) (dw (fx-s32 (mem-read 32 (+ desc 20) :le)))
                 (out (mem-read 64 (+ desc 24) :le)))
             (declare (type (signed-byte 32) rw dw) (type u64 out))
             (if (or (= out 0) (<= rw 0) (<= dw 0))
                 +fx-parameter+
                 (progn (mem-write 32 out (fx-phase-count rw dw) :le) +fx-ok+))))
          ((= ty +fx-desc-offset+)
           (let ((idx (fx-s32 (mem-read 32 (+ desc 16) :le))) (ph (fx-s32 (mem-read 32 (+ desc 20) :le)))
                 (ox (mem-read 64 (+ desc 24) :le)) (oy (mem-read 64 (+ desc 32) :le)))
             (declare (type (signed-byte 32) idx ph) (type u64 ox oy))
             (if (or (= ox 0) (= oy 0) (<= ph 0))
                 +fx-parameter+
                 (let ((x (fx-jitter-x idx ph)) (y (fx-jitter-y idx ph)))
                   (mem-write 32 ox x :le)
                   (mem-write 32 oy y :le)
                   +fx-ok+))))
          ((= ty +fx-desc-temporal-stats+)
           (let* ((h (if (= context 0) 0 (mem-read 64 context :le))) (s (fx-find h)))
             (declare (type u64 h) (type (signed-byte 32) s))
             (cond ((or (= context 0) (= h 0)) +fx-parameter+)
                   ((< s 0) +fx-parameter+)
                   (t
                    ;; no temporal dispatch can succeed (see the header): the counters are 0
                    (fx-zero-q (mem-read 64 (+ desc 16) :le))
                    (fx-zero-q (mem-read 64 (+ desc 40) :le))
                    (fx-zero-q (mem-read 64 (+ desc 72) :le))
                    (fx-zero-d (mem-read 64 (+ desc 24) :le))
                    (fx-zero-d (mem-read 64 (+ desc 48) :le))
                    (fx-zero-d (mem-read 64 (+ desc 56) :le))
                    (fx-zero-d (mem-read 64 (+ desc 64) :le))
                    (let ((mx (mem-read 64 (+ desc 32) :le)))
                      (declare (type u64 mx))
                      (unless (= mx 0) (mem-write 32 mx +fx-max-history+ :le)))
                    +fx-ok+))))
          (t +fx-unknown-desc+)))))

;;; ---- the upscaler's entries (the loader forwards to these) ------------------------------------

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxUpscalerCreateContext"
  (fx-create context desc 0))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxUpscalerDestroyContext"
  (fx-destroy context))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxUpscalerConfigure"
  (fx-configure context desc))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxUpscalerQuery"
  (fx-query context desc))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxUpscalerDispatch"
  (fx-dispatch context desc))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr2ContextCreate"
  (fx-create context desc 2))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr2ContextDestroy"
  (fx-destroy context))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr2ContextDispatch"
  (if (or (= context 0) (= desc 0) (= (mem-read 64 context :le) 0))
      +fx-parameter+
      (let ((s (fx-find (mem-read 64 context :le))))
        (declare (type (signed-byte 32) s))
        (cond ((< s 0) +fx-parameter+)
              ((/= (aref *fx-major* s) 2) +fx-parameter+)
              ((/= (mem-read 64 desc :le) +fx-desc-dispatch-temporal+) +fx-parameter+)
              (t (fx-refuse 2))))))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr3ContextCreate"
  (fx-create context desc 3))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr3ContextDestroy"
  (fx-destroy context))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr3ContextDispatch"
  (if (or (= context 0) (= desc 0) (= (mem-read 64 context :le) 0))
      +fx-parameter+
      (let ((s (fx-find (mem-read 64 context :le))))
        (declare (type (signed-byte 32) s))
        (cond ((< s 0) +fx-parameter+)
              ((/= (aref *fx-major* s) 3) +fx-parameter+)
              ((/= (mem-read 64 desc :le) +fx-desc-dispatch-temporal+) +fx-parameter+)
              (t (fx-refuse 2))))))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr2GetUpscaleRatioFromQualityMode"
  (if (= p-out-upscale-ratio 0)
      +fx-parameter+
      (progn (mem-write 32 p-out-upscale-ratio (fx-ratio-bits quality-mode) :le) +fx-ok+)))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr2GetRenderResolutionFromQualityMode"
  (if (or (= p-out-render-width 0) (= p-out-render-height 0) (= display-width 0) (= display-height 0))
      +fx-parameter+
      (let ((ratio (fx-ratio-bits quality-mode)))
        (declare (type u32 ratio))
        (mem-write 32 p-out-render-width (fx-render-dim display-width ratio) :le)
        (mem-write 32 p-out-render-height (fx-render-dim display-height ratio) :le)
        +fx-ok+)))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr2GetJitterPhaseCount"
  (let ((rw (fx-s32 render-width)) (dw (fx-s32 display-width)))
    (declare (type (signed-byte 32) rw dw))
    (if (or (= p-out-phase-count 0) (<= rw 0) (<= dw 0))
        +fx-parameter+
        (progn (mem-write 32 p-out-phase-count (fx-phase-count rw dw) :le) +fx-ok+))))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr2GetJitterOffset"
  (let ((idx (fx-s32 index)) (ph (fx-s32 phase-count)))
    (declare (type (signed-byte 32) idx ph))
    (if (or (= p-out-x 0) (= p-out-y 0) (<= ph 0))
        +fx-parameter+
        (let ((x (fx-jitter-x idx ph)) (y (fx-jitter-y idx ph)))
          (mem-write 32 p-out-x x :le)
          (mem-write 32 p-out-y y :le)
          +fx-ok+))))

(defxhle "amd_fidelityfx_upscaler_xbox.dll" "ffxFsr3GetJitterPhaseCount"
  (let ((rw (fx-s32 render-width)) (dw (fx-s32 display-width)))
    (declare (type (signed-byte 32) rw dw))
    (if (or (= p-out-phase-count 0) (<= rw 0) (<= dw 0))
        +fx-parameter+
        (progn (mem-write 32 p-out-phase-count (fx-phase-count rw dw) :le) +fx-ok+))))

;;; ---- the loader's entries ---------------------------------------------------------------------

(defxhle "amd_fidelityfx_loader_xbox.dll" "ffxConfigure"
  (fx-configure context desc))

(defxhle "amd_fidelityfx_loader_xbox.dll" "ffxCreateContext"
  (fx-create context desc 0))

(defxhle "amd_fidelityfx_loader_xbox.dll" "ffxDestroyContext"
  (fx-destroy context))

(defxhle "amd_fidelityfx_loader_xbox.dll" "ffxDispatch"
  (fx-dispatch context desc))

(defxhle "amd_fidelityfx_loader_xbox.dll" "ffxQuery"
  (fx-query context desc))

(defxhle "amd_fidelityfx_loader_xbox.dll" "ffxSwapDevice"
  (cond ((or (= desc 0) (/= (mem-read 64 desc :le) +fx-desc-swap-device+)) +fx-unknown-desc+)
        ((= (mem-read 64 (+ desc 16) :le) 0) +fx-parameter+)
        (t (fx-swap-device context (mem-read 64 (+ desc 16) :le)))))
