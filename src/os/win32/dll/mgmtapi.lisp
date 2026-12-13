;;;; mgmtapi.lisp - mgmtapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mgmtapi/mgmtapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mgmtapi.dll" :path "C:\\Windows\\System32\\mgmtapi.dll")

;;; STUBS (tools/winspec): 9. A stub says its name at its first call and returns 0.
(defwin32-stub "SnmpMgrClose")
(defwin32-stub "SnmpMgrCtl")
(defwin32-stub "SnmpMgrGetTrap")
(defwin32-stub "SnmpMgrGetTrapEx")
(defwin32-stub "SnmpMgrOidToStr")
(defwin32-stdcall "SnmpMgrOpen" :ret :addr :args ((hostname :addr) (community :addr) (timeout :i32) (retries :i32)) :win-ret win-lpsnmp_mgr_session :win-args (win-char* win-char* win-int win-int))
(defwin32-stub "SnmpMgrRequest")
(defwin32-stub "SnmpMgrStrToOid")
(defwin32-stdcall "SnmpMgrTrapListen" :ret :i32 :args ((available :addr)) :win-ret win-bool :win-args (win-handle*))
