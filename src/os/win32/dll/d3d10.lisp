;;;; d3d10.lisp - d3d10.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3d10/d3d10.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3d10.dll" :path "C:\\Windows\\System32\\d3d10.dll")

;;; STUBS (tools/winspec): 29. A stub says its name at its first call and returns 0.
(defwin32-stdcall "D3D10CompileEffectFromMemory" :ret :i32 :args ((data :addr) (data-size :usize) (filename :addr) (defines :addr) (include :addr) (hlsl-flags :u32) (fx-flags :u32) (effect :addr) (errors :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-char* win-d3d10_shader_macro* win-id3d10include* win-uint win-uint win-id3d10blob** win-id3d10blob**))
(defwin32-stdcall "D3D10CompileShader" :ret :i32 :args ((data :addr) (data-size :usize) (filename :addr) (defines :addr) (include :addr) (entrypoint :addr) (profile :addr) (flags :u32) (shader :addr) (error-messages :addr)) :win-ret win-hresult :win-args (win-char* win-size_t win-char* win-d3d10_shader_macro* win-id3d10include* win-char* win-char* win-uint win-id3d10blob** win-id3d10blob**))
(defwin32-stdcall "D3D10CreateBlob" :ret :i32 :args ((data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-size_t win-id3dblob**) :forward "d3dcompiler_43.D3DCreateBlob")
(defwin32-stdcall "D3D10CreateDevice" :ret :i32 :args ((adapter :addr) (driver-type :i32) (swrast :addr) (flags :u32) (sdk-version :u32) (device :addr)) :win-ret win-hresult :win-args (win-idxgiadapter* win-d3d10_driver_type win-hmodule win-uint win-uint win-id3d10device**))
(defwin32-stdcall "D3D10CreateDeviceAndSwapChain" :ret :i32 :args ((adapter :addr) (driver-type :i32) (swrast :addr) (flags :u32) (sdk-version :u32) (swapchain-desc :addr) (swapchain :addr) (device :addr)) :win-ret win-hresult :win-args (win-idxgiadapter* win-d3d10_driver_type win-hmodule win-uint win-uint win-dxgi_swap_chain_desc* win-idxgiswapchain** win-id3d10device**))
(defwin32-stdcall "D3D10CreateEffectFromMemory" :ret :i32 :args ((data :addr) (data-size :usize) (flags :u32) (device :addr) (effect-pool :addr) (effect :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-uint win-id3d10device* win-id3d10effectpool* win-id3d10effect**))
(defwin32-stdcall "D3D10CreateEffectPoolFromMemory" :ret :i32 :args ((data :addr) (data-size :usize) (fx-flags :u32) (device :addr) (effect-pool :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-uint win-id3d10device* win-id3d10effectpool**))
(defwin32-stdcall "D3D10CreateStateBlock" :ret :i32 :args ((device :addr) (mask :addr) (stateblock :addr)) :win-ret win-hresult :win-args (win-id3d10device* win-d3d10_state_block_mask* win-id3d10stateblock**))
(defwin32-stub "D3D10DisassembleEffect")
(defwin32-stdcall "D3D10DisassembleShader" :ret :i32 :args ((data :addr) (data-size :usize) (color-code :i32) (comments :addr) (disassembly :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-bool win-char* win-id3d10blob**))
(defwin32-stdcall "D3D10GetGeometryShaderProfile" :ret :addr :args ((device :addr)) :win-ret win-char* :win-args (win-id3d10device*))
(defwin32-stdcall "D3D10GetInputAndOutputSignatureBlob" :ret :i32 :args ((data :addr) (data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dblob**) :forward "d3dcompiler_43.D3DGetInputAndOutputSignatureBlob")
(defwin32-stdcall "D3D10GetInputSignatureBlob" :ret :i32 :args ((data :addr) (data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dblob**) :forward "d3dcompiler_43.D3DGetInputSignatureBlob")
(defwin32-stdcall "D3D10GetOutputSignatureBlob" :ret :i32 :args ((data :addr) (data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dblob**) :forward "d3dcompiler_43.D3DGetOutputSignatureBlob")
(defwin32-stdcall "D3D10GetPixelShaderProfile" :ret :addr :args ((device :addr)) :win-ret win-char* :win-args (win-id3d10device*))
(defwin32-stdcall "D3D10GetShaderDebugInfo" :ret :i32 :args ((data :addr) (data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dblob**) :forward "d3dcompiler_43.D3DGetDebugInfo")
(defwin32-stub "D3D10GetVersion")
(defwin32-stdcall "D3D10GetVertexShaderProfile" :ret :addr :args ((device :addr)) :win-ret win-char* :win-args (win-id3d10device*))
(defwin32-stub "D3D10PreprocessShader")
(defwin32-stdcall "D3D10ReflectShader" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)))
(defwin32-stub "D3D10RegisterLayers")
(defwin32-stdcall "D3D10StateBlockMaskDifference" :ret :i32 :args ((mask-x :addr) (mask-y :addr) (result :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask* win-d3d10_state_block_mask* win-d3d10_state_block_mask*))
(defwin32-stdcall "D3D10StateBlockMaskDisableAll" :ret :i32 :args ((mask :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask*))
(defwin32-stdcall "D3D10StateBlockMaskDisableCapture" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (long4 :i64)))
(defwin32-stdcall "D3D10StateBlockMaskEnableAll" :ret :i32 :args ((mask :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask*))
(defwin32-stdcall "D3D10StateBlockMaskEnableCapture" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (long4 :i64)))
(defwin32-stdcall "D3D10StateBlockMaskGetSetting" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64)))
(defwin32-stdcall "D3D10StateBlockMaskIntersect" :ret :i32 :args ((mask-x :addr) (mask-y :addr) (result :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask* win-d3d10_state_block_mask* win-d3d10_state_block_mask*))
(defwin32-stdcall "D3D10StateBlockMaskUnion" :ret :i32 :args ((mask-x :addr) (mask-y :addr) (result :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask* win-d3d10_state_block_mask* win-d3d10_state_block_mask*))
