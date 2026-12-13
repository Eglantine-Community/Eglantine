;;;; amsi.lisp - amsi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/amsi/amsi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "amsi.dll" :path "C:\\Windows\\System32\\amsi.dll")

;;; STUBS (tools/winspec): 13. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AmsiCloseSession" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "AmsiInitialize" :ret :i32 :args ((appname :addr) (context :addr)) :win-ret win-hresult :win-args (win-wchar* win-hamsicontext*))
(defwin32-stdcall "AmsiOpenSession" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "AmsiScanBuffer" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (wstr4 :addr) (ptr5 :addr) (ptr6 :addr)))
(defwin32-stdcall "AmsiScanString" :ret :u64 :args ((ptr1 :addr) (wstr2 :addr) (wstr3 :addr) (ptr4 :addr) (ptr5 :addr)))
(defwin32-stub "AmsiUacInitialize")
(defwin32-stub "AmsiUacScan")
(defwin32-stub "AmsiUacUninitialize")
(defwin32-stdcall "AmsiUninitialize" :ret :u64 :args ((ptr1 :addr)))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetClassObject")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
