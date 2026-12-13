;;;; ksproxy.ax.lisp - ksproxy.ax, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/ksproxy.ax/ksproxy.ax.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "ksproxy.ax" :path "C:\\Windows\\System32\\ksproxy.ax")

;;; STUBS (tools/winspec): 10. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetClassObject")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "KsGetMediaType")
(defwin32-stub "KsGetMediaTypeCount")
(defwin32-stub "KsGetMultiplePinFactoryItems")
(defwin32-stub "KsOpenDefaultDevice")
(defwin32-stub "KsResolveRequiredAttributes")
(defwin32-stub "KsSynchronousDeviceControl")
