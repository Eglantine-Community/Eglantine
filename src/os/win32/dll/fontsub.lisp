;;;; fontsub.lisp - fontsub.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/fontsub/fontsub.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "fontsub.dll" :path "C:\\Windows\\System32\\fontsub.dll")

;;; STUBS (tools/winspec): 2. A stub says its name at its first call and returns 0.
(defwin32-cdecl "CreateFontPackage" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr) (ptr5 :addr) (long6 :i64) (long7 :i64) (long8 :i64) (long9 :i64) (long10 :i64) (long11 :i64) (ptr12 :addr) (long13 :i64) (ptr14 :addr) (ptr15 :addr) (ptr16 :addr) (ptr17 :addr)))
(defwin32-stub "MergeFontPackage")
