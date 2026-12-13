;;;; d3d9.lisp - d3d9.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3d9/d3d9.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3d9.dll" :path "C:\\Windows\\System32\\d3d9.dll")

;;; STUBS (tools/winspec): 15. A stub says its name at its first call and returns 0.
(defwin32-stdcall "Direct3DShaderValidatorCreate9" :ret :addr :args () :win-ret win-idirect3dshadervalidator9* :win-args ())
(defwin32-stub "PSGPError")
(defwin32-stub "PSGPSampleTexture")
(defwin32-stdcall "D3DPERF_BeginEvent" :ret :i32 :args ((color :u32) (name :addr)) :win-ret win-int :win-args (win-d3dcolor win-wchar*))
(defwin32-stdcall "D3DPERF_EndEvent" :ret :i32 :args () :win-ret win-int :win-args ())
(defwin32-stdcall "D3DPERF_GetStatus" :ret :u32 :args () :win-ret win-dword :win-args ())
(defwin32-stdcall "D3DPERF_QueryRepeatFrame" :ret :i32 :args () :win-ret win-bool :win-args ())
(defwin32-stdcall "D3DPERF_SetMarker" :ret :void :args ((color :u32) (name :addr)) :win-ret win-void :win-args (win-d3dcolor win-wchar*))
(defwin32-stdcall "D3DPERF_SetOptions" :ret :void :args ((options :u32)) :win-ret win-void :win-args (win-dword))
(defwin32-stdcall "D3DPERF_SetRegion" :ret :void :args ((color :u32) (name :addr)) :win-ret win-void :win-args (win-d3dcolor win-wchar*))
(defwin32-stub "DebugSetLevel")
(defwin32-stdcall "DebugSetMute" :ret :void :args () :win-ret win-void :win-args ())
(defwin32-stdcall "Direct3DCreate9" :ret :addr :args ((sdk-version :u32)) :win-ret win-idirect3d9* :win-args (win-uint))
(defwin32-stdcall "Direct3DCreate9Ex" :ret :i32 :args ((sdk-version :u32) (d3d9ex :addr)) :win-ret win-hresult :win-args (win-uint win-idirect3d9ex**))
(defwin32-stdcall "Direct3DCreate9On12" :ret :addr :args ((sdk-version :u32) (d3d9on12-args :addr) (d3d9on12-args-count :u32)) :win-ret win-idirect3d9* :win-args (win-uint win-d3d9on12_args* win-uint))
