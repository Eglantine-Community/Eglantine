;;;; mshtml.lisp - mshtml.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mshtml/mshtml.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mshtml.dll" :path "C:\\Windows\\System32\\mshtml.dll")

;;; STUBS (tools/winspec): 15. A stub says its name at its first call and returns 0.
(defwin32-stub "CreateHTMLPropertyPage")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllEnumClassObjects")
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllInstall" :private t :ret :i32 :args ((install :i32) (cmdline :addr)) :win-ret win-hresult :win-args (win-bool win-wchar*))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "MatchExactGetIDsOfNames")
(defwin32-stdcall "PrintHTML" :ret :void :args ((hwnd :addr) (handle :addr) (cmdline :addr) (show :i32)) :win-ret win-void :win-args (win-hwnd win-hinstance win-lpcstr win-int))
(defwin32-stdcall "RNIGetCompatibleVersion" :ret :u32 :args () :win-ret win-dword :win-args ())
(defwin32-stdcall "RunHTMLApplication" :ret :i32 :args ((hinst :addr) (h-prev-inst :addr) (sz-cmd-line :addr) (n-cmd-show :i32)) :win-ret win-hresult :win-args (win-hinstance win-hinstance win-lpstr win-int))
(defwin32-stdcall "ShowHTMLDialog" :ret :i32 :args ((hwnd-parent :addr) (p-mk :addr) (pvar-arg-in :addr) (pch-options :addr) (pvar-arg-out :addr)) :win-ret win-hresult :win-args (win-hwnd win-imoniker* win-variant* win-wchar* win-variant*))
(defwin32-stub "ShowModalDialog")
(defwin32-stub "ShowModelessHTMLDialog")
(defwin32-stdcall "NP_GetEntryPoints" :ret :u64 :args ((ptr1 :addr)))
