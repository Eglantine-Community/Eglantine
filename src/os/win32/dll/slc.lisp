;;;; slc.lisp - slc.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/slc/slc.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "slc.dll" :path "C:\\Windows\\System32\\slc.dll")

;;; STUBS (tools/winspec): 41. A stub says its name at its first call and returns 0.
(defwin32-stub "SLpAuthenticateGenuineTicketResponse")
(defwin32-stub "SLpBeginGenuineTicketTransaction")
(defwin32-stub "SLpCheckProductKey")
(defwin32-stub "SLpGetGenuineBlob")
(defwin32-stub "SLpGetGenuineLocal")
(defwin32-stub "SLpGetLicenseAcquisitionInfo")
(defwin32-stub "SLpGetMachineUGUID")
(defwin32-stub "SLpVLActivateProduct")
(defwin32-stdcall "SLClose" :ret :i32 :args ((handle :addr)) :win-ret win-hresult :win-args (win-hslc) :forward "sppc.SLClose")
(defwin32-stub "SLConsumeRight")
(defwin32-stub "SLConsumeWindowsRight")
(defwin32-stub "SLDepositOfflineConfirmationId")
(defwin32-stub "SLFireEvent")
(defwin32-stub "SLGenerateOfflineInstallationId")
(defwin32-stub "SLGetInstalledSAMLicenseApplications")
(defwin32-stub "SLGetLicense")
(defwin32-stub "SLGetLicenseFileId")
(defwin32-stub "SLGetLicenseInformation")
(defwin32-stdcall "SLGetLicensingStatusInformation" :ret :i32 :args ((handle :addr) (app :addr) (product :addr) (name :addr) (count :addr) (status :addr)) :win-ret win-hresult :win-args (win-hslc win-slid* win-slid* win-lpcwstr win-uint* win-sl_licensing_status**) :forward "sppc.SLGetLicensingStatusInformation")
(defwin32-stub "SLGetPKeyId")
(defwin32-stub "SLGetPKeyInformation")
(defwin32-stub "SLGetPolicyInformation")
(defwin32-stub "SLGetPolicyInformationDWORD")
(defwin32-stub "SLGetProductSkuInformation")
(defwin32-stub "SLGetSAMLicense")
(defwin32-stub "SLGetSLIDList")
(defwin32-stub "SLGetServiceInformation")
(defwin32-stdcall "SLGetWindowsInformation" :ret :i32 :args ((name :addr) (type :addr) (val :addr) (size :addr)) :win-ret win-hresult :win-args (win-lpcwstr win-sldatatype* win-uint* win-lpbyte*))
(defwin32-stdcall "SLGetWindowsInformationDWORD" :ret :i32 :args ((lpsz-value-name :addr) (pdw-value :addr)) :win-ret win-hresult :win-args (win-lpcwstr win-lpdword))
(defwin32-stub "SLInstallLicense")
(defwin32-stub "SLInstallProofOfPurchase")
(defwin32-stub "SLInstallSAMLicense")
(defwin32-stdcall "SLOpen" :ret :i32 :args ((handle :addr)) :win-ret win-hresult :win-args (win-hslc*) :forward "sppc.SLOpen")
(defwin32-stub "SLReArmWindows")
(defwin32-stub "SLRegisterEvent")
(defwin32-stub "SLRegisterWindowsEvent")
(defwin32-stub "SLUninstallLicense")
(defwin32-stub "SLUninstallProofOfPurchase")
(defwin32-stub "SLUninstallSAMLicense")
(defwin32-stub "SLUnregisterEvent")
(defwin32-stub "SLUnregisterWindowsEvent")
