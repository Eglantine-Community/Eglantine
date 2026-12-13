;;;; schannel.lisp - schannel.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/schannel/schannel.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "schannel.dll" :path "C:\\Windows\\System32\\schannel.dll")

;;; STUBS (tools/winspec): 37. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AcceptSecurityContext" :ret :i32 :args ((ph-credential :addr) (ph-context :addr) (p-input :addr) (f-context-req :u32) (target-data-rep :u32) (ph-new-context :addr) (p-output :addr) (pf-context-attr :addr) (pts-expiry :addr)) :win-ret win-security_status :win-args (win-pcredhandle win-pctxthandle win-psecbufferdesc win-ulong win-ulong win-pctxthandle win-psecbufferdesc win-ulong* win-ptimestamp) :forward "secur32.AcceptSecurityContext")
(defwin32-stdcall "AcquireCredentialsHandleA" :ret :i32 :args ((psz-principal :addr) (psz-package :addr) (f-credentials-use :u32) (pv-logon-id :addr) (p-auth-data :addr) (p-get-key-fn :addr) (pv-get-key-argument :addr) (ph-credential :addr) (pts-expiry :addr)) :win-ret win-security_status :win-args (win-sec_char* win-sec_char* win-ulong win-pluid win-pvoid win-sec_get_key_fn win-pvoid win-pcredhandle win-ptimestamp) :forward "secur32.AcquireCredentialsHandleA")
(defwin32-stdcall "AcquireCredentialsHandleW" :ret :i32 :args ((psz-principal :addr) (psz-package :addr) (f-credentials-use :u32) (pv-logon-id :addr) (p-auth-data :addr) (p-get-key-fn :addr) (pv-get-key-argument :addr) (ph-credential :addr) (pts-expiry :addr)) :win-ret win-security_status :win-args (win-sec_wchar* win-sec_wchar* win-ulong win-pluid win-pvoid win-sec_get_key_fn win-pvoid win-pcredhandle win-ptimestamp) :forward "secur32.AcquireCredentialsHandleW")
(defwin32-stdcall "ApplyControlToken" :ret :i32 :args ((ph-context :addr) (p-input :addr)) :win-ret win-security_status :win-args (win-pctxthandle win-psecbufferdesc) :forward "secur32.ApplyControlToken")
(defwin32-stub "CloseSslPerformanceData")
(defwin32-stub "CollectSslPerformanceData")
(defwin32-stdcall "CompleteAuthToken" :ret :i32 :args ((ph-context :addr) (p-token :addr)) :win-ret win-security_status :win-args (win-pctxthandle win-psecbufferdesc) :forward "secur32.CompleteAuthToken")
(defwin32-stdcall "DeleteSecurityContext" :ret :i32 :args ((ph-context :addr)) :win-ret win-security_status :win-args (win-pctxthandle) :forward "secur32.DeleteSecurityContext")
(defwin32-stdcall "EnumerateSecurityPackagesA" :ret :i32 :args ((pc-packages :addr) (pp-package-info :addr)) :win-ret win-security_status :win-args (win-pulong win-psecpkginfoa*) :forward "secur32.EnumerateSecurityPackagesA")
(defwin32-stdcall "EnumerateSecurityPackagesW" :ret :i32 :args ((pc-packages :addr) (pp-package-info :addr)) :win-ret win-security_status :win-args (win-pulong win-psecpkginfow*) :forward "secur32.EnumerateSecurityPackagesW")
(defwin32-stdcall "FreeContextBuffer" :ret :i32 :args ((pv :addr)) :win-ret win-security_status :win-args (win-void*) :forward "secur32.FreeContextBuffer")
(defwin32-stdcall "FreeCredentialsHandle" :ret :i32 :args ((ph-credential :addr)) :win-ret win-security_status :win-args (win-pcredhandle) :forward "secur32.FreeCredentialsHandle")
(defwin32-stdcall "ImpersonateSecurityContext" :ret :i32 :args ((ph-context :addr)) :win-ret win-security_status :win-args (win-pctxthandle) :forward "secur32.ImpersonateSecurityContext")
(defwin32-stdcall "InitSecurityInterfaceA" :ret :addr :args () :win-ret win-psecurityfunctiontablea :win-args () :forward "secur32.InitSecurityInterfaceA")
(defwin32-stdcall "InitSecurityInterfaceW" :ret :addr :args () :win-ret win-psecurityfunctiontablew :win-args () :forward "secur32.InitSecurityInterfaceW")
(defwin32-stdcall "InitializeSecurityContextA" :ret :i32 :args ((ph-credential :addr) (ph-context :addr) (psz-target-name :addr) (f-context-req :u32) (reserved1 :u32) (target-data-rep :u32) (p-input :addr) (reserved2 :u32) (ph-new-context :addr) (p-output :addr) (pf-context-attr :addr) (pts-expiry :addr)) :win-ret win-security_status :win-args (win-pcredhandle win-pctxthandle win-sec_char* win-ulong win-ulong win-ulong win-psecbufferdesc win-ulong win-pctxthandle win-psecbufferdesc win-ulong* win-ptimestamp) :forward "secur32.InitializeSecurityContextA")
(defwin32-stdcall "InitializeSecurityContextW" :ret :i32 :args ((ph-credential :addr) (ph-context :addr) (psz-target-name :addr) (f-context-req :u32) (reserved1 :u32) (target-data-rep :u32) (p-input :addr) (reserved2 :u32) (ph-new-context :addr) (p-output :addr) (pf-context-attr :addr) (pts-expiry :addr)) :win-ret win-security_status :win-args (win-pcredhandle win-pctxthandle win-sec_wchar* win-ulong win-ulong win-ulong win-psecbufferdesc win-ulong win-pctxthandle win-psecbufferdesc win-ulong* win-ptimestamp) :forward "secur32.InitializeSecurityContextW")
(defwin32-stdcall "MakeSignature" :ret :i32 :args ((ph-context :addr) (f-qop :u32) (p-message :addr) (message-seq-no :u32)) :win-ret win-security_status :win-args (win-pctxthandle win-ulong win-psecbufferdesc win-ulong) :forward "secur32.MakeSignature")
(defwin32-stub "OpenSslPerformanceData")
(defwin32-stdcall "QueryContextAttributesA" :ret :i32 :args ((ph-context :addr) (ul-attribute :u32) (p-buffer :addr)) :win-ret win-security_status :win-args (win-pctxthandle win-ulong win-void*) :forward "secur32.QueryContextAttributesA")
(defwin32-stdcall "QueryContextAttributesW" :ret :i32 :args ((ph-context :addr) (ul-attribute :u32) (p-buffer :addr)) :win-ret win-security_status :win-args (win-pctxthandle win-ulong win-void*) :forward "secur32.QueryContextAttributesW")
(defwin32-stdcall "QuerySecurityPackageInfoA" :ret :i32 :args ((psz-package-name :addr) (pp-package-info :addr)) :win-ret win-security_status :win-args (win-sec_char* win-psecpkginfoa*) :forward "secur32.QuerySecurityPackageInfoA")
(defwin32-stdcall "QuerySecurityPackageInfoW" :ret :i32 :args ((psz-package-name :addr) (pp-package-info :addr)) :win-ret win-security_status :win-args (win-sec_wchar* win-psecpkginfow*) :forward "secur32.QuerySecurityPackageInfoW")
(defwin32-stdcall "RevertSecurityContext" :ret :i32 :args ((ph-context :addr)) :win-ret win-security_status :win-args (win-pctxthandle) :forward "secur32.RevertSecurityContext")
(defwin32-stdcall "SealMessage" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (long4 :i64)) :forward "secur32.SealMessage")
(defwin32-stdcall "SpLsaModeInitialize" :ret :i32 :args ((lsa-version :u32) (package-version :addr) (pp-tables :addr) (pc-tables :addr)) :win-ret win-ntstatus :win-args (win-ulong win-pulong win-psecpkg_function_table* win-pulong))
(defwin32-stdcall "SpUserModeInitialize" :ret :i32 :args ((lsa-version :u32) (package-version :addr) (pp-tables :addr) (pc-tables :addr)) :win-ret win-ntstatus :win-args (win-ulong win-pulong win-psecpkg_user_function_table* win-pulong))
(defwin32-stub "SslCrackCertificate")
(defwin32-stdcall "SslEmptyCacheA" :ret :i32 :args ((target :addr) (flags :u32)) :win-ret win-bool :win-args (win-lpstr win-dword))
(defwin32-stdcall "SslEmptyCacheW" :ret :i32 :args ((target :addr) (flags :u32)) :win-ret win-bool :win-args (win-lpwstr win-dword))
(defwin32-stub "SslFreeCertificate")
(defwin32-stub "SslGenerateKeyPair")
(defwin32-stub "SslGenerateRandomBits")
(defwin32-stub "SslGetMaximumKeySize")
(defwin32-stub "SslLoadCertificate")
(defwin32-stdcall "UnsealMessage" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr)) :forward "secur32.UnsealMessage")
(defwin32-stdcall "VerifySignature" :ret :i32 :args ((ph-context :addr) (p-message :addr) (message-seq-no :u32) (pf-qop :addr)) :win-ret win-security_status :win-args (win-pctxthandle win-psecbufferdesc win-ulong win-pulong) :forward "secur32.VerifySignature")
