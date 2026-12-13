;;;; wimgapi.lisp - wimgapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wimgapi/wimgapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wimgapi.dll" :path "C:\\Windows\\System32\\wimgapi.dll")

;;; STUBS (tools/winspec): 42. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllMain" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stub "WIMApplyImage")
(defwin32-stub "WIMCaptureImage")
(defwin32-stub "WIMCloseHandle")
(defwin32-stub "WIMCommitImageHandle")
(defwin32-stub "WIMCopyFile")
(defwin32-stdcall "WIMCreateFile" :ret :addr :args ((path :addr) (access :u32) (creation :u32) (flags :u32) (compression :u32) (result :addr)) :win-ret win-handle :win-args (win-wchar* win-dword win-dword win-dword win-dword win-dword*))
(defwin32-stub "WIMCreateImageFile")
(defwin32-stub "WIMDeleteImage")
(defwin32-stub "WIMDeleteImageMounts")
(defwin32-stub "WIMEnumImageFiles")
(defwin32-stub "WIMExportImage")
(defwin32-stub "WIMExtractImagePath")
(defwin32-stub "WIMFindFirstImageFile")
(defwin32-stub "WIMFindNextImageFile")
(defwin32-stub "WIMGetAttributes")
(defwin32-stub "WIMGetImageCount")
(defwin32-stub "WIMGetImageInformation")
(defwin32-stub "WIMGetMessageCallbackCount")
(defwin32-stub "WIMGetMountedImageHandle")
(defwin32-stub "WIMGetMountedImageInfo")
(defwin32-stub "WIMGetMountedImageInfoFromFile")
(defwin32-stdcall "WIMGetMountedImages" :ret :i32 :args ((list :addr) (length :addr)) :win-ret win-bool :win-args (win-pwim_mount_list win-dword*))
(defwin32-stub "WIMInitFileIOCallbacks")
(defwin32-stub "WIMLoadImage")
(defwin32-stub "WIMMountImage")
(defwin32-stub "WIMMountImageHandle")
(defwin32-stub "WIMReadImageFile")
(defwin32-stub "WIMRegisterLogFile")
(defwin32-stdcall "WIMRegisterMessageCallback" :ret :u32 :args ((wim :addr) (callback :addr) (data :addr)) :win-ret win-dword :win-args (win-handle win-farproc win-pvoid))
(defwin32-stub "WIMRemountImage")
(defwin32-stub "WIMSetBootImage")
(defwin32-stub "WIMSetFileIOCallbackTemporaryPath")
(defwin32-stub "WIMSetImageInformation")
(defwin32-stub "WIMSetReferenceFile")
(defwin32-stub "WIMSetTemporaryFile")
(defwin32-stub "WIMSplitFile")
(defwin32-stub "WIMUmountImage")
(defwin32-stub "WIMUmountImageHandle")
(defwin32-stub "WIMUnregisterLogFile")
(defwin32-stub "WIMUnregisterMessageCallback")
