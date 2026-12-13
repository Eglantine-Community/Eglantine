;;;; olesvr32.lisp - olesvr32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/olesvr32/olesvr32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "olesvr32.dll" :path "C:\\Windows\\System32\\olesvr32.dll")

;;; STUBS (tools/winspec): 12. A stub says its name at its first call and returns 0.
(defwin32-stub "WEP" :ordinal 1)
(defwin32-stdcall "OleRegisterServer" :ordinal 2 :ret :u64 :args ((str1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :i64) (long5 :i64)))
(defwin32-stdcall "OleRevokeServer" :ordinal 3 :ret :u64 :args ((long1 :i64)))
(defwin32-stdcall "OleBlockServer" :ordinal 4 :ret :u64 :args ((long1 :i64)))
(defwin32-stdcall "OleUnblockServer" :ordinal 5 :ret :u64 :args ((long1 :i64) (ptr2 :addr)))
(defwin32-stdcall "OleRegisterServerDoc" :ordinal 6 :ret :u64 :args ((ptr1 :addr) (str2 :addr) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "OleRevokeServerDoc" :ordinal 7 :ret :u64 :args ((long1 :i64)))
(defwin32-stdcall "OleRenameServerDoc" :ordinal 8 :ret :u64 :args ((long1 :i64) (str2 :addr)))
(defwin32-stdcall "OleRevertServerDoc" :ordinal 9 :ret :u64 :args ((long1 :i64)))
(defwin32-stdcall "OleSavedServerDoc" :ordinal 10 :ret :u64 :args ((long1 :i64)))
(defwin32-stub "OleRevokeObject" :ordinal 11)
(defwin32-stub "OleQueryServerVersion" :ordinal 12)
