;;;; wnaspi32.lisp - wnaspi32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wnaspi32/wnaspi32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wnaspi32.dll" :path "C:\\Windows\\System32\\wnaspi32.dll")

;;; STUBS (tools/winspec): 7. A stub says its name at its first call and returns 0.
(defwin32-cdecl "GetASPI32SupportInfo" :ordinal 1 :ret :u32 :args () :win-ret win-dword :win-args ())
(defwin32-cdecl "SendASPI32Command" :ordinal 2 :ret :u32 :args ((lp-srb :addr)) :win-ret win-dword :win-args (win-lpsrb))
(defwin32-cdecl "GetASPI32DLLVersion" :ordinal 4 :ret :u32 :args () :win-ret win-dword :win-args ())
(defwin32-stub "RegisterWOWPost" :ordinal 6)
(defwin32-cdecl "TranslateASPI32Address" :ordinal 7 :ret :i32 :args ((pdw-path :addr) (pdw-devnode :addr)) :win-ret win-bool :win-args (win-lpdword win-lpdword))
(defwin32-cdecl "GetASPI32Buffer" :ordinal 8 :ret :i32 :args ((pab :addr)) :win-ret win-bool :win-args (win-paspi32buff))
(defwin32-cdecl "FreeASPI32Buffer" :ordinal 14 :ret :i32 :args ((pab :addr)) :win-ret win-bool :win-args (win-paspi32buff))
