;;;; wofutil.lisp - wofutil.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wofutil/wofutil.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wofutil.dll" :path "C:\\Windows\\System32\\wofutil.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stub "WofEnumEntries")
(defwin32-stub "WofFileEnumFiles")
(defwin32-stub "WofGetDriverVersion")
(defwin32-stdcall "WofIsExternalFile" :ret :i32 :args ((path :addr) (result :addr) (provider :addr) (ptr :addr) (length :addr)) :win-ret win-hresult :win-args (win-wchar* win-bool* win-ulong* win-void* win-ulong*))
(defwin32-stub "WofSetFileDataLocation")
(defwin32-stdcall "WofShouldCompressBinaries" :ret :i32 :args ((volume :addr) (alg :addr)) :win-ret win-bool :win-args (win-wchar* win-ulong*))
(defwin32-stub "WofWimAddEntry")
(defwin32-stub "WofWimEnumFiles")
(defwin32-stub "WofWimRemoveEntry")
(defwin32-stub "WofWimSuspendEntry")
(defwin32-stub "WofWimUpdateEntry")
