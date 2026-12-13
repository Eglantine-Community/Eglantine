;;;; powrprof.lisp - powrprof.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/powrprof/powrprof.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "powrprof.dll" :path "C:\\Windows\\System32\\powrprof.dll")

;;; STUBS (tools/winspec): 33. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CallNtPowerInformation" :ret :i32 :args ((information-level :i32) (lp-input-buffer :addr) (n-input-buffer-size :u32) (lp-output-buffer :addr) (n-output-buffer-size :u32)) :win-ret win-ntstatus :win-args (win-power_information_level win-pvoid win-ulong win-pvoid win-ulong))
(defwin32-stdcall "CanUserWritePwrScheme" :ret :u64 :args ())
(defwin32-stdcall "DeletePwrScheme" :ret :u8 :args ((ui-index :u32)) :win-ret win-boolean :win-args (win-uint))
(defwin32-stdcall "EnumPwrSchemes" :ret :u64 :args ((ptr1 :addr) (long2 :i64)))
(defwin32-stdcall "GetActivePwrScheme" :ret :u8 :args ((pui-id :addr)) :win-ret win-boolean :win-args (win-puint))
(defwin32-stdcall "GetCurrentPowerPolicies" :ret :u8 :args ((p-global-power-policy :addr) (p-power-policy :addr)) :win-ret win-boolean :win-args (win-pglobal_power_policy win-ppower_policy))
(defwin32-stdcall "GetPwrCapabilities" :ret :u8 :args ((lp-system-power-capabilities :addr)) :win-ret win-boolean :win-args (win-psystem_power_capabilities))
(defwin32-stdcall "GetPwrDiskSpindownRange" :ret :u8 :args ((range-max :addr) (range-min :addr)) :win-ret win-boolean :win-args (win-puint win-puint))
(defwin32-stdcall "IsAdminOverrideActive" :ret :u8 :args ((p :addr)) :win-ret win-boolean :win-args (win-padministrator_power_policy))
(defwin32-stdcall "IsPwrHibernateAllowed" :ret :u64 :args ())
(defwin32-stdcall "IsPwrShutdownAllowed" :ret :u64 :args ())
(defwin32-stdcall "IsPwrSuspendAllowed" :ret :u64 :args ())
(defwin32-stdcall "PowerDeterminePlatformRole" :ret :i32 :args () :win-ret win-power_platform_role :win-args ())
(defwin32-stdcall "PowerDeterminePlatformRoleEx" :ret :i32 :args ((version :u32)) :win-ret win-power_platform_role :win-args (win-ulong))
(defwin32-stdcall "PowerEnumerate" :ret :u32 :args ((key :addr) (scheme :addr) (subgroup :addr) (flags :i32) (index :u32) (buffer :addr) (buffer-size :addr)) :win-ret win-dword :win-args (win-hkey win-guid* win-guid* win-power_data_accessor win-ulong win-uchar* win-dword*))
(defwin32-stdcall "PowerGetActiveScheme" :ret :u32 :args ((user-root-power-key :addr) (polguid :addr)) :win-ret win-dword :win-args (win-hkey win-guid**))
(defwin32-stdcall "PowerSetActiveScheme" :ret :u32 :args ((user-root-power-key :addr) (polguid :addr)) :win-ret win-dword :win-args (win-hkey win-guid*))
(defwin32-stdcall "PowerReadDCValue" :ret :u32 :args ((root-power-key :addr) (scheme :addr) (sub-group :addr) (power-settings :addr) (type :addr) (buffer :addr) (buffer-size :addr)) :win-ret win-dword :win-args (win-hkey win-guid* win-guid* win-guid* win-pulong win-puchar win-dword*))
(defwin32-stdcall "PowerReadFriendlyName" :ret :u32 :args ((root-power-key :addr) (scheme :addr) (sub-group :addr) (power-settings :addr) (buffer :addr) (buffer-size :addr)) :win-ret win-dword :win-args (win-hkey win-guid* win-guid* win-guid* win-uchar* win-dword*))
(defwin32-stdcall "PowerRegisterForEffectivePowerModeNotifications" :ret :i32 :args ((version :u32) (callback :addr) (context :addr) (handle :addr)) :win-ret win-hresult :win-args (win-ulong win-effective_power_mode_callback* win-void* win-void**))
(defwin32-stdcall "PowerRegisterSuspendResumeNotification" :ret :u32 :args ((flags :u32) (recipient :addr) (handle :addr)) :win-ret win-dword :win-args (win-dword win-handle win-phpowernotify))
(defwin32-stdcall "PowerUnregisterSuspendResumeNotification" :ret :u32 :args ((handle :addr)) :win-ret win-dword :win-args (win-hpowernotify))
(defwin32-stdcall "PowerSettingRegisterNotification" :ret :u32 :args ((setting :addr) (flags :u32) (recipient :addr) (handle :addr)) :win-ret win-dword :win-args (win-guid* win-dword win-handle win-phpowernotify))
(defwin32-stdcall "PowerSettingUnregisterNotification" :ret :u32 :args ((handle :addr)) :win-ret win-dword :win-args (win-hpowernotify))
(defwin32-stdcall "PowerWriteACValueIndex" :ret :u32 :args ((key :addr) (scheme :addr) (subgroup :addr) (setting :addr) (index :u32)) :win-ret win-dword :win-args (win-hkey win-guid* win-guid* win-guid* win-dword))
(defwin32-stdcall "ReadGlobalPwrPolicy" :ret :u8 :args ((p-global-power-policy :addr)) :win-ret win-boolean :win-args (win-pglobal_power_policy))
(defwin32-stdcall "ReadProcessorPwrScheme" :ret :u8 :args ((ui-id :u32) (p-machine-processor-power-policy :addr)) :win-ret win-boolean :win-args (win-uint win-pmachine_processor_power_policy))
(defwin32-stdcall "ReadPwrScheme" :ret :u8 :args ((ui-id :u32) (p-power-policy :addr)) :win-ret win-boolean :win-args (win-uint win-ppower_policy))
(defwin32-stdcall "SetActivePwrScheme" :ret :u8 :args ((ui-id :u32) (lp-global-power-policy :addr) (lp-power-policy :addr)) :win-ret win-boolean :win-args (win-uint win-pglobal_power_policy win-ppower_policy))
(defwin32-stdcall "SetSuspendState" :ret :u8 :args ((hibernate :u8) (force-critical :u8) (disable-wake-event :u8)) :win-ret win-boolean :win-args (win-boolean win-boolean win-boolean))
(defwin32-stdcall "WriteGlobalPwrPolicy" :ret :u8 :args ((p-global-power-policy :addr)) :win-ret win-boolean :win-args (win-pglobal_power_policy))
(defwin32-stdcall "WriteProcessorPwrScheme" :ret :u8 :args ((id :u32) (p-machine-processor-power-policy :addr)) :win-ret win-boolean :win-args (win-uint win-pmachine_processor_power_policy))
(defwin32-stdcall "WritePwrScheme" :ret :u8 :args ((pui-id :addr) (lpsz-name :addr) (lpsz-description :addr) (p-power-policy :addr)) :win-ret win-boolean :win-args (win-puint win-lpwstr win-lpwstr win-ppower_policy))
