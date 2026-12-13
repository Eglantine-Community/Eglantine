;;;; d3d10_1.lisp - d3d10_1.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3d10_1/d3d10_1.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3d10_1.dll" :path "C:\\Windows\\System32\\d3d10_1.dll")

;;; STUBS (tools/winspec): 30. A stub says its name at its first call and returns 0.
(defwin32-stub "RevertToOldImplementation")
(defwin32-stdcall "D3D10CompileEffectFromMemory" :ret :i32 :args ((data :addr) (data-size :usize) (filename :addr) (defines :addr) (include :addr) (hlsl-flags :u32) (fx-flags :u32) (effect :addr) (errors :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-char* win-d3d10_shader_macro* win-id3d10include* win-uint win-uint win-id3d10blob** win-id3d10blob**) :forward "d3d10.D3D10CompileEffectFromMemory")
(defwin32-stdcall "D3D10CompileShader" :ret :i32 :args ((data :addr) (data-size :usize) (filename :addr) (defines :addr) (include :addr) (entrypoint :addr) (profile :addr) (flags :u32) (shader :addr) (error-messages :addr)) :win-ret win-hresult :win-args (win-char* win-size_t win-char* win-d3d10_shader_macro* win-id3d10include* win-char* win-char* win-uint win-id3d10blob** win-id3d10blob**) :forward "d3d10.D3D10CompileShader")
(defwin32-stdcall "D3D10CreateBlob" :ret :i32 :args ((data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-size_t win-id3d10blob**) :forward "d3d10.D3D10CreateBlob")
(defwin32-stdcall "D3D10CreateDevice1" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (long4 :i64) (long5 :i64) (long6 :i64) (ptr7 :addr)))
(defwin32-stdcall "D3D10CreateDeviceAndSwapChain1" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (long4 :i64) (long5 :i64) (long6 :i64) (ptr7 :addr) (ptr8 :addr) (ptr9 :addr)))
(defwin32-stdcall "D3D10CreateEffectFromMemory" :ret :i32 :args ((data :addr) (data-size :usize) (flags :u32) (device :addr) (effect-pool :addr) (effect :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-uint win-id3d10device* win-id3d10effectpool* win-id3d10effect**) :forward "d3d10.D3D10CreateEffectFromMemory")
(defwin32-stdcall "D3D10CreateEffectPoolFromMemory" :ret :i32 :args ((data :addr) (data-size :usize) (fx-flags :u32) (device :addr) (effect-pool :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-uint win-id3d10device* win-id3d10effectpool**) :forward "d3d10.D3D10CreateEffectPoolFromMemory")
(defwin32-stdcall "D3D10CreateStateBlock" :ret :i32 :args ((device :addr) (mask :addr) (stateblock :addr)) :win-ret win-hresult :win-args (win-id3d10device* win-d3d10_state_block_mask* win-id3d10stateblock**) :forward "d3d10.D3D10CreateStateBlock")
(defwin32-stub "D3D10DisassembleEffect")
(defwin32-stdcall "D3D10DisassembleShader" :ret :i32 :args ((data :addr) (data-size :usize) (color-code :i32) (comments :addr) (disassembly :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-bool win-char* win-id3d10blob**) :forward "d3d10.D3D10DisassembleShader")
(defwin32-stdcall "D3D10GetGeometryShaderProfile" :ret :addr :args ((device :addr)) :win-ret win-char* :win-args (win-id3d10device*) :forward "d3d10.D3D10GetGeometryShaderProfile")
(defwin32-stdcall "D3D10GetInputAndOutputSignatureBlob" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)) :forward "d3d10.D3D10GetInputAndOutputSignatureBlob")
(defwin32-stdcall "D3D10GetInputSignatureBlob" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)) :forward "d3d10.D3D10GetInputSignatureBlob")
(defwin32-stdcall "D3D10GetOutputSignatureBlob" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)) :forward "d3d10.D3D10GetOutputSignatureBlob")
(defwin32-stdcall "D3D10GetPixelShaderProfile" :ret :addr :args ((device :addr)) :win-ret win-char* :win-args (win-id3d10device*) :forward "d3d10.D3D10GetPixelShaderProfile")
(defwin32-stdcall "D3D10GetShaderDebugInfo" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)) :forward "d3d10.D3D10GetShaderDebugInfo")
(defwin32-stub "D3D10GetVersion")
(defwin32-stdcall "D3D10GetVertexShaderProfile" :ret :addr :args ((device :addr)) :win-ret win-char* :win-args (win-id3d10device*) :forward "d3d10.D3D10GetVertexShaderProfile")
(defwin32-stub "D3D10PreprocessShader")
(defwin32-stdcall "D3D10ReflectShader" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)) :forward "d3d10.D3D10ReflectShader")
(defwin32-stub "D3D10RegisterLayers")
(defwin32-stdcall "D3D10StateBlockMaskDifference" :ret :i32 :args ((mask-x :addr) (mask-y :addr) (result :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask* win-d3d10_state_block_mask* win-d3d10_state_block_mask*) :forward "d3d10.D3D10StateBlockMaskDifference")
(defwin32-stdcall "D3D10StateBlockMaskDisableAll" :ret :i32 :args ((mask :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask*) :forward "d3d10.D3D10StateBlockMaskDisableAll")
(defwin32-stdcall "D3D10StateBlockMaskDisableCapture" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (long4 :i64)) :forward "d3d10.D3D10StateBlockMaskDisableCapture")
(defwin32-stdcall "D3D10StateBlockMaskEnableAll" :ret :i32 :args ((mask :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask*) :forward "d3d10.D3D10StateBlockMaskEnableAll")
(defwin32-stdcall "D3D10StateBlockMaskEnableCapture" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (long4 :i64)) :forward "d3d10.D3D10StateBlockMaskEnableCapture")
(defwin32-stdcall "D3D10StateBlockMaskGetSetting" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64)) :forward "d3d10.D3D10StateBlockMaskGetSetting")
(defwin32-stdcall "D3D10StateBlockMaskIntersect" :ret :i32 :args ((mask-x :addr) (mask-y :addr) (result :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask* win-d3d10_state_block_mask* win-d3d10_state_block_mask*) :forward "d3d10.D3D10StateBlockMaskIntersect")
(defwin32-stdcall "D3D10StateBlockMaskUnion" :ret :i32 :args ((mask-x :addr) (mask-y :addr) (result :addr)) :win-ret win-hresult :win-args (win-d3d10_state_block_mask* win-d3d10_state_block_mask* win-d3d10_state_block_mask*) :forward "d3d10.D3D10StateBlockMaskUnion")
