;;;; cryptdll.lisp - cryptdll.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/cryptdll/cryptdll.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "cryptdll.dll" :path "C:\\Windows\\System32\\cryptdll.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stub "CDBuildIntegrityVect")
(defwin32-stub "CDBuildVect")
(defwin32-stub "CDFindCommonCSystem")
(defwin32-stub "CDFindCommonCSystemWithKey")
(defwin32-stub "CDGenerateRandomBits")
(defwin32-stub "CDLocateCSystem")
(defwin32-stub "CDLocateCheckSum")
(defwin32-stub "CDLocateRng")
(defwin32-stub "CDRegisterCSystem")
(defwin32-stub "CDRegisterCheckSum")
(defwin32-stub "CDRegisterRng")
(defwin32-stdcall "MD5Final" :ret :u64 :args ((ptr1 :addr)) :forward "advapi32.MD5Final")
(defwin32-stdcall "MD5Init" :ret :u64 :args ((ptr1 :addr)) :forward "advapi32.MD5Init")
(defwin32-stdcall "MD5Update" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64)) :forward "advapi32.MD5Update")
