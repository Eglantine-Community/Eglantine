;;;; avrt.lisp - avrt.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/avrt/avrt.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "avrt.dll" :path "C:\\Windows\\System32\\avrt.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AvQuerySystemResponsiveness" :ret :i32 :args ((avrt-handle :addr) (value :addr)) :win-ret win-bool :win-args (win-handle win-ulong*))
(defwin32-stdcall "AvRevertMmThreadCharacteristics" :ret :i32 :args ((avrt-handle :addr)) :win-ret win-bool :win-args (win-handle))
(defwin32-stub "AvRtCreateThreadOrderingGroup")
(defwin32-stub "AvRtCreateThreadOrderingGroupExA")
(defwin32-stub "AvRtCreateThreadOrderingGroupExW")
(defwin32-stub "AvRtDeleteThreadOrderingGroup")
(defwin32-stub "AvRtJoinThreadOrderingGroup")
(defwin32-stub "AvRtLeaveThreadOrderingGroup")
(defwin32-stub "AvRtWaitOnThreadOrderingGroup")
(defwin32-stdcall "AvSetMmMaxThreadCharacteristicsA" :ret :addr :args ((task1 :addr) (task2 :addr) (index :addr)) :win-ret win-handle :win-args (win-char* win-char* win-dword*))
(defwin32-stdcall "AvSetMmMaxThreadCharacteristicsW" :ret :addr :args ((task1 :addr) (task2 :addr) (index :addr)) :win-ret win-handle :win-args (win-wchar* win-wchar* win-dword*))
(defwin32-stdcall "AvSetMmThreadCharacteristicsA" :ret :addr :args ((name :addr) (index :addr)) :win-ret win-handle :win-args (win-char* win-dword*))
(defwin32-stdcall "AvSetMmThreadCharacteristicsW" :ret :addr :args ((name :addr) (index :addr)) :win-ret win-handle :win-args (win-wchar* win-dword*))
(defwin32-stdcall "AvSetMmThreadPriority" :ret :i32 :args ((avrt-handle :addr) (prio :i32)) :win-ret win-bool :win-args (win-handle win-avrt_priority))
