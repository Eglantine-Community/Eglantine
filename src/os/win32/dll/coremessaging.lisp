;;;; coremessaging.lisp - coremessaging.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/coremessaging/coremessaging.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "coremessaging.dll" :path "C:\\Windows\\System32\\coremessaging.dll")

;;; STUBS (tools/winspec): 31. A stub says its name at its first call and returns 0.
(defwin32-stub "CoreUICallComputeMaximumMessageSize")
(defwin32-stub "CoreUICallCreateConversationHost")
(defwin32-stub "CoreUICallCreateEndpointHost")
(defwin32-stub "CoreUICallCreateEndpointHostWithSendPriority")
(defwin32-stub "CoreUICallGetAddressOfParameterInBuffer")
(defwin32-stub "CoreUICallReceive")
(defwin32-stub "CoreUICallSend")
(defwin32-stub "CoreUICallSendVaList")
(defwin32-stub "CoreUIConfigureTestHost")
(defwin32-stub "CoreUIConfigureUserIntegration")
(defwin32-stub "CoreUICreate")
(defwin32-stub "CoreUICreateAnonymousStream")
(defwin32-stub "CoreUICreateEx")
(defwin32-stub "CoreUIInitializeTestService")
(defwin32-stub "CoreUIOpenExisting")
(defwin32-stub "CoreUIRouteToTestRegistrar")
(defwin32-stub "CoreUIUninitializeTestService")
(defwin32-stdcall "CreateDispatcherQueueController" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr)))
(defwin32-stub "CreateDispatcherQueueForCurrentThread")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetActivationFactory" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stub "DllGetClassObject")
(defwin32-stub "GetDispatcherQueueForCurrentThread")
(defwin32-stub "MsgBlobCreateShared")
(defwin32-stub "MsgBlobCreateStack")
(defwin32-stub "MsgBufferShare")
(defwin32-stub "MsgRelease")
(defwin32-stub "MsgStringCreateShared")
(defwin32-stub "MsgStringCreateStack")
(defwin32-stub "ServiceMain")
(defwin32-stub "SvchostPushServiceGlobals")
