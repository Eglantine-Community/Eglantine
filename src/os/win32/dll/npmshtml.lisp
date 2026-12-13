;;;; npmshtml.lisp - npmshtml.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/npmshtml/npmshtml.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "npmshtml.dll" :path "C:\\Windows\\System32\\npmshtml.dll")

;;; STUBS (tools/winspec): 3. A stub says its name at its first call and returns 0.
(defwin32-stdcall "NP_GetEntryPoints" :ordinal 1 :ret :u64 :args ((ptr1 :addr)) :forward "mshtml.NP_GetEntryPoints")
(defwin32-stdcall "NP_Initialize" :ordinal 2 :ret :i16 :args ((arg :addr)) :win-ret win-int16 :win-args (win-void*))
(defwin32-stdcall "NP_Shutdown" :ordinal 3 :ret :i16 :args () :win-ret win-int16 :win-args ())
