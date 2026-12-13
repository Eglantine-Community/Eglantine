;;;; comdlg32.lisp - comdlg32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/comdlg32/comdlg32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "comdlg32.dll" :path "C:\\Windows\\System32\\comdlg32.dll")

;;; STUBS (tools/winspec): 28. A stub says its name at its first call and returns 0.
(defwin32-stdcall "ChooseColorA" :ret :i32 :args ((lp-ch-col :addr)) :win-ret win-bool :win-args (win-lpchoosecolora))
(defwin32-stdcall "ChooseColorW" :ret :i32 :args ((lp-ch-col :addr)) :win-ret win-bool :win-args (win-choosecolorw*))
(defwin32-stdcall "ChooseFontA" :ret :i32 :args ((lp-ch-font :addr)) :win-ret win-bool :win-args (win-lpchoosefonta))
(defwin32-stdcall "ChooseFontW" :ret :i32 :args ((lp-ch-font :addr)) :win-ret win-bool :win-args (win-lpchoosefontw))
(defwin32-stdcall "CommDlgExtendedError" :ret :u32 :args () :win-ret win-dword :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "FindTextA" :ret :addr :args ((pfr :addr)) :win-ret win-hwnd :win-args (win-lpfindreplacea))
(defwin32-stdcall "FindTextW" :ret :addr :args ((pfr :addr)) :win-ret win-hwnd :win-args (win-lpfindreplacew))
(defwin32-stdcall "GetFileTitleA" :ret :i16 :args ((lp-file :addr) (lp-title :addr) (cb-buf :u16)) :win-ret win-short :win-args (win-lpcstr win-lpstr win-word))
(defwin32-stdcall "GetFileTitleW" :ret :i16 :args ((lp-file :addr) (lp-title :addr) (cb-buf :u16)) :win-ret win-short :win-args (win-lpcwstr win-lpwstr win-word))
(defwin32-stdcall "GetOpenFileNameA" :ret :i32 :args ((ofn :addr)) :win-ret win-bool :win-args (win-openfilenamea*))
(defwin32-stdcall "GetOpenFileNameW" :ret :i32 :args ((ofn :addr)) :win-ret win-bool :win-args (win-openfilenamew*))
(defwin32-stdcall "GetSaveFileNameA" :ret :i32 :args ((ofn :addr)) :win-ret win-bool :win-args (win-openfilenamea*))
(defwin32-stdcall "GetSaveFileNameW" :ret :i32 :args ((ofn :addr)) :win-ret win-bool :win-args (win-lpopenfilenamew))
(defwin32-stub "LoadAlterBitmap")
(defwin32-stdcall "PageSetupDlgA" :ret :i32 :args ((setupdlg :addr)) :win-ret win-bool :win-args (win-lppagesetupdlga))
(defwin32-stdcall "PageSetupDlgW" :ret :i32 :args ((setupdlg :addr)) :win-ret win-bool :win-args (win-lppagesetupdlgw))
(defwin32-stdcall "PrintDlgA" :ret :i32 :args ((lppd :addr)) :win-ret win-bool :win-args (win-lpprintdlga))
(defwin32-stdcall "PrintDlgExA" :ret :i32 :args ((lppd :addr)) :win-ret win-hresult :win-args (win-lpprintdlgexa))
(defwin32-stdcall "PrintDlgExW" :ret :i32 :args ((lppd :addr)) :win-ret win-hresult :win-args (win-lpprintdlgexw))
(defwin32-stdcall "PrintDlgW" :ret :i32 :args ((lppd :addr)) :win-ret win-bool :win-args (win-lpprintdlgw))
(defwin32-stdcall "ReplaceTextA" :ret :addr :args ((pfr :addr)) :win-ret win-hwnd :win-args (win-lpfindreplacea))
(defwin32-stdcall "ReplaceTextW" :ret :addr :args ((pfr :addr)) :win-ret win-hwnd :win-args (win-lpfindreplacew))
(defwin32-stub "WantArrows")
(defwin32-stub "dwLBSubclass")
(defwin32-stub "dwOKSubclass")
