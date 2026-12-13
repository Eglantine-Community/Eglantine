;;;; gphoto2.ds.lisp - gphoto2.ds, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/gphoto2.ds/gphoto2.ds.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "gphoto2.ds" :path "C:\\Windows\\System32\\gphoto2.ds")

;;; STUBS (tools/winspec): 1. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DS_Entry" :ret :u16 :args ((p-origin :addr) (dg :u32) (dat :u16) (msg :u16) (p-data :addr)) :win-ret win-tw_uint16 :win-args (win-ptw_identity win-tw_uint32 win-tw_uint16 win-tw_uint16 win-tw_memref))
