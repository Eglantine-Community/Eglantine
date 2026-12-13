;;;; oleacc.lisp - oleacc.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/oleacc/oleacc.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "oleacc.dll" :path "C:\\Windows\\System32\\oleacc.dll")

;;; STUBS (tools/winspec): 22. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AccessibleChildren" :ret :i32 :args ((container :addr) (start :i32) (count :i32) (children :addr) (children-cnt :addr)) :win-ret win-hresult :win-args (win-iaccessible* win-long win-long win-variant* win-long*))
(defwin32-stdcall "AccessibleObjectFromEvent" :ret :i32 :args ((hwnd :addr) (object-id :u32) (child-id :u32) (acc-out :addr) (child-id-out :addr)) :win-ret win-hresult :win-args (win-hwnd win-dword win-dword win-iaccessible** win-variant*))
(defwin32-stdcall "AccessibleObjectFromPoint" :ret :i32 :args ((point :u64) (acc :addr) (child-id :addr)) :win-ret win-hresult :win-args (win-point win-iaccessible** win-variant*))
(defwin32-stdcall "AccessibleObjectFromWindow" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "CreateStdAccessibleObject" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stub "CreateStdAccessibleProxyA")
(defwin32-stub "CreateStdAccessibleProxyW")
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "GetOleaccVersionInfo" :ret :void :args ((p-version :addr) (p-build :addr)) :win-ret win-void :win-args (win-dword* win-dword*))
(defwin32-stdcall "GetProcessHandleFromHwnd" :ret :addr :args ((hwnd :addr)) :win-ret win-handle :win-args (win-hwnd))
(defwin32-stdcall "GetRoleTextA" :ret :u32 :args ((role :u32) (lp-role :addr) (rolemax :u32)) :win-ret win-uint :win-args (win-dword win-lpstr win-uint))
(defwin32-stdcall "GetRoleTextW" :ret :u32 :args ((role :u32) (lp-role :addr) (rolemax :u32)) :win-ret win-uint :win-args (win-dword win-lpwstr win-uint))
(defwin32-stdcall "GetStateTextA" :ret :u32 :args ((state-bit :u32) (state-str :addr) (state-str-len :u32)) :win-ret win-uint :win-args (win-dword win-char* win-uint))
(defwin32-stdcall "GetStateTextW" :ret :u32 :args ((state-bit :u32) (state-str :addr) (state-str-len :u32)) :win-ret win-uint :win-args (win-dword win-wchar* win-uint))
(defwin32-extern "IID_IAccessible")
(defwin32-extern "IID_IAccessibleHandler")
(defwin32-extern "LIBID_Accessibility")
(defwin32-stdcall "LresultFromObject" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)))
(defwin32-stdcall "ObjectFromLresult" :ret :u64 :args ((long1 :i64) (ptr2 :addr) (long3 :i64) (ptr4 :addr)))
(defwin32-stdcall "WindowFromAccessibleObject" :ret :i32 :args ((acc :addr) (phwnd :addr)) :win-ret win-hresult :win-args (win-iaccessible* win-hwnd*))
