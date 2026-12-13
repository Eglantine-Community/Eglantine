;;;; wldp.lisp - wldp.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wldp/wldp.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wldp.dll" :path "C:\\Windows\\System32\\wldp.dll")

;;; STUBS (tools/winspec): 29. A stub says its name at its first call and returns 0.
(defwin32-stub "WldpIsAppApprovedByPolicy")
(defwin32-stub "WldpIsProductionConfiguration")
(defwin32-stub "WldpIsWcosProductionConfiguration")
(defwin32-stub "WldpQueryPolicySettingEnabled2")
(defwin32-stub "WldpQueryPolicySettingEnabled")
(defwin32-stub "WldpQueryPolicySettingEnabledInternal")
(defwin32-stdcall "WldpQueryWindowsLockdownMode" :ret :i32 :args ((lockdown-mode :addr)) :win-ret win-hresult :win-args (win-wldp_windows_lockdown_mode*))
(defwin32-stub "WldpQueryWindowsLockdownRestriction")
(defwin32-stub "WldpResetProductionConfiguration")
(defwin32-stub "WldpResetWcosProductionConfiguration")
(defwin32-stub "WldpSetWindowsLockdownRestriction")
(defwin32-stub "WldpTraceLoggingWDACBlockDialogShown")
(defwin32-stub "WldpAddDeveloperCertificateForDynamicCodeTrust")
(defwin32-stub "WldpCheckDeviceEncryptionNotStarted")
(defwin32-stub "WldpCheckRetailConfiguration")
(defwin32-stub "WldpCheckWcosDeviceEncryptionSecure")
(defwin32-stub "WldpDisableDeveloperMode")
(defwin32-stub "WldpEnableDeveloperMode")
(defwin32-stdcall "WldpGetLockdownPolicy" :ret :i32 :args ((info :addr) (state :addr) (flags :u32)) :win-ret win-hresult :win-args (win-wldp_host_information* win-dword* win-dword))
(defwin32-stub "WldpIsAllowedEntryPoint")
(defwin32-stub "WldpIsClassInApprovedList")
(defwin32-stub "WldpIsDebugAllowed")
(defwin32-stdcall "WldpIsDynamicCodePolicyEnabled" :ret :i32 :args ((is-enabled :addr)) :win-ret win-hresult :win-args (win-bool*))
(defwin32-stub "WldpIsProductionConfigurationInProc")
(defwin32-stub "WldpQueryDeviceSecurityInformation")
(defwin32-stub "WldpQueryDynamicCodeTrust")
(defwin32-stub "WldpQuerySecurityPolicy")
(defwin32-stub "WldpSetDynamicCodeTrust")
(defwin32-stub "WldpSetDynamicCodeTrust2")
