;;;; imaadp32.acm.lisp - imaadp32.acm, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/imaadp32.acm/imaadp32.acm.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "imaadp32.acm" :path "C:\\Windows\\System32\\imaadp32.acm")

;;; STUBS (tools/winspec): 1. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DriverProc" :private t :ret :i64 :args ((dw-dev-id :u64) (h-driv :addr) (w-msg :u32) (dw-param1 :i64) (dw-param2 :i64)) :win-ret win-lresult :win-args (win-dword_ptr win-hdrvr win-uint win-lparam win-lparam))
