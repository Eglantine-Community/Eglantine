;;;; rasdlg.lisp - rasdlg.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/rasdlg/rasdlg.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "rasdlg.dll" :path "C:\\Windows\\System32\\rasdlg.dll")

;;; STUBS (tools/winspec): 36. A stub says its name at its first call and returns 0.
(defwin32-stub "DwTerminalDlg")
(defwin32-stub "GetRasDialOutProtocols")
(defwin32-stub "RasAutodialDisableDlgA")
(defwin32-stub "RasAutodialDisableDlgW")
(defwin32-stub "RasAutodialQueryDlgA")
(defwin32-stub "RasAutodialQueryDlgW")
(defwin32-stub "RasDialDlgA")
(defwin32-stub "RasDialDlgW")
(defwin32-stub "RasEntryDlgA")
(defwin32-stdcall "RasEntryDlgW" :ret :i32 :args ((phonebook :addr) (entry :addr) (lp-info :addr)) :win-ret win-bool :win-args (win-lpwstr win-lpwstr win-rasentrydlgw*))
(defwin32-stub "RasMonitorDlgA")
(defwin32-stub "RasMonitorDlgW")
(defwin32-stub "RasPhonebookDlgA")
(defwin32-stub "RasPhonebookDlgW")
(defwin32-stub "RasSrvAddPropPages")
(defwin32-stub "RasSrvAddWizPages")
(defwin32-stub "RasSrvAllowConnectionsConfig")
(defwin32-stub "RasSrvCleanupService")
(defwin32-stub "RasSrvEnumConnections")
(defwin32-stub "RasSrvHangupConnection")
(defwin32-stub "RasSrvInitializeService")
(defwin32-stub "RasSrvIsConnectionConnected")
(defwin32-stub "RasSrvIsServiceRunning")
(defwin32-stub "RasSrvQueryShowIcon")
(defwin32-stub "RasUserEnableManualDial")
(defwin32-stub "RasUserGetManualDial")
(defwin32-stub "RasUserPrefsDlg")
(defwin32-stub "RasWizCreateNewEntry")
(defwin32-stub "RasWizGetNCCFlags")
(defwin32-stub "RasWizGetSuggestedEntryName")
(defwin32-stub "RasWizGetUserInputConnectionName")
(defwin32-stub "RasWizIsEntryRenamable")
(defwin32-stub "RasWizQueryMaxPageCount")
(defwin32-stub "RasWizSetEntryName")
(defwin32-stub "RouterEntryDlgA")
(defwin32-stub "RouterEntryDlgW")
