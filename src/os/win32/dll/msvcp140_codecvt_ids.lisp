;;;; msvcp140_codecvt_ids.lisp - msvcp140_codecvt_ids.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msvcp140_codecvt_ids/msvcp140_codecvt_ids.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msvcp140_codecvt_ids.dll" :path "C:\\Windows\\System32\\msvcp140_codecvt_ids.dll")

;;; STUBS (tools/winspec): 4. A stub says its name at its first call and returns 0.
(defwin32-extern "?id@?$codecvt@_SDU_Mbstatet@@@std@@2V0locale@2@A")
(defwin32-extern "?id@?$codecvt@_S_QU_Mbstatet@@@std@@2V0locale@2@A")
(defwin32-extern "?id@?$codecvt@_UDU_Mbstatet@@@std@@2V0locale@2@A")
(defwin32-extern "?id@?$codecvt@_U_QU_Mbstatet@@@std@@2V0locale@2@A")
