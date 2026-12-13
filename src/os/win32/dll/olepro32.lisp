;;;; olepro32.lisp - olepro32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/olepro32/olepro32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "olepro32.dll" :path "C:\\Windows\\System32\\olepro32.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stdcall "OleIconToCursor" :ordinal 248 :ret :addr :args ((hinst-exe :addr) (h-icon :addr)) :win-ret win-hcursor :win-args (win-hinstance win-hicon) :forward "oleaut32.OleIconToCursor")
(defwin32-stdcall "OleCreatePropertyFrameIndirect" :ordinal 249 :ret :i32 :args ((lp-params :addr)) :win-ret win-hresult :win-args (win-lpocpfiparams) :forward "oleaut32.OleCreatePropertyFrameIndirect")
(defwin32-stdcall "OleCreatePropertyFrame" :ordinal 250 :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (ptr4 :addr) (long5 :i64) (ptr6 :addr) (long7 :i64) (ptr8 :addr) (ptr9 :addr) (long10 :i64) (ptr11 :addr)) :forward "oleaut32.OleCreatePropertyFrame")
(defwin32-stdcall "OleLoadPicture" :ordinal 251 :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (ptr4 :addr) (ptr5 :addr)) :forward "oleaut32.OleLoadPicture")
(defwin32-stdcall "OleCreatePictureIndirect" :ordinal 252 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr)) :forward "oleaut32.OleCreatePictureIndirect")
(defwin32-stdcall "OleCreateFontIndirect" :ordinal 253 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)) :forward "oleaut32.OleCreateFontIndirect")
(defwin32-stdcall "OleTranslateColor" :ordinal 254 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64)) :forward "oleaut32.OleTranslateColor")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
