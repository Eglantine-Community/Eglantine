;;;; dx12gfx.lisp - guest-agnostic core:gfx + core:grv Direct3D 12 draw and compute replay layer.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Shared Direct3D 12 execution engine over abstract core:gfx state, isa.dx12 costed
;;;; op planners (dx12-op-case), canonical core:texfmt bridges, and core:grv -> grvdxil
;;;; compute shaders. Parameterized by guest format bridges / op lambdas with zero guest
;;;; ISA tokens so any guest API or GPU replays draws and compute on DX12 with no
;;;; per-pair file in src/isel/.

(in-package :present)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun present-dx12gfx-plan-fields (fields)
    "Intern generic (section field) pairs into :isa.dx12 for dx12-state-change-plan."
    (mapcar (lambda (gf)
              (list (intern (symbol-name (first gf)) :isa.dx12)
                    (intern (symbol-name (second gf)) :isa.dx12)))
            fields)))

(defstruct (dx12gfx (:conc-name dgx-))
  (gfx (make-gfx) :type gfx)
  (clear-serial 0 :type u32)
  (draw-serial 0 :type u32)
  (pso-dirty 1 :type u1)
  (color-img 0 :type u32)
  (depth-img 0 :type u32))

(declaim (type dx12gfx *dx12gfx*))
(defvar *dx12gfx* (make-dx12gfx))

(defun present-dx12gfx-reset (&optional (s *dx12gfx*))
  (declare (type dx12gfx s))
  (setf (dgx-clear-serial s) 0 (dgx-draw-serial s) 0 (dgx-pso-dirty s) 1
        (dgx-color-img s) 0 (dgx-depth-img s) 0)
  0)

(defun present-dx12gfx-set-targets (color-img depth-img &optional (s *dx12gfx*))
  (declare (type u32 color-img depth-img) (type dx12gfx s))
  (setf (dgx-color-img s) color-img (dgx-depth-img s) depth-img)
  0)

(defun present-dx12gfx-dirty (&optional (s *dx12gfx*))
  (declare (type dx12gfx s))
  (setf (dgx-pso-dirty s) 1)
  0)

(defun present-dx12gfx-flush (src-gfx &optional (s *dx12gfx*))
  "Replay pending clear and draw serials from SRC-GFX using host DX12 state (dgx-gfx S) via dx12-op-case."
  (declare (type gfx src-gfx) (type dx12gfx s))
  (let ((dg (dgx-gfx s)) (cimg (dgx-color-img s)) (dimg (dgx-depth-img s)))
    (declare (type gfx dg) (type u32 cimg dimg))
    (when (/= cimg 0) (setf (gfx-ref dg attachment 0 view) (present-target-view cimg)))
    (when (/= dimg 0) (setf (gfx-depth-attachment-view dg) (present-target-view dimg)))
    (let ((cs (gfx-clear-serial src-gfx)))
      (declare (type u32 cs))
      (when (/= cs (dgx-clear-serial s))
        (setf (dgx-clear-serial s) cs)
        (let ((asp (gfx-clear-aspects src-gfx)))
          (declare (type u32 asp))
          (flet ((emit-clr (ci di r g b a ca)
                   (declare (type u32 ci di ca) (type single-float r g b a))
                   (present-clear-images ci di r g b a (gfx-clear-depth src-gfx) (gfx-clear-stencil src-gfx)
                                         (gfx-clear-x src-gfx) (gfx-clear-y src-gfx)
                                         (gfx-clear-width src-gfx) (gfx-clear-height src-gfx) ca)))
            (when (/= (logand asp 1) 0)
              (dx12-op-case clear (:aspects 1)
                (("ID3D12GraphicsCommandList" "ClearRenderTargetView")
                 (emit-clr cimg 0 (gfx-clear-r src-gfx) (gfx-clear-g src-gfx)
                           (gfx-clear-b src-gfx) (gfx-clear-a src-gfx) 1))))
            (when (/= (logand asp 6) 0)
              (dx12-op-case clear (:aspects 2)
                (("ID3D12GraphicsCommandList" "ClearDepthStencilView")
                 (emit-clr 0 dimg 0.0 0.0 0.0 1.0 (logand asp 6)))))))))
    (let ((ds (gfx-draw-serial src-gfx)))
      (declare (type u32 ds))
      (when (/= ds (dgx-draw-serial s))
        (setf (dgx-draw-serial s) ds)
        (when (= (dgx-pso-dirty s) 1)
          (present-pipeline dg)
          (setf (dgx-pso-dirty s) 0))
        (present-pass-views dg)
        (let ((direct (= (gfx-draw-kind src-gfx) (gfx-code draw-kind direct)))
              (cnt (gfx-draw-count src-gfx)) (fst (gfx-draw-first src-gfx)))
          (declare (type u32 cnt fst))
          (present-draw-call dg (if direct cnt 0) (gfx-draw-instances src-gfx)
                             (if direct fst 0) (gfx-draw-first-instance src-gfx)
                             (if direct 0 1) (if direct 0 cnt) (if direct 0 fst)
                             (if direct 0 (gfx-draw-vertex-offset src-gfx))))))
    0))

(defmacro present-dx12gfx-define-bridge (fmt-fn copy-fn step-fn guest-fmt-prefix)
  "Declare a guest-API -> DX12 core:texfmt bridge FMT-FN, core:gfx copier COPY-FN, and flush step STEP-FN."
  `(progn
     (core:define-texfmt-bridge ,fmt-fn ,guest-fmt-prefix "DXGI_FORMAT_")
     (core:define-gfx-copy-fn ,copy-fn :fmt-fn ,fmt-fn :src-first t)
     (defun ,step-fn (src-gfx dirty-p)
       (declare (type core:gfx src-gfx) (type u32 dirty-p))
       (when (/= dirty-p 0) (present-dx12gfx-dirty))
       (,copy-fn src-gfx (dgx-gfx *dx12gfx*))
       (present-dx12gfx-flush src-gfx))))

(defmacro present-dx12gfx-define-compute-shader (var-name len-name op-lambda ops)
  "Compile SSA OPS via grv-ops + OP-LAMBDA -> grvdxil-compile into static 65536-byte DXBC+DXIL array VAR-NAME."
  (let ((s-gl2 (intern "*GRV-GROUP-LOG2*" :isel)) (s-rst (intern "GRV-RESET" :isel))
        (s-ops (intern "GRV-OPS" :isel)) (s-cmp (intern "GRVDXIL-COMPILE" :isel))
        (s-why (intern "*GRVDXIL-WHY*" :isel)) (s-nb (intern "*GD-BYTES*" :isel))
        (s-gdm (intern "*GD-M*" :isel)))
    `(progn
       (declaim (type (simple-array u8 (65536)) ,var-name) (type u32 ,len-name))
       (defvar ,var-name
         (let ((a (make-array 65536 :element-type 'u8 :initial-element 0)) (,s-gl2 0))
           (,s-rst)
           (,s-ops ,ops ,op-lambda)
           (when (= (,s-cmp) 0) (error "dx12gfx: no DXIL container (~D)" ,s-why))
           (dotimes (i ,s-nb a) (setf (aref a i) (aref (isa.dxil:dxm-out ,s-gdm) i)))))
       (defconstant ,len-name ,s-nb))))
