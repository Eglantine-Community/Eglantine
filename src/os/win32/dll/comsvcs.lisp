;;;; comsvcs.lisp - comsvcs.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/comsvcs/comsvcs.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "comsvcs.dll" :path "C:\\Windows\\System32\\comsvcs.dll")

;;; STUBS (tools/winspec): 20. A stub says its name at its first call and returns 0.
(defwin32-stub "CosGetCallContext" :ordinal 5)
(defwin32-stub "CoCreateActivity")
(defwin32-stub "CoEnterServiceDomain")
(defwin32-stub "CoLeaveServiceDomain")
(defwin32-stub "CoLoadServices")
(defwin32-stub "ComSvcsExceptionFilter")
(defwin32-stub "ComSvcsLogError")
(defwin32-stub "DispManGetContext")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "GetMTAThreadPoolMetrics")
(defwin32-stub "GetManagedExtensions")
(defwin32-stub "GetObjectContext")
(defwin32-stub "GetTrkSvrObject")
(defwin32-stub "MTSCreateActivity")
(defwin32-stub "MiniDumpW")
(defwin32-stub "RecycleSurrogate")
(defwin32-stub "SafeRef")
