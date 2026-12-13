;;;; msimg32.lisp - msimg32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msimg32/msimg32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msimg32.dll" :path "C:\\Windows\\System32\\msimg32.dll")

;;; STUBS (tools/winspec): 5. A stub says its name at its first call and returns 0.
(defwin32-stdcall "vSetDdrawflag" :ordinal 1 :ret :void :args () :win-ret win-void :win-args ())
(defwin32-stdcall "AlphaBlend" :ret :i32 :args ((hdc-dst :addr) (x-dst :i32) (y-dst :i32) (width-dst :i32) (height-dst :i32) (hdc-src :addr) (x-src :i32) (y-src :i32) (width-src :i32) (height-src :i32) (blend-function :u64)) :win-ret win-bool :win-args (win-hdc win-int win-int win-int win-int win-hdc win-int win-int win-int win-int win-blendfunction) :forward "gdi32.GdiAlphaBlend")
(defwin32-stdcall "DllInitialize" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stdcall "GradientFill" :ret :i32 :args ((hdc :addr) (vert-array :addr) (nvert :u32) (grad-array :addr) (ngrad :u32) (mode :u32)) :win-ret win-bool :win-args (win-hdc win-trivertex* win-ulong win-void* win-ulong win-ulong) :forward "gdi32.GdiGradientFill")
(defwin32-stdcall "TransparentBlt" :ret :i32 :args ((hdc :addr) (x-dst :i32) (y-dst :i32) (width-dst :i32) (height-dst :i32) (hdc-src :addr) (x-src :i32) (y-src :i32) (width-src :i32) (height-src :i32) (color :u32)) :win-ret win-bool :win-args (win-hdc win-int win-int win-int win-int win-hdc win-int win-int win-int win-int win-uint) :forward "gdi32.GdiTransparentBlt")
