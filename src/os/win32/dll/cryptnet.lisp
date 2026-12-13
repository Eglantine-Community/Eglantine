;;;; cryptnet.lisp - cryptnet.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/cryptnet/cryptnet.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "cryptnet.dll" :path "C:\\Windows\\System32\\cryptnet.dll")

;;; STUBS (tools/winspec): 18. A stub says its name at its first call and returns 0.
(defwin32-stub "CertDllVerifyCTLUsage")
(defwin32-stdcall "CertDllVerifyRevocation" :ret :i32 :args ((dw-encoding-type :u32) (dw-rev-type :u32) (c-context :u32) (rgpv-context :addr) (dw-flags :u32) (p-rev-para :addr) (p-rev-status :addr)) :win-ret win-bool :win-args (win-dword win-dword win-dword win-pvoid* win-dword win-pcert_revocation_para win-pcert_revocation_status))
(defwin32-stub "CryptnetWlxLogoffEvent")
(defwin32-stub "LdapProvOpenStore")
(defwin32-stub "CryptCancelAsyncRetrieval")
(defwin32-stub "CryptFlushTimeValidObject")
(defwin32-stdcall "CryptGetObjectUrl" :ret :i32 :args ((psz-url-oid :addr) (pv-para :addr) (dw-flags :u32) (p-url-array :addr) (pcb-url-array :addr) (p-url-info :addr) (pcb-url-info :addr) (pv-reserved :addr)) :win-ret win-bool :win-args (win-lpcstr win-lpvoid win-dword win-pcrypt_url_array win-dword* win-pcrypt_url_info win-dword* win-lpvoid))
(defwin32-stub "CryptGetTimeValidObject")
(defwin32-stub "CryptInstallCancelRetrieval")
(defwin32-stdcall "CryptRetrieveObjectByUrlA" :ret :i32 :args ((psz-url :addr) (psz-object-oid :addr) (dw-retrieval-flags :u32) (dw-timeout :u32) (ppv-object :addr) (h-async-retrieve :addr) (p-credentials :addr) (pv-verify :addr) (p-aux-info :addr)) :win-ret win-bool :win-args (win-lpcstr win-lpcstr win-dword win-dword win-lpvoid* win-hcryptasync win-pcrypt_credentials win-lpvoid win-pcrypt_retrieve_aux_info))
(defwin32-stdcall "CryptRetrieveObjectByUrlW" :ret :i32 :args ((psz-url :addr) (psz-object-oid :addr) (dw-retrieval-flags :u32) (dw-timeout :u32) (ppv-object :addr) (h-async-retrieve :addr) (p-credentials :addr) (pv-verify :addr) (p-aux-info :addr)) :win-ret win-bool :win-args (win-lpcwstr win-lpcstr win-dword win-dword win-lpvoid* win-hcryptasync win-pcrypt_credentials win-lpvoid win-pcrypt_retrieve_aux_info))
(defwin32-stub "CryptUninstallCancelRetrieval")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "I_CryptNetEnumUrlCacheEntry")
(defwin32-stub "I_CryptNetGetHostNameFromUrl")
(defwin32-stub "I_CryptNetGetUserDsStoreUrl")
(defwin32-stub "I_CryptNetIsConnected")
