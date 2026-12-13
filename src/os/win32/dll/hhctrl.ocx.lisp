;;;; hhctrl.ocx.lisp - hhctrl.ocx, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/hhctrl.ocx/hhctrl.ocx.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "hhctrl.ocx" :path "C:\\Windows\\System32\\hhctrl.ocx")

;;; STUBS (tools/winspec): 6. A stub says its name at its first call and returns 0.
(defwin32-stdcall "doWinMain" :ordinal 13 :ret :i32 :args ((h-instance :addr) (sz-cmd-line :addr)) :win-ret win-int :win-args (win-hinstance win-lpstr))
(defwin32-stdcall "HtmlHelpA" :ordinal 14 :ret :addr :args ((caller :addr) (filename :addr) (command :u32) (data :u64)) :win-ret win-hwnd :win-args (win-hwnd win-lpcstr win-uint win-dword_ptr))
(defwin32-stdcall "HtmlHelpW" :ordinal 15 :ret :addr :args ((caller :addr) (filename :addr) (command :u32) (data :u64)) :win-ret win-hwnd :win-args (win-hwnd win-lpcwstr win-uint win-dword_ptr))
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
