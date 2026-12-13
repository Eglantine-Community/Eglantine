;;;; sxs.lisp - sxs.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/sxs/sxs.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "sxs.dll" :path "C:\\Windows\\System32\\sxs.dll")

;;; STUBS (tools/winspec): 4. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CreateAssemblyCache" :ret :i32 :args ((obj :addr) (reserved :u32)) :win-ret win-hresult :win-args (win-iassemblycache** win-dword))
(defwin32-stdcall "CreateAssemblyNameObject" :ret :i32 :args ((obj :addr) (assembly :addr) (flags :u32) (reserved :addr)) :win-ret win-hresult :win-args (win-lpassemblyname* win-lpcwstr win-dword win-lpvoid))
(defwin32-stdcall "SxsLookupClrGuid" :ret :i32 :args ((flags :u32) (clsid :addr) (actctx :addr) (buffer :addr) (buffer-len :usize) (buffer-len-required :addr)) :win-ret win-bool :win-args (win-dword win-guid* win-handle win-void* win-size_t win-size_t*))
(defwin32-stdcall "SxspGenerateManifestPathOnAssemblyIdentity" :ret :i32 :args ((identity :addr) (buffer :addr) (size :addr) (unknown :addr)) :win-ret win-bool :win-args (win-wchar* win-wchar* win-dword* win-void*))
