;;;; mssign32.lisp - mssign32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mssign32/mssign32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mssign32.dll" :path "C:\\Windows\\System32\\mssign32.dll")

;;; STUBS (tools/winspec): 30. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "FreeCryptProvFromCert")
(defwin32-stub "GetCryptProvFromCert")
(defwin32-stdcall "PvkFreeCryptProv" :ret :void :args ((h-prov :u64) (pwsz-capi-provider :addr) (dw-provider-type :u32) (pwsz-tmp-container :addr)) :win-ret win-void :win-args (win-hcryptprov win-lpcwstr win-dword win-lpwstr))
(defwin32-stdcall "PvkGetCryptProv" :ret :i32 :args ((hwnd :addr) (pwsz-caption :addr) (pwsz-capi-provider :addr) (dw-provider-type :u32) (pwsz-pvk-file :addr) (pwsz-key-container-name :addr) (pdw-key-spec :addr) (ppwsz-tmp-container :addr) (ph-crypt-prov :addr)) :win-ret win-hresult :win-args (win-hwnd win-lpcwstr win-lpcwstr win-dword win-lpcwstr win-lpcwstr win-dword* win-lpwstr* win-hcryptprov*))
(defwin32-stub "PvkPrivateKeyAcquireContext")
(defwin32-stub "PvkPrivateKeyAcquireContextA")
(defwin32-stdcall "PvkPrivateKeyAcquireContextFromMemory" :ret :i32 :args ((pwsz-prov-name :addr) (dw-prov-type :u32) (pb-data :addr) (cb-data :u32) (hwnd-owner :addr) (pwsz-key-name :addr) (pdw-key-spec :addr) (ph-crypt-prov :addr) (ppwsz-tmp-container :addr)) :win-ret win-bool :win-args (win-lpcwstr win-dword win-byte* win-dword win-hwnd win-lpcwstr win-dword* win-hcryptprov* win-lpwstr*))
(defwin32-stub "PvkPrivateKeyAcquireContextFromMemoryA")
(defwin32-stub "PvkPrivateKeyLoad")
(defwin32-stub "PvkPrivateKeyLoadA")
(defwin32-stub "PvkPrivateKeyLoadFromMemory")
(defwin32-stub "PvkPrivateKeyLoadFromMemoryA")
(defwin32-stub "PvkPrivateKeyReleaseContext")
(defwin32-stub "PvkPrivateKeyReleaseContextA")
(defwin32-stub "PvkPrivateKeySave")
(defwin32-stub "PvkPrivateKeySaveA")
(defwin32-stub "PvkPrivateKeySaveToMemory")
(defwin32-stub "PvkPrivateKeySaveToMemoryA")
(defwin32-stub "SignError")
(defwin32-stub "SignerAddTimeStampResponse")
(defwin32-stub "SignerAddTimeStampResponseEx")
(defwin32-stub "SignerCreateTimeStampRequest")
(defwin32-stdcall "SignerFreeSignerContext" :ret :i32 :args ((signer-context :addr)) :win-ret win-hresult :win-args (win-signer_context*))
(defwin32-stdcall "SignerSign" :ret :i32 :args ((subject :addr) (cert :addr) (signature :addr) (provider :addr) (timestamp :addr) (attrs :addr) (sip-data :addr)) :win-ret win-hresult :win-args (win-signer_subject_info* win-signer_cert* win-signer_signature_info* win-signer_provider_info* win-wchar* win-crypt_attributes* win-void*))
(defwin32-stdcall "SignerSignEx" :ret :i32 :args ((flags :u32) (subject-info :addr) (signer-cert :addr) (signature-info :addr) (provider-info :addr) (http-time-stamp :addr) (request :addr) (sip-data :addr) (signer-context :addr)) :win-ret win-hresult :win-args (win-dword win-signer_subject_info* win-signer_cert* win-signer_signature_info* win-signer_provider_info* win-wchar* win-crypt_attributes* win-void* win-signer_context**))
(defwin32-stub "SignerTimeStamp")
(defwin32-stub "SignerTimeStampEx")
(defwin32-stub "SpcGetCertFromKey")
