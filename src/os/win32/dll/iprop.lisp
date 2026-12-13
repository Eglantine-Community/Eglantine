;;;; iprop.lisp - iprop.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/iprop/iprop.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "iprop.dll" :path "C:\\Windows\\System32\\iprop.dll")

;;; STUBS (tools/winspec): 8. A stub says its name at its first call and returns 0.
(defwin32-stdcall "FmtIdToPropStgName" :ret :u64 :args ((ptr1 :addr) (wstr2 :addr)) :forward "ole32.FmtIdToPropStgName")
(defwin32-stdcall "FreePropVariantArray" :ret :u64 :args ((long1 :i64) (ptr2 :addr)) :forward "ole32.FreePropVariantArray")
(defwin32-stdcall "PropStgNameToFmtId" :ret :u64 :args ((wstr1 :addr) (ptr2 :addr)) :forward "ole32.PropStgNameToFmtId")
(defwin32-stdcall "PropVariantClear" :ret :u64 :args ((ptr1 :addr)) :forward "ole32.PropVariantClear")
(defwin32-stdcall "PropVariantCopy" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)) :forward "ole32.PropVariantCopy")
(defwin32-stdcall "StgCreatePropSetStg" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)) :forward "ole32.StgCreatePropSetStg")
(defwin32-stdcall "StgCreatePropStg" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :i64) (long5 :i64) (ptr6 :addr)) :forward "ole32.StgCreatePropStg")
(defwin32-stdcall "StgOpenPropStg" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (long4 :i64) (ptr5 :addr)) :forward "ole32.StgOpenPropStg")
