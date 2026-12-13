;;;; activeds.lisp - activeds.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/activeds/activeds.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "activeds.dll" :path "C:\\Windows\\System32\\activeds.dll")

;;; STUBS (tools/winspec): 28. A stub says its name at its first call and returns 0.
(defwin32-stdcall "ADsGetObject" :ordinal 3 :ret :u64 :args ((wstr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "ADsBuildEnumerator" :ordinal 4 :ret :i32 :args ((p-ads-container :addr) (pp-enum-variant :addr)) :win-ret win-hresult :win-args (win-iadscontainer* win-ienumvariant**))
(defwin32-stdcall "ADsFreeEnumerator" :ordinal 5 :ret :i32 :args ((p-enum-variant :addr)) :win-ret win-hresult :win-args (win-ienumvariant*))
(defwin32-stdcall "ADsEnumerateNext" :ordinal 6 :ret :i32 :args ((p-enum-variant :addr) (c-elements :u32) (pvar :addr) (pc-elements-fetched :addr)) :win-ret win-hresult :win-args (win-ienumvariant* win-ulong win-variant* win-ulong*))
(defwin32-stdcall "ADsBuildVarArrayStr" :ordinal 7 :ret :i32 :args ((str :addr) (count :u32) (var :addr)) :win-ret win-hresult :win-args (win-lpwstr* win-dword win-variant*))
(defwin32-stdcall "ADsBuildVarArrayInt" :ordinal 8 :ret :i32 :args ((values :addr) (count :u32) (var :addr)) :win-ret win-hresult :win-args (win-lpdword win-dword win-variant*))
(defwin32-stdcall "ADsOpenObject" :ordinal 9 :ret :u64 :args ((wstr1 :addr) (wstr2 :addr) (wstr3 :addr) (long4 :i64) (ptr5 :addr) (ptr6 :addr)))
(defwin32-stdcall "ADsSetLastError" :ordinal 12 :ret :void :args ((dw-err :u32) (psz-error :addr) (psz-provider :addr)) :win-ret win-void :win-args (win-dword win-lpwstr win-lpwstr))
(defwin32-stdcall "ADsGetLastError" :ordinal 13 :ret :i32 :args ((perror :addr) (errorbuf :addr) (errorbuflen :u32) (namebuf :addr) (namebuflen :u32)) :win-ret win-hresult :win-args (win-lpdword win-lpwstr win-dword win-lpwstr win-dword))
(defwin32-stdcall "AllocADsMem" :ordinal 14 :ret :addr :args ((cb :u32)) :win-ret win-lpvoid :win-args (win-dword))
(defwin32-stdcall "FreeADsMem" :ordinal 15 :ret :i32 :args ((p-mem :addr)) :win-ret win-bool :win-args (win-lpvoid))
(defwin32-stdcall "ReallocADsMem" :ordinal 16 :ret :addr :args ((p-old-mem :addr) (cb-old :u32) (cb-new :u32)) :win-ret win-lpvoid :win-args (win-lpvoid win-dword win-dword))
(defwin32-stdcall "AllocADsStr" :ordinal 17 :ret :addr :args ((p-str :addr)) :win-ret win-lpwstr :win-args (win-lpwstr))
(defwin32-stdcall "FreeADsStr" :ordinal 18 :ret :i32 :args ((p-str :addr)) :win-ret win-bool :win-args (win-lpwstr))
(defwin32-stdcall "ReallocADsStr" :ordinal 19 :ret :i32 :args ((pp-str :addr) (p-str :addr)) :win-ret win-bool :win-args (win-lpwstr* win-lpwstr))
(defwin32-stdcall "ADsEncodeBinaryData" :ordinal 20 :ret :i32 :args ((pb-src-data :addr) (dw-src-len :u32) (ppsz-dest-data :addr)) :win-ret win-hresult :win-args (win-pbyte win-dword win-lpwstr*))
(defwin32-stub "PropVariantToAdsType" :ordinal 21)
(defwin32-stub "AdsTypeToPropVariant" :ordinal 22)
(defwin32-stub "AdsFreeAdsValues" :ordinal 23)
(defwin32-stub "ADsDecodeBinaryData" :ordinal 24)
(defwin32-stub "AdsTypeToPropVariant2" :ordinal 25)
(defwin32-stub "PropVariantToAdsType2" :ordinal 26)
(defwin32-stub "ConvertSecDescriptorToVariant" :ordinal 27)
(defwin32-stub "ConvertSecurityDescriptorToSecDes" :ordinal 28)
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
