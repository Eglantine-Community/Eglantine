;;;; wlanapi.lisp - wlanapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wlanapi/wlanapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wlanapi.dll" :path "C:\\Windows\\System32\\wlanapi.dll")

;;; STUBS (tools/winspec): 39. A stub says its name at its first call and returns 0.
(defwin32-stdcall "WlanAllocateMemory" :ret :addr :args ((size :u32)) :win-ret win-void* :win-args (win-dword))
(defwin32-stdcall "WlanCloseHandle" :ret :u32 :args ((handle :addr) (reserved :addr)) :win-ret win-dword :win-args (win-handle win-void*))
(defwin32-stub "WlanConnect")
(defwin32-stub "WlanDeleteProfile")
(defwin32-stub "WlanDisconnect")
(defwin32-stdcall "WlanEnumInterfaces" :ret :u32 :args ((handle :addr) (reserved :addr) (interface-list :addr)) :win-ret win-dword :win-args (win-handle win-void* win-wlan_interface_info_list**))
(defwin32-stub "WlanExtractPsdIEDataList")
(defwin32-stdcall "WlanFreeMemory" :ret :void :args ((ptr :addr)) :win-ret win-void :win-args (win-void*))
(defwin32-stdcall "WlanGetAvailableNetworkList" :ret :u32 :args ((handle :addr) (guid :addr) (flags :u32) (reserved :addr) (network-list :addr)) :win-ret win-dword :win-args (win-handle win-guid* win-dword win-void* win-wlan_available_network_list**))
(defwin32-stub "WlanGetFilterList")
(defwin32-stub "WlanGetInterfaceCapability")
(defwin32-stub "WlanGetNetworkBssList")
(defwin32-stub "WlanGetProfile")
(defwin32-stub "WlanGetProfileCustomUserData")
(defwin32-stub "WlanGetProfileList")
(defwin32-stub "WlanGetSecuritySettings")
(defwin32-stdcall "WlanHostedNetworkQueryProperty" :ret :u32 :args ((handle :addr) (opcode :i32) (data-size :addr) (data :addr) (opcode-type :addr) (reserved :addr)) :win-ret win-dword :win-args (win-handle win-wlan_hosted_network_opcode win-dword* win-void** win-wlan_opcode_value_type* win-void*))
(defwin32-stdcall "WlanHostedNetworkQuerySecondaryKey" :ret :u32 :args ((handle :addr) (key-size :addr) (key :addr) (passphrase :addr) (persistent :addr) (error :addr) (reserved :addr)) :win-ret win-dword :win-args (win-handle win-dword* win-unsigned-char* win-bool* win-bool* win-wlan_hosted_network_reason* win-void*))
(defwin32-stdcall "WlanHostedNetworkQueryStatus" :ret :u32 :args ((handle :addr) (status :addr) (reserved :addr)) :win-ret win-dword :win-args (win-handle win-wlan_hosted_network_status* win-void*))
(defwin32-stub "WlanIhvControl")
(defwin32-stdcall "WlanOpenHandle" :ret :u32 :args ((client-version :u32) (reserved :addr) (negotiated-version :addr) (handle :addr)) :win-ret win-dword :win-args (win-dword win-void* win-dword* win-handle*))
(defwin32-stub "WlanQueryAutoConfigParameter")
(defwin32-stdcall "WlanQueryInterface" :ret :u32 :args ((handle :addr) (guid :addr) (opcode :i32) (reserved :addr) (data-size :addr) (data :addr) (opcode-type :addr)) :win-ret win-dword :win-args (win-handle win-guid* win-wlan_intf_opcode win-void* win-dword* win-void** win-wlan_opcode_value_type*))
(defwin32-stub "WlanReasonCodeToString")
(defwin32-stdcall "WlanRegisterNotification" :ret :u32 :args ((handle :addr) (notify-source :u32) (ignore-dup :i32) (callback :addr) (context :addr) (reserved :addr) (notify-prev :addr)) :win-ret win-dword :win-args (win-handle win-dword win-bool win-wlan_notification_callback win-void* win-void* win-dword*))
(defwin32-stub "WlanRenameProfile")
(defwin32-stub "WlanSaveTemporaryProfile")
(defwin32-stdcall "WlanScan" :ret :u32 :args ((handle :addr) (guid :addr) (ssid :addr) (raw :addr) (reserved :addr)) :win-ret win-dword :win-args (win-handle win-guid* win-dot11_ssid* win-wlan_raw_data* win-void*))
(defwin32-stub "WlanSetAutoConfigParameter")
(defwin32-stub "WlanSetFilterList")
(defwin32-stub "WlanSetInterface")
(defwin32-stub "WlanSetProfile")
(defwin32-stub "WlanSetProfileCustomUserData")
(defwin32-stub "WlanSetProfileEapUserData")
(defwin32-stub "WlanSetProfileEapXmlUserData")
(defwin32-stub "WlanSetProfileList")
(defwin32-stub "WlanSetProfilePosition")
(defwin32-stub "WlanSetPsdIEDataList")
(defwin32-stub "WlanSetSecuritySettings")
