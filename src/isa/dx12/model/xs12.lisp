;;;; xs12.lisp - Direct3D 12 as the Xbox Series X|S's D3D12_XS: feature level 12_2 and the console's extensions [D3D12SPEC] [BLACKWALL2].
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.dx12)

;;; The base is fl12_2's (the same feature level, limits and features). The extensions are the names the console's
;;; d3d12_xs shim gives its own calls ([BLACKWALL2], src/shims/d3d12_xs_shim.cpp, include/blackwall/gpu/d3d12_xs_abi.h):
;;; they are features of this model, not of the feature level. Its programs are DXIL, run on native RDNA2 (src/isel's
;;; dxilrdna and dx12rdna). The console's values are *(unverified: the console's d3d12_xs.dll was not read)*.
;;; Selected by the Xbox machine (src/sys/xsx/machine.cmake sets XSPE_DX12_MODEL to xs12).
(defmodel xs12 :family dx12 :isa dx12 :role :gpu
  :doc "Direct3D 12 on the Xbox Series X|S: feature level 12_2 and the console's D3D12X extensions"
  :endian :little
  :feature-level #xC200
  :shader-model 65
  :resource-binding-tier 3
  :tiled-resources-tier 3
  :max-color-attachments 8
  :max-viewports 16
  :max-texture-2d 16384
  :programs :dxil
  :native-isa :rdna2
  :features (:dx12 :resource-binding-tier2 :resource-binding-tier3
             :tiled-resources-tier2 :tiled-resources-tier3
             :typed-uav-load-additional-formats :shader-model-5-1 :shader-model-6-5
             :bc-pixel-formats :d24s8-depth-stencil
             :conservative-rasterization-tier1 :conservative-rasterization-tier3
             :rasterizer-ordered-views :raytracing-tier1-1 :mesh-shader-tier1
             :variable-shading-rate-tier2 :sampler-feedback-tier0-9
             :enhanced-barriers
             ;; the D3D12X extensions (the shim's entry points, by group)
             :xbox-virtual-memory-config   ; D3D12ConfigureVirtualMemoryX
             :xbox-frame-events            ; SetFrameIntervalX, ScheduleFrameEventX, WaitFrameEventX(Ex), GetFrameStatisticsX
             :xbox-present-x              ; D3D12XboxPresentX
             :xbox-shadow-sync            ; D3D12XboxAcquireShadow, ReadBackShadow, RegisterResourceRange
             :xbox-bindless-root-signature ; D3D12XboxCreateBindlessRootSignature, GetRootBindingInfo
             :xbox-texture-swizzle-mode   ; D3D12XboxSetTextureSwizzleMode
             :xbox-pipeline-cache))       ; D3D12XboxSavePipelineCache, LoadPipelineCache
