;;;; srclient.lisp - srclient.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/srclient/srclient.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "srclient.dll" :path "C:\\Windows\\System32\\srclient.dll")

;;; STUBS (tools/winspec): 13. A stub says its name at its first call and returns 0.
(defwin32-stub "SysprepCleanup" :ordinal 1)
(defwin32-stub "SysprepGeneralize" :ordinal 2)
(defwin32-stub "DisableSR")
(defwin32-stub "DisableSRInternal")
(defwin32-stub "EnableSR")
(defwin32-stub "EnableSREx")
(defwin32-stub "EnableSRInternal")
(defwin32-stub "SRNewSystemId")
(defwin32-stub "SRRemoveRestorePoint")
(defwin32-stdcall "SRSetRestorePointA" :ret :i32 :args ((restorepoint :addr) (status :addr)) :win-ret win-bool :win-args (win-restorepointinfoa* win-statemgrstatus*) :forward "sfc_os.SRSetRestorePointA")
(defwin32-stub "SRSetRestorePointInternal")
(defwin32-stdcall "SRSetRestorePointW" :ret :i32 :args ((restorepoint :addr) (status :addr)) :win-ret win-bool :win-args (win-restorepointinfow* win-statemgrstatus*) :forward "sfc_os.SRSetRestorePointW")
(defwin32-stub "SetSRStateAfterSetup")
