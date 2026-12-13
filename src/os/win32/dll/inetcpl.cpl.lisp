;;;; inetcpl.cpl.lisp - inetcpl.cpl, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/inetcpl.cpl/inetcpl.cpl.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "inetcpl.cpl" :path "C:\\Windows\\System32\\inetcpl.cpl")

;;; STUBS (tools/winspec): 25. A stub says its name at its first call and returns 0.
(defwin32-stub "ClearMyTracksByProcessW")
(defwin32-stub "AddInternetPropertySheets")
(defwin32-stub "AddInternetPropertySheetsEx")
(defwin32-stdcall "CPlApplet" :ret :i32 :args ((h-wnd :addr) (command :u32) (l-param1 :i64) (l-param2 :i64)) :win-ret win-long :win-args (win-hwnd win-uint win-lparam win-lparam))
(defwin32-stub "DisplayPopupWindowManagementDialog")
(defwin32-stdcall "DllInstall" :private t :ret :i32 :args ((b-install :i32) (cmdline :addr)) :win-ret win-hresult :win-args (win-bool win-lpcwstr))
(defwin32-stub "GetAddSitesDisplayUrl")
(defwin32-stub "ImportExportPFX")
(defwin32-stub "LaunchAddSitesDialog")
(defwin32-stdcall "LaunchConnectionDialog" :ret :i32 :args ((h-parent :addr)) :win-ret win-bool :win-args (win-hwnd))
(defwin32-stdcall "LaunchInternetControlPanel" :ret :i32 :args ((parent :addr)) :win-ret win-bool :win-args (win-hwnd))
(defwin32-stub "LaunchPerSitePrivacyActionDialog")
(defwin32-stub "LaunchPopupWindowManagementDialog")
(defwin32-stdcall "LaunchPrivacyDialog" :ret :i32 :args ((h-parent :addr)) :win-ret win-bool :win-args (win-hwnd))
(defwin32-stub "LaunchSecurityDialog")
(defwin32-stub "LaunchSecurityDialogEx")
(defwin32-stdcall "LaunchSiteCertDialog" :ret :i32 :args ((parent :addr)) :win-ret win-bool :win-args (win-hwnd))
(defwin32-stub "OpenFontsDialog")
(defwin32-stub "OpenFontsDialogEx")
(defwin32-stub "OpenLanguageDialog")
(defwin32-stub "ResetIEtoDefaults")
(defwin32-stub "ShowDeleteBrowsingHistoryDialog")
(defwin32-stub "ShowFeedOptionsDialog")
(defwin32-stub "ShowLanguageDialog")
(defwin32-stub "SiteCert_RunFromCmdLine")
