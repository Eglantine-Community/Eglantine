;;;; dx12rdna.lisp - Direct3D 12 -> RDNA 2 (src/isel/dx12rdna.lisp) against the reference kmd: clears, a dispatch, the refusals.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The reference (src/isa/rdna/kmd.lisp, *AMDGPU-REF-MODE* :amdgpu) records the ioctls and runs no kernel:
;;;; the test reads what the pair asked of the GPU. 1. the DXGI formats whose clear colour is packed, and
;;;; the D3D float -> UNORM rule at its edges ([D3D11FS] 3.2.3.6). 2. a clear of a target in guest memory:
;;;; the fill's arguments. 3. a clear of a format not described, and a draw: refused, said once, counted.
;;;; 4. a dispatch of a DXIL kernel (grvop.lisp -> grvrdna.lisp): its dwords in buffer 1, its io words, and the IB's
;;;; COMPUTE_PGM_RSRC1 with the float mode it was proved under (F0h, not the fill kernel's C0h).

(in-package :dx12rdna)

(setq *print-pretty* nil)
(defun present::present-pair-summary () (format t "the pair's summary~%"))
(defun fmt (name) (isa.dx12::dx12-find-value name))

;; 1. the packed formats, and the rule
(format t "packed:~{ ~A~}~%"
        (mapcar (lambda (p) (core::tf-name (core::texfmt-find (car p)))) (dx12rdna::dx12rdna-pack-plans)))
(dolist (c (list 0.0 1.0 0.5 (/ 1.0 255.0) (/ 0.5 255.0) 2.0 -1.0 (core:bits-f32 #x7F800000) (core:bits-f32 #xFF800000) (core:bits-f32 #x7FC00000)))
  (format t "unorm8 ~S -> ~D, unorm10 -> ~D, unorm2 -> ~D~%" c (dx12rdna::dx12rdna-unorm c 8)
          (dx12rdna::dx12rdna-unorm c 10) (dx12rdna::dx12rdna-unorm c 2)))
(dolist (n '("DXGI_FORMAT_R8G8B8A8_UNORM" "DXGI_FORMAT_B8G8R8A8_UNORM" "DXGI_FORMAT_B8G8R8X8_UNORM"
             "DXGI_FORMAT_R10G10B10A2_UNORM" "DXGI_FORMAT_R16G16_UNORM" "DXGI_FORMAT_R8G8B8A8_UNORM_SRGB"
             "DXGI_FORMAT_R32_FLOAT" "DXGI_FORMAT_B5G6R5_UNORM"))
  (format t "~A: ~D, (0.25 0.5 0.75 1.0) -> ~8,'0X~%" n (dx12rdna-clear-format-p (fmt n))
          (dx12rdna-pack-clear (fmt n) 0.25 0.5 0.75 1.0)))

;; 2. a clear of an 8 x 4 target of R8G8B8A8_UNORM at guest 4000h, rows 64 bytes apart: the rectangle 2 1 3 2
(setq isa.rdna::*amdgpu-ref-mode* :amdgpu isa.rdna::*amdgpu-ref-nodes* '((152 #x7590) (149 #x13C0)))
(format t "open ~D, gpu ~D~%" (dx12rdna-open 64 64 2) (present:present-am-gpu))
(dx12rdna-set-target 0 #x4000 64 8 4 (fmt "DXGI_FORMAT_R8G8B8A8_UNORM"))
(dx12rdna-clear-rtv 0 0.25 0.5 0.75 1.0 2 1 3 2)
(format t "the clear's arguments: ~X ~8,'0X; clears ~D, refused ~D~%"
        (present::host-amdgpu-map-read64 (aref (present::amdgpu-bo-map present::*am*) 2) 0)
        (present::host-amdgpu-map-read32 (aref (present::amdgpu-bo-map present::*am*) 2) 8)
        (dx12rdna-clears) (dx12rdna-clears-refused))
;; the whole target (W and H 0), cut to it; a rectangle outside it: nothing
(dx12rdna-clear-rtv 0 1.0 0.0 0.0 1.0 0 0 0 0)
(dx12rdna-clear-rtv 0 1.0 0.0 0.0 1.0 9 0 4 4)
(format t "the whole target, then outside it: clears ~D, the batch's pixels ~D~%" (dx12rdna-clears)
        present::*am-batch-px*)

;; 3. the refusals, each said once
(dx12rdna-set-target 1 #x5000 64 8 4 (fmt "DXGI_FORMAT_R32_FLOAT"))
(dx12rdna-om-set-render-targets 0 0 0)
(setf (aref (dx12rdna::dr-rtvs dx12rdna::*dx12rdna*) 1) 77 (dx12rdna::dr-rtv-count dx12rdna::*dx12rdna*) 2)
(dx12rdna-clear-rtv 77 1.0 0.0 0.0 1.0 0 0 0 0)
(dx12rdna-clear-rtv 77 1.0 0.0 0.0 1.0 0 0 0 0)
(dx12rdna-draw-instanced 3 1 0 0)
(dx12rdna-draw-instanced 3 1 0 0)
(format t "refused: clears ~D, draws ~D; clears done ~D~%" (dx12rdna-clears-refused) (dx12rdna-draws-refused)
        (dx12rdna-clears))
(format t "the frame's end: ~D~%" (dx12rdna-end-frame))

;; 4. a dispatch: (a + b) xor 1000, its result to guest 6000h
(dx12rdna-define-compute-kernel *k* +k-n+ +k-vgprs+ +k-in+
  ((t0 "add" :u32 (:u32 :u32) (a b)) (t1 "xor" :u32 (:u32 :u32) (t0 1000))))
(setq isa.rdna::*amdgpu-ref-trace* nil)
(format t "dispatch: ~D, dispatches ~D~%" (dx12rdna-dispatch-compute *k* +k-n+ +k-vgprs+ +k-in+ 5 7 #x6000)
        (dx12rdna-dispatches))
(format t "the kernel in buffer 1 at 1024 (~D dwords):~{ ~8,'0X~}~%" +k-n+
        (loop for i below +k-n+
              collect (present::host-amdgpu-map-read32 (aref (present::amdgpu-bo-map present::*am*) 1) (+ 1024 (* 4 i)))))
(format t "its io words at 3584:~{ ~8,'0X~}~%"
        (loop for i below 3
              collect (present::host-amdgpu-map-read32 (aref (present::amdgpu-bo-map present::*am*) 2) (+ 3584 (* 4 i)))))
(let ((ib (loop for k below (present::rdna-ib-pos present::*am-ib*)
                collect (present::host-amdgpu-map-read32 (aref (present::amdgpu-bo-map present::*am*) 0) (* 4 k)))))
  (format t "the IB (~D dwords):~{ ~8,'0X~}~%" (length ib) ib))
(format t "close ~D~%" (dx12rdna-close))
