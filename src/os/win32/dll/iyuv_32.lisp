;;;; iyuv_32.lisp - iyuv_32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/iyuv_32/iyuv_32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "iyuv_32.dll" :path "C:\\Windows\\System32\\iyuv_32.dll")

;;; STUBS (tools/winspec): 1. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DriverProc" :private t :ret :i64 :args ((driver-id :u64) (hdrvr :addr) (msg :u32) (param1 :i64) (param2 :i64)) :win-ret win-lresult :win-args (win-dword_ptr win-hdrvr win-uint win-lparam win-lparam))
