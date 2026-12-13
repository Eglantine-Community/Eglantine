;;;; mmdevapi.lisp - mmdevapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mmdevapi/mmdevapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mmdevapi.dll" :path "C:\\Windows\\System32\\mmdevapi.dll")

;;; STUBS (tools/winspec): 24. A stub says its name at its first call and returns 0.
(defwin32-stub "#2" :ordinal 2 :noname t)
(defwin32-stub "#3" :ordinal 3 :noname t)
(defwin32-stub "#4" :ordinal 4 :noname t)
(defwin32-stub "#5" :ordinal 5 :noname t)
(defwin32-stub "#6" :ordinal 6 :noname t)
(defwin32-stub "#7" :ordinal 7 :noname t)
(defwin32-stub "#8" :ordinal 8 :noname t)
(defwin32-stub "#9" :ordinal 9 :noname t)
(defwin32-stub "#10" :ordinal 10 :noname t)
(defwin32-stub "#11" :ordinal 11 :noname t)
(defwin32-stub "#12" :ordinal 12 :noname t)
(defwin32-stub "#13" :ordinal 13 :noname t)
(defwin32-stub "#14" :ordinal 14 :noname t)
(defwin32-stub "#15" :ordinal 15 :noname t)
(defwin32-stub "#16" :ordinal 16 :noname t)
(defwin32-stdcall "ActivateAudioInterfaceAsync" :ordinal 17 :ret :u64 :args ((wstr1 :addr) (ptr2 :addr) (ptr3 :addr) (ptr4 :addr) (ptr5 :addr)))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DriverProc" :private t :ret :i64 :args ((id :u64) (driver :addr) (msg :u32) (param1 :i64) (param2 :i64)) :win-ret win-lresult :win-args (win-dword_ptr win-handle win-uint win-lparam win-lparam))
(defwin32-stdcall "auxMessage" :private t :ret :u32 :args ((id :u32) (msg :u32) (user :u64) (param1 :u64) (param2 :u64)) :win-ret win-dword :win-args (win-uint win-uint win-dword_ptr win-dword_ptr win-dword_ptr))
(defwin32-stdcall "midMessage" :private t :ret :u32 :args ((id :u32) (msg :u32) (user :u64) (param1 :u64) (param2 :u64)) :win-ret win-dword :win-args (win-uint win-uint win-dword_ptr win-dword_ptr win-dword_ptr))
(defwin32-stdcall "modMessage" :private t :ret :u32 :args ((id :u32) (msg :u32) (user :u64) (param1 :u64) (param2 :u64)) :win-ret win-dword :win-args (win-uint win-uint win-dword_ptr win-dword_ptr win-dword_ptr))
