;;;; inseng.lisp - inseng.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/inseng/inseng.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "inseng.dll" :path "C:\\Windows\\System32\\inseng.dll")

;;; STUBS (tools/winspec): 12. A stub says its name at its first call and returns 0.
(defwin32-stub "CheckForVersionConflict")
(defwin32-stub "CheckTrust")
(defwin32-stdcall "CheckTrustEx" :ret :i32 :args ((a :addr) (b :addr) (c :addr) (d :addr) (e :addr)) :win-ret win-bool :win-args (win-lpvoid win-lpvoid win-lpvoid win-lpvoid win-lpvoid))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllInstall" :ret :i32 :args ((b-install :i32) (cmdline :addr)) :win-ret win-hresult :win-args (win-bool win-lpcwstr))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DownloadFile")
(defwin32-stub "GetICifFileFromFile")
(defwin32-stub "GetICifRWFileFromFile")
(defwin32-stub "PurgeDownloadDirectory")
