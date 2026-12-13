;;;; davclnt.lisp - davclnt.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/davclnt/davclnt.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "davclnt.dll" :path "C:\\Windows\\System32\\davclnt.dll")

;;; STUBS (tools/winspec): 23. A stub says its name at its first call and returns 0.
(defwin32-stub "DavCancelConnectionsToServer")
(defwin32-stub "DavFreeUsedDiskSpace")
(defwin32-stub "DavGetDiskSpaceUsage")
(defwin32-stub "DavGetTheLockOwnerOfTheFile")
(defwin32-stub "DavInvalidateCache")
(defwin32-stdcall "DavRegisterAuthCallback" :ret :u64 :args ((ptr1 :addr) (long2 :i64)))
(defwin32-stdcall "DavUnregisterAuthCallback" :ret :u64 :args ((long1 :i64)))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetClassObject")
(defwin32-stdcall "DllMain" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stub "NPAddConnection3")
(defwin32-stub "NPAddConnection")
(defwin32-stub "NPCancelConnection")
(defwin32-stub "NPCloseEnum")
(defwin32-stub "NPEnumResource")
(defwin32-stub "NPFormatNetworkName")
(defwin32-stub "NPGetCaps")
(defwin32-stub "NPGetConnection")
(defwin32-stub "NPGetResourceInformation")
(defwin32-stub "NPGetResourceParent")
(defwin32-stub "NPGetUniversalName")
(defwin32-stub "NPGetUser")
(defwin32-stub "NPOpenEnum")
