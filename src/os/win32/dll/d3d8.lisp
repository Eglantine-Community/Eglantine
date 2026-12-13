;;;; d3d8.lisp - d3d8.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3d8/d3d8.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3d8.dll" :path "C:\\Windows\\System32\\d3d8.dll")

;;; STUBS (tools/winspec): 5. A stub says its name at its first call and returns 0.
(defwin32-stdcall "D3D8GetSWInfo" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DebugSetMute" :ret :void :args () :win-ret win-void :win-args ())
(defwin32-stdcall "Direct3DCreate8" :ret :addr :args ((sdk-version :u32)) :win-ret win-idirect3d8* :win-args (win-uint))
(defwin32-stdcall "ValidatePixelShader" :ret :i32 :args ((ps-code :addr) (caps :addr) (return-error :i32) (errors :addr)) :win-ret win-hresult :win-args (win-dword* win-d3dcaps8* win-bool win-char**))
(defwin32-stdcall "ValidateVertexShader" :ret :i32 :args ((vs-code :addr) (declaration :addr) (caps :addr) (return-error :i32) (errors :addr)) :win-ret win-hresult :win-args (win-dword* win-dword* win-d3dcaps8* win-bool win-char**))
