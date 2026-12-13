;;;; sfc_os.lisp - sfc_os.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/sfc_os/sfc_os.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "sfc_os.dll" :path "C:\\Windows\\System32\\sfc_os.dll")

;;; STUBS (tools/winspec): 18. A stub says its name at its first call and returns 0.
(defwin32-stub "BeginFileMapEnumeration")
(defwin32-stub "CloseFileMapEnumeration")
(defwin32-stub "GetNextFileMapContent")
(defwin32-stdcall "SRSetRestorePointA" :ret :i32 :args ((restorepoint :addr) (status :addr)) :win-ret win-bool :win-args (win-restorepointinfoa* win-statemgrstatus*))
(defwin32-stdcall "SRSetRestorePointW" :ret :i32 :args ((restorepoint :addr) (status :addr)) :win-ret win-bool :win-args (win-restorepointinfow* win-statemgrstatus*))
(defwin32-stub "SfcClose")
(defwin32-stdcall "SfcConnectToServer" :ret :u32 :args ((unknown :u32)) :win-ret win-dword :win-args (win-dword))
(defwin32-stub "SfcFileException")
(defwin32-stdcall "SfcGetNextProtectedFile" :ret :i32 :args ((handle :addr) (data :addr)) :win-ret win-bool :win-args (win-handle win-protected_file_data*))
(defwin32-stub "SfcInitProt")
(defwin32-stub "SfcInitiateScan")
(defwin32-stub "SfcInstallProtectedFiles")
(defwin32-stdcall "SfcIsFileProtected" :ret :i32 :args ((rpc-handle :addr) (prot-file-name :addr)) :win-ret win-bool :win-args (win-handle win-lpcwstr))
(defwin32-stdcall "SfcIsKeyProtected" :ret :i32 :args ((h-key :addr) (lp-sub-key :addr) (sam-desired :u32)) :win-ret win-bool :win-args (win-hkey win-lpcwstr win-regsam))
(defwin32-stub "SfcTerminateWatcherThread")
(defwin32-stub "SfpDeleteCatalog")
(defwin32-stub "SfpInstallCatalog")
(defwin32-stdcall "SfpVerifyFile" :ret :i32 :args ((filename :addr) (error :addr) (size :u32)) :win-ret win-bool :win-args (win-lpcstr win-lpstr win-dword))
