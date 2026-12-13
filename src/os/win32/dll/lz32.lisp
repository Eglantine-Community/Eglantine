;;;; lz32.lisp - lz32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/lz32/lz32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "lz32.dll" :path "C:\\Windows\\System32\\lz32.dll")

;;; STUBS (tools/winspec): 12. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CopyLZFile" :ret :i32 :args ((long1 :i32) (long2 :i32)) :win-ret win-long :win-args (win-hfile win-hfile) :forward "kernel32.CopyLZFile")
(defwin32-stdcall "GetExpandedNameA" :ret :i32 :args ((in :addr) (out :addr)) :win-ret win-int :win-args (win-lpstr win-lpstr) :forward "kernel32.GetExpandedNameA")
(defwin32-stdcall "GetExpandedNameW" :ret :i32 :args ((in :addr) (out :addr)) :win-ret win-int :win-args (win-lpwstr win-lpwstr) :forward "kernel32.GetExpandedNameW")
(defwin32-stdcall "LZClose" :ret :void :args ((fd :i32)) :win-ret win-void :win-args (win-hfile) :forward "kernel32.LZClose")
(defwin32-stdcall "LZCopy" :ret :i32 :args ((src :i32) (dest :i32)) :win-ret win-long :win-args (win-hfile win-hfile) :forward "kernel32.LZCopy")
(defwin32-stdcall "LZDone" :ret :void :args () :win-ret win-void :win-args () :forward "kernel32.LZDone")
(defwin32-stdcall "LZInit" :ret :i32 :args ((hf-src :i32)) :win-ret win-hfile :win-args (win-hfile) :forward "kernel32.LZInit")
(defwin32-stdcall "LZOpenFileA" :ret :i32 :args ((fn :addr) (ofs :addr) (mode :u16)) :win-ret win-hfile :win-args (win-lpstr win-lpofstruct win-word) :forward "kernel32.LZOpenFileA")
(defwin32-stdcall "LZOpenFileW" :ret :i32 :args ((fn :addr) (ofs :addr) (mode :u16)) :win-ret win-hfile :win-args (win-lpwstr win-lpofstruct win-word) :forward "kernel32.LZOpenFileW")
(defwin32-stdcall "LZRead" :ret :i32 :args ((fd :i32) (vbuf :addr) (toread :i32)) :win-ret win-int :win-args (win-hfile win-lpstr win-int) :forward "kernel32.LZRead")
(defwin32-stdcall "LZSeek" :ret :i32 :args ((fd :i32) (off :i32) (type :i32)) :win-ret win-long :win-args (win-hfile win-long win-int) :forward "kernel32.LZSeek")
(defwin32-stdcall "LZStart" :ret :i32 :args () :win-ret win-int :win-args () :forward "kernel32.LZStart")
