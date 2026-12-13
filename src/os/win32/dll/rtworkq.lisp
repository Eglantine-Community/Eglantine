;;;; rtworkq.lisp - rtworkq.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/rtworkq/rtworkq.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "rtworkq.dll" :path "C:\\Windows\\System32\\rtworkq.dll")

;;; STUBS (tools/winspec): 37. A stub says its name at its first call and returns 0.
(defwin32-stdcall "RtwqAddPeriodicCallback" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "RtwqAllocateSerialWorkQueue" :ret :i32 :args ((target-queue :u32) (queue :addr)) :win-ret win-hresult :win-args (win-dword win-dword*))
(defwin32-stdcall "RtwqAllocateWorkQueue" :ret :u64 :args ((long1 :i64) (ptr2 :addr)))
(defwin32-stdcall "RtwqBeginRegisterWorkQueueWithMMCSS" :ret :i32 :args ((queue :u32) (class :addr) (taskid :u32) (priority :i32) (callback :addr) (state :addr)) :win-ret win-hresult :win-args (win-dword win-wchar* win-dword win-long win-irtwqasynccallback* win-iunknown*))
(defwin32-stdcall "RtwqBeginUnregisterWorkQueueWithMMCSS" :ret :i32 :args ((queue :u32) (callback :addr) (state :addr)) :win-ret win-hresult :win-args (win-dword win-irtwqasynccallback* win-iunknown*))
(defwin32-stdcall "RtwqCancelDeadline" :ret :i32 :args ((request :addr)) :win-ret win-hresult :win-args (win-handle))
(defwin32-stub "RtwqCancelMultipleWaitingWorkItem")
(defwin32-stdcall "RtwqCancelWorkItem" :ret :u64 :args ((int64-1 :i64)))
(defwin32-stdcall "RtwqCreateAsyncResult" :ret :i32 :args ((object :addr) (callback :addr) (state :addr) (out :addr)) :win-ret win-hresult :win-args (win-iunknown* win-irtwqasynccallback* win-iunknown* win-irtwqasyncresult**))
(defwin32-stdcall "RtwqEndRegisterWorkQueueWithMMCSS" :ret :i32 :args ((result :addr) (taskid :addr)) :win-ret win-hresult :win-args (win-irtwqasyncresult* win-dword*))
(defwin32-stdcall "RtwqEndUnregisterWorkQueueWithMMCSS" :ret :i32 :args ((result :addr)) :win-ret win-hresult :win-args (win-irtwqasyncresult*))
(defwin32-stub "RtwqGetPlatform")
(defwin32-stdcall "RtwqGetWorkQueueMMCSSClass" :ret :i32 :args ((queue :u32) (class :addr) (length :addr)) :win-ret win-hresult :win-args (win-dword win-wchar* win-dword*))
(defwin32-stdcall "RtwqGetWorkQueueMMCSSPriority" :ret :i32 :args ((queue :u32) (priority :addr)) :win-ret win-hresult :win-args (win-dword win-long*))
(defwin32-stdcall "RtwqGetWorkQueueMMCSSTaskId" :ret :i32 :args ((queue :u32) (taskid :addr)) :win-ret win-hresult :win-args (win-dword win-dword*))
(defwin32-stdcall "RtwqInvokeCallback" :ret :i32 :args ((result :addr)) :win-ret win-hresult :win-args (win-irtwqasyncresult*))
(defwin32-stdcall "RtwqJoinWorkQueue" :ret :i32 :args ((queue :u32) (h-file :addr) (cookie :addr)) :win-ret win-hresult :win-args (win-dword win-handle win-handle*))
(defwin32-stdcall "RtwqLockPlatform" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "RtwqLockSharedWorkQueue" :ret :i32 :args ((usageclass :addr) (priority :i32) (taskid :addr) (queue :addr)) :win-ret win-hresult :win-args (win-wchar* win-long win-dword* win-dword*))
(defwin32-stdcall "RtwqLockWorkQueue" :ret :i32 :args ((queue :u32)) :win-ret win-hresult :win-args (win-dword))
(defwin32-stub "RtwqPutMultipleWaitingWorkItem")
(defwin32-stdcall "RtwqPutWaitingWorkItem" :ret :i32 :args ((event :addr) (priority :i32) (result :addr) (key :addr)) :win-ret win-hresult :win-args (win-handle win-long win-irtwqasyncresult* win-rtwqworkitem_key*))
(defwin32-stdcall "RtwqPutWorkItem" :ret :i32 :args ((queue :u32) (priority :i32) (result :addr)) :win-ret win-hresult :win-args (win-dword win-long win-irtwqasyncresult*))
(defwin32-stdcall "RtwqRegisterPlatformEvents" :ret :i32 :args ((events :addr)) :win-ret win-hresult :win-args (win-irtwqplatformevents*))
(defwin32-stdcall "RtwqRegisterPlatformWithMMCSS" :ret :i32 :args ((class :addr) (taskid :addr) (priority :i32)) :win-ret win-hresult :win-args (win-wchar* win-dword* win-long))
(defwin32-stdcall "RtwqRemovePeriodicCallback" :ret :i32 :args ((key :u32)) :win-ret win-hresult :win-args (win-dword))
(defwin32-stdcall "RtwqScheduleWorkItem" :ret :i32 :args ((result :addr) (timeout :i64) (key :addr)) :win-ret win-hresult :win-args (win-irtwqasyncresult* win-int64 win-rtwqworkitem_key*))
(defwin32-stdcall "RtwqSetDeadline" :ret :i32 :args ((queue-id :u32) (deadline :i64) (request :addr)) :win-ret win-hresult :win-args (win-dword win-longlong win-handle*))
(defwin32-stdcall "RtwqSetDeadline2" :ret :i32 :args ((queue-id :u32) (deadline :i64) (predeadline :i64) (request :addr)) :win-ret win-hresult :win-args (win-dword win-longlong win-longlong win-handle*))
(defwin32-stdcall "RtwqSetLongRunning" :ret :i32 :args ((queue-id :u32) (enable :i32)) :win-ret win-hresult :win-args (win-dword win-bool))
(defwin32-stdcall "RtwqShutdown" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "RtwqStartup" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "RtwqUnjoinWorkQueue" :ret :i32 :args ((queue :u32) (cookie :addr)) :win-ret win-hresult :win-args (win-dword win-handle))
(defwin32-stdcall "RtwqUnlockPlatform" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "RtwqUnlockWorkQueue" :ret :i32 :args ((queue :u32)) :win-ret win-hresult :win-args (win-dword))
(defwin32-stdcall "RtwqUnregisterPlatformEvents" :ret :i32 :args ((events :addr)) :win-ret win-hresult :win-args (win-irtwqplatformevents*))
(defwin32-stdcall "RtwqUnregisterPlatformFromMMCSS" :ret :i32 :args () :win-ret win-hresult :win-args ())
