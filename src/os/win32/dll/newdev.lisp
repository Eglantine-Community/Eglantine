;;;; newdev.lisp - newdev.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/newdev/newdev.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "newdev.dll" :path "C:\\Windows\\System32\\newdev.dll")

;;; STUBS (tools/winspec): 18. A stub says its name at its first call and returns 0.
(defwin32-stub "DeviceInternetSettingUiW")
(defwin32-stub "DiInstallDevice")
(defwin32-stdcall "DiInstallDriverA" :ret :i32 :args ((parent :addr) (inf-path :addr) (flags :u32) (reboot :addr)) :win-ret win-bool :win-args (win-hwnd win-char* win-dword win-bool*))
(defwin32-stdcall "DiInstallDriverW" :ret :i32 :args ((parent :addr) (inf-path :addr) (flags :u32) (reboot :addr)) :win-ret win-bool :win-args (win-hwnd win-wchar* win-dword win-bool*))
(defwin32-stub "DiRollbackDriver")
(defwin32-stub "DiShowUpdateDevice")
(defwin32-stub "DiUninstallDevice")
(defwin32-stdcall "InstallNewDevice" :ret :i32 :args ((hwnd-parent :addr) (class-guid :addr) (p-reboot :addr)) :win-ret win-bool :win-args (win-hwnd win-lpguid win-pdword))
(defwin32-stdcall "InstallSelectedDriver" :ret :i32 :args ((parent :addr) (info :addr) (reserved :addr) (backup :i32) (reboot :addr)) :win-ret win-bool :win-args (win-hwnd win-hdevinfo win-wchar* win-bool win-dword*))
(defwin32-stub "InstallWindowsUpdateDriver")
(defwin32-stub "SetInternetPolicies")
(defwin32-stdcall "UpdateDriverForPlugAndPlayDevicesA" :ret :i32 :args ((parent :addr) (hardware-id :addr) (inf-path :addr) (flags :u32) (reboot :addr)) :win-ret win-bool :win-args (win-hwnd win-char* win-char* win-dword win-bool*))
(defwin32-stdcall "UpdateDriverForPlugAndPlayDevicesW" :ret :i32 :args ((parent :addr) (hardware-id :addr) (inf-path :addr) (flags :u32) (reboot :addr)) :win-ret win-bool :win-args (win-hwnd win-wchar* win-wchar* win-dword win-bool*))
(defwin32-stub "pDiDeviceInstallActionW")
(defwin32-stub "pDiDeviceInstallNotificationW")
(defwin32-stub "pDiDoDeviceInstallAsAdmin")
(defwin32-stub "pDiDoFinishInstallAsAdmin")
(defwin32-stub "pDiDoNullDriverInstall")
