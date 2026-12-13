;;;; dxva2.lisp - dxva2.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dxva2/dxva2.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dxva2.dll" :path "C:\\Windows\\System32\\dxva2.dll")

;;; STUBS (tools/winspec): 38. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CapabilitiesRequestAndCapabilitiesReply" :ret :i32 :args ((monitor :addr) (buffer :addr) (length :u32)) :win-ret win-bool :win-args (win-hmonitor win-lpstr win-dword))
(defwin32-stdcall "DXVA2CreateDirect3DDeviceManager9" :ret :i32 :args ((token :addr) (manager :addr)) :win-ret win-hresult :win-args (win-uint* win-idirect3ddevicemanager9**))
(defwin32-stdcall "DXVA2CreateVideoService" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DXVAHD_CreateDevice" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr) (ptr5 :addr)))
(defwin32-stdcall "DegaussMonitor" :ret :i32 :args ((monitor :addr)) :win-ret win-bool :win-args (win-hmonitor))
(defwin32-stdcall "DestroyPhysicalMonitor" :ret :i32 :args ((monitor :addr)) :win-ret win-bool :win-args (win-hmonitor))
(defwin32-stdcall "DestroyPhysicalMonitors" :ret :i32 :args ((array-size :u32) (array :addr)) :win-ret win-bool :win-args (win-dword win-lpphysical_monitor))
(defwin32-stdcall "GetCapabilitiesStringLength" :ret :i32 :args ((monitor :addr) (length :addr)) :win-ret win-bool :win-args (win-hmonitor win-lpdword))
(defwin32-stdcall "GetMonitorBrightness" :ret :i32 :args ((monitor :addr) (minimum :addr) (current :addr) (maximum :addr)) :win-ret win-bool :win-args (win-hmonitor win-lpdword win-lpdword win-lpdword))
(defwin32-stdcall "GetMonitorCapabilities" :ret :i32 :args ((monitor :addr) (capabilities :addr) (temperatures :addr)) :win-ret win-bool :win-args (win-hmonitor win-lpdword win-lpdword))
(defwin32-stdcall "GetMonitorColorTemperature" :ret :i32 :args ((monitor :addr) (temperature :addr)) :win-ret win-bool :win-args (win-hmonitor win-lpmc_color_temperature))
(defwin32-stdcall "GetMonitorContrast" :ret :i32 :args ((monitor :addr) (minimum :addr) (current :addr) (maximum :addr)) :win-ret win-bool :win-args (win-hmonitor win-lpdword win-lpdword win-lpdword))
(defwin32-stdcall "GetMonitorDisplayAreaPosition" :ret :i32 :args ((monitor :addr) (type :i32) (minimum :addr) (current :addr) (maximum :addr)) :win-ret win-bool :win-args (win-hmonitor win-mc_position_type win-lpdword win-lpdword win-lpdword))
(defwin32-stdcall "GetMonitorDisplayAreaSize" :ret :i32 :args ((monitor :addr) (type :i32) (minimum :addr) (current :addr) (maximum :addr)) :win-ret win-bool :win-args (win-hmonitor win-mc_size_type win-lpdword win-lpdword win-lpdword))
(defwin32-stdcall "GetMonitorRedGreenOrBlueDrive" :ret :i32 :args ((monitor :addr) (type :i32) (minimum :addr) (current :addr) (maximum :addr)) :win-ret win-bool :win-args (win-hmonitor win-mc_drive_type win-lpdword win-lpdword win-lpdword))
(defwin32-stdcall "GetMonitorRedGreenOrBlueGain" :ret :i32 :args ((monitor :addr) (type :i32) (minimum :addr) (current :addr) (maximum :addr)) :win-ret win-bool :win-args (win-hmonitor win-mc_gain_type win-lpdword win-lpdword win-lpdword))
(defwin32-stdcall "GetMonitorTechnologyType" :ret :i32 :args ((monitor :addr) (type :addr)) :win-ret win-bool :win-args (win-hmonitor win-lpmc_display_technology_type))
(defwin32-stdcall "GetNumberOfPhysicalMonitorsFromHMONITOR" :ret :i32 :args ((monitor :addr) (number :addr)) :win-ret win-bool :win-args (win-hmonitor win-lpdword))
(defwin32-stdcall "GetNumberOfPhysicalMonitorsFromIDirect3DDevice9" :ret :i32 :args ((device :addr) (number :addr)) :win-ret win-hresult :win-args (win-idirect3ddevice9* win-lpdword))
(defwin32-stdcall "GetPhysicalMonitorsFromHMONITOR" :ret :i32 :args ((monitor :addr) (array-size :u32) (array :addr)) :win-ret win-bool :win-args (win-hmonitor win-dword win-lpphysical_monitor))
(defwin32-stdcall "GetPhysicalMonitorsFromIDirect3DDevice9" :ret :i32 :args ((device :addr) (array-size :u32) (array :addr)) :win-ret win-hresult :win-args (win-idirect3ddevice9* win-dword win-lpphysical_monitor))
(defwin32-stdcall "GetTimingReport" :ret :i32 :args ((monitor :addr) (timing-report :addr)) :win-ret win-bool :win-args (win-hmonitor win-lpmc_timing_report))
(defwin32-stdcall "GetVCPFeatureAndVCPFeatureReply" :ret :i32 :args ((monitor :addr) (vcp-code :u8) (pvct :addr) (current :addr) (maximum :addr)) :win-ret win-bool :win-args (win-hmonitor win-byte win-lpmc_vcp_code_type win-lpdword win-lpdword))
(defwin32-stdcall "OPMGetVideoOutputsFromHMONITOR" :ret :i32 :args ((monitor :addr) (vos :i32) (num-video-outputs :addr) (video-outputs :addr)) :win-ret win-hresult :win-args (win-hmonitor win-int win-ulong* win-void***))
(defwin32-stdcall "OPMGetVideoOutputsFromIDirect3DDevice9Object" :ret :i32 :args ((device :addr) (vos :i32) (num-video-outputs :addr) (video-outputs :addr)) :win-ret win-hresult :win-args (win-idirect3ddevice9* win-int win-ulong* win-void***))
(defwin32-stdcall "RestoreMonitorFactoryColorDefaults" :ret :i32 :args ((monitor :addr)) :win-ret win-bool :win-args (win-hmonitor))
(defwin32-stdcall "RestoreMonitorFactoryDefaults" :ret :i32 :args ((monitor :addr)) :win-ret win-bool :win-args (win-hmonitor))
(defwin32-stdcall "SaveCurrentMonitorSettings" :ret :i32 :args ((monitor :addr)) :win-ret win-bool :win-args (win-hmonitor))
(defwin32-stdcall "SaveCurrentSettings" :ret :i32 :args ((monitor :addr)) :win-ret win-bool :win-args (win-hmonitor))
(defwin32-stdcall "SetMonitorBrightness" :ret :i32 :args ((monitor :addr) (brightness :u32)) :win-ret win-bool :win-args (win-hmonitor win-dword))
(defwin32-stdcall "SetMonitorColorTemperature" :ret :i32 :args ((monitor :addr) (temperature :i32)) :win-ret win-bool :win-args (win-hmonitor win-mc_color_temperature))
(defwin32-stdcall "SetMonitorContrast" :ret :i32 :args ((monitor :addr) (contrast :u32)) :win-ret win-bool :win-args (win-hmonitor win-dword))
(defwin32-stdcall "SetMonitorDisplayAreaPosition" :ret :i32 :args ((monitor :addr) (type :i32) (position :u32)) :win-ret win-bool :win-args (win-hmonitor win-mc_position_type win-dword))
(defwin32-stdcall "SetMonitorDisplayAreaSize" :ret :i32 :args ((monitor :addr) (type :i32) (size :u32)) :win-ret win-bool :win-args (win-hmonitor win-mc_size_type win-dword))
(defwin32-stdcall "SetMonitorRedGreenOrBlueDrive" :ret :i32 :args ((monitor :addr) (type :i32) (drive :u32)) :win-ret win-bool :win-args (win-hmonitor win-mc_drive_type win-dword))
(defwin32-stdcall "SetMonitorRedGreenOrBlueGain" :ret :i32 :args ((monitor :addr) (type :i32) (gain :u32)) :win-ret win-bool :win-args (win-hmonitor win-mc_gain_type win-dword))
(defwin32-stdcall "SetVCPFeature" :ret :i32 :args ((monitor :addr) (vcp-code :u8) (value :u32)) :win-ret win-bool :win-args (win-hmonitor win-byte win-dword))
(defwin32-stub "UABGetCertificate")
