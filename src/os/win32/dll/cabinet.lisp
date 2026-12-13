;;;; cabinet.lisp - cabinet.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/cabinet/cabinet.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "cabinet.dll" :path "C:\\Windows\\System32\\cabinet.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stub "GetDllVersion" :ordinal 1)
(defwin32-stdcall "DllGetVersion" :ordinal 2 :private t :ret :void :args ((info :addr)) :win-ret win-void :win-args (win-cabinetdllversioninfo*))
(defwin32-stdcall "Extract" :ordinal 3 :ret :i32 :args ((dest :addr) (sz-cab-name :addr)) :win-ret win-hresult :win-args (win-session* win-lpcstr))
(defwin32-stub "DeleteExtractedFiles" :ordinal 4)
(defwin32-cdecl "FCICreate" :ordinal 10 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (ptr4 :addr) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr) (ptr8 :addr) (ptr9 :addr) (ptr10 :addr) (ptr11 :addr) (ptr12 :addr) (ptr13 :addr)))
(defwin32-cdecl "FCIAddFile" :ordinal 11 :ret :i32 :args ((hfci :addr) (psz-source-file :addr) (psz-file-name :addr) (f-execute :i32) (pfnfcignc :addr) (pfnfcis :addr) (pfnfcigoi :addr) (type-compress :u16)) :win-ret win-bool :win-args (win-hfci win-char* win-char* win-bool win-pfnfcigetnextcabinet win-pfnfcistatus win-pfnfcigetopeninfo win-tcomp))
(defwin32-cdecl "FCIFlushFolder" :ordinal 12 :ret :i32 :args ((hfci :addr) (pfnfcignc :addr) (pfnfcis :addr)) :win-ret win-bool :win-args (win-hfci win-pfnfcigetnextcabinet win-pfnfcistatus))
(defwin32-cdecl "FCIFlushCabinet" :ordinal 13 :ret :i32 :args ((hfci :addr) (f-get-next-cab :i32) (pfnfcignc :addr) (pfnfcis :addr)) :win-ret win-bool :win-args (win-hfci win-bool win-pfnfcigetnextcabinet win-pfnfcistatus))
(defwin32-cdecl "FCIDestroy" :ordinal 14 :ret :i32 :args ((hfci :addr)) :win-ret win-bool :win-args (win-hfci))
(defwin32-cdecl "FDICreate" :ordinal 20 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (ptr4 :addr) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr) (long8 :i64) (ptr9 :addr)))
(defwin32-cdecl "FDIIsCabinet" :ordinal 21 :ret :i32 :args ((hfdi :addr) (hf :i64) (pfdici :addr)) :win-ret win-bool :win-args (win-hfdi win-int_ptr win-pfdicabinetinfo))
(defwin32-cdecl "FDICopy" :ordinal 22 :ret :i32 :args ((hfdi :addr) (psz-cabinet :addr) (psz-cab-path :addr) (flags :i32) (pfnfdin :addr) (pfnfdid :addr) (pv-user :addr)) :win-ret win-bool :win-args (win-hfdi win-char* win-char* win-int win-pfnfdinotify win-pfnfdidecrypt win-void*))
(defwin32-cdecl "FDIDestroy" :ordinal 23 :ret :i32 :args ((hfdi :addr)) :win-ret win-bool :win-args (win-hfdi))
(defwin32-cdecl "FDITruncateCabinet" :ordinal 24 :ret :i32 :args ((hfdi :addr) (psz-cabinet-name :addr) (i-folder-to-delete :u16)) :win-ret win-bool :win-args (win-hfdi win-char* win-ushort))
