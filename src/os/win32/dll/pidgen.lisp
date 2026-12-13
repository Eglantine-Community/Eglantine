;;;; pidgen.lisp - pidgen.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/pidgen/pidgen.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "pidgen.dll" :path "C:\\Windows\\System32\\pidgen.dll")

;;; STUBS (tools/winspec): 7. A stub says its name at its first call and returns 0.
(defwin32-stub "PIDGenA")
(defwin32-stub "PIDGenW")
(defwin32-stdcall "PIDGenSimpA" :ret :i32 :args ((str :addr) (p1 :i32) (p2 :i32) (p3 :i32) (p4 :i32) (p5 :i32) (p6 :i32) (p7 :i32) (p8 :i32)) :win-ret win-int :win-args (win-lpcstr win-int win-int win-int win-int win-int win-int win-int win-int))
(defwin32-stdcall "PIDGenSimpW" :ret :i32 :args ((str :addr) (p1 :i32) (p2 :i32) (p3 :i32) (p4 :i32) (p5 :i32) (p6 :i32) (p7 :i32) (p8 :i32)) :win-ret win-int :win-args (win-wchar* win-int win-int win-int win-int win-int win-int win-int win-int))
(defwin32-stub "SetupPIDGenA")
(defwin32-stub "SetupPIDGenW")
(defwin32-stub "VerifyPIDSequenceW")
