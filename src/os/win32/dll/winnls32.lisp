;;;; winnls32.lisp - winnls32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/winnls32/winnls32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "winnls32.dll" :path "C:\\Windows\\System32\\winnls32.dll")

;;; STUBS (tools/winspec): 7. A stub says its name at its first call and returns 0.
(defwin32-stdcall "WINNLS32EnableIME" :ordinal 1 :ret :i32 :args ((h-wnd :addr) (f-enable :i32)) :win-ret win-bool :win-args (win-hwnd win-bool))
(defwin32-stdcall "WINNLS32GetEnableStatus" :ordinal 2 :ret :i32 :args ((h-wnd :addr)) :win-ret win-bool :win-args (win-hwnd))
(defwin32-stub "WINNLS32GetIMEHotKey" :ordinal 3)
(defwin32-stub "IMP32GetIME" :ordinal 21)
(defwin32-stub "IMP32QueryIME" :ordinal 22)
(defwin32-stub "IMP32SetIME" :ordinal 23)
(defwin32-stub "IME32SendIMEMessageEx" :ordinal 41)
