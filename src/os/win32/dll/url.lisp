;;;; url.lisp - url.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/url/url.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "url.dll" :path "C:\\Windows\\System32\\url.dll")

;;; STUBS (tools/winspec): 21. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AddMIMEFileTypesPS" :ret :u32 :args ((unknown1 :addr) (lppsh :addr)) :win-ret win-dword :win-args (win-void* win-lppropsheetheadera))
(defwin32-stub "AutodialHookCallback")
(defwin32-stub "DummyEntryPoint")
(defwin32-stub "DummyEntryPointA")
(defwin32-stdcall "FileProtocolHandler" :ret :void :args ((h-wnd :addr) (h-inst :addr) (psz-url :addr) (n-show-cmd :i32)) :win-ret win-void :win-args (win-hwnd win-hinstance win-lpcstr win-int))
(defwin32-stdcall "FileProtocolHandlerA" :ret :void :args ((h-wnd :addr) (h-inst :addr) (psz-url :addr) (n-show-cmd :i32)) :win-ret win-void :win-args (win-hwnd win-hinstance win-lpcstr win-int))
(defwin32-stdcall "InetIsOffline" :ret :i32 :args ((flags :u32)) :win-ret win-bool :win-args (win-dword))
(defwin32-stub "MIMEAssociationDialogA")
(defwin32-stub "MIMEAssociationDialogW")
(defwin32-stub "MailToProtocolHandler")
(defwin32-stub "MailToProtocolHandlerA")
(defwin32-stub "NewsProtocolHandler")
(defwin32-stub "NewsProtocolHandlerA")
(defwin32-stdcall "OpenURL" :ret :void :args ((hwnd :addr) (inst :addr) (cmdline :addr) (show :i32)) :win-ret win-void :win-args (win-hwnd win-hinstance win-lpcstr win-int))
(defwin32-stdcall "OpenURLA" :ret :void :args ((hwnd :addr) (inst :addr) (cmdline :addr) (show :i32)) :win-ret win-void :win-args (win-hwnd win-hinstance win-lpcstr win-int))
(defwin32-stdcall "TelnetProtocolHandler" :ret :i32 :args ((h-wnd :addr) (lp-str :addr)) :win-ret win-hresult :win-args (win-hwnd win-lpstr))
(defwin32-stdcall "TelnetProtocolHandlerA" :ret :i32 :args ((h-wnd :addr) (lp-str :addr)) :win-ret win-hresult :win-args (win-hwnd win-lpstr))
(defwin32-stub "TranslateURLA")
(defwin32-stub "TranslateURLW")
(defwin32-stub "URLAssociationDialogA")
(defwin32-stub "URLAssociationDialogW")
