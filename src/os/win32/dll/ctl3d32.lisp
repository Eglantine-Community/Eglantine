;;;; ctl3d32.lisp - ctl3d32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/ctl3d32/ctl3d32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "ctl3d32.dll" :path "C:\\Windows\\System32\\ctl3d32.dll")

;;; STUBS (tools/winspec): 25. A stub says its name at its first call and returns 0.
(defwin32-stdcall "Ctl3dGetVer" :ordinal 1 :ret :u16 :args () :win-ret win-word :win-args ())
(defwin32-stdcall "Ctl3dSubclassDlg" :ordinal 2 :ret :i32 :args ((hwnd :addr) (types :u16)) :win-ret win-bool :win-args (win-hwnd win-word))
(defwin32-stdcall "Ctl3dSubclassCtl" :ordinal 3 :ret :i32 :args ((hwnd :addr)) :win-ret win-bool :win-args (win-hwnd))
(defwin32-stdcall "Ctl3dCtlColor" :ordinal 4 :ret :addr :args ((hdc :addr) (hwnd :addr)) :win-ret win-hbrush :win-args (win-hdc win-hwnd))
(defwin32-stdcall "Ctl3dEnabled" :ordinal 5 :ret :i32 :args () :win-ret win-bool :win-args ())
(defwin32-stdcall "Ctl3dColorChange" :ordinal 6 :ret :i32 :args () :win-ret win-bool :win-args ())
(defwin32-stdcall "BtnWndProc3d" :ordinal 7 :ret :i64 :args ((hwnd :addr) (msg :u32) (wparam :u64) (lparam :i64)) :win-ret win-lresult :win-args (win-hwnd win-uint win-wparam win-lparam))
(defwin32-stdcall "EditWndProc3d" :ordinal 8 :ret :i64 :args ((hwnd :addr) (msg :u32) (wparam :u64) (lparam :i64)) :win-ret win-lresult :win-args (win-hwnd win-uint win-wparam win-lparam))
(defwin32-stdcall "ListWndProc3d" :ordinal 9 :ret :i64 :args ((hwnd :addr) (msg :u32) (wparam :u64) (lparam :i64)) :win-ret win-lresult :win-args (win-hwnd win-uint win-wparam win-lparam))
(defwin32-stdcall "ComboWndProc3d" :ordinal 10 :ret :i64 :args ((hwnd :addr) (msg :u32) (wparam :u64) (lparam :i64)) :win-ret win-lresult :win-args (win-hwnd win-uint win-wparam win-lparam))
(defwin32-stdcall "StaticWndProc3d" :ordinal 11 :ret :i64 :args ((hwnd :addr) (msg :u32) (wparam :u64) (lparam :i64)) :win-ret win-lresult :win-args (win-hwnd win-uint win-wparam win-lparam))
(defwin32-stdcall "Ctl3dRegister" :ordinal 12 :ret :i32 :args ((h-inst :addr)) :win-ret win-bool :win-args (win-hinstance))
(defwin32-stdcall "Ctl3dUnregister" :ordinal 13 :ret :i32 :args ((h-inst :addr)) :win-ret win-bool :win-args (win-hinstance))
(defwin32-stdcall "Ctl3dAutoSubclass" :ordinal 16 :ret :i32 :args ((h-inst :addr)) :win-ret win-bool :win-args (win-hinstance))
(defwin32-stdcall "Ctl3dDlgProc" :ordinal 17 :ret :i64 :args ((hwnd :addr) (msg :u32) (wparam :u64) (lparam :i64)) :win-ret win-lresult :win-args (win-hwnd win-uint win-wparam win-lparam))
(defwin32-stdcall "Ctl3dCtlColorEx" :ordinal 18 :ret :addr :args ((msg :u32) (w-param :u64) (l-param :i64)) :win-ret win-hbrush :win-args (win-uint win-wparam win-lparam))
(defwin32-stub "Ctl3dSetStyle" :ordinal 19)
(defwin32-stdcall "Ctl3dDlgFramePaint" :ordinal 20 :ret :i32 :args ((hwnd :addr) (msg :u32) (w-param :u64) (l-param :i64)) :win-ret win-long :win-args (win-hwnd win-uint win-wparam win-lparam))
(defwin32-stdcall "Ctl3dSubclassDlgEx" :ordinal 21 :ret :i32 :args ((hwnd :addr) (types :u32)) :win-ret win-bool :win-args (win-hwnd win-dword))
(defwin32-stdcall "Ctl3dWinIniChange" :ordinal 22 :ret :void :args () :win-ret win-void :win-args ())
(defwin32-stdcall "Ctl3dIsAutoSubclass" :ordinal 23 :ret :i32 :args () :win-ret win-bool :win-args ())
(defwin32-stdcall "Ctl3dUnAutoSubclass" :ordinal 24 :ret :i32 :args () :win-ret win-bool :win-args ())
(defwin32-stdcall "Ctl3dSubclassCtlEx" :ordinal 25 :ret :i32 :args ((hwnd :addr) (type :i32)) :win-ret win-bool :win-args (win-hwnd win-int))
(defwin32-stdcall "Ctl3dUnsubclassCtl" :ordinal 26 :ret :i32 :args ((hwnd :addr)) :win-ret win-bool :win-args (win-hwnd))
(defwin32-stdcall "Ctl3dAutoSubclassEx" :ordinal 27 :ret :i32 :args ((h-inst :addr) (type :u32)) :win-ret win-bool :win-args (win-hinstance win-dword))
