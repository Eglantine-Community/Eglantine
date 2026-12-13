;;;; msdelta.lisp - msdelta.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msdelta/msdelta.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msdelta.dll" :path "C:\\Windows\\System32\\msdelta.dll")

;;; STUBS (tools/winspec): 15. A stub says its name at its first call and returns 0.
(defwin32-stub "ApplyDeltaA")
(defwin32-stub "ApplyDeltaB")
(defwin32-stub "ApplyDeltaProvidedB")
(defwin32-stub "ApplyDeltaW")
(defwin32-stub "CreateDeltaA")
(defwin32-stub "CreateDeltaB")
(defwin32-stub "CreateDeltaW")
(defwin32-stub "DeltaFree")
(defwin32-stub "DeltaNormalizeProvidedB")
(defwin32-stub "GetDeltaInfoA")
(defwin32-stub "GetDeltaInfoB")
(defwin32-stub "GetDeltaInfoW")
(defwin32-stub "GetDeltaSignatureA")
(defwin32-stub "GetDeltaSignatureB")
(defwin32-stub "GetDeltaSignatureW")
