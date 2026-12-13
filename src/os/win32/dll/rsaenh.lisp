;;;; rsaenh.lisp - rsaenh.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/rsaenh/rsaenh.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "rsaenh.dll" :path "C:\\Windows\\System32\\rsaenh.dll")

;;; STUBS (tools/winspec): 27. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CPAcquireContext" :ret :u64 :args ((ptr1 :addr) (str2 :addr) (long3 :i64) (ptr4 :addr)))
(defwin32-stdcall "CPCreateHash" :ret :i32 :args ((h-prov :u64) (algid :u32) (h-key :u64) (dw-flags :u32) (ph-hash :addr)) :win-ret win-bool :win-args (win-hcryptprov win-alg_id win-hcryptkey win-dword win-hcrypthash*))
(defwin32-stdcall "CPDecrypt" :ret :i32 :args ((h-prov :u64) (h-key :u64) (h-hash :u64) (final :i32) (dw-flags :u32) (pb-data :addr) (pdw-data-len :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-hcrypthash win-bool win-dword win-byte* win-dword*))
(defwin32-stdcall "CPDeriveKey" :ret :i32 :args ((h-prov :u64) (algid :u32) (h-base-data :u64) (dw-flags :u32) (ph-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-alg_id win-hcrypthash win-dword win-hcryptkey*))
(defwin32-stdcall "CPDestroyHash" :ret :i32 :args ((h-prov :u64) (h-hash :u64)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash))
(defwin32-stdcall "CPDestroyKey" :ret :i32 :args ((h-prov :u64) (h-key :u64)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey))
(defwin32-stdcall "CPDuplicateHash" :ret :i32 :args ((h-uid :u64) (h-hash :u64) (pdw-reserved :addr) (dw-flags :u32) (ph-hash :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-dword* win-dword win-hcrypthash*))
(defwin32-stdcall "CPDuplicateKey" :ret :i32 :args ((h-uid :u64) (h-key :u64) (pdw-reserved :addr) (dw-flags :u32) (ph-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-dword* win-dword win-hcryptkey*))
(defwin32-stdcall "CPEncrypt" :ret :i32 :args ((h-prov :u64) (h-key :u64) (h-hash :u64) (final :i32) (dw-flags :u32) (pb-data :addr) (pdw-data-len :addr) (dw-buf-len :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-hcrypthash win-bool win-dword win-byte* win-dword* win-dword))
(defwin32-stdcall "CPExportKey" :ret :i32 :args ((h-prov :u64) (h-key :u64) (h-pub-key :u64) (dw-blob-type :u32) (dw-flags :u32) (pb-data :addr) (pdw-data-len :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-hcryptkey win-dword win-dword win-byte* win-dword*))
(defwin32-stdcall "CPGenKey" :ret :i32 :args ((h-prov :u64) (algid :u32) (dw-flags :u32) (ph-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-alg_id win-dword win-hcryptkey*))
(defwin32-stdcall "CPGenRandom" :ret :i32 :args ((h-prov :u64) (dw-len :u32) (pb-buffer :addr)) :win-ret win-bool :win-args (win-hcryptprov win-dword win-byte*))
(defwin32-stdcall "CPGetHashParam" :ret :i32 :args ((h-prov :u64) (h-hash :u64) (dw-param :u32) (pb-data :addr) (pdw-data-len :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-dword win-byte* win-dword* win-dword))
(defwin32-stdcall "CPGetKeyParam" :ret :i32 :args ((h-prov :u64) (h-key :u64) (dw-param :u32) (pb-data :addr) (pdw-data-len :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-dword win-byte* win-dword* win-dword))
(defwin32-stdcall "CPGetProvParam" :ret :i32 :args ((h-prov :u64) (dw-param :u32) (pb-data :addr) (pdw-data-len :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-dword win-byte* win-dword* win-dword))
(defwin32-stdcall "CPGetUserKey" :ret :i32 :args ((h-prov :u64) (dw-key-spec :u32) (ph-user-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-dword win-hcryptkey*))
(defwin32-stdcall "CPHashData" :ret :i32 :args ((h-prov :u64) (h-hash :u64) (pb-data :addr) (dw-data-len :u32) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-byte* win-dword win-dword))
(defwin32-stdcall "CPHashSessionKey" :ret :i32 :args ((h-prov :u64) (h-hash :u64) (h-key :u64) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-hcryptkey win-dword))
(defwin32-stdcall "CPImportKey" :ret :i32 :args ((h-prov :u64) (pb-data :addr) (dw-data-len :u32) (h-pub-key :u64) (dw-flags :u32) (ph-key :addr)) :win-ret win-bool :win-args (win-hcryptprov win-byte* win-dword win-hcryptkey win-dword win-hcryptkey*))
(defwin32-stdcall "CPReleaseContext" :ret :i32 :args ((h-prov :u64) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-dword))
(defwin32-stdcall "CPSetHashParam" :ret :i32 :args ((h-prov :u64) (h-hash :u64) (dw-param :u32) (pb-data :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-dword win-byte* win-dword))
(defwin32-stdcall "CPSetKeyParam" :ret :i32 :args ((h-prov :u64) (h-key :u64) (dw-param :u32) (pb-data :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcryptkey win-dword win-byte* win-dword))
(defwin32-stdcall "CPSetProvParam" :ret :i32 :args ((h-prov :u64) (dw-param :u32) (pb-data :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-dword win-byte* win-dword))
(defwin32-stdcall "CPSignHash" :ret :i32 :args ((h-prov :u64) (h-hash :u64) (dw-key-spec :u32) (s-description :addr) (dw-flags :u32) (pb-signature :addr) (pdw-sig-len :addr)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-dword win-lpcwstr win-dword win-byte* win-dword*))
(defwin32-stdcall "CPVerifySignature" :ret :i32 :args ((h-prov :u64) (h-hash :u64) (pb-signature :addr) (dw-sig-len :u32) (h-pub-key :u64) (s-description :addr) (dw-flags :u32)) :win-ret win-bool :win-args (win-hcryptprov win-hcrypthash win-byte* win-dword win-hcryptkey win-lpcwstr win-dword))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
