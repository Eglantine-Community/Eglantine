;;;; hlink.lisp - hlink.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/hlink/hlink.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "hlink.dll" :path "C:\\Windows\\System32\\hlink.dll")

;;; STUBS (tools/winspec): 32. A stub says its name at its first call and returns 0.
(defwin32-stdcall "HlinkCreateFromMoniker" :ordinal 3 :ret :u64 :args ((ptr1 :addr) (wstr2 :addr) (wstr3 :addr) (ptr4 :addr) (long5 :i64) (ptr6 :addr) (ptr7 :addr) (ptr8 :addr)))
(defwin32-stdcall "HlinkCreateFromString" :ordinal 4 :ret :u64 :args ((wstr1 :addr) (wstr2 :addr) (wstr3 :addr) (ptr4 :addr) (long5 :i64) (ptr6 :addr) (ptr7 :addr) (ptr8 :addr)))
(defwin32-stdcall "HlinkCreateFromData" :ordinal 5 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr) (ptr5 :addr) (ptr6 :addr)))
(defwin32-stdcall "HlinkCreateBrowseContext" :ordinal 6 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "HlinkClone" :ordinal 7 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :i64) (ptr5 :addr)))
(defwin32-stdcall "HlinkNavigateToStringReference" :ordinal 8 :ret :u64 :args ((wstr1 :addr) (wstr2 :addr) (ptr3 :addr) (long4 :i64) (ptr5 :addr) (long6 :i64) (ptr7 :addr) (ptr8 :addr) (ptr9 :addr)))
(defwin32-stdcall "HlinkOnNavigate" :ordinal 9 :ret :i32 :args ((phl-frame :addr) (phlbc :addr) (grf-hlnf :u32) (pmk-target :addr) (pwz-location :addr) (pwz-friendly-name :addr) (pu-hlid :addr)) :win-ret win-hresult :win-args (win-ihlinkframe* win-ihlinkbrowsecontext* win-dword win-imoniker* win-lpcwstr win-lpcwstr win-ulong*))
(defwin32-stdcall "HlinkNavigate" :ordinal 10 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr) (ptr5 :addr) (ptr6 :addr)))
(defwin32-stdcall "HlinkUpdateStackItem" :ordinal 11 :ret :i32 :args ((frame :addr) (bc :addr) (hlid :u32) (target :addr) (location :addr) (friendly-name :addr)) :win-ret win-hresult :win-args (win-ihlinkframe* win-ihlinkbrowsecontext* win-ulong win-imoniker* win-lpcwstr win-lpcwstr))
(defwin32-stub "HlinkOnRenameDocument" :ordinal 12)
(defwin32-stdcall "HlinkResolveMonikerForData" :ordinal 14 :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (long4 :i64) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr)))
(defwin32-stub "HlinkResolveStringForData" :ordinal 15)
(defwin32-stub "OleSaveToStreamEx" :ordinal 16)
(defwin32-stdcall "HlinkParseDisplayName" :ordinal 18 :ret :u64 :args ((ptr1 :addr) (wstr2 :addr) (long3 :i64) (ptr4 :addr) (ptr5 :addr)))
(defwin32-stdcall "HlinkQueryCreateFromData" :ordinal 20 :ret :i32 :args ((pi-data-obj :addr)) :win-ret win-hresult :win-args (win-idataobject*))
(defwin32-stub "HlinkSetSpecialReference" :ordinal 21)
(defwin32-stdcall "HlinkGetSpecialReference" :ordinal 22 :ret :i32 :args ((u-reference :u32) (ppwz-reference :addr)) :win-ret win-hresult :win-args (win-ulong win-lpwstr*))
(defwin32-stub "HlinkCreateShortcut" :ordinal 23)
(defwin32-stub "HlinkResolveShortcut" :ordinal 24)
(defwin32-stdcall "HlinkIsShortcut" :ordinal 25 :ret :i32 :args ((pwz-file-name :addr)) :win-ret win-hresult :win-args (win-lpcwstr))
(defwin32-stub "HlinkResolveShortcutToString" :ordinal 26)
(defwin32-stub "HlinkCreateShortcutFromString" :ordinal 27)
(defwin32-stub "HlinkGetValueFromParams" :ordinal 28)
(defwin32-stub "HlinkCreateShortcutFromMoniker" :ordinal 29)
(defwin32-stub "HlinkResolveShortcutToMoniker" :ordinal 30)
(defwin32-stdcall "HlinkTranslateURL" :ordinal 31 :ret :i32 :args ((pwz-url :addr) (grf-flags :u32) (ppwz-translated-url :addr)) :win-ret win-hresult :win-args (win-lpcwstr win-dword win-lpwstr*))
(defwin32-stdcall "HlinkCreateExtensionServices" :ordinal 32 :ret :u64 :args ((wstr1 :addr) (long2 :i64) (wstr3 :addr) (wstr4 :addr) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr)))
(defwin32-stub "HlinkPreprocessMoniker" :ordinal 33)
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
