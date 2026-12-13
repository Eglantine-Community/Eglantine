;;;; wmilib.sys.lisp - wmilib.sys, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wmilib.sys/wmilib.sys.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wmilib.sys" :path "C:\\Windows\\System32\\drivers\\wmilib.sys")

;;; STUBS (tools/winspec): 5. A stub says its name at its first call and returns 0.
(defwin32-stub "DllInitialize")
(defwin32-stub "DllUnload")
(defwin32-stub "WmiCompleteRequest")
(defwin32-stub "WmiFireEvent")
(defwin32-stub "WmiSystemControl")
