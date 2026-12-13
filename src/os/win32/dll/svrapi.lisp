;;;; svrapi.lisp - svrapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/svrapi/svrapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "svrapi.dll" :path "C:\\Windows\\System32\\svrapi.dll")

;;; STUBS (tools/winspec): 20. A stub says its name at its first call and returns 0.
(defwin32-stub "NetAccessAdd")
(defwin32-stub "NetAccessCheck")
(defwin32-stub "NetAccessDel")
(defwin32-stub "NetAccessEnum")
(defwin32-stub "NetAccessGetInfo")
(defwin32-stub "NetAccessGetUserPerms")
(defwin32-stub "NetAccessSetInfo")
(defwin32-stub "NetConnectionEnum")
(defwin32-stub "NetFileClose")
(defwin32-stub "NetFileEnum")
(defwin32-stub "NetSecurityGetInfo")
(defwin32-stub "NetServerGetInfo")
(defwin32-stub "NetSessionDel")
(defwin32-stub "NetSessionEnum")
(defwin32-stub "NetSessionGetInfo")
(defwin32-stub "NetShareAdd")
(defwin32-stub "NetShareDel")
(defwin32-stub "NetShareEnum")
(defwin32-stub "NetShareGetInfo")
(defwin32-stub "NetShareSetInfo")
