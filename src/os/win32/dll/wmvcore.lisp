;;;; wmvcore.lisp - wmvcore.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wmvcore/wmvcore.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wmvcore.dll" :path "C:\\Windows\\System32\\wmvcore.dll")

;;; STUBS (tools/winspec): 20. A stub says its name at its first call and returns 0.
(defwin32-stdcall "WMCheckURLExtension" :ret :i32 :args ((url :addr)) :win-ret win-hresult :win-args (win-wchar*))
(defwin32-stdcall "WMCheckURLScheme" :ret :i32 :args ((scheme :addr)) :win-ret win-hresult :win-args (win-wchar*))
(defwin32-stdcall "WMCreateBackupRestorerPrivate" :ret :i32 :args ((callback :addr) (lic-backup :addr)) :win-ret win-hresult :win-args (win-iunknown* win-iwmlicensebackup**))
(defwin32-stub "WMIsAvailableOffline")
(defwin32-stub "WMValidateData")
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "WMCreateBackupRestorer" :ret :i32 :args ((callback :addr) (lic-backup :addr)) :win-ret win-hresult :win-args (win-iunknown* win-iwmlicensebackup**))
(defwin32-stdcall "WMCreateEditor" :ret :i32 :args ((editor :addr)) :win-ret win-hresult :win-args (win-iwmmetadataeditor**))
(defwin32-stub "WMCreateIndexer")
(defwin32-stdcall "WMCreateProfileManager" :ret :i32 :args ((ret :addr)) :win-ret win-hresult :win-args (win-iwmprofilemanager**))
(defwin32-stdcall "WMCreateReader" :ret :i32 :args ((reserved :addr) (rights :u32) (reader :addr)) :win-ret win-hresult :win-args (win-iunknown* win-dword win-iwmreader**))
(defwin32-stdcall "WMCreateReaderPriv" :ret :i32 :args ((reader :addr)) :win-ret win-hresult :win-args (win-iwmreader**))
(defwin32-stdcall "WMCreateSyncReader" :ret :i32 :args ((reserved :addr) (rights :u32) (reader :addr)) :win-ret win-hresult :win-args (win-iunknown* win-dword win-iwmsyncreader**))
(defwin32-stdcall "WMCreateSyncReaderPriv" :ret :i32 :args ((reader :addr)) :win-ret win-hresult :win-args (win-iwmsyncreader**))
(defwin32-stdcall "WMCreateWriter" :ret :i32 :args ((reserved :addr) (writer :addr)) :win-ret win-hresult :win-args (win-iunknown* win-iwmwriter**))
(defwin32-stub "WMCreateWriterFileSink")
(defwin32-stub "WMCreateWriterNetworkSink")
(defwin32-stdcall "WMCreateWriterPriv" :ret :i32 :args ((writer :addr)) :win-ret win-hresult :win-args (win-iwmwriter**))
(defwin32-stub "WMCreateWriterPushSink")
(defwin32-stdcall "WMIsContentProtected" :ret :i32 :args ((filename :addr) (protected :addr)) :win-ret win-hresult :win-args (win-wchar* win-bool*))
