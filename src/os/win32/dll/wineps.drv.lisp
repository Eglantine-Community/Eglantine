;;;; wineps.drv.lisp - wineps.drv, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wineps.drv/wineps.drv.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wineps.drv" :path "C:\\Windows\\System32\\wineps.drv")

;;; STUBS (tools/winspec): 9. A stub says its name at its first call and returns 0.
(defwin32-cdecl "wine_driver_open_dc" :ret :addr :args ((device :addr) (devmode :addr) (output :addr)) :win-ret win-hdc :win-args (win-wchar* win-devmodew* win-wchar*))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DrvDeviceCapabilities" :ret :u32 :args ((printer :addr) (device-name :addr) (capability :u16) (output :addr) (devmode :addr)) :win-ret win-dword :win-args (win-handle win-wchar* win-word win-void* win-devmodew*))
(defwin32-stdcall "DrvDocumentPropertySheets" :ret :i32 :args ((info :addr) (lparam :i64)) :win-ret win-long :win-args (win-propsheetui_info* win-lparam))
(defwin32-stdcall "EnumPrintProcessorDatatypesW" :ret :i32 :args ((server :addr) (name :addr) (level :u32) (datatypes :addr) (size :u32) (needed :addr) (no :addr)) :win-ret win-bool :win-args (win-wchar* win-wchar* win-dword win-byte* win-dword win-dword* win-dword*))
(defwin32-stdcall "OpenPrintProcessor" :ret :addr :args ((port :addr) (open-data :addr)) :win-ret win-handle :win-args (win-wchar* win-printprocessoropendata*))
(defwin32-stdcall "PrintDocumentOnPrintProcessor" :ret :i32 :args ((pp :addr) (doc-name :addr)) :win-ret win-bool :win-args (win-handle win-wchar*))
(defwin32-stdcall "ControlPrintProcessor" :ret :i32 :args ((pp :addr) (cmd :u32)) :win-ret win-bool :win-args (win-handle win-dword))
(defwin32-stdcall "ClosePrintProcessor" :ret :i32 :args ((pp :addr)) :win-ret win-bool :win-args (win-handle))
