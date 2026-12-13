;;;; wow32.lisp - wow32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wow32/wow32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wow32.dll" :path "C:\\Windows\\System32\\wow32.dll")

;;; STUBS (tools/winspec): 17. A stub says its name at its first call and returns 0.
(defwin32-stdcall "WOWGetDescriptor" :ordinal 1 :ret :u64 :args ((long1 :i64) (ptr2 :addr)))
(defwin32-stdcall "WOWCallback16" :ret :u32 :args ((long1 :u32) (long2 :u32)) :win-ret win-dword :win-args (win-dword win-dword))
(defwin32-stdcall "WOWCallback16Ex" :ret :i32 :args ((long1 :u32) (long2 :u32) (long3 :u32) (ptr4 :addr) (ptr5 :addr)) :win-ret win-bool :win-args (win-dword win-dword win-dword win-lpvoid win-lpdword))
(defwin32-stdcall "WOWDirectedYield16" :ret :void :args ((long1 :u16)) :win-ret win-void :win-args (win-word))
(defwin32-stdcall "WOWGetVDMPointer" :ret :addr :args ((long1 :u32) (long2 :u32) (long3 :i32)) :win-ret win-lpvoid :win-args (win-dword win-dword win-bool))
(defwin32-stdcall "WOWGetVDMPointerFix" :ret :addr :args ((long1 :u32) (long2 :u32) (long3 :i32)) :win-ret win-lpvoid :win-args (win-dword win-dword win-bool))
(defwin32-stdcall "WOWGetVDMPointerUnfix" :ret :void :args ((long1 :u32)) :win-ret win-void :win-args (win-dword))
(defwin32-stdcall "WOWGlobalAlloc16" :ret :u16 :args ((long1 :u16) (long2 :u32)) :win-ret win-word :win-args (win-word win-dword))
(defwin32-stdcall "WOWGlobalAllocLock16" :ret :u32 :args ((long1 :u16) (long2 :u32) (ptr3 :addr)) :win-ret win-dword :win-args (win-word win-dword win-word*))
(defwin32-stdcall "WOWGlobalFree16" :ret :u16 :args ((long1 :u16)) :win-ret win-word :win-args (win-word))
(defwin32-stdcall "WOWGlobalLock16" :ret :u32 :args ((long1 :u16)) :win-ret win-dword :win-args (win-word))
(defwin32-stdcall "WOWGlobalLockSize16" :ret :u32 :args ((long1 :u16) (ptr2 :addr)) :win-ret win-dword :win-args (win-word win-pdword))
(defwin32-stdcall "WOWGlobalUnlock16" :ret :i32 :args ((long1 :u16)) :win-ret win-bool :win-args (win-word))
(defwin32-stdcall "WOWGlobalUnlockFree16" :ret :u16 :args ((long1 :u32)) :win-ret win-word :win-args (win-dword))
(defwin32-stdcall "WOWHandle16" :ret :u16 :args ((long1 :addr) (long2 :i32)) :win-ret win-word :win-args (win-handle win-wow_handle_type))
(defwin32-stdcall "WOWHandle32" :ret :addr :args ((long1 :u16) (long2 :i32)) :win-ret win-handle :win-args (win-word win-wow_handle_type))
(defwin32-stdcall "WOWYield16" :ret :u64 :args ())
