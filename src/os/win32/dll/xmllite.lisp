;;;; xmllite.lisp - xmllite.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/xmllite/xmllite.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "xmllite.dll" :path "C:\\Windows\\System32\\xmllite.dll")

;;; STUBS (tools/winspec): 6. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CreateXmlReader" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "CreateXmlReaderInputWithEncodingCodePage" :ret :i32 :args ((stream :addr) (imalloc :addr) (codepage :u32) (hint :i32) (base-uri :addr) (input :addr)) :win-ret win-hresult :win-args (win-iunknown* win-imalloc* win-uint win-bool win-wchar* win-ixmlreaderinput**))
(defwin32-stdcall "CreateXmlReaderInputWithEncodingName" :ret :i32 :args ((stream :addr) (imalloc :addr) (encoding :addr) (hint :i32) (base-uri :addr) (input :addr)) :win-ret win-hresult :win-args (win-iunknown* win-imalloc* win-wchar* win-bool win-wchar* win-ixmlreaderinput**))
(defwin32-stdcall "CreateXmlWriter" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "CreateXmlWriterOutputWithEncodingCodePage" :ret :i32 :args ((stream :addr) (imalloc :addr) (codepage :u32) (out :addr)) :win-ret win-hresult :win-args (win-iunknown* win-imalloc* win-uint win-ixmlwriteroutput**))
(defwin32-stdcall "CreateXmlWriterOutputWithEncodingName" :ret :i32 :args ((stream :addr) (imalloc :addr) (encoding :addr) (out :addr)) :win-ret win-hresult :win-args (win-iunknown* win-imalloc* win-wchar* win-ixmlwriteroutput**))
