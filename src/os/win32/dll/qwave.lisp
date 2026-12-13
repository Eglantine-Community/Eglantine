;;;; qwave.lisp - qwave.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/qwave/qwave.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "qwave.dll" :path "C:\\Windows\\System32\\qwave.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stub "QDLHPathDiagnostics")
(defwin32-stub "QDLHStartDiagnosingPath")
(defwin32-stdcall "QOSAddSocketToFlow" :ret :i32 :args ((handle :addr) (socket :u64) (addr :addr) (traffictype :i32) (flags :u32) (flowid :addr)) :win-ret win-bool :win-args (win-handle win-socket win-psockaddr win-qos_traffic_type win-dword win-pqos_flowid))
(defwin32-stub "QOSCancel")
(defwin32-stdcall "QOSCloseHandle" :ret :i32 :args ((handle :addr)) :win-ret win-bool :win-args (win-handle))
(defwin32-stdcall "QOSCreateHandle" :ret :i32 :args ((version :addr) (handle :addr)) :win-ret win-bool :win-args (win-pqos_version win-phandle))
(defwin32-stub "QOSEnumerateFlows")
(defwin32-stub "QOSNotifyFlow")
(defwin32-stub "QOSQueryFlow")
(defwin32-stub "QOSRemoveSocketFromFlow")
(defwin32-stub "QOSSetFlow")
(defwin32-stub "QOSStartTrackingClient")
(defwin32-stub "QOSStopTrackingClient")
(defwin32-stub "ServiceMain")
