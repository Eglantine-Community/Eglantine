;;;; gpkcsp.lisp - gpkcsp.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/gpkcsp/gpkcsp.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "gpkcsp.dll" :path "C:\\Windows\\System32\\gpkcsp.dll")

;;; STUBS (tools/winspec): 26. A stub says its name at its first call and returns 0.
(defwin32-stub "CPAcquireContext")
(defwin32-stub "CPCreateHash")
(defwin32-stub "CPDecrypt")
(defwin32-stub "CPDeriveKey")
(defwin32-stub "CPDestroyHash")
(defwin32-stub "CPDestroyKey")
(defwin32-stub "CPEncrypt")
(defwin32-stub "CPExportKey")
(defwin32-stub "CPGenKey")
(defwin32-stub "CPGenRandom")
(defwin32-stub "CPGetHashParam")
(defwin32-stub "CPGetKeyParam")
(defwin32-stub "CPGetProvParam")
(defwin32-stub "CPGetUserKey")
(defwin32-stub "CPHashData")
(defwin32-stub "CPHashSessionKey")
(defwin32-stub "CPImportKey")
(defwin32-stub "CPReleaseContext")
(defwin32-stub "CPSetHashParam")
(defwin32-stub "CPSetKeyParam")
(defwin32-stub "CPSetProvParam")
(defwin32-stub "CPSignHash")
(defwin32-stub "CPVerifySignature")
(defwin32-stdcall "DllMain" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
