;;;; wintypes.lisp - wintypes.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wintypes/wintypes.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wintypes.dll" :path "C:\\Windows\\System32\\wintypes.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetActivationFactory" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stub "RoCreateNonAgilePropertySet")
(defwin32-stub "RoCreatePropertySetSerializer")
(defwin32-stub "RoGetBufferMarshaler")
(defwin32-stub "RoGetMetaDataFile")
(defwin32-stdcall "RoIsApiContractMajorVersionPresent" :ret :i32 :args ((name :addr) (major :u16) (result :addr)) :win-ret win-hresult :win-args (win-wchar* win-uint16 win-bool*))
(defwin32-stub "RoIsApiContractPresent")
(defwin32-stdcall "RoParseTypeName" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "RoResolveNamespace" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr) (ptr8 :addr)))
