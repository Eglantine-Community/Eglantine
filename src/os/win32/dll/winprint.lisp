;;;; winprint.lisp - winprint.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/winprint/winprint.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "winprint.dll" :path "C:\\Windows\\System32\\winprint.dll")

;;; STUBS (tools/winspec): 7. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "ClosePrintProcessor" :ret :i32 :args ((pp :addr)) :win-ret win-bool :win-args (win-handle))
(defwin32-stdcall "ControlPrintProcessor" :ret :i32 :args ((pp :addr) (cmd :u32)) :win-ret win-bool :win-args (win-handle win-dword))
(defwin32-stdcall "EnumPrintProcessorDatatypesW" :ret :i32 :args ((server :addr) (name :addr) (level :u32) (datatypes :addr) (size :u32) (needed :addr) (no :addr)) :win-ret win-bool :win-args (win-wchar* win-wchar* win-dword win-byte* win-dword win-dword* win-dword*))
(defwin32-stub "GetPrintProcessorCapabilities")
(defwin32-stdcall "OpenPrintProcessor" :ret :addr :args ((port :addr) (open-data :addr)) :win-ret win-handle :win-args (win-wchar* win-printprocessoropendata*))
(defwin32-stdcall "PrintDocumentOnPrintProcessor" :ret :i32 :args ((pp :addr) (doc-name :addr)) :win-ret win-bool :win-args (win-handle win-wchar*))
