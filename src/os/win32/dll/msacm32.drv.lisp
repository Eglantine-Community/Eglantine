;;;; msacm32.drv.lisp - msacm32.drv, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msacm32.drv/msacm32.drv.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msacm32.drv" :path "C:\\Windows\\System32\\msacm32.drv")

;;; STUBS (tools/winspec): 3. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DriverProc" :private t :ret :i64 :args ((dw-dev-id :u64) (h-driv :addr) (w-msg :u32) (dw-param1 :i64) (dw-param2 :i64)) :win-ret win-lresult :win-args (win-dword_ptr win-hdrvr win-uint win-lparam win-lparam))
(defwin32-stdcall "widMessage" :private t :ret :u32 :args ((w-dev-id :u16) (w-msg :u16) (dw-user :u64) (dw-param1 :u64) (dw-param2 :u64)) :win-ret win-dword :win-args (win-word win-word win-dword_ptr win-dword_ptr win-dword_ptr))
(defwin32-stdcall "wodMessage" :private t :ret :u32 :args ((w-dev-id :u32) (w-msg :u32) (dw-user :u64) (dw-param1 :u64) (dw-param2 :u64)) :win-ret win-dword :win-args (win-uint win-uint win-dword_ptr win-dword_ptr win-dword_ptr))
