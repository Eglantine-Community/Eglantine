;;;; compstui.lisp - compstui.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/compstui/compstui.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "compstui.dll" :path "C:\\Windows\\System32\\compstui.dll")

;;; STUBS (tools/winspec): 4. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CommonPropertySheetUIA" :ret :i32 :args ((h-wnd :addr) (pfn-prop-sheet-ui :addr) (lparam :i64) (p-result :addr)) :win-ret win-long :win-args (win-hwnd win-pfnpropsheetui win-lparam win-lpdword))
(defwin32-stdcall "CommonPropertySheetUIW" :ret :i32 :args ((hwnd :addr) (callback :addr) (lparam :i64) (res :addr)) :win-ret win-long :win-args (win-hwnd win-pfnpropsheetui win-lparam win-lpdword))
(defwin32-stdcall "GetCPSUIUserData" :ret :u64 :args ((h-dlg :addr)) :win-ret win-ulong_ptr :win-args (win-hwnd))
(defwin32-stdcall "SetCPSUIUserData" :ret :i32 :args ((h-dlg :addr) (user-data :u64)) :win-ret win-bool :win-args (win-hwnd win-ulong_ptr))
