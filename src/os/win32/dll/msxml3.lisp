;;;; msxml3.lisp - msxml3.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msxml3/msxml3.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msxml3.dll" :path "C:\\Windows\\System32\\msxml3.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stub "#6" :ordinal 6 :noname t)
(defwin32-stub "#7" :ordinal 7 :noname t)
(defwin32-stub "#8" :ordinal 8 :noname t)
(defwin32-stub "#9" :ordinal 9 :noname t)
(defwin32-stub "#10" :ordinal 10 :noname t)
(defwin32-stub "#11" :ordinal 11 :noname t)
(defwin32-stub "#12" :ordinal 12 :noname t)
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
