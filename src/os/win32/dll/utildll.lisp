;;;; utildll.lisp - utildll.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/utildll/utildll.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "utildll.dll" :path "C:\\Windows\\System32\\utildll.dll")

;;; STUBS (tools/winspec): 36. A stub says its name at its first call and returns 0.
(defwin32-stub "AsyncDeviceEnumerate")
(defwin32-stub "CachedGetUserFromSid")
(defwin32-stub "CalculateDiffTime")
(defwin32-stub "CalculateElapsedTime")
(defwin32-stub "CompareElapsedTime")
(defwin32-stub "ConfigureModem")
(defwin32-stub "CtxGetAnyDCName")
(defwin32-stub "CurrentDateTimeString")
(defwin32-stub "DateTimeString")
(defwin32-stub "ElapsedTimeString")
(defwin32-stub "EnumerateMultiUserServers")
(defwin32-stub "FormDecoratedAsyncDeviceName")
(defwin32-stub "GetAssociatedPortName")
(defwin32-stub "GetSystemMessageA")
(defwin32-stub "GetSystemMessageW")
(defwin32-stub "GetUnknownString")
(defwin32-stub "GetUserFromSid")
(defwin32-stub "HaveAnonymousUsersChanged")
(defwin32-stub "InitializeAnonymousUserCompareList")
(defwin32-stub "InstallModem")
(defwin32-stub "IsPartOfDomain")
(defwin32-stub "NetBIOSDeviceEnumerate")
(defwin32-stub "NetworkDeviceEnumerate")
(defwin32-stub "ParseDecoratedAsyncDeviceName")
(defwin32-stub "QueryCurrentWinStation")
(defwin32-stub "RegGetNetworkDeviceName")
(defwin32-stub "RegGetNetworkServiceName")
(defwin32-stub "SetupAsyncCdConfig")
(defwin32-stub "StandardErrorMessage")
(defwin32-stub "StrAsyncConnectState")
(defwin32-stub "StrConnectState")
(defwin32-stub "StrProcessState")
(defwin32-stub "StrSdClass")
(defwin32-stub "StrSystemWaitReason")
(defwin32-stub "TestUserForAdmin")
(defwin32-stub "WinEnumerateDevices")
