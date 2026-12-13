;;;; msftedit.lisp - msftedit.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msftedit/msftedit.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msftedit.dll" :path "C:\\Windows\\System32\\msftedit.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-extern "IID_IRichEditOle" :ordinal 2)
(defwin32-extern "IID_IRichEditOleCallback" :ordinal 3)
(defwin32-stdcall "CreateTextServices" :ordinal 4 :ret :i32 :args ((outer :addr) (text-host :addr) (unk :addr)) :win-ret win-hresult :win-args (win-iunknown* win-itexthost* win-iunknown**) :forward "riched20.CreateTextServices")
(defwin32-extern "IID_ITextServices" :ordinal 5 :forward "riched20.IID_ITextServices")
(defwin32-extern "IID_ITextHost" :ordinal 6 :forward "riched20.IID_ITextHost")
(defwin32-extern "IID_ITextHost2" :ordinal 7 :forward "riched20.IID_ITextHost2")
(defwin32-stdcall "REExtendedRegisterClass" :ordinal 8 :ret :i64 :args () :win-ret win-lresult :win-args () :forward "riched20.REExtendedRegisterClass")
(defwin32-stdcall "RichEdit10ANSIWndProc" :ordinal 9 :ret :i64 :args ((hwnd :addr) (msg :u32) (wparam :u64) (lparam :i64)) :win-ret win-lresult :win-args (win-hwnd win-uint win-wparam win-lparam) :forward "riched20.RichEdit10ANSIWndProc")
(defwin32-stdcall "RichEditANSIWndProc" :ordinal 10 :ret :i64 :args ((hwnd :addr) (msg :u32) (wparam :u64) (lparam :i64)) :win-ret win-lresult :win-args (win-hwnd win-uint win-wparam win-lparam) :forward "riched20.RichEditANSIWndProc")
(defwin32-stub "SetCustomTextOutHandlerEx" :ordinal 11)
(defwin32-stdcall "DllGetVersion" :ordinal 12 :private t :ret :i32 :args ((ptr1 :addr)) :win-ret win-hresult :win-args (win-dllversioninfo*))
(defwin32-stub "RichEditWndProc" :ordinal 13)
(defwin32-stub "RichListBoxWndProc" :ordinal 14)
(defwin32-stub "RichComboBoxWndProc" :ordinal 15)
