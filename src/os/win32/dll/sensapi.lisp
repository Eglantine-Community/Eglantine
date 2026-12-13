;;;; sensapi.lisp - sensapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/sensapi/sensapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "sensapi.dll" :path "C:\\Windows\\System32\\sensapi.dll")

;;; STUBS (tools/winspec): 3. A stub says its name at its first call and returns 0.
(defwin32-stdcall "IsDestinationReachableA" :ret :i32 :args ((lpsz-destination :addr) (lp-qocinfo :addr)) :win-ret win-bool :win-args (win-lpcstr win-lpqocinfo))
(defwin32-stdcall "IsDestinationReachableW" :ret :i32 :args ((lpsz-destination :addr) (lp-qocinfo :addr)) :win-ret win-bool :win-args (win-lpcwstr win-lpqocinfo))
(defwin32-stdcall "IsNetworkAlive" :ret :i32 :args ((lpdw-flags :addr)) :win-ret win-bool :win-args (win-lpdword))
