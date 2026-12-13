;;;; ntprint.lisp - ntprint.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/ntprint/ntprint.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "ntprint.dll" :path "C:\\Windows\\System32\\ntprint.dll")

;;; STUBS (tools/winspec): 35. A stub says its name at its first call and returns 0.
(defwin32-stub "ClassInstall32")
(defwin32-stub "PSetupAssociateICMProfiles")
(defwin32-stub "PSetupBuildDriversFromPath")
(defwin32-stub "PSetupCreateDrvSetupPage")
(defwin32-stdcall "PSetupCreateMonitorInfo" :ret :addr :args ((unknown1 :u32) (server :addr)) :win-ret win-handle :win-args (win-dword win-wchar*))
(defwin32-stub "PSetupCreatePrinterDeviceInfoList")
(defwin32-stub "PSetupDestroyDriverInfo3")
(defwin32-stdcall "PSetupDestroyMonitorInfo" :ret :void :args ((monitorinfo :addr)) :win-ret win-void :win-args (win-handle))
(defwin32-stub "PSetupDestroyPrinterDeviceInfoList")
(defwin32-stub "PSetupDestroySelectedDriverInfo")
(defwin32-stub "PSetupDriverInfoFromName")
(defwin32-stdcall "PSetupEnumMonitor" :ret :i32 :args ((monitorinfo :addr) (index :u32) (buffer :addr) (psize :addr)) :win-ret win-bool :win-args (win-handle win-dword win-lpwstr win-lpdword))
(defwin32-stub "PSetupFreeDrvField")
(defwin32-stub "PSetupGetDriverInfForPrinter")
(defwin32-stub "PSetupGetDriverInfo3")
(defwin32-stub "PSetupGetLocalDataField")
(defwin32-stub "PSetupGetPathToSearch")
(defwin32-stub "PSetupGetSelectedDriverInfo")
(defwin32-stub "PSetupInstallICMProfiles")
(defwin32-stub "PSetupInstallMonitor")
(defwin32-stub "PSetupInstallPrinterDriver")
(defwin32-stub "PSetupInstallPrinterDriverFromTheWeb")
(defwin32-stub "PSetupIsCompatibleDriver")
(defwin32-stub "PSetupIsDriverInstalled")
(defwin32-stub "PSetupIsMonitorInstalled")
(defwin32-stub "PSetupIsOemDriver")
(defwin32-stub "PSetupIsTheDriverFoundInInfInstalled")
(defwin32-stub "PSetupKillBadUserConnections")
(defwin32-stub "PSetupPreSelectDriver")
(defwin32-stub "PSetupProcessPrinterAdded")
(defwin32-stub "PSetupRefreshDriverList")
(defwin32-stub "PSetupSelectDeviceButtons")
(defwin32-stub "PSetupSelectDriver")
(defwin32-stub "PSetupSetSelectDevTitleAndInstructions")
(defwin32-stub "PSetupThisPlatform")
