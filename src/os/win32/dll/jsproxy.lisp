;;;; jsproxy.lisp - jsproxy.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/jsproxy/jsproxy.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "jsproxy.dll" :path "C:\\Windows\\System32\\jsproxy.dll")

;;; STUBS (tools/winspec): 6. A stub says its name at its first call and returns 0.
(defwin32-stdcall "InternetInitializeAutoProxyDll" :ordinal 101 :ret :i32 :args ((version :u32) (tmpfile :addr) (mime :addr) (callbacks :addr) (buffer :addr)) :win-ret win-bool :win-args (win-dword win-lpstr win-lpstr win-autoproxyhelperfunctions* win-lpauto_proxy_script_buffer))
(defwin32-stdcall "InternetDeInitializeAutoProxyDll" :ordinal 102 :ret :i32 :args ((mime :addr) (reserved :u32)) :win-ret win-bool :win-args (win-lpstr win-dword))
(defwin32-stdcall "InternetGetProxyInfo" :ordinal 103 :ret :i32 :args ((url :addr) (len-url :u32) (hostname :addr) (len-hostname :u32) (proxy :addr) (len-proxy :addr)) :win-ret win-bool :win-args (win-lpcstr win-dword win-lpcstr win-dword win-lpstr* win-lpdword))
(defwin32-stub "InternetInitializeAutoProxyDllEx" :ordinal 104)
(defwin32-stub "InternetDeInitializeAutoProxyDllEx" :ordinal 105)
(defwin32-stub "InternetGetProxyInfoEx" :ordinal 106)
