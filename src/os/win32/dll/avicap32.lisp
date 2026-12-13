;;;; avicap32.lisp - avicap32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/avicap32/avicap32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "avicap32.dll" :path "C:\\Windows\\System32\\avicap32.dll")

;;; STUBS (tools/winspec): 4. A stub says its name at its first call and returns 0.
(defwin32-stdcall "capCreateCaptureWindowA" :ret :addr :args ((window-name :addr) (style :u32) (x :i32) (y :i32) (width :i32) (height :i32) (parent :addr) (id :i32)) :win-ret win-hwnd :win-args (win-char* win-dword win-int win-int win-int win-int win-hwnd win-int))
(defwin32-stdcall "capCreateCaptureWindowW" :ret :addr :args ((window-name :addr) (style :u32) (x :i32) (y :i32) (width :i32) (height :i32) (parent :addr) (id :i32)) :win-ret win-hwnd :win-args (win-wchar* win-dword win-int win-int win-int win-int win-hwnd win-int))
(defwin32-stdcall "capGetDriverDescriptionA" :ret :i32 :args ((w-driver-index :u16) (lpsz-name :addr) (cb-name :i32) (lpsz-ver :addr) (cb-ver :i32)) :win-ret win-bool :win-args (win-word win-lpstr win-int win-lpstr win-int))
(defwin32-stdcall "capGetDriverDescriptionW" :ret :i32 :args ((index :u16) (name :addr) (name-len :i32) (version :addr) (version-len :i32)) :win-ret win-bool :win-args (win-word win-wchar* win-int win-wchar* win-int))
