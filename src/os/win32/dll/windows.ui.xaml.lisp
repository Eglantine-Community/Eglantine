;;;; windows.ui.xaml.lisp - windows.ui.xaml.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/windows.ui.xaml/windows.ui.xaml.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "windows.ui.xaml.dll" :path "C:\\Windows\\System32\\windows.ui.xaml.dll")

;;; STUBS (tools/winspec): 15. A stub says its name at its first call and returns 0.
(defwin32-stub "CreateString")
(defwin32-stub "CreateXamlUIPresenter")
(defwin32-stub "DeleteString")
(defwin32-stub "DisableDeferredInvoke")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetActivationFactory" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "DllMain" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stub "GetDependencyObjectAddress")
(defwin32-stub "GetErrorContextIndex")
(defwin32-stub "GetGlobalModuleParams")
(defwin32-stub "GetStringLen")
(defwin32-stub "GetStringRawBuffer")
(defwin32-stub "InitializeXamlDiagnosticsEx")
(defwin32-stub "OverrideXamlMetadataProvider")
(defwin32-stub "OverrideXamlResourcePropertyBag")
