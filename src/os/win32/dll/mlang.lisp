;;;; mlang.lisp - mlang.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mlang/mlang.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mlang.dll" :path "C:\\Windows\\System32\\mlang.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stdcall "IsConvertINetStringAvailable" :ordinal 110 :ret :i32 :args ((dw-src-encoding :u32) (dw-dst-encoding :u32)) :win-ret win-hresult :win-args (win-dword win-dword))
(defwin32-stdcall "ConvertINetString" :ordinal 111 :ret :i32 :args ((pdw-mode :addr) (dw-src-encoding :u32) (dw-dst-encoding :u32) (p-src-str :addr) (pc-src-size :addr) (p-dst-str :addr) (pc-dst-size :addr)) :win-ret win-hresult :win-args (win-lpdword win-dword win-dword win-lpcstr win-lpint win-lpstr win-lpint))
(defwin32-stdcall "ConvertINetUnicodeToMultiByte" :ordinal 112 :ret :i32 :args ((pdw-mode :addr) (dw-encoding :u32) (p-src-str :addr) (pc-src-size :addr) (p-dst-str :addr) (pc-dst-size :addr)) :win-ret win-hresult :win-args (win-lpdword win-dword win-lpcwstr win-lpint win-lpstr win-lpint))
(defwin32-stdcall "ConvertINetMultiByteToUnicode" :ordinal 113 :ret :i32 :args ((pdw-mode :addr) (dw-encoding :u32) (p-src-str :addr) (pc-src-size :addr) (p-dst-str :addr) (pc-dst-size :addr)) :win-ret win-hresult :win-args (win-lpdword win-dword win-lpcstr win-lpint win-lpwstr win-lpint))
(defwin32-stub "ConvertINetReset" :ordinal 114)
(defwin32-stdcall "LcidToRfc1766A" :ordinal 120 :ret :i32 :args ((lcid :u32) (psz-rfc1766 :addr) (n-char :i32)) :win-ret win-hresult :win-args (win-lcid win-lpstr win-int))
(defwin32-stdcall "LcidToRfc1766W" :ordinal 121 :ret :i32 :args ((lcid :u32) (psz-rfc1766 :addr) (n-char :i32)) :win-ret win-hresult :win-args (win-lcid win-lpwstr win-int))
(defwin32-stdcall "Rfc1766ToLcidA" :ordinal 122 :ret :i32 :args ((lcid :addr) (rfc1766-a :addr)) :win-ret win-hresult :win-args (win-lcid* win-lpcstr))
(defwin32-stdcall "Rfc1766ToLcidW" :ordinal 123 :ret :i32 :args ((p-locale :addr) (psz-rfc1766 :addr)) :win-ret win-hresult :win-args (win-lcid* win-lpcwstr))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "GetGlobalFontLinkObject" :ret :i32 :args ((obj :addr)) :win-ret win-hresult :win-args (win-imlangfontlink**))
