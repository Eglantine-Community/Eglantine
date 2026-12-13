;;;; printui.lisp - printui.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/printui/printui.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "printui.dll" :path "C:\\Windows\\System32\\printui.dll")

;;; STUBS (tools/winspec): 23. A stub says its name at its first call and returns 0.
(defwin32-stub "ConnectToPrinterDlg")
(defwin32-stub "ConnectToPrinterPropertyPage")
(defwin32-stub "ConstructPrinterFriendlyName")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetClassObject")
(defwin32-stub "DocumentPropertiesWrap")
(defwin32-stub "PnPInterface")
(defwin32-stub "PrintNotifyTray_Exit")
(defwin32-stub "PrintNotifyTray_Init")
(defwin32-stdcall "PrintUIEntryW" :ret :void :args ((h-wnd :addr) (h-inst :addr) (p-command :addr) (n-cmd-show :u32)) :win-ret win-void :win-args (win-hwnd win-hinstance win-lpcwstr win-dword))
(defwin32-stub "PrinterPropPageProvider")
(defwin32-stub "RegisterPrintNotify")
(defwin32-stub "ShowErrorMessageHR")
(defwin32-stub "ShowErrorMessageSC")
(defwin32-stub "UnregisterPrintNotify")
(defwin32-stub "bFolderEnumPrinters")
(defwin32-stub "bFolderGetPrinter")
(defwin32-stub "bFolderRefresh")
(defwin32-stub "bPrinterSetup")
(defwin32-stub "vDocumentDefaults")
(defwin32-stub "vPrinterPropPages")
(defwin32-stub "vQueueCreate")
(defwin32-stub "vServerPropPages")
