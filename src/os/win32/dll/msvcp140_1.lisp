;;;; msvcp140_1.lisp - msvcp140_1.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msvcp140_1/msvcp140_1.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msvcp140_1.dll" :path "C:\\Windows\\System32\\msvcp140_1.dll")

;;; STUBS (tools/winspec): 7. A stub says its name at its first call and returns 0.
(defwin32-cdecl "_Aligned_get_default_resource" :ret :addr :args () :win-ret win-memory_resource* :win-args ())
(defwin32-cdecl "_Aligned_new_delete_resource" :ret :addr :args () :win-ret win-memory_resource* :win-args ())
(defwin32-cdecl "_Aligned_set_default_resource" :ret :addr :args ((res :addr)) :win-ret win-memory_resource* :win-args (win-memory_resource*))
(defwin32-cdecl "_Unaligned_get_default_resource" :ret :addr :args () :win-ret win-memory_resource* :win-args ())
(defwin32-cdecl "_Unaligned_new_delete_resource" :ret :addr :args () :win-ret win-memory_resource* :win-args ())
(defwin32-cdecl "_Unaligned_set_default_resource" :ret :addr :args ((res :addr)) :win-ret win-memory_resource* :win-args (win-memory_resource*))
(defwin32-cdecl "null_memory_resource" :ret :addr :args () :win-ret win-memory_resource* :win-args ())
