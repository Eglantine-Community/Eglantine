;;;; vdmdbg.lisp - vdmdbg.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/vdmdbg/vdmdbg.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "vdmdbg.dll" :path "C:\\Windows\\System32\\vdmdbg.dll")

;;; STUBS (tools/winspec): 19. A stub says its name at its first call and returns 0.
(defwin32-stub "VDMBreakThread")
(defwin32-stub "VDMDetectWOW")
(defwin32-stdcall "VDMEnumProcessWOW" :ret :i32 :args ((fp :addr) (lparam :i64)) :win-ret win-int :win-args (win-processenumproc win-lparam))
(defwin32-stdcall "VDMEnumTaskWOW" :ret :i32 :args ((dw-process-id :u32) (fp :addr) (lparam :i64)) :win-ret win-int :win-args (win-dword win-taskenumproc win-lparam))
(defwin32-stub "VDMEnumTaskWOWEx")
(defwin32-stub "VDMGetModuleSelector")
(defwin32-stub "VDMGetPointer")
(defwin32-stub "VDMGetSelectorModule")
(defwin32-stub "VDMGetThreadContext")
(defwin32-stub "VDMGetThreadSelectorEntry")
(defwin32-stub "VDMGlobalFirst")
(defwin32-stub "VDMGlobalNext")
(defwin32-stub "VDMKillWOW")
(defwin32-stub "VDMModuleFirst")
(defwin32-stub "VDMModuleNext")
(defwin32-stub "VDMProcessException")
(defwin32-stub "VDMSetThreadContext")
(defwin32-stub "VDMStartTaskInWOW")
(defwin32-stub "VDMTerminateTaskWOW")
