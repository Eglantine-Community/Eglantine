;;;; prntvpt.lisp - prntvpt.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/prntvpt/prntvpt.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "prntvpt.dll" :path "C:\\Windows\\System32\\prntvpt.dll")

;;; STUBS (tools/winspec): 27. A stub says its name at its first call and returns 0.
(defwin32-stdcall "PTQuerySchemaVersionSupport" :ret :i32 :args ((printer :addr) (version :addr)) :win-ret win-hresult :win-args (win-pcwstr win-dword*))
(defwin32-stdcall "PTOpenProvider" :ret :i32 :args ((printer :addr) (version :u32) (provider :addr)) :win-ret win-hresult :win-args (win-pcwstr win-dword win-hptprovider*))
(defwin32-stdcall "PTOpenProviderEx" :ret :i32 :args ((printer :addr) (max-version :u32) (pref-version :u32) (provider :addr) (used-version :addr)) :win-ret win-hresult :win-args (win-wchar* win-dword win-dword win-hptprovider* win-dword*))
(defwin32-stdcall "PTCloseProvider" :ret :i32 :args ((provider :addr)) :win-ret win-hresult :win-args (win-hptprovider))
(defwin32-stdcall "BindPTProviderThunk" :ret :i32 :args ((printer :addr) (max-version :u32) (pref-version :u32) (provider :addr) (used-version :addr)) :win-ret win-hresult :win-args (win-wchar* win-dword win-dword win-hptprovider* win-dword*))
(defwin32-stdcall "PTGetPrintCapabilities" :ret :i32 :args ((provider :addr) (stream :addr) (caps :addr) (error :addr)) :win-ret win-hresult :win-args (win-hptprovider win-istream* win-istream* win-bstr*))
(defwin32-stdcall "PTMergeAndValidatePrintTicket" :ret :i32 :args ((provider :addr) (base :addr) (delta :addr) (scope :i32) (result :addr) (error :addr)) :win-ret win-hresult :win-args (win-hptprovider win-istream* win-istream* win-eprintticketscope win-istream* win-bstr*))
(defwin32-stdcall "PTConvertPrintTicketToDevMode" :ret :i32 :args ((provider :addr) (stream :addr) (type :i32) (scope :i32) (size :addr) (dm :addr) (error :addr)) :win-ret win-hresult :win-args (win-hptprovider win-istream* win-edefaultdevmodetype win-eprintticketscope win-ulong* win-pdevmodew* win-bstr*))
(defwin32-stdcall "PTConvertDevModeToPrintTicket" :ret :i32 :args ((provider :addr) (size :u32) (dm :addr) (scope :i32) (stream :addr)) :win-ret win-hresult :win-args (win-hptprovider win-ulong win-pdevmodew win-eprintticketscope win-istream*))
(defwin32-stdcall "PTReleaseMemory" :ret :i32 :args ((mem :addr)) :win-ret win-hresult :win-args (win-pvoid))
(defwin32-stdcall "ConvertDevModeToPrintTicketThunk2" :ret :i32 :args ((provider :addr) (dm :addr) (size :u32) (scope :i32) (ticket :addr) (length :addr)) :win-ret win-hresult :win-args (win-hptprovider win-byte* win-ulong win-eprintticketscope win-byte** win-int*))
(defwin32-stub "ConvertDevModeToPrintTicketThunk")
(defwin32-stdcall "ConvertPrintTicketToDevModeThunk2" :ret :i32 :args ((provider :addr) (ticket :addr) (ticket-size :u32) (type :i32) (scope :i32) (dm :addr) (size :addr) (error :addr)) :win-ret win-hresult :win-args (win-hptprovider win-byte* win-ulong win-edefaultdevmodetype win-eprintticketscope win-byte** win-ulong* win-bstr*))
(defwin32-stub "ConvertPrintTicketToDevModeThunk")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetClassObject")
(defwin32-stdcall "DllMain" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "GetDeviceDefaultPrintTicketThunk")
(defwin32-stub "GetDeviceNamespacesThunk")
(defwin32-stdcall "GetPrintCapabilitiesThunk2" :ret :i32 :args ((provider :addr) (ticket :addr) (ticket-size :i32) (print-caps :addr) (print-caps-length :addr) (error :addr)) :win-ret win-hresult :win-args (win-hptprovider win-byte* win-int win-byte** win-int* win-bstr*))
(defwin32-stub "GetPrintCapabilitiesThunk")
(defwin32-stub "GetSchemaVersionThunk")
(defwin32-stub "MergeAndValidatePrintTicketThunk2")
(defwin32-stub "MergeAndValidatePrintTicketThunk")
(defwin32-stdcall "UnbindPTProviderThunk" :ret :i32 :args ((provider :addr)) :win-ret win-hresult :win-args (win-hptprovider))
