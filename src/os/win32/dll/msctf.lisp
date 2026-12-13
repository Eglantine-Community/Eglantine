;;;; msctf.lisp - msctf.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/msctf/msctf.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "msctf.dll" :path "C:\\Windows\\System32\\msctf.dll")

;;; STUBS (tools/winspec): 34. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "SetInputScope" :ret :u64 :args ((long1 :i64) (long2 :i64)))
(defwin32-stub "SetInputScopeXML")
(defwin32-stdcall "SetInputScopes" :ret :i32 :args ((hwnd :addr) (p-input-scopes :addr) (c-input-scopes :u32) (ppsz-phrase-list :addr) (c-phrases :u32) (psz-reg-exp :addr) (psz-srgs :addr)) :win-ret win-hresult :win-args (win-hwnd win-inputscope* win-uint win-wchar** win-uint win-wchar* win-wchar*))
(defwin32-stub "TF_CUASAppFix")
(defwin32-stub "TF_CheckThreadInputIdle")
(defwin32-stub "TF_ClearLangBarAddIns")
(defwin32-stub "TF_CreateCategoryMgr")
(defwin32-stub "TF_CreateCicLoadMutex")
(defwin32-stub "TF_CreateDisplayAttributeMgr")
(defwin32-stdcall "TF_CreateInputProcessorProfiles" :ret :i32 :args ((ppipr :addr)) :win-ret win-hresult :win-args (win-itfinputprocessorprofiles**))
(defwin32-stdcall "TF_CreateLangBarItemMgr" :ret :i32 :args ((pplbim :addr)) :win-ret win-hresult :win-args (win-itflangbaritemmgr**))
(defwin32-stdcall "TF_CreateLangBarMgr" :ret :i32 :args ((pppbm :addr)) :win-ret win-hresult :win-args (win-itflangbarmgr**))
(defwin32-stdcall "TF_CreateThreadMgr" :ret :i32 :args ((pptim :addr)) :win-ret win-hresult :win-args (win-itfthreadmgr**))
(defwin32-stub "TF_DllDetachInOther")
(defwin32-stub "TF_GetGlobalCompartment")
(defwin32-stub "TF_GetInputScope")
(defwin32-stub "TF_GetLangIcon")
(defwin32-stub "TF_GetMlngHKL")
(defwin32-stub "TF_GetMlngIconIndex")
(defwin32-stub "TF_GetThreadFlags")
(defwin32-stdcall "TF_GetThreadMgr" :ret :i32 :args ((pptim :addr)) :win-ret win-hresult :win-args (win-itfthreadmgr**))
(defwin32-stub "TF_InatExtractIcon")
(defwin32-stdcall "TF_InitMlngInfo" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "TF_InitSystem")
(defwin32-stub "TF_InvalidAssemblyListCache")
(defwin32-stdcall "TF_InvalidAssemblyListCacheIfExist" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "TF_IsCtfmonRunning")
(defwin32-stub "TF_IsInMarshaling")
(defwin32-stub "TF_MlngInfoCount")
(defwin32-stub "TF_RunInputCPL")
