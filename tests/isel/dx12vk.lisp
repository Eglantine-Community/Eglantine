;;;; dx12vk.lisp - eval/trace test for Direct3D 12 -> core:gfx -> Vulkan lowering via src/present/vkgfx.lisp.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :present)

(define-texfmt-bridge dx12->vk-format "DXGI_FORMAT_" "VK_FORMAT_")
(define-gfx-copy-fn dx12->vk-copy-gfx :fmt-fn dx12->vk-format :src-first t)

(setq *print-pretty* nil)

;; 1. Derived core:texfmt format mappings
(dolist (fmt-name '("DXGI_FORMAT_R8G8B8A8_UNORM"
                    "DXGI_FORMAT_R8G8B8A8_UNORM_SRGB"
                    "DXGI_FORMAT_B8G8R8A8_UNORM"
                    "DXGI_FORMAT_R32G32B32A32_FLOAT"
                    "DXGI_FORMAT_D32_FLOAT"
                    "DXGI_FORMAT_D24_UNORM_S8_UINT"))
  (let* ((dx-code (isa.dx12::dx12-find-value fmt-name))
         (vk-code (dx12->vk-format dx-code)))
    (format t "fmt ~A (~D) -> vk ~D~%" fmt-name dx-code vk-code)))

;; 2. Derived state-change planning: isa.dx12 writes -> isa.vk:vk-state-change-plan
(dolist (pair '(("ID3D12GraphicsCommandList" "RSSetViewports")
                ("ID3D12GraphicsCommandList" "RSSetScissorRects")
                ("ID3D12GraphicsCommandList" "IASetVertexBuffers")
                ("ID3D12GraphicsCommandList" "OMSetRenderTargets")
                ("ID3D12GraphicsCommandList" "SetPipelineState")))
  (let ((plan (isa.vk:vk-state-change-plan
               (present-vkgfx-vk-fields (isa.dx12:dx12-command-writes (first pair) (second pair)))
               :dynamic *present-dynamic-states*)))
    (format t "plan ~A::~A -> ~S~%" (first pair) (second pair) plan)))

;; 3. Guest DX12 commands lowered onto Vulkan presenter trace
(defvar *dx12vk-ref-model* (isa.vk:make-vk-model))
(setq *present-arena* (isa.vk:vkm-arena *dx12vk-ref-model*)
      isa.vk:*vk-reference-model* *dx12vk-ref-model*
      isa.vk:*vk-trace* *present-arena*
      *present-trace* t)
(isa.dx12:dx12-stream-reset)
(let ((rc (present-vkgfx-direct-open *vkgfx* 64 64 2)))
  (let* ((s isa.dx12:*dx12-stream*)
         (a (isa.dx12:dxs-arena s))
         (vk-fmt (dx12->vk-format (isa.dx12:dx12-value "DXGI_FORMAT_R8G8B8A8_UNORM")))
         (img (host-vkp-image 64 64 vk-fmt))
         (rtv (host-vkp-image-view img))
         (rtvs (isa.dx12:dx12-alloc a "D3D12_CPU_DESCRIPTOR_HANDLE" 1))
         (vp (isa.dx12:dx12-alloc a "D3D12_VIEWPORT" 1))
         (sc (isa.dx12:dx12-alloc a "D3D12_RECT" 1))
         (elts (isa.dx12:dx12-alloc a "Dx12InputElementDesc" 2))
         (desc (isa.dx12:dx12-alloc a "Dx12GraphicsPipelineDesc"))
         (vbv (isa.dx12:dx12-alloc a "Dx12VertexBufferView" 1)))
    (present-vkgfx-direct-set-target *vkgfx* (isa.dx12:dxs-gfx s) img 64 64)
    (isa.dx12:dx12-set a "Dx12InputElementDesc" elts
                       :semantic-index 0 :format (isa.dx12:dx12-value "DXGI_FORMAT_R32G32B32A32_FLOAT")
                       :input-slot 0 :aligned-byte-offset 0 :input-slot-class 0)
    (isa.dx12:dx12-set a "Dx12InputElementDesc" (isa.dx12:dx12-elt "Dx12InputElementDesc" elts 1)
                       :semantic-index 0 :format (isa.dx12:dx12-value "DXGI_FORMAT_R32G32B32A32_FLOAT")
                       :input-slot 0 :aligned-byte-offset 16 :input-slot-class 0)
    (isa.dx12:dx12-set a "Dx12GraphicsPipelineDesc" desc
                       :primitive-topology-type 3
                       :cull-mode (isa.dx12:dx12-value "D3D12_CULL_MODE_NONE")
                       :num-render-targets 1
                       "rtv_formats[0]" (isa.dx12:dx12-value "DXGI_FORMAT_R8G8B8A8_UNORM")
                       :num-input-elements 2 :input-elements elts
                       :sample-count 1)
    (let ((pso (isa.dx12:dx12-stream-create-pipeline desc)))
      (isa.dx12:dx12-stream-set-pipeline pso)
      (isa.dx12:dx12-set a "D3D12_VIEWPORT" vp :top-left-x 0.0 :top-left-y 0.0 :width 64.0 :height 64.0 :min-depth 0.0 :max-depth 1.0)
      (isa.dx12:dx12-stream-rs-set-viewports 1 vp)
      (isa.dx12:dx12-set a "D3D12_RECT" sc :left 0 :top 0 :right 64 :bottom 64)
      (isa.dx12:dx12-stream-rs-set-scissor-rects 1 sc)
      (isa.dx12:dx12-set a "D3D12_CPU_DESCRIPTOR_HANDLE" rtvs :ptr rtv)
      (isa.dx12:dx12-stream-om-set-render-targets 1 rtvs 0)
      (isa.dx12:dx12-stream-ia-set-primitive-topology 4)
      (isa.dx12:dx12-set a "Dx12VertexBufferView" vbv :buffer-location #x1000 :size-in-bytes 96 :stride-in-bytes 32)
      (isa.dx12:dx12-stream-ia-set-vertex-buffers 0 1 vbv (pr-upload-buffer *present*) 0)
      (isa.dx12:dx12-stream-clear-rtv rtv 0.0 0.0 0.0 1.0 0 0 64 64)
      (present-vkgfx-direct-flush (*vkgfx* (isa.dx12:dxs-gfx s) (isa.dx12:dxs-vb-bufs s) (isa.dx12:dxs-vb-offs s)
                                           (isa.dx12:dxs-clear-serial s) (isa.dx12:dxs-draw-serial s)
                                           (isa.dx12:dxs-pso-dirty s) dx12->vk-copy-gfx))
      (isa.dx12:dx12-stream-draw-instanced 3 1 0 0)
      (present-vkgfx-direct-flush (*vkgfx* (isa.dx12:dxs-gfx s) (isa.dx12:dxs-vb-bufs s) (isa.dx12:dxs-vb-offs s)
                                           (isa.dx12:dxs-clear-serial s) (isa.dx12:dxs-draw-serial s)
                                           (isa.dx12:dxs-pso-dirty s) dx12->vk-copy-gfx))
      (present-vkgfx-direct-end-frame *vkgfx*))
    (host-vkp-image-free img)
    (present-vkgfx-direct-close *vkgfx*)
    (format t "open=~D frames=~D draws=~D vk-rtv=~D vk-vtx=~D~%"
            rc (pr-frames *present*) (pr-draws *present*)
            (gfx-ref (vgx-direct-vg *vkgfx*) color-target 0 format)
            (gfx-ref (vgx-direct-vg *vkgfx*) vertex-attribute 0 format))))

;; 4. DXIL -> SPIR-V shader module check: the operations through grv (their constants fold: one store)
(present-vkgfx-define-compute-shader *dx12vk-trace-cs* +dx12vk-trace-cs-words+ isel:dxil-op-lambda
  ((r1 "add" :u32 (:u32 :u32) (#x10203040 #x01020304))
   (r2 "xor" :u32 (:u32 :u32) (r1 #x0F0F0F0F))))
(format t "dxil->spv: ok=~D magic=#x~8,'0X nwords=~D~%"
        (if (and (> +dx12vk-trace-cs-words+ 5) (= (aref *dx12vk-trace-cs* 0) #x07230203)) 1 0)
        (aref *dx12vk-trace-cs* 0) +dx12vk-trace-cs-words+)
