;;;; dpwsockx.lisp - dpwsockx.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dpwsockx/dpwsockx.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dpwsockx.dll" :path "C:\\Windows\\System32\\dpwsockx.dll")

;;; STUBS (tools/winspec): 3. A stub says its name at its first call and returns 0.
(defwin32-stdcall "SPInit" :ordinal 1 :ret :i32 :args ((ptr1 :addr)) :win-ret win-hresult :win-args (win-lpspinitdata))
(defwin32-stub "DPWS_GetEnumPort" :ordinal 3)
(defwin32-stub "DPWS_BuildIPMessageHeader" :ordinal 4)
