;;;; pwrshplugin.lisp - pwrshplugin.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/pwrshplugin/pwrshplugin.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "pwrshplugin.dll" :path "C:\\Windows\\System32\\pwrshplugin.dll")

;;; STUBS (tools/winspec): 12. A stub says its name at its first call and returns 0.
(defwin32-stub "GetCLRVersionForPSVersion")
(defwin32-stub "PerformWSManPluginReportCompletion")
(defwin32-stub "WSManPluginCommand")
(defwin32-stub "WSManPluginConnect")
(defwin32-stub "WSManPluginReceive")
(defwin32-stub "WSManPluginReleaseCommandContext")
(defwin32-stub "WSManPluginReleaseShellContext")
(defwin32-stub "WSManPluginSend")
(defwin32-stub "WSManPluginShell")
(defwin32-stub "WSManPluginShutdown")
(defwin32-stub "WSManPluginSignal")
(defwin32-stub "WSManPluginStartup")
