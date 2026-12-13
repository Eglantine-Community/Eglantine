;;;; winbrand.lisp - winbrand.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/winbrand/winbrand.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "winbrand.dll" :path "C:\\Windows\\System32\\winbrand.dll")

;;; STUBS (tools/winspec): 15. A stub says its name at its first call and returns 0.
(defwin32-stdcall "BrandingFormatString" :ret :addr :args ((format :addr)) :win-ret win-lpwstr :win-args (win-lpwstr))
(defwin32-stub "BrandingFormatStringForEdition")
(defwin32-stub "BrandingLoadBitmap")
(defwin32-stub "BrandingLoadCursor")
(defwin32-stub "BrandingLoadIcon")
(defwin32-stub "BrandingLoadImage")
(defwin32-stub "BrandingLoadNeutralStringForEdition")
(defwin32-stub "BrandingLoadString")
(defwin32-stub "BrandingLoadStringForEdition")
(defwin32-stub "GetEULAFile")
(defwin32-stub "GetEULAFileEx")
(defwin32-stub "GetEULAInCurrentUILanguage")
(defwin32-stub "GetHinstanceByNamespace")
(defwin32-stub "GetInstalledEULAPath")
(defwin32-stub "InstallEULA")
