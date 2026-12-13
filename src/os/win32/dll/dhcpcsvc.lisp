;;;; dhcpcsvc.lisp - dhcpcsvc.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dhcpcsvc/dhcpcsvc.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dhcpcsvc.dll" :path "C:\\Windows\\System32\\dhcpcsvc.dll")

;;; STUBS (tools/winspec): 45. A stub says its name at its first call and returns 0.
(defwin32-stub "DhcpAcquireParameters")
(defwin32-stub "DhcpAcquireParametersByBroadcast")
(defwin32-stdcall "DhcpCApiCleanup" :ret :void :args () :win-ret win-void :win-args ())
(defwin32-stdcall "DhcpCApiInitialize" :ret :u32 :args ((version :addr)) :win-ret win-dword :win-args (win-lpdword))
(defwin32-stub "DhcpDeRegisterConnectionStateNotification")
(defwin32-stub "DhcpDeRegisterOptions")
(defwin32-stub "DhcpDeRegisterParamChange")
(defwin32-stub "DhcpDelPersistentRequestParams")
(defwin32-stub "DhcpEnumClasses")
(defwin32-stub "DhcpFallbackRefreshParams")
(defwin32-stub "DhcpFreeMem")
(defwin32-stub "DhcpGetDhcpServicedConnctions")
(defwin32-stub "DhcpGetNotificationStatus")
(defwin32-stub "DhcpHandlePnPEvent")
(defwin32-stub "DhcpLeaseIpAddress")
(defwin32-stub "DhcpLeaseIpAddressEx")
(defwin32-stub "DhcpNotifyConfigChange")
(defwin32-stub "DhcpNotifyConfigChangeEx")
(defwin32-stub "DhcpNotifyMediaReconnected")
(defwin32-stub "DhcpOpenGlobalEvent")
(defwin32-stub "DhcpPersistentRequestParams")
(defwin32-stub "DhcpQueryHWInfo")
(defwin32-stub "DhcpRegisterConnectionStateNotification")
(defwin32-stub "DhcpRegisterOptions")
(defwin32-stub "DhcpRegisterParamChange")
(defwin32-stub "DhcpReleaseIpAddressLease")
(defwin32-stub "DhcpReleaseIpAddressLeaseEx")
(defwin32-stub "DhcpReleaseParameters")
(defwin32-stub "DhcpRemoveDNSRegistration")
(defwin32-stub "DhcpRenewIpAddressLease")
(defwin32-stub "DhcpRenewIpAddressLeaseEx")
(defwin32-stub "DhcpRequestCachedParams")
(defwin32-stub "DhcpRequestOptions")
(defwin32-stdcall "DhcpRequestParams" :ret :u32 :args ((flags :u32) (reserved :addr) (adapter :addr) (class-id :addr) (send-params :u64) (recv-params :u64) (buf :addr) (buflen :addr) (request-id :addr)) :win-ret win-dword :win-args (win-dword win-void* win-wchar* win-dhcpcapi_classid* win-dhcpcapi_params_array win-dhcpcapi_params_array win-byte* win-dword* win-wchar*))
(defwin32-stub "DhcpSetMSFTVendorSpecificOptions")
(defwin32-stub "DhcpStaticRefreshParams")
(defwin32-stub "DhcpUndoRequestParams")
(defwin32-stub "McastApiCleanup")
(defwin32-stub "McastApiStartup")
(defwin32-stub "McastEnumerateScopes")
(defwin32-stub "McastGenUID")
(defwin32-stub "McastReleaseAddress")
(defwin32-stub "McastRenewAddress")
(defwin32-stub "McastRequestAddress")
(defwin32-stub "ServiceMain")
