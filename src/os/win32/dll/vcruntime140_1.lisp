;;;; vcruntime140_1.lisp - vcruntime140_1.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/vcruntime140_1/vcruntime140_1.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "vcruntime140_1.dll" :path "C:\\Windows\\System32\\vcruntime140_1.dll")

;;; STUBS (tools/winspec): 3. A stub says its name at its first call and returns 0.
(defwin32-cdecl "__CxxFrameHandler4" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stub "__NLG_Dispatch2")
(defwin32-stub "__NLG_Return2")
