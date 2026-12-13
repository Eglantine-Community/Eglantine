;;;; loadperf.lisp - loadperf.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/loadperf/loadperf.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "loadperf.dll" :path "C:\\Windows\\System32\\loadperf.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stub "BackupPerfRegistryToFileW")
(defwin32-stdcall "InstallPerfDllA" :ret :u32 :args ((computer :addr) (ini :addr) (flags :u64)) :win-ret win-dword :win-args (win-lpcstr win-lpcstr win-ulong_ptr))
(defwin32-stdcall "InstallPerfDllW" :ret :u32 :args ((computer :addr) (ini :addr) (flags :u64)) :win-ret win-dword :win-args (win-lpcwstr win-lpcwstr win-ulong_ptr))
(defwin32-stub "LoadMofFromInstalledServiceA")
(defwin32-stub "LoadMofFromInstalledServiceW")
(defwin32-stdcall "LoadPerfCounterTextStringsA" :ret :u32 :args ((cmdline :addr) (quiet :i32)) :win-ret win-dword :win-args (win-lpcstr win-bool))
(defwin32-stdcall "LoadPerfCounterTextStringsW" :ret :u32 :args ((cmdline :addr) (quiet :i32)) :win-ret win-dword :win-args (win-lpcwstr win-bool))
(defwin32-stub "RestorePerfRegistryFromFileW")
(defwin32-stub "SetServiceAsTrustedA")
(defwin32-stub "SetServiceAsTrustedW")
(defwin32-stdcall "UnloadPerfCounterTextStringsA" :ret :u32 :args ((cmdline :addr) (quiet :i32)) :win-ret win-dword :win-args (win-lpcstr win-bool))
(defwin32-stdcall "UnloadPerfCounterTextStringsW" :ret :u32 :args ((cmdline :addr) (quiet :i32)) :win-ret win-dword :win-args (win-lpcwstr win-bool))
(defwin32-stub "UpdatePerfNameFilesA")
(defwin32-stub "UpdatePerfNameFilesW")
