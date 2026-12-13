;;;; difxapi.lisp - difxapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/difxapi/difxapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "difxapi.dll" :path "C:\\Windows\\System32\\difxapi.dll")

;;; STUBS (tools/winspec): 12. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DIFXAPISetLogCallbackA" :ret :void :args ((cb :addr) (ctx :addr)) :win-ret win-void :win-args (win-difxapilogcallback_a win-void*))
(defwin32-stdcall "DIFXAPISetLogCallbackW" :ret :void :args ((cb :addr) (ctx :addr)) :win-ret win-void :win-args (win-difxapilogcallback_w win-void*))
(defwin32-stdcall "DriverPackageGetPathA" :ret :u32 :args ((inf :addr) (dest :addr) (count :addr)) :win-ret win-dword :win-args (win-lpcstr win-char* win-dword*))
(defwin32-stdcall "DriverPackageGetPathW" :ret :u32 :args ((inf :addr) (dest :addr) (count :addr)) :win-ret win-dword :win-args (win-lpcwstr win-wchar* win-dword*))
(defwin32-stdcall "DriverPackageInstallA" :ret :u32 :args ((inf :addr) (flags :u32) (info :addr) (reboot :addr)) :win-ret win-dword :win-args (win-lpcstr win-dword win-pcinstallerinfo_a win-bool*))
(defwin32-stdcall "DriverPackageInstallW" :ret :u32 :args ((inf :addr) (flags :u32) (info :addr) (reboot :addr)) :win-ret win-dword :win-args (win-lpcwstr win-dword win-pcinstallerinfo_w win-bool*))
(defwin32-stdcall "DriverPackagePreinstallA" :ret :u32 :args ((inf :addr) (flags :u32)) :win-ret win-dword :win-args (win-lpcstr win-dword))
(defwin32-stdcall "DriverPackagePreinstallW" :ret :u32 :args ((inf :addr) (flags :u32)) :win-ret win-dword :win-args (win-lpcwstr win-dword))
(defwin32-stdcall "DriverPackageUninstallA" :ret :u32 :args ((inf :addr) (flags :u32) (info :addr) (reboot :addr)) :win-ret win-dword :win-args (win-lpcstr win-dword win-pcinstallerinfo_a win-bool*))
(defwin32-stdcall "DriverPackageUninstallW" :ret :u32 :args ((inf :addr) (flags :u32) (info :addr) (reboot :addr)) :win-ret win-dword :win-args (win-lpcwstr win-dword win-pcinstallerinfo_w win-bool*))
(defwin32-stdcall "SetDifxLogCallbackA" :ret :void :args ((cb :addr) (ctx :addr)) :win-ret win-void :win-args (win-difxlogcallback_a win-void*))
(defwin32-stdcall "SetDifxLogCallbackW" :ret :void :args ((cb :addr) (ctx :addr)) :win-ret win-void :win-args (win-difxlogcallback_w win-void*))
