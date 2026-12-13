;;;; msdmo.lisp - msdmo.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msdmo/msdmo.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msdmo.dll" :path "C:\\Windows\\System32\\msdmo.dll")

;;; STUBS (tools/winspec): 15. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DMOEnum" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (ptr4 :addr) (long5 :i64) (ptr6 :addr) (ptr7 :addr)))
(defwin32-stdcall "DMOGetName" :ret :u64 :args ((ptr1 :addr) (wstr2 :addr)))
(defwin32-stdcall "DMOGetTypes" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr) (long5 :i64) (ptr6 :addr) (ptr7 :addr)))
(defwin32-stub "DMOGuidToStrA")
(defwin32-stub "DMOGuidToStrW")
(defwin32-stdcall "DMORegister" :ret :u64 :args ((wstr1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :i64) (long5 :i64) (ptr6 :addr) (long7 :i64) (ptr8 :addr)))
(defwin32-stub "DMOStrToGuidA")
(defwin32-stub "DMOStrToGuidW")
(defwin32-stdcall "DMOUnregister" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "MoCopyMediaType" :ret :i32 :args ((pdst :addr) (psrc :addr)) :win-ret win-hresult :win-args (win-dmo_media_type* win-dmo_media_type*))
(defwin32-stdcall "MoCreateMediaType" :ret :i32 :args ((ppmedia :addr) (cb-format :u32)) :win-ret win-hresult :win-args (win-dmo_media_type** win-dword))
(defwin32-stdcall "MoDeleteMediaType" :ret :i32 :args ((pmedia :addr)) :win-ret win-hresult :win-args (win-dmo_media_type*))
(defwin32-stdcall "MoDuplicateMediaType" :ret :i32 :args ((ppdst :addr) (psrc :addr)) :win-ret win-hresult :win-args (win-dmo_media_type** win-dmo_media_type*))
(defwin32-stdcall "MoFreeMediaType" :ret :i32 :args ((pmedia :addr)) :win-ret win-hresult :win-args (win-dmo_media_type*))
(defwin32-stdcall "MoInitMediaType" :ret :i32 :args ((pmedia :addr) (cb-format :u32)) :win-ret win-hresult :win-args (win-dmo_media_type* win-dword))
