;;;; fusion.lisp - fusion.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/fusion/fusion.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "fusion.dll" :path "C:\\Windows\\System32\\fusion.dll")

;;; STUBS (tools/winspec): 17. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CopyPDBs" :ret :i32 :args ((unknown :addr)) :win-ret win-hresult :win-args (win-void*))
(defwin32-stdcall "ClearDownloadCache" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "CreateApplicationContext" :ret :i32 :args ((name :addr) (ctx :addr)) :win-ret win-hresult :win-args (win-iassemblyname* win-void*))
(defwin32-stdcall "CreateAssemblyCache" :ret :i32 :args ((pp-asm-cache :addr) (dw-reserved :u32)) :win-ret win-hresult :win-args (win-iassemblycache** win-dword))
(defwin32-stdcall "CreateAssemblyEnum" :ret :i32 :args ((p-enum :addr) (p-unk-reserved :addr) (p-name :addr) (dw-flags :u32) (pv-reserved :addr)) :win-ret win-hresult :win-args (win-iassemblyenum** win-iunknown* win-iassemblyname* win-dword win-lpvoid))
(defwin32-stdcall "CreateAssemblyNameObject" :ret :i32 :args ((pp-assembly-name-obj :addr) (sz-assembly-name :addr) (dw-flags :u32) (pv-reserved :addr)) :win-ret win-hresult :win-args (win-iassemblyname** win-lpcwstr win-dword win-lpvoid))
(defwin32-stub "CreateHistoryReader")
(defwin32-stdcall "CreateInstallReferenceEnum" :ret :i32 :args ((pp-ref-enum :addr) (p-name :addr) (dw-flags :u32) (pv-reserved :addr)) :win-ret win-hresult :win-args (win-iinstallreferenceenum** win-iassemblyname* win-dword win-lpvoid))
(defwin32-stdcall "GetCachePath" :ret :u64 :args ((long1 :i64) (wstr2 :addr) (ptr3 :addr)))
(defwin32-stub "GetHistoryFileDirectory")
(defwin32-stdcall "InitializeFusion" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "InstallCustomAssembly")
(defwin32-stub "InstallCustomModule")
(defwin32-stub "LookupHistoryAssembly")
(defwin32-stub "NukeDownloadedCache")
(defwin32-stub "PreBindAssembly")
(defwin32-stub "PreBindAssemblyEx")
