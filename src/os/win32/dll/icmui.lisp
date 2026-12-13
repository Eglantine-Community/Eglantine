;;;; icmui.lisp - icmui.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/icmui/icmui.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "icmui.dll" :path "C:\\Windows\\System32\\icmui.dll")

;;; STUBS (tools/winspec): 2. A stub says its name at its first call and returns 0.
(defwin32-stub "SetupColorMatchingA")
(defwin32-stdcall "SetupColorMatchingW" :ret :i32 :args ((cms :addr)) :win-ret win-bool :win-args (win-colormatchsetupw*))
