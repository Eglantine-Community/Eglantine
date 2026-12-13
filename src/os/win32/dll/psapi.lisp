;;;; psapi.lisp - psapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/psapi/psapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "psapi.dll" :path "C:\\Windows\\System32\\psapi.dll")

;;; STUBS (tools/winspec): 27. A stub says its name at its first call and returns 0.
(defwin32-stdcall "EmptyWorkingSet" :ret :i32 :args ((long1 :addr)) :win-ret win-bool :win-args (win-handle))
(defwin32-stdcall "EnumDeviceDrivers" :ret :i32 :args ((ptr1 :addr) (long2 :u32) (ptr3 :addr)) :win-ret win-bool :win-args (win-lpvoid* win-dword win-lpdword))
(defwin32-stdcall "EnumPageFilesA" :ret :i32 :args ((ptr1 :addr) (ptr2 :addr)) :win-ret win-bool :win-args (win-penum_page_file_callbacka win-lpvoid))
(defwin32-stdcall "EnumPageFilesW" :ret :i32 :args ((ptr1 :addr) (ptr2 :addr)) :win-ret win-bool :win-args (win-penum_page_file_callbackw win-lpvoid))
(defwin32-stdcall "EnumProcessModules" :ret :i32 :args ((long1 :addr) (ptr2 :addr) (long3 :u32) (ptr4 :addr)) :win-ret win-bool :win-args (win-handle win-hmodule* win-dword win-lpdword))
(defwin32-stdcall "EnumProcessModulesEx" :ret :i32 :args ((long1 :addr) (ptr2 :addr) (long3 :u32) (ptr4 :addr) (long5 :u32)) :win-ret win-bool :win-args (win-handle win-hmodule* win-dword win-lpdword win-dword))
(defwin32-stdcall "EnumProcesses" :ret :i32 :args ((ptr1 :addr) (long2 :u32) (ptr3 :addr)) :win-ret win-bool :win-args (win-dword* win-dword win-dword*))
(defwin32-stdcall "GetDeviceDriverBaseNameA" :ret :u32 :args ((ptr1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-dword :win-args (win-lpvoid win-lpstr win-dword))
(defwin32-stdcall "GetDeviceDriverBaseNameW" :ret :u32 :args ((ptr1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-dword :win-args (win-lpvoid win-lpwstr win-dword))
(defwin32-stdcall "GetDeviceDriverFileNameA" :ret :u32 :args ((ptr1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-dword :win-args (win-lpvoid win-lpstr win-dword))
(defwin32-stdcall "GetDeviceDriverFileNameW" :ret :u32 :args ((ptr1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-dword :win-args (win-lpvoid win-lpwstr win-dword))
(defwin32-stdcall "GetMappedFileNameA" :ret :u32 :args ((long1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-dword :win-args (win-handle win-lpvoid win-lpstr win-dword))
(defwin32-stdcall "GetMappedFileNameW" :ret :u32 :args ((long1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-dword :win-args (win-handle win-lpvoid win-lpwstr win-dword))
(defwin32-stdcall "GetModuleBaseNameA" :ret :u32 :args ((long1 :addr) (long2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-dword :win-args (win-handle win-hmodule win-lpstr win-dword))
(defwin32-stdcall "GetModuleBaseNameW" :ret :u32 :args ((long1 :addr) (long2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-dword :win-args (win-handle win-hmodule win-lpwstr win-dword))
(defwin32-stdcall "GetModuleFileNameExA" :ret :u32 :args ((long1 :addr) (long2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-dword :win-args (win-handle win-hmodule win-lpstr win-dword))
(defwin32-stdcall "GetModuleFileNameExW" :ret :u32 :args ((long1 :addr) (long2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-dword :win-args (win-handle win-hmodule win-lpwstr win-dword))
(defwin32-stdcall "GetModuleInformation" :ret :i32 :args ((long1 :addr) (long2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-bool :win-args (win-handle win-hmodule win-lpmoduleinfo win-dword))
(defwin32-stdcall "GetPerformanceInfo" :ret :i32 :args ((ptr1 :addr) (long2 :u32)) :win-ret win-bool :win-args (win-pperformance_information win-dword))
(defwin32-stdcall "GetProcessImageFileNameA" :ret :u32 :args ((long1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-dword :win-args (win-handle win-lpstr win-dword))
(defwin32-stdcall "GetProcessImageFileNameW" :ret :u32 :args ((long1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-dword :win-args (win-handle win-lpwstr win-dword))
(defwin32-stdcall "GetProcessMemoryInfo" :ret :i32 :args ((long1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-bool :win-args (win-handle win-pprocess_memory_counters win-dword))
(defwin32-stdcall "GetWsChanges" :ret :i32 :args ((long1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-bool :win-args (win-handle win-ppsapi_ws_watch_information win-dword))
(defwin32-stdcall "GetWsChangesEx" :ret :i32 :args ((long1 :addr) (ptr2 :addr) (ptr3 :addr)) :win-ret win-bool :win-args (win-handle win-psapi_ws_watch_information_ex* win-dword*))
(defwin32-stdcall "InitializeProcessForWsWatch" :ret :i32 :args ((long1 :addr)) :win-ret win-bool :win-args (win-handle))
(defwin32-stdcall "QueryWorkingSet" :ret :i32 :args ((long1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-bool :win-args (win-handle win-pvoid win-dword))
(defwin32-stdcall "QueryWorkingSetEx" :ret :i32 :args ((long1 :addr) (ptr2 :addr) (long3 :u32)) :win-ret win-bool :win-args (win-handle win-pvoid win-dword))
