;;;; xtajit64.lisp - xtajit64.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/xtajit64/xtajit64.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "xtajit64.dll" :path "C:\\Windows\\System32\\xtajit64.dll")

;;; STUBS (tools/winspec): 20. A stub says its name at its first call and returns 0.
(defwin32-stdcall "BTCpu64FlushInstructionCache" :ret :void :args ((addr :addr) (size :usize)) :win-ret win-void :win-args (win-void* win-size_t))
(defwin32-stdcall "BTCpu64IsProcessorFeaturePresent" :ret :u8 :args ((feature :u32)) :win-ret win-boolean :win-args (win-uint))
(defwin32-stdcall "BTCpu64NotifyMemoryDirty" :ret :void :args ((addr :addr) (size :usize)) :win-ret win-void :win-args (win-void* win-size_t))
(defwin32-stdcall "BTCpu64NotifyReadFile" :ret :void :args ((handle :addr) (addr :addr) (size :usize) (is-post :i32) (status :i32)) :win-ret win-void :win-args (win-handle win-void* win-size_t win-bool win-ntstatus))
(defwin32-extern "DispatchJump")
(defwin32-extern "RetToEntryThunk")
(defwin32-extern "ExitToX64")
(defwin32-extern "BeginSimulation")
(defwin32-stdcall "FlushInstructionCacheHeavy" :ret :void :args ((addr :addr) (size :usize)) :win-ret win-void :win-args (win-void* win-size_t))
(defwin32-stdcall "NotifyMapViewOfSection" :ret :i32 :args ((unk1 :addr) (addr :addr) (unk2 :addr) (size :usize) (alloc-type :u32) (protect :u32)) :win-ret win-ntstatus :win-args (win-void* win-void* win-void* win-size_t win-ulong win-ulong))
(defwin32-stdcall "NotifyMemoryAlloc" :ret :void :args ((addr :addr) (size :usize) (type :u32) (prot :u32) (is-post :i32) (status :i32)) :win-ret win-void :win-args (win-void* win-size_t win-ulong win-ulong win-bool win-ntstatus))
(defwin32-stdcall "NotifyMemoryFree" :ret :void :args ((addr :addr) (size :usize) (type :u32) (is-post :i32) (status :i32)) :win-ret win-void :win-args (win-void* win-size_t win-ulong win-bool win-ntstatus))
(defwin32-stdcall "NotifyMemoryProtect" :ret :void :args ((addr :addr) (size :usize) (prot :u32) (is-post :i32) (status :i32)) :win-ret win-void :win-args (win-void* win-size_t win-ulong win-bool win-ntstatus))
(defwin32-stdcall "NotifyUnmapViewOfSection" :ret :void :args ((addr :addr) (is-post :i32) (status :i32)) :win-ret win-void :win-args (win-void* win-bool win-ntstatus))
(defwin32-stdcall "ProcessInit" :ret :i32 :args () :win-ret win-ntstatus :win-args ())
(defwin32-stdcall "ProcessTerm" :ret :void :args ((handle :addr) (is-post :i32) (status :i32)) :win-ret win-void :win-args (win-handle win-bool win-ntstatus))
(defwin32-stdcall "ResetToConsistentState" :ret :void :args ((rec :addr) (context :addr) (arm-ctx :addr)) :win-ret win-void :win-args (win-exception_record* win-context* win-arm64_nt_context*))
(defwin32-stdcall "ThreadInit" :ret :i32 :args () :win-ret win-ntstatus :win-args ())
(defwin32-stdcall "ThreadTerm" :ret :void :args ((handle :addr) (exit-code :i32)) :win-ret win-void :win-args (win-handle win-long))
(defwin32-stdcall "UpdateProcessorInformation" :ret :void :args ((info :addr)) :win-ret win-void :win-args (win-system_cpu_information*))
