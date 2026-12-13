;;;; windows.networking.hostname.lisp - windows.networking.hostname.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/windows.networking.hostname/windows.networking.hostname.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "windows.networking.hostname.dll" :path "C:\\Windows\\System32\\windows.networking.hostname.dll")

;;; STUBS (tools/winspec): 12. A stub says its name at its first call and returns 0.
(defwin32-stub "CreateEndpointPairFromSockAddrs")
(defwin32-stub "CreateHostNameFromSockAddr")
(defwin32-stub "CreateHostNameFromString")
(defwin32-stub "CreateNetworkAdapterFromGuid")
(defwin32-stub "GetAllHostNames")
(defwin32-stub "GetSortedEndpointPairs")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetActivationFactory" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllMain" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
