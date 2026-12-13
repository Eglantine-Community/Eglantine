;;;; wow64.lisp - wow64.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wow64/wow64.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wow64.dll" :path "C:\\Windows\\System32\\wow64.dll")

;;; STUBS (tools/winspec): 28. A stub says its name at its first call and returns 0.
(defwin32-stub "Wow64AllocThreadHeap")
(defwin32-stub "Wow64AllocateHeap")
(defwin32-stdcall "Wow64AllocateTemp" :ret :addr :args ((long1 :usize)) :win-ret win-void* :win-args (win-size_t))
(defwin32-stdcall "Wow64ApcRoutine" :ret :void :args ((arg1 :u64) (arg2 :u64) (arg3 :u64) (context :addr)) :win-ret win-void :win-args (win-ulong_ptr win-ulong_ptr win-ulong_ptr win-context*))
(defwin32-stub "Wow64CheckIfNXEnabled")
(defwin32-stub "Wow64EmulateAtlThunk")
(defwin32-stub "Wow64FreeHeap")
(defwin32-stub "Wow64FreeThreadHeap")
(defwin32-stub "Wow64GetWow64ImageOption")
(defwin32-stub "Wow64IsControlFlowGuardEnforced")
(defwin32-stub "Wow64IsStackExtentsCheckEnforced")
(defwin32-stdcall "Wow64KiUserCallbackDispatcher" :ret :i32 :args ((id :u32) (args :addr) (len :u32) (ret-ptr :addr) (ret-len :addr)) :win-ret win-ntstatus :win-args (win-ulong win-void* win-ulong win-void** win-ulong*))
(defwin32-stdcall "Wow64LdrpInitialize" :ret :void :args ((context :addr)) :win-ret win-void :win-args (win-context*))
(defwin32-stub "Wow64LogPrint")
(defwin32-stub "Wow64NotifyUnsimulateComplete")
(defwin32-stdcall "Wow64PassExceptionToGuest" :ret :void :args ((ptrs :addr)) :win-ret win-void :win-args (win-exception_pointers*))
(defwin32-stub "Wow64PrepareForDebuggerAttach")
(defwin32-stdcall "Wow64PrepareForException" :ret :void :args ((ptr1 :addr) (ptr2 :addr)) :win-ret win-void :win-args (win-exception_record* win-context*))
(defwin32-stdcall "Wow64ProcessPendingCrossProcessItems" :ret :void :args () :win-ret win-void :win-args ())
(defwin32-stdcall "Wow64RaiseException" :ret :i32 :args ((code :i32) (rec :addr)) :win-ret win-ntstatus :win-args (win-int win-exception_record*))
(defwin32-stub "Wow64ShallowThunkAllocObjectAttributes32TO64_FNC")
(defwin32-stub "Wow64ShallowThunkAllocSecurityQualityOfService32TO64_FNC")
(defwin32-stub "Wow64ShallowThunkSIZE_T32TO64")
(defwin32-stub "Wow64ShallowThunkSIZE_T64TO32")
(defwin32-stub "Wow64SuspendLocalThread")
(defwin32-stdcall "Wow64SystemServiceEx" :ret :i32 :args ((long1 :u32) (ptr2 :addr)) :win-ret win-ntstatus :win-args (win-uint win-uint*))
(defwin32-stub "Wow64ValidateUserCallTarget")
(defwin32-stub "Wow64ValidateUserCallTargetFilter")
