;;;; mssip32.lisp - mssip32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mssip32/mssip32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mssip32.dll" :path "C:\\Windows\\System32\\mssip32.dll")

;;; STUBS (tools/winspec): 9. A stub says its name at its first call and returns 0.
(defwin32-stub "CryptSIPGetInfo")
(defwin32-stub "CryptSIPGetRegWorkingFlags")
(defwin32-stub "CryptSIPCreateIndirectData")
(defwin32-stub "CryptSIPGetSignedDataMsg")
(defwin32-stub "CryptSIPPutSignedDataMsg")
(defwin32-stub "CryptSIPRemoveSignedDataMsg")
(defwin32-stub "CryptSIPVerifyIndirectData")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
