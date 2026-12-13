;;;; cryptext.lisp - cryptext.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/cryptext/cryptext.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "cryptext.dll" :path "C:\\Windows\\System32\\cryptext.dll")

;;; STUBS (tools/winspec): 30. A stub says its name at its first call and returns 0.
(defwin32-stub "CryptExtAddCER")
(defwin32-stub "CryptExtAddCERW")
(defwin32-stub "CryptExtAddCRL")
(defwin32-stub "CryptExtAddCRLW")
(defwin32-stub "CryptExtAddCTL")
(defwin32-stub "CryptExtAddCTLW")
(defwin32-stub "CryptExtAddP7R")
(defwin32-stub "CryptExtAddP7RW")
(defwin32-stdcall "CryptExtAddPFX" :ret :i32 :args ((filename :addr)) :win-ret win-hresult :win-args (win-lpcstr))
(defwin32-stdcall "CryptExtAddPFXW" :ret :i32 :args ((filename :addr)) :win-ret win-hresult :win-args (win-lpcwstr))
(defwin32-stub "CryptExtAddSPC")
(defwin32-stub "CryptExtAddSPCW")
(defwin32-stub "CryptExtOpenCAT")
(defwin32-stub "CryptExtOpenCATW")
(defwin32-stdcall "CryptExtOpenCER" :ret :i32 :args ((hwnd :addr) (hinst :addr) (filename :addr) (showcmd :u32)) :win-ret win-hresult :win-args (win-hwnd win-hinstance win-lpcstr win-dword))
(defwin32-stdcall "CryptExtOpenCERW" :ret :i32 :args ((hwnd :addr) (hinst :addr) (filename :addr) (showcmd :u32)) :win-ret win-hresult :win-args (win-hwnd win-hinstance win-lpcwstr win-dword))
(defwin32-stub "CryptExtOpenCRL")
(defwin32-stub "CryptExtOpenCRLW")
(defwin32-stub "CryptExtOpenCTL")
(defwin32-stub "CryptExtOpenCTLW")
(defwin32-stub "CryptExtOpenP7R")
(defwin32-stub "CryptExtOpenP7RW")
(defwin32-stub "CryptExtOpenPKCS7")
(defwin32-stub "CryptExtOpenPKCS7W")
(defwin32-stub "CryptExtOpenSTR")
(defwin32-stub "CryptExtOpenSTRW")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetClassObject")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
