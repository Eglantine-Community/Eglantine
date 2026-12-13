;;;; rsabase.lisp - rsabase.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/rsabase/rsabase.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "rsabase.dll" :path "C:\\Windows\\System32\\rsabase.dll")

;;; STUBS (tools/winspec): 27. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CPAcquireContext" :ret :u64 :args ((ptr1 :addr) (str2 :addr) (long3 :i64) (ptr4 :addr)) :forward "rsaenh.CPAcquireContext")
(defwin32-stdcall "CPCreateHash" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64) (ptr5 :addr)) :forward "rsaenh.CPCreateHash")
(defwin32-stdcall "CPDecrypt" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64) (long5 :i64) (ptr6 :addr) (ptr7 :addr)) :forward "rsaenh.CPDecrypt")
(defwin32-stdcall "CPDeriveKey" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64) (ptr5 :addr)) :forward "rsaenh.CPDeriveKey")
(defwin32-stdcall "CPDestroyHash" :ret :u64 :args ((long1 :i64) (long2 :i64)) :forward "rsaenh.CPDestroyHash")
(defwin32-stdcall "CPDestroyKey" :ret :u64 :args ((long1 :i64) (long2 :i64)) :forward "rsaenh.CPDestroyKey")
(defwin32-stdcall "CPDuplicateHash" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64) (ptr5 :addr)) :forward "rsaenh.CPDuplicateHash")
(defwin32-stdcall "CPDuplicateKey" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64) (ptr5 :addr)) :forward "rsaenh.CPDuplicateKey")
(defwin32-stdcall "CPEncrypt" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64) (long5 :i64) (ptr6 :addr) (ptr7 :addr) (long8 :i64)) :forward "rsaenh.CPEncrypt")
(defwin32-stdcall "CPExportKey" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64) (long5 :i64) (ptr6 :addr) (ptr7 :addr)) :forward "rsaenh.CPExportKey")
(defwin32-stdcall "CPGenKey" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr)) :forward "rsaenh.CPGenKey")
(defwin32-stdcall "CPGenRandom" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr)) :forward "rsaenh.CPGenRandom")
(defwin32-stdcall "CPGetHashParam" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (ptr5 :addr) (long6 :i64)) :forward "rsaenh.CPGetHashParam")
(defwin32-stdcall "CPGetKeyParam" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (ptr5 :addr) (long6 :i64)) :forward "rsaenh.CPGetKeyParam")
(defwin32-stdcall "CPGetProvParam" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (ptr4 :addr) (long5 :i64)) :forward "rsaenh.CPGetProvParam")
(defwin32-stdcall "CPGetUserKey" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr)) :forward "rsaenh.CPGetUserKey")
(defwin32-stdcall "CPHashData" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64) (long5 :i64)) :forward "rsaenh.CPHashData")
(defwin32-stdcall "CPHashSessionKey" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64)) :forward "rsaenh.CPHashSessionKey")
(defwin32-stdcall "CPImportKey" :ret :u64 :args ((long1 :i64) (ptr2 :addr) (long3 :i64) (long4 :i64) (long5 :i64) (ptr6 :addr)) :forward "rsaenh.CPImportKey")
(defwin32-stdcall "CPReleaseContext" :ret :u64 :args ((long1 :i64) (long2 :i64)) :forward "rsaenh.CPReleaseContext")
(defwin32-stdcall "CPSetHashParam" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (long5 :i64)) :forward "rsaenh.CPSetHashParam")
(defwin32-stdcall "CPSetKeyParam" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (long5 :i64)) :forward "rsaenh.CPSetKeyParam")
(defwin32-stdcall "CPSetProvParam" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64)) :forward "rsaenh.CPSetProvParam")
(defwin32-stdcall "CPSignHash" :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (wstr4 :addr) (long5 :i64) (ptr6 :addr) (ptr7 :addr)) :forward "rsaenh.CPSignHash")
(defwin32-stdcall "CPVerifySignature" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64) (long5 :i64) (wstr6 :addr) (long7 :i64)) :forward "rsaenh.CPVerifySignature")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args () :forward "rsaenh.DllRegisterServer")
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args () :forward "rsaenh.DllUnregisterServer")
