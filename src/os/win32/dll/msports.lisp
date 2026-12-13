;;;; msports.lisp - msports.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msports/msports.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msports.dll" :path "C:\\Windows\\System32\\msports.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stub "ComDBClaimNextFreePort")
(defwin32-stub "ComDBClaimPort")
(defwin32-stub "ComDBClose")
(defwin32-stub "ComDBGetCurrentPortUsage")
(defwin32-stub "ComDBOpen")
(defwin32-stub "ComDBReleasePort")
(defwin32-stub "ComDBResizeDatabase")
(defwin32-stub "ParallelPortPropPageProvider")
(defwin32-stub "PortsClassInstaller")
(defwin32-stub "SerialDisplayAdvancedSettings")
(defwin32-stub "SerialPortPropPageProvider")
