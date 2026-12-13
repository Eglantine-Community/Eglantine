;;;; wow64cpu.lisp - wow64cpu.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wow64cpu/wow64cpu.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wow64cpu.dll" :path "C:\\Windows\\System32\\wow64cpu.dll")

;;; STUBS (tools/winspec): 9. A stub says its name at its first call and returns 0.
(defwin32-stdcall "BTCpuGetBopCode" :ret :addr :args () :win-ret win-void* :win-args ())
(defwin32-stdcall "BTCpuGetContext" :ret :i32 :args ((thread :addr) (process :addr) (unknown :addr) (ctx :addr)) :win-ret win-ntstatus :win-args (win-handle win-handle win-void* win-i386_context*))
(defwin32-stdcall "BTCpuIsProcessorFeaturePresent" :ret :u8 :args ((feature :u32)) :win-ret win-boolean :win-args (win-uint))
(defwin32-stdcall "BTCpuProcessInit" :ret :u64 :args ())
(defwin32-stdcall "BTCpuResetToConsistentState" :ret :i32 :args ((ptrs :addr)) :win-ret win-ntstatus :win-args (win-exception_pointers*))
(defwin32-stdcall "BTCpuSetContext" :ret :i32 :args ((thread :addr) (process :addr) (unknown :addr) (ctx :addr)) :win-ret win-ntstatus :win-args (win-handle win-handle win-void* win-i386_context*))
(defwin32-stdcall "BTCpuSimulate" :ret :u64 :args ())
(defwin32-stdcall "BTCpuTurboThunkControl" :ret :i32 :args ((enable :u32)) :win-ret win-ntstatus :win-args (win-ulong))
(defwin32-stdcall "__wine_get_unix_opcode" :ret :addr :args () :win-ret win-void* :win-args ())
