;;;; faultrep.lisp - faultrep.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/faultrep/faultrep.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "faultrep.dll" :path "C:\\Windows\\System32\\faultrep.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AddERExcludedApplicationA" :ret :i32 :args ((lp-app-file-name :addr)) :win-ret win-bool :win-args (win-lpcstr))
(defwin32-stdcall "AddERExcludedApplicationW" :ret :i32 :args ((lp-app-file-name :addr)) :win-ret win-bool :win-args (win-lpcwstr))
(defwin32-stub "CreateMinidumpA")
(defwin32-stub "CreateMinidumpW")
(defwin32-stub "ReportEREvent")
(defwin32-stub "ReportEREventDW")
(defwin32-stdcall "ReportFault" :ret :i32 :args ((pep :addr) (dw-opt :u32)) :win-ret win-efaultrepretval :win-args (win-lpexception_pointers win-dword))
(defwin32-stub "ReportFaultDWM")
(defwin32-stub "ReportFaultFromQueue")
(defwin32-stub "ReportFaultToQueue")
(defwin32-stub "ReportHang")
(defwin32-stub "ReportKernelFaultA")
(defwin32-stub "ReportKernelFaultDWW")
(defwin32-stub "ReportKernelFaultW")
