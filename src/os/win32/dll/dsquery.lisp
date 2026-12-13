;;;; dsquery.lisp - dsquery.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dsquery/dsquery.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dsquery.dll" :path "C:\\Windows\\System32\\dsquery.dll")

;;; STUBS (tools/winspec): 18. A stub says its name at its first call and returns 0.
(defwin32-stub "OpenSavedDsQuery" :ordinal 256)
(defwin32-stub "OpenSavedDsQueryW" :ordinal 257)
(defwin32-stub "OpenQueryWindow" :ordinal 258)
(defwin32-stub "#512" :ordinal 512 :noname t)
(defwin32-stub "#513" :ordinal 513 :noname t)
(defwin32-stub "#514" :ordinal 514 :noname t)
(defwin32-stub "#515" :ordinal 515 :noname t)
(defwin32-stub "#516" :ordinal 516 :noname t)
(defwin32-stub "#517" :ordinal 517 :noname t)
(defwin32-stub "#518" :ordinal 518 :noname t)
(defwin32-stub "#519" :ordinal 519 :noname t)
(defwin32-stub "#520" :ordinal 520 :noname t)
(defwin32-stub "#521" :ordinal 521 :noname t)
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stub "DllInstall")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
