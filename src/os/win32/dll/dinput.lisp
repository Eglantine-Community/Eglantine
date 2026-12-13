;;;; dinput.lisp - dinput.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dinput/dinput.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dinput.dll" :path "C:\\Windows\\System32\\dinput.dll")

;;; STUBS (tools/winspec): 7. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DirectInputCreateA" :ret :i32 :args ((hinst :addr) (version :u32) (out :addr) (outer :addr)) :win-ret win-hresult :win-args (win-hinstance win-dword win-idirectinputa** win-iunknown*))
(defwin32-stdcall "DirectInputCreateEx" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (ptr4 :addr) (ptr5 :addr)))
(defwin32-stdcall "DirectInputCreateW" :ret :i32 :args ((hinst :addr) (version :u32) (out :addr) (outer :addr)) :win-ret win-hresult :win-args (win-hinstance win-dword win-idirectinputw** win-iunknown*))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
