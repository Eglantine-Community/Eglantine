;;;; dx12rdna.lisp - Direct3D 12 -> RDNA 2 on the raw amdgpu host: clears and compute dispatches; draws refused, named.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The guest's D3D12 commands (src/isa/dx12: defdx12's semantics written into core:gfx, as dx12vk.lisp
;;;; does) run where the GPU host is an AMD GPU through Linux's amdgpu driver (XSPE_GPU=amdgpu, the presenter
;;;; src/present/amframe.lisp), with no Vulkan, Mesa or ROCm. The host runs compute only today: no graphics
;;;; ring, no rasterizer, no ROPs. So, as the maintainer chose (compute first):
;;;;
;;;;   ClearRenderTargetView   the colour packed by the target's DXGI format (below), then the presenter's fill
;;;;                           kernel over the rectangle (PRESENT-AM-FILL-GUEST): the clears of a frame one
;;;;                           job, written to guest memory at the frame's end
;;;;   Dispatch                a DXIL compute kernel, translated at build time through grv (isel:grv-ops,
;;;;                           grvrdna.lisp: each operation's plan proved), run by PRESENT-AM-COMPUTE after
;;;;                           the frame's clears, with the float mode it was proved under (+DX12RDNA-FLOAT-MODE+)
;;;;   DrawInstanced           written to core:gfx as on every host, then refused at the flush: said once,
;;;;                           counted (DX12RDNA-DRAWS-REFUSED). Draws need the graphics ring: a later change
;;;;
;;;; The render targets are guest memory: DX12RDNA-SET-TARGET names attachment I's address, pitch, size and
;;;; DXGI format, as dx12vk-set-target names a Vulkan image.
;;;;
;;;; The clear colour: a format whose texel is 4 bytes and whose fields are UNORM channels (r, g, b, a; an x
;;;; field 0) is packed by the D3D rule FLOAT -> UNORM ([D3D11FS] 3.2.3.6): NaN is 0, the value clamped to
;;;; [0, 1], times 2^n - 1, plus 0.5, the fraction dropped. Each format's shifts come from its fields in
;;;; core:texfmt (src/isa/dx12/format.lisp), at build time (DEFINE-DX12RDNA-PACK-CLEAR). A clear of another
;;;; format (sRGB, a float, an integer format, a depth format) is refused, said once, counted: its conversion
;;;; is not described here yet.

(defpackage :dx12rdna
  (:use :cl :core)
  (:export
    #:dx12rdna-open #:dx12rdna-close #:dx12rdna-reset #:dx12rdna-arena #:dx12rdna-dg
    #:dx12rdna-set-target #:dx12rdna-om-set-render-targets #:dx12rdna-clear-rtv #:dx12rdna-draw-instanced
    #:dx12rdna-flush-ops #:dx12rdna-end-frame #:dx12rdna-pack-clear #:dx12rdna-clear-format-p
    #:dx12rdna-define-compute-kernel #:dx12rdna-dispatch-compute
    #:dx12rdna-clears #:dx12rdna-clears-refused #:dx12rdna-draws-refused #:dx12rdna-dispatches))

(in-package :dx12rdna)

;;; ---- 1. the clear colour: DXGI_FORMAT -> its UNORM channels' shifts and widths (core:texfmt) ----

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dx12rdna-channel-shift (f name)
    "the bit of the u32 texel (little-endian bytes) at which field NAME of F starts, if its bits are contiguous"
    (let ((bits (core::texfmt-field-bits f name :little)))
      (when bits
        (let ((at (mapcar (lambda (b) (+ (* 8 (car b)) (cdr b))) bits)))
          (when (loop for x in at for k from (first at) always (= x k))
            (first at))))))

  (defun dx12rdna-pack-plans ()
    "((dxgi-code (channel shift bits) ...) ...): each DXGI format of a 4-byte texel whose fields are all UNORM
     channels r g b a, or x (left 0)"
    (let ((out nil) (seen nil))
      (dolist (f core::*texfmts* (nreverse out))
        (let ((nm (string (core::tf-name f))))
          (when (and (core::tf-host f) (core::tf-words f)
                     (>= (length nm) 12) (string= "DXGI_FORMAT_" nm :end2 12)
                     (not (member (core::tf-code f) seen))
                     (= (reduce #'+ (mapcar #'first (core::tf-words f))) 32))
            (let ((fields (core::texfmt-fields f)) (plan nil) (ok t))
              (dolist (fl fields)
                (let ((ch (intern (symbol-name (first fl)) :keyword)) (bits (second fl)) (kind (third fl)))
                  (cond ((eq ch :x))
                        ((and (member ch '(:r :g :b :a))
                              (string= (symbol-name kind) "UNORM")
                              (dx12rdna-channel-shift f (first fl)))
                         (push (list ch (dx12rdna-channel-shift f (first fl)) bits) plan))
                        (t (setq ok nil)))))
              (push (core::tf-code f) seen)
              (when (and ok plan)
                (push (cons (core::tf-code f) (nreverse plan)) out)))))))))

(defun dx12rdna-unorm (c bits)
  "float C as an UNORM of BITS bits ([D3D11FS] 3.2.3.6): NaN 0, clamped to [0, 1], times 2^bits - 1, plus 0.5,
   the fraction dropped"
  (declare (type single-float c) (type u32 bits))
  ;; (> c 0.0) is false for a NaN, so a NaN is 0, as -INF and every value below 0 are
  (if (not (> c 0.0))
      0
      (let ((m (- (ash 1 bits) 1)))
        (declare (type u32 m))
        (if (>= c 1.0) m (floor (+ (* c (float m 1.0)) 0.5))))))

(defmacro define-dx12rdna-pack-clear ()
  (let ((plans (dx12rdna-pack-plans)))
    `(progn
       (defun dx12rdna-clear-format-p (fmt)
         "1 when a clear of DXGI format FMT is packed here (a 4-byte texel of UNORM channels)"
         (declare (type u32 fmt))
         (case fmt ,@(mapcar (lambda (p) `(,(car p) 1)) plans) (otherwise 0)))
       (defun dx12rdna-pack-clear (fmt r g b a)
         "the colour (R G B A) as a texel of DXGI format FMT, its bytes little-endian (0 for a format not packed)"
         (declare (type u32 fmt) (type single-float r g b a) (ignorable r g b a))
         (case fmt
           ,@(mapcar (lambda (p)
                       `(,(car p)
                         (logior ,@(mapcar (lambda (c)
                                             (destructuring-bind (ch shift bits) c
                                               `(ash (dx12rdna-unorm ,(ecase ch (:r 'r) (:g 'g) (:b 'b) (:a 'a)) ,bits)
                                                     ,shift)))
                                           (cdr p)))))
                     plans)
           (otherwise 0))))))
(define-dx12rdna-pack-clear)

;;; ---- 2. the guest's state and the counts ----

(defstruct (dx12rdna-state (:conc-name dr-))
  (arena (isa.dx12:make-dx12-arena) :type isa.dx12:dx12-arena)
  (dg (core:make-gfx) :type core:gfx)
  (rtvs (make-array 8 :element-type 'u64 :initial-element 0) :type (simple-array u64 (8)))
  (rtv-count 0 :type u32)
  ;; the render targets in guest memory: attachment I's address, pitch, size, DXGI format (0: none)
  (t-ea (make-array 8 :element-type 'u32 :initial-element 0) :type (simple-array u32 (8)))
  (t-pitch (make-array 8 :element-type 'u32 :initial-element 0) :type (simple-array u32 (8)))
  (t-w (make-array 8 :element-type 'u32 :initial-element 0) :type (simple-array u32 (8)))
  (t-h (make-array 8 :element-type 'u32 :initial-element 0) :type (simple-array u32 (8)))
  (t-fmt (make-array 8 :element-type 'u32 :initial-element 0) :type (simple-array u32 (8)))
  (clear-serial 0 :type u32)
  (draw-serial 0 :type u32)
  (said 0 :type u32))

(declaim (type dx12rdna-state *dx12rdna*) (type u64 *dx12rdna-clears* *dx12rdna-clears-refused*
                                                *dx12rdna-draws-refused* *dx12rdna-dispatches*))
(defvar *dx12rdna* (make-dx12rdna-state))
(defvar *dx12rdna-clears* 0 "clears filled by the GPU")
(defvar *dx12rdna-clears-refused* 0 "clears of a format or a target not described here, or of no target")
(defvar *dx12rdna-draws-refused* 0 "draws: the host has no graphics ring yet")
(defvar *dx12rdna-dispatches* 0 "compute kernels run")

(defun dx12rdna-arena () (dr-arena *dx12rdna*))
(defun dx12rdna-dg () (dr-dg *dx12rdna*))
(defun dx12rdna-clears () *dx12rdna-clears*)
(defun dx12rdna-clears-refused () *dx12rdna-clears-refused*)
(defun dx12rdna-draws-refused () *dx12rdna-draws-refused*)
(defun dx12rdna-dispatches () *dx12rdna-dispatches*)

(defconstant +said-draw+ 1)
(defconstant +said-format+ 2)
(defconstant +said-target+ 4)

(defun dx12rdna-say-once (bit text)
  "TEXT said, the first time BIT is"
  (declare (type u32 bit))
  (let ((s *dx12rdna*))
    (when (= (logand (dr-said s) bit) 0)
      (setf (dr-said s) (logior (dr-said s) bit))
      (host-write-string text) (host-newline)))
  0)

(defun dx12rdna-refuse-clear (bit text)
  (declare (type u32 bit))
  (setq *dx12rdna-clears-refused* (+ *dx12rdna-clears-refused* 1))
  (dx12rdna-say-once bit text))

(defun dx12rdna-reset ()
  (let ((s *dx12rdna*))
    (isa.dx12:dx12a-reset (dr-arena s))
    (setf (dr-rtv-count s) 0 (dr-clear-serial s) 0 (dr-draw-serial s) 0 (dr-said s) 0
          (core:gfx-clear-serial (dr-dg s)) 0 (core:gfx-draw-serial (dr-dg s)) 0)
    (dotimes (i 8)
      (setf (aref (dr-rtvs s) i) 0 (aref (dr-t-ea s) i) 0 (aref (dr-t-pitch s) i) 0 (aref (dr-t-w s) i) 0
            (aref (dr-t-h s) i) 0 (aref (dr-t-fmt s) i) 0)))
  (setq *dx12rdna-clears* 0 *dx12rdna-clears-refused* 0 *dx12rdna-draws-refused* 0 *dx12rdna-dispatches* 0)
  0)

(defun dx12rdna-open (width height mode)
  (declare (type u32 width height mode))
  (dx12rdna-reset)
  (present:present-open width height mode))

(defun dx12rdna-close ()
  (present:present-am-submit)
  (present:present-close)
  0)

(defun dx12rdna-set-target (att ea pitch width height fmt)
  "attachment ATT's render target: WIDTH x HEIGHT texels of DXGI format FMT at guest EA, rows PITCH bytes apart"
  (declare (type u32 att ea pitch width height fmt))
  (let ((s *dx12rdna*))
    (when (< att 8)
      (setf (aref (dr-t-ea s) att) ea (aref (dr-t-pitch s) att) pitch (aref (dr-t-w s) att) width
            (aref (dr-t-h s) att) height (aref (dr-t-fmt s) att) fmt)
      (when (= att 0)
        (setf (core:gfx-pass-width (dr-dg s)) width (core:gfx-pass-height (dr-dg s)) height
              (core:gfx-pass-layers (dr-dg s)) 1))))
  0)

;;; ---- 3. the guest's commands, written into core:gfx (defdx12's semantics) ----

(defun dx12rdna-om-set-render-targets (n p-rtvs dsv)
  (declare (type u32 n) (type u64 p-rtvs dsv))
  (let* ((s *dx12rdna*) (a (dr-arena s)) (g (dr-dg s)) (cnt (min n 8)))
    (declare (type u32 cnt))
    (setf (dr-rtv-count s) cnt (core:gfx-depth-attachment-view g) dsv)
    (dotimes (i 8)
      (let ((h (if (and (< i cnt) (/= p-rtvs 0))
                   (isa.dx12:dx12-read a "D3D12_CPU_DESCRIPTOR_HANDLE"
                                       (isa.dx12:dx12-elt "D3D12_CPU_DESCRIPTOR_HANDLE" p-rtvs i) :ptr)
                   0)))
        (declare (type u64 h))
        (setf (aref (dr-rtvs s) i) h (core:gfx-ref g attachment i view) h))))
  0)

(defun dx12rdna-clear-rtv (rtv r g b alpha x y w h)
  "ClearRenderTargetView of RTV to (R G B ALPHA) over the rectangle X Y W H (W or H 0: the whole target)"
  (declare (type u64 rtv) (type single-float r g b alpha) (type u32 x y w h))
  (let ((s *dx12rdna*) (att 0))
    (declare (type u32 att))
    (dotimes (i (dr-rtv-count s))
      (when (= (aref (dr-rtvs s) i) rtv)
        (setq att i)))
    (core:gfx-clear (dr-dg s) 1 att r g b alpha 0.0 0 x y w h))
  ;; each clear is its own fill: flushed now, as the next clear writes the same state
  (dx12rdna-flush-ops))

(defun dx12rdna-draw-instanced (vtx-count inst-count first-vtx first-inst)
  (declare (type u32 vtx-count inst-count first-vtx first-inst))
  (core:gfx-draw (dr-dg *dx12rdna*) (core:gfx-code draw-kind direct) vtx-count inst-count first-vtx 0 first-inst)
  (dx12rdna-flush-ops))

;;; ---- 4. on the GPU: the presenter's fill, and the refusals ----

(defun dx12rdna-flush-ops ()
  "the clear or the draw core:gfx holds since the last flush, done on the GPU or refused"
  (let* ((s *dx12rdna*) (dg (dr-dg s)) (cs (core:gfx-clear-serial dg)) (ds (core:gfx-draw-serial dg)))
    (declare (type u32 cs ds))
    (when (/= cs (dr-clear-serial s))
      (setf (dr-clear-serial s) cs)
      (when (/= (logand (core:gfx-clear-aspects dg) 1) 0)
        (let* ((att (core:gfx-clear-attachment dg))
               (fmt (if (< att 8) (aref (dr-t-fmt s) att) 0))
               (tw (if (< att 8) (aref (dr-t-w s) att) 0))
               (th (if (< att 8) (aref (dr-t-h s) att) 0))
               (x (max 0 (core:gfx-clear-x dg))) (y (max 0 (core:gfx-clear-y dg)))
               (w (if (= (core:gfx-clear-width dg) 0) tw (core:gfx-clear-width dg)))
               (h (if (= (core:gfx-clear-height dg) 0) th (core:gfx-clear-height dg))))
          (declare (type u32 att fmt tw th w h) (type s32 x y))
          (cond
            ((or (= tw 0) (= th 0))
             (dx12rdna-refuse-clear +said-target+ "dx12rdna: a clear of a render target with no guest memory named (dx12rdna-set-target): refused, counted"))
            ((= (dx12rdna-clear-format-p fmt) 0)
             (dx12rdna-refuse-clear +said-format+ "dx12rdna: a clear of a format that is not 4 bytes of UNORM channels (sRGB, float, integer, depth): its conversion is not described yet; refused, counted"))
            (t
             ;; the rectangle cut to the target
             (let ((cw (if (>= x tw) 0 (min w (- tw x)))) (ch (if (>= y th) 0 (min h (- th y)))))
               (declare (type u32 cw ch))
               (when (and (> cw 0) (> ch 0))
                 (if (= (present:present-am-fill-guest
                         (wrap 32 (+ (aref (dr-t-ea s) att) (* y (aref (dr-t-pitch s) att)) (* x 4)))
                         (aref (dr-t-pitch s) att) cw ch
                         (dx12rdna-pack-clear fmt (core:gfx-clear-r dg) (core:gfx-clear-g dg)
                                              (core:gfx-clear-b dg) (core:gfx-clear-a dg)))
                        1)
                     (setq *dx12rdna-clears* (+ *dx12rdna-clears* 1))
                     (setq *dx12rdna-clears-refused* (+ *dx12rdna-clears-refused* 1))))))))))
    (when (/= ds (dr-draw-serial s))
      (setf (dr-draw-serial s) ds)
      (setq *dx12rdna-draws-refused* (+ *dx12rdna-draws-refused* 1))
      (dx12rdna-say-once +said-draw+ "dx12rdna: a draw: the amdgpu host has no graphics ring yet (compute only); refused, counted")))
  0)

(defun dx12rdna-end-frame ()
  "the frame's end: its clears written to guest memory -> 1, or 0 (no GPU, or a failure)"
  (dx12rdna-flush-ops)
  (present:present-am-submit))

;;; ---- 5. compute: DXIL -> RDNA at build time through grv (isel:grv-ops, grvrdna.lisp), run by the presenter ----

(defconstant +dx12rdna-float-mode+ #xF0
  "FLOAT_MODE of a DXIL kernel: round to nearest even, f32, f16 and f64 denormals preserved [LLVMAMDGPU]")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun dx12rdna-ops-inputs (ops)
    "number of distinct input symbols read by DXIL SSA OPS (in grv-ops order)"
    (let ((defs nil) (ins nil))
      (dolist (o ops (length ins))
        (dolist (a (fifth o))
          (unless (or (integerp a) (member a defs) (member a ins))
            (push a ins)))
        (push (first o) defs)))))

(defmacro dx12rdna-define-compute-kernel (var count-name vgprs-name inputs-name ops)
  "the RDNA 2 kernel of the DXIL operations OPS as one grv graph (isel:grv-ops: each operation's plan on grv's
   kinds, proved) lowered by grvrdna.lisp, as a static array VAR of 768 dwords, its length COUNT-NAME, its
   VGPRs VGPRS-NAME, its inputs INPUTS-NAME"
  (let ((n-in (dx12rdna-ops-inputs ops)))
    `(progn
       (declaim (type (simple-array u32 (768)) ,var))
       (defvar ,var
         (let ((a (make-array 768 :element-type 'u32 :initial-element 0))
               (isel::*grv-group-log2* 0))
           (isel::grv-reset)
           (isel:grv-ops ,ops isel:dxil-op-lambda)
           (let ((n (isel::grvrdna-compile)))
             (when (= n 0)
               (error "dx12rdna: no RDNA kernel for ~S (why ~D, kind ~D)" ',ops isel::*grvrdna-why* isel::*grvrdna-why-kind*))
             (when (> n 768)
               (error "dx12rdna: the kernel of ~S is ~D dwords, 768 at most" ',ops n))
             (dotimes (i n a) (setf (aref a i) (aref isel::*rd-code* i))))))
       (defconstant ,count-name isel::*rd-pc*)
       (defconstant ,vgprs-name isel::*grvrdna-vgprs*)
       (defconstant ,inputs-name ,n-in))))

(declaim (type (simple-array u32 (8)) *dx12rdna-in*))
(defvar *dx12rdna-in* (make-array 8 :element-type 'u32 :initial-element 0))

(defun dx12rdna-dispatch-compute (code n vgprs nin w0 w1 out-ea)
  "Dispatch of a kernel of DX12RDNA-DEFINE-COMPUTE-KERNEL with its inputs W0 W1 (NIN of them used), its
   result to guest OUT-EA -> 1, or 0 (no GPU, or a failure)"
  (declare (type (simple-array u32 (768)) code) (type u32 n vgprs nin w0 w1 out-ea))
  (setf (aref *dx12rdna-in* 0) w0 (aref *dx12rdna-in* 1) w1)
  (let ((r (present:present-am-compute code n vgprs +dx12rdna-float-mode+ *dx12rdna-in* nin out-ea)))
    (declare (type u32 r))
    (when (= r 1)
      (setq *dx12rdna-dispatches* (+ *dx12rdna-dispatches* 1)))
    r))
