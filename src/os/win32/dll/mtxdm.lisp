;;;; mtxdm.lisp - mtxdm.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mtxdm/mtxdm.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mtxdm.dll" :path "C:\\Windows\\System32\\mtxdm.dll")

;;; STUBS (tools/winspec): 1. A stub says its name at its first call and returns 0.
(defwin32-cdecl "GetDispenserManager" :ret :i32 :args ((dispenser :addr)) :win-ret win-hresult :win-args (win-idispensermanager**))
