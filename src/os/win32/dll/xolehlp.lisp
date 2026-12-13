;;;; xolehlp.lisp - xolehlp.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/xolehlp/xolehlp.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "xolehlp.dll" :path "C:\\Windows\\System32\\xolehlp.dll")

;;; STUBS (tools/winspec): 6. A stub says its name at its first call and returns 0.
(defwin32-stub "GetDtcLocaleResourceHandle")
(defwin32-cdecl "DtcGetTransactionManager" :ret :u64 :args ((str1 :addr) (str2 :addr) (ptr3 :addr) (long4 :i64) (long5 :i64) (ptr6 :addr) (ptr7 :addr)))
(defwin32-stub "DtcGetTransactionManagerEx")
(defwin32-stub "DtcGetTransactionManagerC")
(defwin32-cdecl "DtcGetTransactionManagerExA" :ret :u64 :args ((str1 :addr) (str2 :addr) (ptr3 :addr) (long4 :i64) (ptr5 :addr) (ptr6 :addr)))
(defwin32-cdecl "DtcGetTransactionManagerExW" :ret :u64 :args ((wstr1 :addr) (wstr2 :addr) (ptr3 :addr) (long4 :i64) (ptr5 :addr) (ptr6 :addr)))
