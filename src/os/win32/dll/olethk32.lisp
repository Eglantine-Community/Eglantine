;;;; olethk32.lisp - olethk32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/olethk32/olethk32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "olethk32.dll" :path "C:\\Windows\\System32\\olethk32.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stub "InvokeOn32" :ordinal 3)
(defwin32-stub "IntOpInitialize" :ordinal 4)
(defwin32-stub "CallbackProcessing_3216" :ordinal 5)
(defwin32-stub "IUnknownObj32" :ordinal 6)
(defwin32-stub "CSm16ReleaseHandler_Release32" :ordinal 8)
(defwin32-stub "ThkMgrInitialize" :ordinal 9)
(defwin32-stub "ThkMgrUninitialize" :ordinal 10)
(defwin32-stub "TransformHRESULT_1632" :ordinal 11)
(defwin32-stub "TransformHRESULT_3216" :ordinal 12)
(defwin32-stub "ConvertObjDescriptor" :ordinal 13)
(defwin32-stub "ConvertHr1632Thunk" :ordinal 14)
(defwin32-stub "ConvertHr3216Thunk" :ordinal 15)
(defwin32-stub "IntOpUninitialize" :ordinal 16)
(defwin32-stub "ThkAddAppCompatFlag" :ordinal 18)
