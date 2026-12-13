;;;; drmclien.lisp - drmclien.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/drmclien/drmclien.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "drmclien.dll" :path "C:\\Windows\\System32\\drmclien.dll")

;;; STUBS (tools/winspec): 31. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllMain" :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stub "CanDecrypt")
(defwin32-stub "Decrypt")
(defwin32-stub "RequestLicense")
(defwin32-stub "ProcessResponse")
(defwin32-stub "Bind")
(defwin32-stub "KeyExchange")
(defwin32-stub "GetVersion")
(defwin32-stub "CanDecryptEx")
(defwin32-stub "BindEx")
(defwin32-stub "??0CDRMLiteCrypto@@QAE@XZ")
(defwin32-stub "??1CDRMLiteCrypto@@QAE@XZ")
(defwin32-stub "SetAppSec")
(defwin32-stub "SetLicenseStore")
(defwin32-stub "GetPMLicenseFileName")
(defwin32-stub "GetPMLicenseSize")
(defwin32-stub "CreatePMLicense")
(defwin32-stub "GenerateNewLicense")
(defwin32-stub "Encrypt")
(defwin32-stub "InitAppCerts")
(defwin32-stub "QueryXferToPM")
(defwin32-stub "?BackupLicenses@CDRMLiteCrypto@@QAEJKPAGPAUIUnknown@@PAHPAX@Z")
(defwin32-stub "?EncryptFast@CDRMLiteCrypto@@QAEJPBDKPAE1@Z")
(defwin32-stub "?EncryptIndirectFast@CDRMLiteCrypto@@QAEJPBDKPAE1@Z")
(defwin32-stub "?GenerateNewLicenseEx@CDRMLiteCrypto@@QAEJKPAE00PAPAD10@Z")
(defwin32-stub "?GetLicenses@CDRMLiteCrypto@@QAEJPBDPAUPMLICENSE@@PAKKPAX2PAE@Z")
(defwin32-stub "?GetPublicKey@CDRMLiteCrypto@@QAEJPAUPKCERT@@@Z")
(defwin32-stub "?QueryXferToPMEx@CDRMLiteCrypto@@QAEJPBDKPAKPAEK2K12@Z")
(defwin32-stub "?RestoreLicenses@CDRMLiteCrypto@@QAEJKPAEPAGPAUIUnknown@@PAHPAX@Z")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
