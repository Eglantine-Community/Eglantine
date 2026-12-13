;;;; version.lisp - version.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/version/version.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "version.dll" :path "C:\\Windows\\System32\\version.dll")

;;; STUBS (tools/winspec): 16. A stub says its name at its first call and returns 0.
(defwin32-stdcall "GetFileVersionInfoA" :ret :i32 :args ((str1 :addr) (long2 :u32) (long3 :u32) (ptr4 :addr)) :win-ret win-bool :win-args (win-lpcstr win-dword win-dword win-lpvoid))
(defwin32-stdcall "GetFileVersionInfoExA" :ret :i32 :args ((long1 :u32) (str2 :addr) (long3 :u32) (long4 :u32) (ptr5 :addr)) :win-ret win-bool :win-args (win-dword win-lpcstr win-dword win-dword win-lpvoid))
(defwin32-stdcall "GetFileVersionInfoExW" :ret :i32 :args ((long1 :u32) (wstr2 :addr) (long3 :u32) (long4 :u32) (ptr5 :addr)) :win-ret win-bool :win-args (win-dword win-lpcwstr win-dword win-dword win-lpvoid))
(defwin32-stdcall "GetFileVersionInfoSizeA" :ret :u32 :args ((str1 :addr) (ptr2 :addr)) :win-ret win-dword :win-args (win-lpcstr win-lpdword))
(defwin32-stdcall "GetFileVersionInfoSizeExA" :ret :u32 :args ((long1 :u32) (str2 :addr) (ptr3 :addr)) :win-ret win-dword :win-args (win-dword win-lpcstr win-lpdword))
(defwin32-stdcall "GetFileVersionInfoSizeExW" :ret :u32 :args ((long1 :u32) (wstr2 :addr) (ptr3 :addr)) :win-ret win-dword :win-args (win-dword win-lpcwstr win-lpdword))
(defwin32-stdcall "GetFileVersionInfoSizeW" :ret :u32 :args ((wstr1 :addr) (ptr2 :addr)) :win-ret win-dword :win-args (win-lpcwstr win-lpdword))
(defwin32-stdcall "GetFileVersionInfoW" :ret :i32 :args ((wstr1 :addr) (long2 :u32) (long3 :u32) (ptr4 :addr)) :win-ret win-bool :win-args (win-lpcwstr win-dword win-dword win-lpvoid))
(defwin32-stdcall "VerFindFileA" :ret :u32 :args ((long1 :u32) (str2 :addr) (str3 :addr) (str4 :addr) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr) (ptr8 :addr)) :win-ret win-dword :win-args (win-dword win-lpcstr win-lpcstr win-lpcstr win-lpstr win-puint win-lpstr win-puint))
(defwin32-stdcall "VerFindFileW" :ret :u32 :args ((long1 :u32) (wstr2 :addr) (wstr3 :addr) (wstr4 :addr) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr) (ptr8 :addr)) :win-ret win-dword :win-args (win-dword win-lpcwstr win-lpcwstr win-lpcwstr win-lpwstr win-puint win-lpwstr win-puint))
(defwin32-stdcall "VerInstallFileA" :ret :u32 :args ((flags :u32) (srcfilename :addr) (destfilename :addr) (srcdir :addr) (destdir :addr) (curdir :addr) (tmpfile :addr) (tmpfilelen :addr)) :win-ret win-dword :win-args (win-dword win-lpcstr win-lpcstr win-lpcstr win-lpcstr win-lpcstr win-lpstr win-puint))
(defwin32-stdcall "VerInstallFileW" :ret :u32 :args ((flags :u32) (srcfilename :addr) (destfilename :addr) (srcdir :addr) (destdir :addr) (curdir :addr) (tmpfile :addr) (tmpfilelen :addr)) :win-ret win-dword :win-args (win-dword win-lpcwstr win-lpcwstr win-lpcwstr win-lpcwstr win-lpcwstr win-lpwstr win-puint))
(defwin32-stdcall "VerLanguageNameA" :ret :u32 :args ((long1 :u32) (str2 :addr) (long3 :u32)) :win-ret win-dword :win-args (win-dword win-lpstr win-dword) :forward "kernel32.VerLanguageNameA")
(defwin32-stdcall "VerLanguageNameW" :ret :u32 :args ((long1 :u32) (wstr2 :addr) (long3 :u32)) :win-ret win-dword :win-args (win-dword win-lpwstr win-dword) :forward "kernel32.VerLanguageNameW")
(defwin32-stdcall "VerQueryValueA" :ret :i32 :args ((ptr1 :addr) (str2 :addr) (ptr3 :addr) (ptr4 :addr)) :win-ret win-bool :win-args (win-lpcvoid win-lpcstr win-lpvoid* win-puint))
(defwin32-stdcall "VerQueryValueW" :ret :i32 :args ((ptr1 :addr) (wstr2 :addr) (ptr3 :addr) (ptr4 :addr)) :win-ret win-bool :win-args (win-lpcvoid win-lpcwstr win-lpvoid* win-puint))
