;;;; wing32.lisp - wing32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wing32/wing32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wing32.dll" :path "C:\\Windows\\System32\\wing32.dll")

;;; STUBS (tools/winspec): 10. A stub says its name at its first call and returns 0.
(defwin32-stdcall "WinGBitBlt" :ret :i32 :args ((hdc-dst :addr) (x-dst :i32) (y-dst :i32) (width :i32) (height :i32) (hdc-src :addr) (x-src :i32) (y-src :i32)) :win-ret win-bool :win-args (win-hdc win-int win-int win-int win-int win-hdc win-int win-int))
(defwin32-stdcall "WinGCreateBitmap" :ret :addr :args ((hdc :addr) (bmi :addr) (bits :addr)) :win-ret win-hbitmap :win-args (win-hdc win-bitmapinfo* win-void**))
(defwin32-stdcall "WinGCreateDC" :ret :addr :args () :win-ret win-hdc :win-args ())
(defwin32-stdcall "WinGCreateHalftoneBrush" :ret :addr :args ((hdc :addr) (color :u32) (type :i32)) :win-ret win-hbrush :win-args (win-hdc win-colorref win-int))
(defwin32-stdcall "WinGCreateHalftonePalette" :ret :addr :args () :win-ret win-hpalette :win-args ())
(defwin32-stdcall "WinGGetDIBColorTable" :ret :u32 :args ((hdc :addr) (start :u32) (end :u32) (colors :addr)) :win-ret win-uint :win-args (win-hdc win-uint win-uint win-rgbquad*))
(defwin32-stdcall "WinGGetDIBPointer" :ret :addr :args ((hbmp :addr) (bmi :addr)) :win-ret win-void* :win-args (win-hbitmap win-bitmapinfo*))
(defwin32-stdcall "WinGRecommendDIBFormat" :ret :i32 :args ((bmi :addr)) :win-ret win-bool :win-args (win-bitmapinfo*))
(defwin32-stdcall "WinGSetDIBColorTable" :ret :u32 :args ((hdc :addr) (start :u32) (end :u32) (colors :addr)) :win-ret win-uint :win-args (win-hdc win-uint win-uint win-rgbquad*))
(defwin32-stdcall "WinGStretchBlt" :ret :i32 :args ((hdc-dst :addr) (x-dst :i32) (y-dst :i32) (width-dst :i32) (height-dst :i32) (hdc-src :addr) (x-src :i32) (y-src :i32) (width-src :i32) (height-src :i32)) :win-ret win-bool :win-args (win-hdc win-int win-int win-int win-int win-hdc win-int win-int win-int win-int))
