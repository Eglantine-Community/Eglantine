;;;; ctapi32.lisp - ctapi32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/ctapi32/ctapi32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "ctapi32.dll" :path "C:\\Windows\\System32\\ctapi32.dll")

;;; STUBS (tools/winspec): 3. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CT_close" :ret :i8 :args ((ctn :u16)) :win-ret win-is8 :win-args (win-iu16))
(defwin32-stdcall "CT_data" :ret :i8 :args ((ctn :u16) (dad :addr) (sad :addr) (lenc :u16) (command :addr) (lenr :addr) (response :addr)) :win-ret win-is8 :win-args (win-iu16 win-iu8* win-iu8* win-iu16 win-iu8* win-iu16* win-iu8*))
(defwin32-stdcall "CT_init" :ret :i8 :args ((ctn :u16) (pn :u16)) :win-ret win-is8 :win-args (win-iu16 win-iu16))
