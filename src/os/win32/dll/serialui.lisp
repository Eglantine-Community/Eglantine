;;;; serialui.lisp - serialui.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/serialui/serialui.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "serialui.dll" :path "C:\\Windows\\System32\\serialui.dll")

;;; STUBS (tools/winspec): 7. A stub says its name at its first call and returns 0.
(defwin32-stdcall "EnumPropPages" :ordinal 1 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64)))
(defwin32-stdcall "drvCommConfigDialogW" :ordinal 2 :ret :u32 :args ((lpsz-name :addr) (h-wnd-parent :addr) (lp-comm-config :addr)) :win-ret win-dword :win-args (win-lpcwstr win-hwnd win-lpcommconfig))
(defwin32-stdcall "drvCommConfigDialogA" :ordinal 3 :ret :u32 :args ((lpsz-name :addr) (h-wnd-parent :addr) (lp-comm-config :addr)) :win-ret win-dword :win-args (win-lpcstr win-hwnd win-lpcommconfig))
(defwin32-stdcall "drvSetDefaultCommConfigW" :ordinal 4 :ret :i32 :args ((lpsz-device :addr) (lp-comm-config :addr) (dw-size :u32)) :win-ret win-bool :win-args (win-lpcwstr win-lpcommconfig win-dword))
(defwin32-stdcall "drvSetDefaultCommConfigA" :ordinal 5 :ret :i32 :args ((lpsz-device :addr) (lp-comm-config :addr) (dw-size :u32)) :win-ret win-bool :win-args (win-lpcstr win-lpcommconfig win-dword))
(defwin32-stdcall "drvGetDefaultCommConfigW" :ordinal 6 :ret :u32 :args ((lpsz-device :addr) (lp-comm-config :addr) (lpdw-size :addr)) :win-ret win-dword :win-args (win-lpcwstr win-lpcommconfig win-lpdword))
(defwin32-stdcall "drvGetDefaultCommConfigA" :ordinal 7 :ret :u32 :args ((lpsz-device :addr) (lp-comm-config :addr) (lpdw-size :addr)) :win-ret win-dword :win-args (win-lpcstr win-lpcommconfig win-lpdword))
