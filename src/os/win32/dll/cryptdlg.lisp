;;;; cryptdlg.lisp - cryptdlg.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/cryptdlg/cryptdlg.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "cryptdlg.dll" :path "C:\\Windows\\System32\\cryptdlg.dll")

;;; STUBS (tools/winspec): 21. A stub says its name at its first call and returns 0.
(defwin32-stub "CertConfigureTrustA" :ordinal 1)
(defwin32-stub "CertConfigureTrustW" :ordinal 2)
(defwin32-stdcall "CertTrustCertPolicy" :ordinal 3 :ret :i32 :args ((p-prov-data :addr) (idx-signer :u32) (f-counter-signer-chain :i32) (idx-counter-signer :u32)) :win-ret win-bool :win-args (win-crypt_provider_data* win-dword win-bool win-dword))
(defwin32-stdcall "CertTrustCleanup" :ordinal 4 :ret :i32 :args ((p-prov-data :addr)) :win-ret win-hresult :win-args (win-crypt_provider_data*))
(defwin32-stdcall "CertTrustFinalPolicy" :ordinal 5 :ret :i32 :args ((data :addr)) :win-ret win-hresult :win-args (win-crypt_provider_data*))
(defwin32-stdcall "CertTrustInit" :ordinal 6 :ret :i32 :args ((p-prov-data :addr)) :win-ret win-hresult :win-args (win-crypt_provider_data*))
(defwin32-stub "DecodeAttrSequence" :ordinal 7)
(defwin32-stub "DecodeRecipientID" :ordinal 8)
(defwin32-stub "EncodeAttrSequence" :ordinal 9)
(defwin32-stub "EncodeRecipientID" :ordinal 10)
(defwin32-stub "FormatPKIXEmailProtection" :ordinal 11)
(defwin32-stdcall "FormatVerisignExtension" :ordinal 12 :ret :i32 :args ((dw-cert-encoding-type :u32) (dw-format-type :u32) (dw-format-str-type :u32) (p-format-struct :addr) (lpsz-struct-type :addr) (pb-encoded :addr) (cb-encoded :u32) (pb-format :addr) (pcb-format :addr)) :win-ret win-bool :win-args (win-dword win-dword win-dword win-void* win-lpcstr win-byte* win-dword win-void* win-dword*))
(defwin32-stub "CertModifyCertificatesToTrust" :ordinal 13)
(defwin32-stub "CertSelectCertificateA" :ordinal 14)
(defwin32-stub "CertSelectCertificateW" :ordinal 15)
(defwin32-stdcall "CertViewPropertiesA" :ordinal 16 :ret :i32 :args ((info :addr)) :win-ret win-bool :win-args (win-cert_viewproperties_struct_a*))
(defwin32-stdcall "CertViewPropertiesW" :ordinal 17 :ret :i32 :args ((info :addr)) :win-ret win-bool :win-args (win-cert_viewproperties_struct_w*))
(defwin32-stdcall "DllRegisterServer" :ordinal 18 :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :ordinal 19 :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "GetFriendlyNameOfCertA" :ordinal 20 :ret :u32 :args ((pccert :addr) (pch-buffer :addr) (cch-buffer :u32)) :win-ret win-dword :win-args (win-pccert_context win-lpstr win-dword))
(defwin32-stdcall "GetFriendlyNameOfCertW" :ordinal 21 :ret :u32 :args ((pccert :addr) (pch-buffer :addr) (cch-buffer :u32)) :win-ret win-dword :win-args (win-pccert_context win-lpwstr win-dword))
