;;;; query.lisp - query.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/query/query.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "query.dll" :path "C:\\Windows\\System32\\query.dll")

;;; STUBS (tools/winspec): 46. A stub says its name at its first call and returns 0.
(defwin32-stub "_AbortMerges@16")
(defwin32-stub "BeginCacheTransaction")
(defwin32-stub "BindIFilterFromStorage")
(defwin32-stub "BindIFilterFromStream")
(defwin32-stub "CIBuildQueryNode")
(defwin32-stub "CIBuildQueryTree")
(defwin32-stub "CICreateCommand")
(defwin32-stub "CIGetGlobalPropertyList")
(defwin32-stub "CIMakeICommand")
(defwin32-stub "CIRestrictionToFullTree")
(defwin32-stdcall "CIState" :ret :i32 :args ((pwcs-cat :addr) (pwcs-machine :addr) (p-ci-state :addr)) :win-ret win-hresult :win-args (win-wchar* win-wchar* win-ci_state*))
(defwin32-stub "CITextToFullTree")
(defwin32-stub "CITextToFullTreeEx")
(defwin32-stub "CITextToSelectTree")
(defwin32-stub "CITextToSelectTreeEx")
(defwin32-stub "CiSvcMain")
(defwin32-stub "CollectCIISAPIPerformanceData")
(defwin32-stub "CollectCIPerformanceData")
(defwin32-stub "CollectFILTERPerformanceData")
(defwin32-stub "CreateSecurityStore")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DoneCIISAPIPerformanceData")
(defwin32-stub "DoneCIPerformanceData")
(defwin32-stub "DoneFILTERPerformanceData")
(defwin32-stub "EndCacheTransaction")
(defwin32-stub "_ForceMasterMerge@16")
(defwin32-stub "FsCiShutdown")
(defwin32-stub "InitializeCIISAPIPerformanceData")
(defwin32-stub "InitializeCIPerformanceData")
(defwin32-stub "InitializeFILTERPerformanceData")
(defwin32-stub "_LoadBHIFilter@16")
(defwin32-stub "LoadBinaryFilter")
(defwin32-stdcall "LoadIFilter" :ret :i32 :args ((pwcs-path :addr) (p-unk-outer :addr) (pp-iunk :addr)) :win-ret win-hresult :win-args (win-wchar* win-iunknown* win-void**))
(defwin32-stub "LoadTextFilter")
(defwin32-stub "LocateCatalogs")
(defwin32-stdcall "LocateCatalogsA" :ret :i32 :args ((pwsz-scope :addr) (i-bm :u32) (pwsz-machine :addr) (pc-machine :addr) (pwsz-cat :addr) (pc-cat :addr)) :win-ret win-hresult :win-args (win-char* win-ulong win-char* win-ulong* win-char* win-ulong*))
(defwin32-stdcall "LocateCatalogsW" :ret :i32 :args ((pwsz-scope :addr) (i-bm :u32) (pwsz-machine :addr) (pc-machine :addr) (pwsz-cat :addr) (pc-cat :addr)) :win-ret win-hresult :win-args (win-wchar* win-ulong win-wchar* win-ulong* win-wchar* win-ulong*))
(defwin32-stub "SetCatalogState")
(defwin32-stub "SetupCache")
(defwin32-stub "SetupCacheEx")
(defwin32-stub "_StartFWCiSvcWork@12")
(defwin32-stub "_StopFWCiSvcWork@16")
(defwin32-stub "SvcEntry_CiSvc")
