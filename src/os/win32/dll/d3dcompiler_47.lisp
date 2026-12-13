;;;; d3dcompiler_47.lisp - d3dcompiler_47.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3dcompiler_47/d3dcompiler_47.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3dcompiler_47.dll" :path "C:\\Windows\\System32\\d3dcompiler_47.dll")

;;; STUBS (tools/winspec): 29. A stub says its name at its first call and returns 0.
(defwin32-stdcall "D3DAssemble" :private t :ret :u64 :args ((ptr1 :addr) (long2 :i64) (str3 :addr) (ptr4 :addr) (ptr5 :addr) (long6 :i64) (ptr7 :addr) (ptr8 :addr)))
(defwin32-stdcall "D3DCompile" :ret :i32 :args ((data :addr) (data-size :usize) (filename :addr) (defines :addr) (include :addr) (entrypoint :addr) (target :addr) (sflags :u32) (eflags :u32) (shader :addr) (error-messages :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-char* win-d3d_shader_macro* win-id3dinclude* win-char* win-char* win-uint win-uint win-id3dblob** win-id3dblob**))
(defwin32-stdcall "D3DCompile2" :ret :i32 :args ((data :addr) (data-size :usize) (filename :addr) (defines :addr) (include :addr) (entrypoint :addr) (target :addr) (sflags :u32) (eflags :u32) (secondary-flags :u32) (secondary-data :addr) (secondary-data-size :usize) (shader :addr) (error-messages :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-char* win-d3d_shader_macro* win-id3dinclude* win-char* win-char* win-uint win-uint win-uint win-void* win-size_t win-id3dblob** win-id3dblob**))
(defwin32-stdcall "D3DCompileFromFile" :ret :i32 :args ((filename :addr) (defines :addr) (includes :addr) (entrypoint :addr) (target :addr) (flags1 :u32) (flags2 :u32) (code :addr) (errors :addr)) :win-ret win-hresult :win-args (win-wchar* win-d3d_shader_macro* win-id3dinclude* win-char* win-char* win-uint win-uint win-id3dblob** win-id3dblob**))
(defwin32-stub "D3DCompressShaders")
(defwin32-stdcall "D3DCreateBlob" :ret :i32 :args ((data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-size_t win-id3dblob**))
(defwin32-stdcall "D3DCreateFunctionLinkingGraph" :ret :i32 :args ((flags :u32) (graph :addr)) :win-ret win-hresult :win-args (win-uint win-id3d11functionlinkinggraph**))
(defwin32-stdcall "D3DCreateLinker" :ret :i32 :args ((linker :addr)) :win-ret win-hresult :win-args (win-id3d11linker**))
(defwin32-stub "D3DDecompressShaders")
(defwin32-stdcall "D3DDisassemble" :ret :i32 :args ((data :addr) (data-size :usize) (flags :u32) (comments :addr) (disassembly :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-uint win-char* win-id3dblob**))
(defwin32-stub "D3DDisassemble10Effect(ptr")
(defwin32-stub "D3DDisassemble11Trace")
(defwin32-stub "D3DDisassembleRegion")
(defwin32-stdcall "D3DGetBlobPart" :ret :i32 :args ((data :addr) (data-size :usize) (part :i32) (flags :u32) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-d3d_blob_part win-uint win-id3dblob**))
(defwin32-stdcall "D3DGetDebugInfo" :ret :i32 :args ((data :addr) (data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dblob**))
(defwin32-stdcall "D3DGetInputAndOutputSignatureBlob" :ret :i32 :args ((data :addr) (data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dblob**))
(defwin32-stdcall "D3DGetInputSignatureBlob" :ret :i32 :args ((data :addr) (data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dblob**))
(defwin32-stdcall "D3DGetOutputSignatureBlob" :ret :i32 :args ((data :addr) (data-size :usize) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3dblob**))
(defwin32-stub "D3DGetTraceInstructionOffsets")
(defwin32-stdcall "D3DLoadModule" :ret :i32 :args ((data :addr) (size :usize) (module :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-id3d11module**))
(defwin32-stdcall "D3DPreprocess" :ret :i32 :args ((data :addr) (size :usize) (filename :addr) (defines :addr) (include :addr) (shader :addr) (error-messages :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-char* win-d3d_shader_macro* win-id3dinclude* win-id3dblob** win-id3dblob**))
(defwin32-stdcall "D3DReadFileToBlob" :ret :i32 :args ((filename :addr) (contents :addr)) :win-ret win-hresult :win-args (win-wchar* win-id3dblob**))
(defwin32-stdcall "D3DReflect" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stub "D3DReflectLibrary")
(defwin32-stub "D3DReturnFailure1")
(defwin32-stub "D3DSetBlobPart")
(defwin32-stdcall "D3DStripShader" :ret :i32 :args ((data :addr) (data-size :usize) (flags :u32) (blob :addr)) :win-ret win-hresult :win-args (win-void* win-size_t win-uint win-id3dblob**))
(defwin32-stdcall "D3DWriteBlobToFile" :ret :i32 :args ((blob :addr) (filename :addr) (overwrite :i32)) :win-ret win-hresult :win-args (win-id3dblob* win-wchar* win-bool))
(defwin32-stub "DebugSetMute")
