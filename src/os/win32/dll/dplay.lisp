;;;; dplay.lisp - dplay.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dplay/dplay.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dplay.dll" :path "C:\\Windows\\System32\\dplay.dll")

;;; STUBS (tools/winspec): 2. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DirectPlayCreate" :ret :i32 :args ((lp-guid :addr) (lplp-dp :addr) (p-unk :addr)) :win-ret win-hresult :win-args (win-lpguid win-lpdirectplay* win-iunknown*) :forward "dplayx.DirectPlayCreate")
(defwin32-stdcall "DirectPlayEnumerate" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)) :forward "dplayx.DirectPlayEnumerate")
