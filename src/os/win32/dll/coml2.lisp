;;;; coml2.lisp - coml2.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/coml2/coml2.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "coml2.dll" :path "C:\\Windows\\System32\\coml2.dll")

;;; STUBS (tools/winspec): 33. A stub says its name at its first call and returns 0.
(defwin32-stub "#1" :ordinal 1 :noname t)
(defwin32-stub "#2" :ordinal 2 :noname t)
(defwin32-stub "#3" :ordinal 3 :noname t)
(defwin32-stub "#4" :ordinal 4 :noname t)
(defwin32-stub "#5" :ordinal 5 :noname t)
(defwin32-stub "#6" :ordinal 6 :noname t)
(defwin32-stub "#7" :ordinal 7 :noname t)
(defwin32-stub "#8" :ordinal 8 :noname t)
(defwin32-stub "#11" :ordinal 11 :noname t)
(defwin32-stub "#12" :ordinal 12 :noname t)
(defwin32-stub "Coml2DllGetClassObject")
(defwin32-stdcall "CreateILockBytesOnHGlobal" :ret :i32 :args ((global :addr) (delete-on-release :i32) (ret :addr)) :win-ret win-hresult :win-args (win-hglobal win-bool win-ilockbytes**))
(defwin32-stub "DllGetClassObject")
(defwin32-stdcall "FmtIdToPropStgName" :ret :u64 :args ((ptr1 :addr) (wstr2 :addr)))
(defwin32-stdcall "GetConvertStg" :ret :i32 :args ((stg :addr)) :win-ret win-hresult :win-args (win-istorage*))
(defwin32-stdcall "GetHGlobalFromILockBytes" :ret :i32 :args ((iface :addr) (phglobal :addr)) :win-ret win-hresult :win-args (win-ilockbytes* win-hglobal*))
(defwin32-stdcall "PropStgNameToFmtId" :ret :u64 :args ((wstr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "ReadClassStg" :ret :i32 :args ((pstg :addr) (pclsid :addr)) :win-ret win-hresult :win-args (win-istorage* win-clsid*))
(defwin32-stdcall "ReadClassStm" :ret :i32 :args ((p-stm :addr) (pclsid :addr)) :win-ret win-hresult :win-args (win-istream* win-clsid*))
(defwin32-stub "StgCreateDocfile")
(defwin32-stub "StgCreateDocfileOnILockBytes")
(defwin32-stdcall "StgCreatePropSetStg" :ret :i32 :args ((pstg :addr) (reserved :u32) (propset :addr)) :win-ret win-hresult :win-args (win-istorage* win-dword win-ipropertysetstorage**))
(defwin32-stub "StgCreatePropStg")
(defwin32-stub "StgCreateStorageEx")
(defwin32-stdcall "StgIsStorageFile" :ret :u64 :args ((wstr1 :addr)))
(defwin32-stdcall "StgIsStorageILockBytes" :ret :i32 :args ((plkbyt :addr)) :win-ret win-hresult :win-args (win-ilockbytes*))
(defwin32-stub "StgOpenPropStg")
(defwin32-stub "StgOpenStorage")
(defwin32-stub "StgOpenStorageEx")
(defwin32-stub "StgOpenStorageOnILockBytes")
(defwin32-stub "StgSetTimes")
(defwin32-stdcall "WriteClassStg" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "WriteClassStm" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
