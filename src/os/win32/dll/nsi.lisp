;;;; nsi.lisp - nsi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/nsi/nsi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "nsi.dll" :path "C:\\Windows\\System32\\nsi.dll")

;;; STUBS (tools/winspec): 26. A stub says its name at its first call and returns 0.
(defwin32-stub "NsiAllocateAndGetPersistentDataWithMaskTable")
(defwin32-stdcall "NsiAllocateAndGetTable" :ret :u32 :args ((unk :u32) (module :addr) (table :u32) (key-data :addr) (key-size :u32) (rw-data :addr) (rw-size :u32) (dynamic-data :addr) (dynamic-size :u32) (static-data :addr) (static-size :u32) (count :addr) (unk2 :u32)) :win-ret win-dword :win-args (win-dword win-npi_moduleid* win-dword win-void** win-dword win-void** win-dword win-void** win-dword win-void** win-dword win-dword* win-dword))
(defwin32-stdcall "NsiCancelChangeNotification" :ret :u32 :args ((ovr :addr)) :win-ret win-dword :win-args (win-overlapped*))
(defwin32-stub "NsiDeregisterChangeNotification")
(defwin32-stub "NsiDeregisterChangeNotificationEx")
(defwin32-stdcall "NsiEnumerateObjectsAllParameters" :ret :u32 :args ((unk :u32) (unk2 :u32) (module :addr) (table :u32) (key-data :addr) (key-size :u32) (rw-data :addr) (rw-size :u32) (dynamic-data :addr) (dynamic-size :u32) (static-data :addr) (static-size :u32) (count :addr)) :win-ret win-dword :win-args (win-dword win-dword win-npi_moduleid* win-dword win-void* win-dword win-void* win-dword win-void* win-dword win-void* win-dword win-dword*))
(defwin32-stdcall "NsiEnumerateObjectsAllParametersEx" :ret :u32 :args ((params :addr)) :win-ret win-dword :win-args (win-struct-nsi_enumerate_all_ex*))
(defwin32-stub "NsiEnumerateObjectsAllPersistentParametersWithMask")
(defwin32-stub "NsiFreePersistentDataWithMaskTable")
(defwin32-stdcall "NsiFreeTable" :ret :void :args ((key-data :addr) (rw-data :addr) (dynamic-data :addr) (static-data :addr)) :win-ret win-void :win-args (win-void* win-void* win-void* win-void*))
(defwin32-stdcall "NsiGetAllParameters" :ret :u32 :args ((unk :u32) (module :addr) (table :u32) (key :addr) (key-size :u32) (rw-data :addr) (rw-size :u32) (dynamic-data :addr) (dynamic-size :u32) (static-data :addr) (static-size :u32)) :win-ret win-dword :win-args (win-dword win-npi_moduleid* win-dword win-void* win-dword win-void* win-dword win-void* win-dword win-void* win-dword))
(defwin32-stdcall "NsiGetAllParametersEx" :ret :u32 :args ((params :addr)) :win-ret win-dword :win-args (win-struct-nsi_get_all_parameters_ex*))
(defwin32-stub "NsiGetAllPersistentParametersWithMask")
(defwin32-stub "NsiObjectSecurity")
(defwin32-stdcall "NsiGetParameter" :ret :u32 :args ((unk :u32) (module :addr) (table :u32) (key :addr) (key-size :u32) (param-type :u32) (data :addr) (data-size :u32) (data-offset :u32)) :win-ret win-dword :win-args (win-dword win-npi_moduleid* win-dword win-void* win-dword win-dword win-void* win-dword win-dword))
(defwin32-stdcall "NsiGetParameterEx" :ret :u32 :args ((params :addr)) :win-ret win-dword :win-args (win-struct-nsi_get_parameter_ex*))
(defwin32-stub "NsiRegisterChangeNotification")
(defwin32-stub "NsiRegisterChangeNotificationEx")
(defwin32-stdcall "NsiRequestChangeNotification" :ret :u32 :args ((unk :u32) (module :addr) (table :u32) (ovr :addr) (handle :addr)) :win-ret win-dword :win-args (win-dword win-npi_moduleid* win-dword win-overlapped* win-handle*))
(defwin32-stdcall "NsiRequestChangeNotificationEx" :ret :u32 :args ((params :addr)) :win-ret win-dword :win-args (win-struct-nsi_request_change_notification_ex*))
(defwin32-stub "NsiSetAllParameters")
(defwin32-stub "NsiSetAllParametersEx")
(defwin32-stub "NsiSetAllPersistentParametersWithMask")
(defwin32-stub "NsiSetObjectSecurity")
(defwin32-stub "NsiSetParameter")
(defwin32-stub "NsiSetParameterEx")
