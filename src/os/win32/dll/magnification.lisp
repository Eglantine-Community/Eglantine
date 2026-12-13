;;;; magnification.lisp - magnification.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/magnification/magnification.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "magnification.dll" :path "C:\\Windows\\System32\\magnification.dll")

;;; STUBS (tools/winspec): 21. A stub says its name at its first call and returns 0.
(defwin32-stub "MagSetFullscreenUseBitmapSmoothing")
(defwin32-stub "MagSetLensUseBitmapSmoothing")
(defwin32-stub "MagGetColorEffect")
(defwin32-stub "MagGetFullscreenColorEffect")
(defwin32-stub "MagGetFullscreenTransform")
(defwin32-stub "MagGetImageScalingCallback")
(defwin32-stub "MagGetInputTransform")
(defwin32-stub "MagGetWindowFilterList")
(defwin32-stub "MagGetWindowSource")
(defwin32-stub "MagGetWindowTransform")
(defwin32-stub "MagInitialize")
(defwin32-stub "MagSetColorEffect")
(defwin32-stub "MagSetFullscreenColorEffect")
(defwin32-stub "MagSetFullscreenTransform")
(defwin32-stub "MagSetImageScalingCallback")
(defwin32-stub "MagSetInputTransform")
(defwin32-stub "MagSetWindowFilterList")
(defwin32-stub "MagSetWindowSource")
(defwin32-stub "MagSetWindowTransform")
(defwin32-stub "MagShowSystemCursor")
(defwin32-stdcall "MagUninitialize" :ret :i32 :args () :win-ret win-bool :win-args ())
