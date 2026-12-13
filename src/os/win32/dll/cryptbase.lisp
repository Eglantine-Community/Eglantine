;;;; cryptbase.lisp - cryptbase.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/cryptbase/cryptbase.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "cryptbase.dll" :path "C:\\Windows\\System32\\cryptbase.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stdcall "SystemFunction001" :ret :i32 :args ((data :addr) (key :addr) (output :addr)) :win-ret win-ntstatus :win-args (win-byte* win-byte* win-byte*))
(defwin32-stdcall "SystemFunction002" :ret :i32 :args ((data :addr) (key :addr) (output :addr)) :win-ret win-ntstatus :win-args (win-byte* win-byte* win-byte*))
(defwin32-stdcall "SystemFunction003" :ret :i32 :args ((key :addr) (output :addr)) :win-ret win-ntstatus :win-args (win-byte* win-byte*))
(defwin32-stdcall "SystemFunction004" :ret :i32 :args ((in :addr) (key :addr) (out :addr)) :win-ret win-ntstatus :win-args (win-struct-ustring* win-struct-ustring* win-struct-ustring*))
(defwin32-stdcall "SystemFunction005" :ret :i32 :args ((in :addr) (key :addr) (out :addr)) :win-ret win-ntstatus :win-args (win-struct-ustring* win-struct-ustring* win-struct-ustring*))
(defwin32-stub "SystemFunction028")
(defwin32-stub "SystemFunction029")
(defwin32-stub "SystemFunction034")
(defwin32-stdcall "SystemFunction036" :ret :u8 :args ((buffer :addr) (len :u32)) :win-ret win-boolean :win-args (win-void* win-ulong))
(defwin32-stdcall "SystemFunction040" :ret :i32 :args ((memory :addr) (length :u32) (flags :u32)) :win-ret win-ntstatus :win-args (win-void* win-ulong win-ulong))
(defwin32-stdcall "SystemFunction041" :ret :i32 :args ((memory :addr) (length :u32) (flags :u32)) :win-ret win-ntstatus :win-args (win-void* win-ulong win-ulong))
