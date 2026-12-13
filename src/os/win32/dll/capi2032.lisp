;;;; capi2032.lisp - capi2032.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/capi2032/capi2032.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "capi2032.dll" :path "C:\\Windows\\System32\\capi2032.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CAPI_REGISTER" :ordinal 1 :ret :u32 :args ((message-buffer-size :u32) (max-logical-connection :u32) (max-bdata-blocks :u32) (max-bdata-len :u32) (p-appl-id :addr)) :win-ret win-dword :win-args (win-dword win-dword win-dword win-dword win-dword*))
(defwin32-stdcall "CAPI_RELEASE" :ordinal 2 :ret :u32 :args ((appl-id :u32)) :win-ret win-dword :win-args (win-dword))
(defwin32-stdcall "CAPI_PUT_MESSAGE" :ordinal 3 :ret :u32 :args ((appl-id :u32) (p-capimessage :addr)) :win-ret win-dword :win-args (win-dword win-pvoid))
(defwin32-stdcall "CAPI_GET_MESSAGE" :ordinal 4 :ret :u32 :args ((appl-id :u32) (pp-capimessage :addr)) :win-ret win-dword :win-args (win-dword win-pvoid*))
(defwin32-stdcall "CAPI_WAIT_FOR_SIGNAL" :ordinal 5 :ret :u32 :args ((appl-id :u32)) :win-ret win-dword :win-args (win-dword))
(defwin32-stdcall "CAPI_GET_MANUFACTURER" :ordinal 6 :ret :u32 :args ((sz-buffer :addr)) :win-ret win-dword :win-args (win-char*))
(defwin32-stdcall "CAPI_GET_VERSION" :ordinal 7 :ret :u32 :args ((p-capimajor :addr) (p-capiminor :addr) (p-manufacturer-major :addr) (p-manufacturer-minor :addr)) :win-ret win-dword :win-args (win-dword* win-dword* win-dword* win-dword*))
(defwin32-stdcall "CAPI_GET_SERIAL_NUMBER" :ordinal 8 :ret :u32 :args ((sz-buffer :addr)) :win-ret win-dword :win-args (win-char*))
(defwin32-stdcall "CAPI_GET_PROFILE" :ordinal 9 :ret :u32 :args ((sz-buffer :addr) (ctlr-nr :u32)) :win-ret win-dword :win-args (win-pvoid win-dword))
(defwin32-stdcall "CAPI_INSTALLED" :ordinal 10 :ret :u32 :args () :win-ret win-dword :win-args ())
(defwin32-stdcall "CAPI_MANUFACTURER" :ordinal 99 :ret :u32 :args ((class :u32) (function :u32) (ctlr :u32) (p-params :addr) (params-len :u32)) :win-ret win-dword :win-args (win-dword win-dword win-dword win-pvoid win-dword))
