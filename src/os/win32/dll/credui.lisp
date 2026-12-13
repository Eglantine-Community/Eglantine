;;;; credui.lisp - credui.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/credui/credui.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "credui.dll" :path "C:\\Windows\\System32\\credui.dll")

;;; STUBS (tools/winspec): 21. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CredPackAuthenticationBufferW" :ret :i32 :args ((flags :u32) (username :addr) (password :addr) (buf :addr) (size :addr)) :win-ret win-bool :win-args (win-dword win-wchar* win-wchar* win-byte* win-dword*))
(defwin32-stub "CredUICmdLinePromptForCredentialsA")
(defwin32-stub "CredUICmdLinePromptForCredentialsW")
(defwin32-stub "CredUIConfirmCredentialsA")
(defwin32-stdcall "CredUIConfirmCredentialsW" :ret :u32 :args ((psz-target-name :addr) (b-confirm :i32)) :win-ret win-dword :win-args (win-pcwstr win-bool))
(defwin32-stdcall "CredUIInitControls" :ret :i32 :args () :win-ret win-bool :win-args ())
(defwin32-stub "CredUIParseUserNameA")
(defwin32-stdcall "CredUIParseUserNameW" :ret :u32 :args ((psz-user-name :addr) (psz-user :addr) (ul-max-user-chars :u32) (psz-domain :addr) (ul-max-domain-chars :u32)) :win-ret win-dword :win-args (win-pcwstr win-pwstr win-ulong win-pwstr win-ulong))
(defwin32-stub "CredUIPromptForCredentialsA")
(defwin32-stdcall "CredUIPromptForCredentialsW" :ret :u32 :args ((p-uiinfo :addr) (psz-target-name :addr) (reserved :addr) (dw-auth-error :u32) (psz-username :addr) (ul-username-max-chars :u32) (psz-password :addr) (ul-password-max-chars :u32) (pf-save :addr) (dw-flags :u32)) :win-ret win-dword :win-args (win-pcredui_infow win-pcwstr win-pctxthandle win-dword win-pwstr win-ulong win-pwstr win-ulong win-pbool win-dword))
(defwin32-stdcall "CredUIPromptForWindowsCredentialsW" :ret :u32 :args ((info :addr) (error :u32) (package :addr) (in-buf :addr) (in-buf-size :u32) (out-buf :addr) (out-buf-size :addr) (save :addr) (flags :u32)) :win-ret win-dword :win-args (win-credui_infow* win-dword win-ulong* win-void* win-ulong win-void** win-ulong* win-bool* win-dword))
(defwin32-stdcall "CredUIReadSSOCredA" :ret :u32 :args ((psz-realm :addr) (ppsz-username :addr)) :win-ret win-dword :win-args (win-pcstr win-pstr*))
(defwin32-stdcall "CredUIReadSSOCredW" :ret :u32 :args ((psz-realm :addr) (ppsz-username :addr)) :win-ret win-dword :win-args (win-pcwstr win-pwstr*))
(defwin32-stdcall "CredUIStoreSSOCredA" :ret :u32 :args ((psz-realm :addr) (psz-username :addr) (psz-password :addr) (b-persist :i32)) :win-ret win-dword :win-args (win-pcstr win-pcstr win-pcstr win-bool))
(defwin32-stdcall "CredUIStoreSSOCredW" :ret :u32 :args ((psz-realm :addr) (psz-username :addr) (psz-password :addr) (b-persist :i32)) :win-ret win-dword :win-args (win-pcwstr win-pcwstr win-pcwstr win-bool))
(defwin32-stdcall "CredUnPackAuthenticationBufferW" :ret :i32 :args ((flags :u32) (buf :addr) (size :u32) (username :addr) (len-username :addr) (domain :addr) (len-domain :addr) (password :addr) (len-password :addr)) :win-ret win-bool :win-args (win-dword win-void* win-dword win-wchar* win-dword* win-wchar* win-dword* win-wchar* win-dword*))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetClassObject")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "SspiPromptForCredentialsW" :ret :u64 :args ((wstr1 :addr) (ptr2 :addr) (long3 :i64) (wstr4 :addr) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr) (long8 :i64)))
