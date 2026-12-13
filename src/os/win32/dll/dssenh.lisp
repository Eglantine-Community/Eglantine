;;;; dssenh.lisp - dssenh.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dssenh/dssenh.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dssenh.dll" :path "C:\\Windows\\System32\\dssenh.dll")

;;; STUBS (tools/winspec): 27. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CPAcquireContext" :ret :u64 :args ((ptr1 :addr) (str2 :addr) (long3 :i64) (ptr4 :addr)))
(defwin32-stdcall "CPCreateHash" :ret :i32 :args ((hprov :u64) (algid :u32) (hkey :u64) (flags :u32) (ret-hash :addr)) :win-ret win-bool :win-args (win-hcryptprov win-alg_id win-hcryptkey win-dword win-hcrypthash*))
(defwin32-stub "CPDecrypt")
(defwin32-stdcall "CPDeriveKey" :ret :i32 :args ((hprov :u64) (algid :u32) (hhash :u64) (flags :u32) (ret-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-alg_id win-hcrypthash win-dword win-hcryptkey*))
(defwin32-stdcall "CPDestroyHash" :ret :i32 :args ((hprov :u64) (hhash :u64)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash))
(defwin32-stdcall "CPDestroyKey" :ret :i32 :args ((hprov :u64) (hkey :u64)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey))
(defwin32-stdcall "CPDuplicateHash" :ret :i32 :args ((hprov :u64) (hhash :u64) (reserved :addr) (flags :u32) (ret-hash :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-dword* win-dword win-hcrypthash*))
(defwin32-stdcall "CPDuplicateKey" :ret :i32 :args ((hprov :u64) (hkey :u64) (reserved :addr) (flags :u32) (ret-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-dword* win-dword win-hcryptkey*))
(defwin32-stub "CPEncrypt")
(defwin32-stdcall "CPExportKey" :ret :i32 :args ((hprov :u64) (hkey :u64) (hexpkey :u64) (blobtype :u32) (flags :u32) (data :addr) (len :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-hcryptkey win-dword win-dword win-byte* win-dword*))
(defwin32-stdcall "CPGenKey" :ret :i32 :args ((hprov :u64) (algid :u32) (flags :u32) (ret-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-alg_id win-dword win-hcryptkey*))
(defwin32-stdcall "CPGenRandom" :ret :i32 :args ((hprov :u64) (len :u32) (buffer :addr)) :win-ret win-bool :win-args (win-hcryptprov win-dword win-byte*))
(defwin32-stdcall "CPGetHashParam" :ret :i32 :args ((hprov :u64) (hhash :u64) (param :u32) (data :addr) (len :addr) (flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-dword win-byte* win-dword* win-dword))
(defwin32-stub "CPGetKeyParam")
(defwin32-stdcall "CPGetProvParam" :ret :i32 :args ((hprov :u64) (param :u32) (data :addr) (len :addr) (flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-dword win-byte* win-dword* win-dword))
(defwin32-stdcall "CPGetUserKey" :ret :i32 :args ((hprov :u64) (keyspec :u32) (ret-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-dword win-hcryptkey*))
(defwin32-stdcall "CPHashData" :ret :i32 :args ((hprov :u64) (hhash :u64) (data :addr) (len :u32) (flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-byte* win-dword win-dword))
(defwin32-stub "CPHashSessionKey")
(defwin32-stdcall "CPImportKey" :ret :i32 :args ((hprov :u64) (data :addr) (len :u32) (hpubkey :u64) (flags :u32) (ret-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-byte* win-dword win-hcryptkey win-dword win-hcryptkey*))
(defwin32-stdcall "CPReleaseContext" :ret :i32 :args ((hprov :u64) (flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-dword))
(defwin32-stdcall "CPSetHashParam" :ret :i32 :args ((hprov :u64) (hhash :u64) (param :u32) (data :addr) (flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-dword win-byte* win-dword))
(defwin32-stdcall "CPSetKeyParam" :ret :i32 :args ((hprov :u64) (hkey :u64) (param :u32) (data :addr) (flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-dword win-byte* win-dword))
(defwin32-stub "CPSetProvParam")
(defwin32-stdcall "CPSignHash" :ret :i32 :args ((hprov :u64) (hhash :u64) (keyspec :u32) (desc :addr) (flags :u32) (sig :addr) (siglen :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-dword win-wchar* win-dword win-byte* win-dword*))
(defwin32-stdcall "CPVerifySignature" :ret :i32 :args ((hprov :u64) (hhash :u64) (sig :addr) (siglen :u32) (hpubkey :u64) (desc :addr) (flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-byte* win-dword win-hcryptkey win-wchar* win-dword))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
