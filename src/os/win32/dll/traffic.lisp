;;;; traffic.lisp - traffic.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/traffic/traffic.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "traffic.dll" :path "C:\\Windows\\System32\\traffic.dll")

;;; STUBS (tools/winspec): 21. A stub says its name at its first call and returns 0.
(defwin32-stub "TcAddClassMap")
(defwin32-stub "TcAddFilter")
(defwin32-stub "TcAddFlow")
(defwin32-stub "TcCloseInterface")
(defwin32-stub "TcDeleteFilter")
(defwin32-stub "TcDeleteFlow")
(defwin32-stdcall "TcDeregisterClient" :ret :u32 :args ((client-handle :addr)) :win-ret win-ulong :win-args (win-handle))
(defwin32-stub "TcEnumerateFlows")
(defwin32-stub "TcEnumerateInterfaces")
(defwin32-stub "TcGetFlowNameA")
(defwin32-stub "TcGetFlowNameW")
(defwin32-stub "TcModifyFlow")
(defwin32-stub "TcOpenInterfaceA")
(defwin32-stub "TcOpenInterfaceW")
(defwin32-stub "TcQueryFlowA")
(defwin32-stub "TcQueryFlowW")
(defwin32-stub "TcQueryInterface")
(defwin32-stdcall "TcRegisterClient" :ret :u32 :args ((version :u32) (context :addr) (list :addr) (buffer :addr)) :win-ret win-ulong :win-args (win-ulong win-handle win-ptci_client_func_list win-phandle))
(defwin32-stub "TcSetFlowA")
(defwin32-stub "TcSetFlowW")
(defwin32-stub "TcSetInterface")
