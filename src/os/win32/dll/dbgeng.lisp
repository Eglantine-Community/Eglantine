;;;; dbgeng.lisp - dbgeng.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dbgeng/dbgeng.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dbgeng.dll" :path "C:\\Windows\\System32\\dbgeng.dll")

;;; STUBS (tools/winspec): 6. A stub says its name at its first call and returns 0.
(defwin32-stub "#327" :ordinal 327 :noname t)
(defwin32-stdcall "DebugConnect" :ret :u64 :args ((str1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stub "DebugConnectWide")
(defwin32-stdcall "DebugCreate" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "DebugCreateEx" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)))
(defwin32-stdcall "DebugExtensionInitialize" :ret :i32 :args ((p-version :addr) (p-flags :addr)) :win-ret win-hresult :win-args (win-ulong* win-ulong*))
