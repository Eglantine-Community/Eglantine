;;;; wuaueng.lisp - wuaueng.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wuaueng/wuaueng.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wuaueng.dll" :path "C:\\Windows\\System32\\wuaueng.dll")

;;; STUBS (tools/winspec): 15. A stub says its name at its first call and returns 0.
(defwin32-stub "GetAUOptionsEx" :ordinal 1)
(defwin32-stub "DSRunStoreAsComServer" :ordinal 2)
(defwin32-stub "UHRunRemoteHandlerServer" :ordinal 3)
(defwin32-stub "WUCheckForUpdatesAtShutdown" :ordinal 4)
(defwin32-stub "WUAutoUpdateAtShutdown" :ordinal 5)
(defwin32-stub "GeneralizeForImaging")
(defwin32-stub "GetEngineStatusInfo")
(defwin32-stub "RegisterServiceVersion")
(defwin32-stub "ServiceHandler")
(defwin32-stub "ServiceMain")
(defwin32-stub "WUServiceMain")
(defwin32-stub "DllInstall")
(defwin32-stdcall "DllMain" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
