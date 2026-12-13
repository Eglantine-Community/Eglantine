;;;; rstrtmgr.lisp - rstrtmgr.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/rstrtmgr/rstrtmgr.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "rstrtmgr.dll" :path "C:\\Windows\\System32\\rstrtmgr.dll")

;;; STUBS (tools/winspec): 12. A stub says its name at its first call and returns 0.
(defwin32-stdcall "RmAddFilter" :ret :u32 :args ((handle :u32) (module-name :addr) (process :addr) (service-short-name :addr) (filter :i32)) :win-ret win-dword :win-args (win-dword win-lpcwstr win-rm_unique_process* win-lpcwstr win-rm_filter_action))
(defwin32-stub "RmCancelCurrentTask")
(defwin32-stdcall "RmEndSession" :ret :u32 :args ((handle :u32)) :win-ret win-dword :win-args (win-dword))
(defwin32-stub "RmGetFilterList")
(defwin32-stdcall "RmGetList" :ret :u32 :args ((dw-session-handle :u32) (pn-proc-info-needed :addr) (pn-proc-info :addr) (rg-affected-apps :addr) (lpdw-reboot-reasons :addr)) :win-ret win-dword :win-args (win-dword win-uint* win-uint* win-rm_process_info** win-lpdword))
(defwin32-stub "RmJoinSession")
(defwin32-stdcall "RmRegisterResources" :ret :u32 :args ((dw-session-handle :u32) (n-files :u32) (rgs-filenames :addr) (n-applications :u32) (rg-applications :addr) (n-services :u32) (rgs-service-names :addr)) :win-ret win-dword :win-args (win-dword win-uint win-lpcwstr* win-uint win-rm_unique_process* win-uint win-lpcwstr*))
(defwin32-stdcall "RmRemoveFilter" :ret :u32 :args ((handle :u32) (module-name :addr) (process :addr) (service-short-name :addr)) :win-ret win-dword :win-args (win-dword win-lpcwstr win-rm_unique_process* win-lpcwstr))
(defwin32-stub "RmReserveHeap")
(defwin32-stdcall "RmRestart" :ret :u32 :args ((handle :u32) (flags :u32) (status :addr)) :win-ret win-dword :win-args (win-dword win-dword win-rm_write_status_callback))
(defwin32-stdcall "RmShutdown" :ret :u32 :args ((handle :u32) (flags :u32) (status :addr)) :win-ret win-dword :win-args (win-dword win-ulong win-rm_write_status_callback))
(defwin32-stdcall "RmStartSession" :ret :u32 :args ((sessionhandle :addr) (flags :u32) (sessionkey :addr)) :win-ret win-dword :win-args (win-dword* win-dword win-wchar*))
