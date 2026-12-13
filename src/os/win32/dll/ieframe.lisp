;;;; ieframe.lisp - ieframe.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/ieframe/ieframe.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "ieframe.dll" :path "C:\\Windows\\System32\\ieframe.dll")

;;; STUBS (tools/winspec): 9. A stub says its name at its first call and returns 0.
(defwin32-stdcall "IEWinMain" :ordinal 101 :noname t :ret :u32 :args ((cmdline :addr) (n-show-window :i32)) :win-ret win-dword :win-args (win-wchar* win-int))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "IEGetWriteableHKCU" :ret :i32 :args ((pkey :addr)) :win-ret win-hresult :win-args (win-hkey*))
(defwin32-stdcall "IERefreshElevationPolicy" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "OpenURL" :ret :void :args ((h-wnd :addr) (h-inst :addr) (lpcstr-url :addr) (n-show-cmd :i32)) :win-ret win-void :win-args (win-hwnd win-hinstance win-lpcstr win-int))
(defwin32-stdcall "SetQueryNetSessionCount" :ret :i32 :args ((session-op :u32)) :win-ret win-long :win-args (win-dword))
