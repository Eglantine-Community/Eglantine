;;;; usbd.sys.lisp - usbd.sys, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/usbd.sys/usbd.sys.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "usbd.sys" :path "C:\\Windows\\System32\\drivers\\usbd.sys")

;;; STUBS (tools/winspec): 35. A stub says its name at its first call and returns 0.
(defwin32-stdcall "USBD_CreateConfigurationRequestEx" :ret :addr :args ((configuration-descriptor :addr) (interface-list :addr)) :win-ret win-purb :win-args (win-pusb_configuration_descriptor win-pusbd_interface_list_entry))
(defwin32-stdcall "USBD_ParseConfigurationDescriptorEx" :ret :addr :args ((configuration-descriptor :addr) (start-position :addr) (interface-number :i32) (alternate-setting :i32) (interface-class :i32) (interface-sub-class :i32) (interface-protocol :i32)) :win-ret win-pusb_interface_descriptor :win-args (win-pusb_configuration_descriptor win-pvoid win-long win-long win-long win-long win-long))
(defwin32-stdcall "USBD_ParseDescriptors" :ret :addr :args ((descriptor-buffer :addr) (total-length :u32) (start-position :addr) (descriptor-type :i32)) :win-ret win-pusb_common_descriptor :win-args (win-pvoid win-ulong win-pvoid win-long))
(defwin32-stub "USBD_AllocateDeviceName")
(defwin32-stub "USBD_CalculateUsbBandwidth")
(defwin32-stub "USBD_CompleteRequest")
(defwin32-stdcall "USBD_CreateConfigurationRequest" :ret :addr :args ((configuration-descriptor :addr) (siz :addr)) :win-ret win-purb :win-args (win-pusb_configuration_descriptor win-pushort))
(defwin32-stdcall "_USBD_CreateConfigurationRequestEx@8" :ret :addr :args ((configuration-descriptor :addr) (interface-list :addr)) :win-ret win-purb :win-args (win-pusb_configuration_descriptor win-pusbd_interface_list_entry))
(defwin32-stub "USBD_CreateDevice")
(defwin32-stub "USBD_Debug_GetHeap")
(defwin32-stub "USBD_Debug_LogEntry")
(defwin32-stub "USBD_Debug_RetHeap")
(defwin32-stub "USBD_Dispatch")
(defwin32-stub "USBD_FreeDeviceMutex")
(defwin32-stub "USBD_FreeDeviceName")
(defwin32-stub "USBD_GetDeviceInformation")
(defwin32-stdcall "USBD_GetInterfaceLength" :ret :u32 :args ((interface-descriptor :addr) (buffer-end :addr)) :win-ret win-ulong :win-args (win-pusb_interface_descriptor win-puchar))
(defwin32-stub "USBD_GetPdoRegistryParameter")
(defwin32-stub "USBD_GetRegistryKeyValue")
(defwin32-stub "USBD_GetSuspendPowerState")
(defwin32-stdcall "USBD_GetUSBDIVersion" :ret :void :args ((version-information :addr)) :win-ret win-void :win-args (win-pusbd_version_information))
(defwin32-stub "USBD_InitializeDevice")
(defwin32-stub "USBD_MakePdoName")
(defwin32-stdcall "USBD_ParseConfigurationDescriptor" :ret :addr :args ((configuration-descriptor :addr) (interface-number :u8) (alternate-setting :u8)) :win-ret win-pusb_interface_descriptor :win-args (win-pusb_configuration_descriptor win-uchar win-uchar))
(defwin32-stdcall "_USBD_ParseConfigurationDescriptorEx@28" :ret :addr :args ((configuration-descriptor :addr) (start-position :addr) (interface-number :i32) (alternate-setting :i32) (interface-class :i32) (interface-sub-class :i32) (interface-protocol :i32)) :win-ret win-pusb_interface_descriptor :win-args (win-pusb_configuration_descriptor win-pvoid win-long win-long win-long win-long win-long))
(defwin32-stdcall "_USBD_ParseDescriptors@16" :ret :addr :args ((descriptor-buffer :addr) (total-length :u32) (start-position :addr) (descriptor-type :i32)) :win-ret win-pusb_common_descriptor :win-args (win-pvoid win-ulong win-pvoid win-long))
(defwin32-stub "USBD_QueryBusTime")
(defwin32-stub "USBD_RegisterHcDeviceCapabilities")
(defwin32-stub "USBD_RegisterHcFilter")
(defwin32-stub "USBD_RegisterHostController")
(defwin32-stub "USBD_RemoveDevice")
(defwin32-stub "USBD_RestoreDevice")
(defwin32-stub "USBD_SetSuspendPowerState")
(defwin32-stdcall "USBD_ValidateConfigurationDescriptor" :ret :i32 :args ((descr :addr) (length :u32) (level :u16) (offset :addr) (tag :u32)) :win-ret win-usbd_status :win-args (win-pusb_configuration_descriptor win-ulong win-ushort win-puchar* win-ulong))
(defwin32-stub "USBD_WaitDeviceMutex")
