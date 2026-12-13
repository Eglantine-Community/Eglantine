;;;; msisip.lisp - msisip.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msisip/msisip.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msisip.dll" :path "C:\\Windows\\System32\\msisip.dll")

;;; STUBS (tools/winspec): 8. A stub says its name at its first call and returns 0.
(defwin32-stdcall "MsiSIPIsMyTypeOfFile" :ordinal 5 :ret :i32 :args ((name :addr) (subject :addr)) :win-ret win-bool :win-args (win-wchar* win-guid*))
(defwin32-stdcall "MsiSIPGetSignedDataMsg" :ordinal 6 :ret :i32 :args ((p-subject-info :addr) (pdw-encoding-type :addr) (dw-index :u32) (pcb-signed-data-msg :addr) (pb-signed-data-msg :addr)) :win-ret win-bool :win-args (win-sip_subjectinfo* win-dword* win-dword win-dword* win-byte*))
(defwin32-stub "MsiSIPPutSignedDataMsg" :ordinal 7)
(defwin32-stub "MsiSIPRemoveSignedDataMsg" :ordinal 8)
(defwin32-stub "MsiSIPCreateIndirectData" :ordinal 9)
(defwin32-stub "MsiSIPVerifyIndirectData" :ordinal 10)
(defwin32-stdcall "DllRegisterServer" :ordinal 11 :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :ordinal 12 :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
