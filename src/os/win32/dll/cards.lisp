;;;; cards.lisp - cards.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/cards/cards.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "cards.dll" :path "C:\\Windows\\System32\\cards.dll")

;;; STUBS (tools/winspec): 5. A stub says its name at its first call and returns 0.
(defwin32-stdcall "cdtAnimate" :ret :i32 :args ((hdc :addr) (cardback :i32) (x :i32) (y :i32) (frame :i32)) :win-ret win-bool :win-args (win-hdc win-int win-int win-int win-int))
(defwin32-stdcall "cdtDraw" :ret :i32 :args ((hdc :addr) (x :i32) (y :i32) (card :i32) (mode :i32) (color :u32)) :win-ret win-bool :win-args (win-hdc win-int win-int win-int win-int win-dword))
(defwin32-stdcall "cdtDrawExt" :ret :i32 :args ((hdc :addr) (x :i32) (y :i32) (dx :i32) (dy :i32) (card :i32) (mode :i32) (color :u32)) :win-ret win-bool :win-args (win-hdc win-int win-int win-int win-int win-int win-int win-dword))
(defwin32-stdcall "cdtInit" :ret :i32 :args ((width :addr) (height :addr)) :win-ret win-bool :win-args (win-int* win-int*))
(defwin32-stdcall "cdtTerm" :ret :void :args () :win-ret win-void :win-args ())
