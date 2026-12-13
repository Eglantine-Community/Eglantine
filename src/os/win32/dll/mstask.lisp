;;;; mstask.lisp - mstask.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mstask/mstask.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mstask.dll" :path "C:\\Windows\\System32\\mstask.dll")

;;; STUBS (tools/winspec): 28. A stub says its name at its first call and returns 0.
(defwin32-stub "ConvertAtJobsToTasks")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stub "GetNetScheduleAccountInformation")
(defwin32-stdcall "NetrJobAdd" :ret :u64 :args ((wstr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "NetrJobDel" :ret :u64 :args ((wstr1 :addr) (long2 :i64) (long3 :i64)))
(defwin32-stdcall "NetrJobEnum" :ret :u64 :args ((wstr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr) (ptr5 :addr)))
(defwin32-stdcall "NetrJobGetInfo" :ret :u64 :args ((wstr1 :addr) (long2 :i64) (ptr3 :addr)))
(defwin32-stub "SAGetAccountInformation")
(defwin32-stub "SAGetNSAccountInformation")
(defwin32-stub "SASetAccountInformation")
(defwin32-stub "SASetNSAccountInformation")
(defwin32-stub "SetNetScheduleAccountInformation")
(defwin32-stub "_ConvertAtJobsToTasks@0")
(defwin32-stdcall "_DllCanUnloadNow@0" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "_DllGetClassObject@12" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stub "_GetNetScheduleAccountInformation@12")
(defwin32-stdcall "_NetrJobAdd@12" :ret :u64 :args ((wstr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "_NetrJobDel@12" :ret :u64 :args ((wstr1 :addr) (long2 :i64) (long3 :i64)))
(defwin32-stdcall "_NetrJobEnum@20" :ret :u64 :args ((wstr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr) (ptr5 :addr)))
(defwin32-stdcall "_NetrJobGetInfo@12" :ret :u64 :args ((wstr1 :addr) (long2 :i64) (ptr3 :addr)))
(defwin32-stub "_SAGetAccountInformation@16")
(defwin32-stub "_SAGetNSAccountInformation@12")
(defwin32-stub "_SASetAccountInformation@20")
(defwin32-stub "_SASetNSAccountInformation@12")
(defwin32-stub "_SetNetScheduleAccountInformation@12")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
