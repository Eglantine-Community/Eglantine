;;;; dplayx.lisp - dplayx.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dplayx/dplayx.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dplayx.dll" :path "C:\\Windows\\System32\\dplayx.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DirectPlayCreate" :ordinal 1 :ret :i32 :args ((lp-guid :addr) (lplp-dp :addr) (p-unk :addr)) :win-ret win-hresult :win-args (win-lpguid win-lpdirectplay* win-iunknown*))
(defwin32-stdcall "DirectPlayEnumerateA" :ordinal 2 :ret :i32 :args ((lp-enum-callback :addr) (lp-context :addr)) :win-ret win-hresult :win-args (win-lpdpenumdpcallbacka win-lpvoid))
(defwin32-stdcall "DirectPlayEnumerateW" :ordinal 3 :ret :i32 :args ((lp-enum-callback :addr) (lp-context :addr)) :win-ret win-hresult :win-args (win-lpdpenumdpcallbackw win-lpvoid))
(defwin32-stdcall "DirectPlayLobbyCreateA" :ordinal 4 :ret :i32 :args ((lp-guiddsp :addr) (lplp-dpl :addr) (lp-unk :addr) (lp-data :addr) (dw-data-size :u32)) :win-ret win-hresult :win-args (win-guid* win-idirectplaylobbya** win-iunknown* win-void* win-dword))
(defwin32-stdcall "DirectPlayLobbyCreateW" :ordinal 5 :ret :i32 :args ((lp-guiddsp :addr) (lplp-dpl :addr) (lp-unk :addr) (lp-data :addr) (dw-data-size :u32)) :win-ret win-hresult :win-args (win-guid* win-idirectplaylobby** win-iunknown* win-void* win-dword))
(defwin32-extern "gdwDPlaySPRefCount" :ordinal 6)
(defwin32-stdcall "DirectPlayEnumerate" :ordinal 9 :ret :i32 :args ((lp-enum-callback :addr) (lp-context :addr)) :win-ret win-hresult :win-args (win-lpdpenumdpcallbacka win-lpvoid))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
