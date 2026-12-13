;;;; connect.lisp - connect.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/connect/connect.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "connect.dll" :path "C:\\Windows\\System32\\connect.dll")

;;; STUBS (tools/winspec): 15. A stub says its name at its first call and returns 0.
(defwin32-stub "AddConnectionOptionListEntries")
(defwin32-stub "CreateVPNConnection")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetClassObject")
(defwin32-stub "GetInternetConnected")
(defwin32-stub "GetNetworkConnected")
(defwin32-stub "GetVPNConnected")
(defwin32-stub "HrIsInternetConnected")
(defwin32-stub "HrIsInternetConnectedGUID")
(defwin32-stdcall "IsInternetConnected" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "IsInternetConnectedGUID")
(defwin32-stub "IsUniqueConnectionName")
(defwin32-stub "RegisterPageWithPage")
(defwin32-stub "UnregisterPage")
(defwin32-stub "UnregisterPagesLink")
