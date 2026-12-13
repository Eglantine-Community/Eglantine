;;;; nddeapi.lisp - nddeapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/nddeapi/nddeapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "nddeapi.dll" :path "C:\\Windows\\System32\\nddeapi.dll")

;;; STUBS (tools/winspec): 28. A stub says its name at its first call and returns 0.
(defwin32-stdcall "NDdeShareAddA" :ordinal 500 :ret :u32 :args ((lpsz-server :addr) (n-level :u32) (p-sd :addr) (lp-buffer :addr) (c-buf-size :u32)) :win-ret win-uint :win-args (win-lpstr win-uint win-psecurity_descriptor win-lpbyte win-dword))
(defwin32-stdcall "NDdeShareDelA" :ordinal 501 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (w-reserved :u32)) :win-ret win-uint :win-args (win-lpstr win-lpstr win-uint))
(defwin32-stdcall "NDdeShareEnumA" :ordinal 502 :ret :u32 :args ((lpsz-server :addr) (n-level :u32) (lp-buffer :addr) (c-buf-size :u32) (lpn-entries-read :addr) (lpcb-total-available :addr)) :win-ret win-uint :win-args (win-lpstr win-uint win-lpbyte win-dword win-lpdword win-lpdword))
(defwin32-stdcall "NDdeShareGetInfoA" :ordinal 503 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (n-level :u32) (lp-buffer :addr) (c-buf-size :u32) (lpn-total-available :addr) (lpn-items :addr)) :win-ret win-uint :win-args (win-lpstr win-lpstr win-uint win-lpbyte win-dword win-lpdword win-lpword))
(defwin32-stdcall "NDdeShareSetInfoA" :ordinal 504 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (n-level :u32) (lp-buffer :addr) (c-buf-size :u32) (s-parm-num :u16)) :win-ret win-uint :win-args (win-lpstr win-lpstr win-uint win-lpbyte win-dword win-word))
(defwin32-stdcall "NDdeGetErrorStringA" :ordinal 505 :ret :u32 :args ((u-error-code :u32) (lpsz-error-string :addr) (c-buf-size :u32)) :win-ret win-uint :win-args (win-uint win-lpstr win-dword))
(defwin32-stdcall "NDdeIsValidShareNameA" :ordinal 506 :ret :i32 :args ((share-name :addr)) :win-ret win-bool :win-args (win-lpstr))
(defwin32-stdcall "NDdeIsValidAppTopicListA" :ordinal 507 :ret :i32 :args ((target-topic :addr)) :win-ret win-bool :win-args (win-lpstr))
(defwin32-stdcall "NDdeGetShareSecurityA" :ordinal 509 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (si :u32) (p-sd :addr) (cb-sd :u32) (lpcbsd-required :addr)) :win-ret win-uint :win-args (win-lpstr win-lpstr win-security_information win-psecurity_descriptor win-dword win-lpdword))
(defwin32-stdcall "NDdeSetShareSecurityA" :ordinal 510 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (si :u32) (p-sd :addr)) :win-ret win-uint :win-args (win-lpstr win-lpstr win-security_information win-psecurity_descriptor))
(defwin32-stdcall "NDdeGetTrustedShareA" :ordinal 511 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (lpdw-trust-options :addr) (lpdw-share-mod-id0 :addr) (lpdw-share-mod-id1 :addr)) :win-ret win-uint :win-args (win-lpstr win-lpstr win-lpdword win-lpdword win-lpdword))
(defwin32-stdcall "NDdeSetTrustedShareA" :ordinal 512 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (dw-trust-options :u32)) :win-ret win-uint :win-args (win-lpstr win-lpstr win-dword))
(defwin32-stdcall "NDdeTrustedShareEnumA" :ordinal 513 :ret :u32 :args ((lpsz-server :addr) (n-level :u32) (lp-buffer :addr) (c-buf-size :u32) (lpn-entries-read :addr) (lpcb-total-available :addr)) :win-ret win-uint :win-args (win-lpstr win-uint win-lpbyte win-dword win-lpdword win-lpdword))
(defwin32-stdcall "NDdeShareAddW" :ordinal 600 :ret :u32 :args ((lpsz-server :addr) (n-level :u32) (p-sd :addr) (lp-buffer :addr) (c-buf-size :u32)) :win-ret win-uint :win-args (win-lpwstr win-uint win-psecurity_descriptor win-lpbyte win-dword))
(defwin32-stdcall "NDdeShareDelW" :ordinal 601 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (w-reserved :u32)) :win-ret win-uint :win-args (win-lpwstr win-lpwstr win-uint))
(defwin32-stdcall "NDdeShareEnumW" :ordinal 602 :ret :u32 :args ((lpsz-server :addr) (n-level :u32) (lp-buffer :addr) (c-buf-size :u32) (lpn-entries-read :addr) (lpcb-total-available :addr)) :win-ret win-uint :win-args (win-lpwstr win-uint win-lpbyte win-dword win-lpdword win-lpdword))
(defwin32-stdcall "NDdeShareGetInfoW" :ordinal 603 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (n-level :u32) (lp-buffer :addr) (c-buf-size :u32) (lpn-total-available :addr) (lpn-items :addr)) :win-ret win-uint :win-args (win-lpwstr win-lpwstr win-uint win-lpbyte win-dword win-lpdword win-lpword))
(defwin32-stdcall "NDdeShareSetInfoW" :ordinal 604 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (n-level :u32) (lp-buffer :addr) (c-buf-size :u32) (s-parm-num :u16)) :win-ret win-uint :win-args (win-lpwstr win-lpwstr win-uint win-lpbyte win-dword win-word))
(defwin32-stdcall "NDdeGetErrorStringW" :ordinal 605 :ret :u32 :args ((u-error-code :u32) (lpsz-error-string :addr) (c-buf-size :u32)) :win-ret win-uint :win-args (win-uint win-lpwstr win-dword))
(defwin32-stdcall "NDdeIsValidShareNameW" :ordinal 606 :ret :i32 :args ((share-name :addr)) :win-ret win-bool :win-args (win-lpwstr))
(defwin32-stdcall "NDdeIsValidAppTopicListW" :ordinal 607 :ret :i32 :args ((target-topic :addr)) :win-ret win-bool :win-args (win-lpwstr))
(defwin32-stdcall "NDdeGetShareSecurityW" :ordinal 609 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (si :u32) (p-sd :addr) (cb-sd :u32) (lpcbsd-required :addr)) :win-ret win-uint :win-args (win-lpwstr win-lpwstr win-security_information win-psecurity_descriptor win-dword win-lpdword))
(defwin32-stdcall "NDdeSetShareSecurityW" :ordinal 610 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (si :u32) (p-sd :addr)) :win-ret win-uint :win-args (win-lpwstr win-lpwstr win-security_information win-psecurity_descriptor))
(defwin32-stdcall "NDdeGetTrustedShareW" :ordinal 611 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (lpdw-trust-options :addr) (lpdw-share-mod-id0 :addr) (lpdw-share-mod-id1 :addr)) :win-ret win-uint :win-args (win-lpwstr win-lpwstr win-lpdword win-lpdword win-lpdword))
(defwin32-stdcall "NDdeSetTrustedShareW" :ordinal 612 :ret :u32 :args ((lpsz-server :addr) (lpsz-share-name :addr) (dw-trust-options :u32)) :win-ret win-uint :win-args (win-lpwstr win-lpwstr win-dword))
(defwin32-stdcall "NDdeTrustedShareEnumW" :ordinal 613 :ret :u32 :args ((lpsz-server :addr) (n-level :u32) (lp-buffer :addr) (c-buf-size :u32) (lpn-entries-read :addr) (lpcb-total-available :addr)) :win-ret win-uint :win-args (win-lpwstr win-uint win-lpbyte win-dword win-lpdword win-lpdword))
(defwin32-stub "NDdeSpecialCommandA")
(defwin32-stub "NDdeSpecialCommandW")
