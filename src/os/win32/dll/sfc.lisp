;;;; sfc.lisp - sfc.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/sfc/sfc.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "sfc.dll" :path "C:\\Windows\\System32\\sfc.dll")

;;; STUBS (tools/winspec): 16. A stub says its name at its first call and returns 0.
(defwin32-stdcall "#1" :ordinal 1 :ret :u64 :args () :forward "sfc_os.SfcInitProt" :noname t)
(defwin32-stdcall "#2" :ordinal 2 :ret :u64 :args () :forward "sfc_os.SfcTerminateWatcherThread" :noname t)
(defwin32-stdcall "#3" :ordinal 3 :ret :u32 :args ((unknown :u32)) :win-ret win-dword :win-args (win-dword) :forward "sfc_os.SfcConnectToServer" :noname t)
(defwin32-stdcall "#4" :ordinal 4 :ret :u64 :args () :forward "sfc_os.SfcClose" :noname t)
(defwin32-stdcall "#5" :ordinal 5 :ret :u64 :args () :forward "sfc_os.SfcFileException" :noname t)
(defwin32-stdcall "#6" :ordinal 6 :ret :u64 :args () :forward "sfc_os.SfcInitiateScan" :noname t)
(defwin32-stdcall "#7" :ordinal 7 :ret :u64 :args () :forward "sfc_os.SfcInstallProtectedFiles" :noname t)
(defwin32-stdcall "#8" :ordinal 8 :ret :u64 :args () :forward "sfc_os.SfpInstallCatalog" :noname t)
(defwin32-stdcall "#9" :ordinal 9 :ret :u64 :args () :forward "sfc_os.SfpDeleteCatalog" :noname t)
(defwin32-stdcall "SRSetRestorePoint" :ret :i32 :args ((restorepoint :addr) (status :addr)) :win-ret win-bool :win-args (win-restorepointinfoa* win-statemgrstatus*) :forward "sfc_os.SRSetRestorePointA")
(defwin32-stdcall "SRSetRestorePointA" :ret :i32 :args ((restorepoint :addr) (status :addr)) :win-ret win-bool :win-args (win-restorepointinfoa* win-statemgrstatus*) :forward "sfc_os.SRSetRestorePointA")
(defwin32-stdcall "SRSetRestorePointW" :ret :i32 :args ((restorepoint :addr) (status :addr)) :win-ret win-bool :win-args (win-restorepointinfow* win-statemgrstatus*) :forward "sfc_os.SRSetRestorePointW")
(defwin32-stdcall "SfcGetNextProtectedFile" :ret :i32 :args ((handle :addr) (data :addr)) :win-ret win-bool :win-args (win-handle win-protected_file_data*) :forward "sfc_os.SfcGetNextProtectedFile")
(defwin32-stdcall "SfcIsFileProtected" :ret :i32 :args ((rpc-handle :addr) (prot-file-name :addr)) :win-ret win-bool :win-args (win-handle win-lpcwstr) :forward "sfc_os.SfcIsFileProtected")
(defwin32-stdcall "SfcIsKeyProtected" :ret :i32 :args ((h-key :addr) (lp-sub-key :addr) (sam-desired :u32)) :win-ret win-bool :win-args (win-hkey win-lpcwstr win-regsam) :forward "sfc_os.SfcIsKeyProtected")
(defwin32-stdcall "SfpVerifyFile" :ret :i32 :args ((filename :addr) (error :addr) (size :u32)) :win-ret win-bool :win-args (win-lpcstr win-lpstr win-dword) :forward "sfc_os.SfpVerifyFile")
