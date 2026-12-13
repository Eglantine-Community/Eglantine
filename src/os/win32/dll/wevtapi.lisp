;;;; wevtapi.lisp - wevtapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wevtapi/wevtapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wevtapi.dll" :path "C:\\Windows\\System32\\wevtapi.dll")

;;; STUBS (tools/winspec): 46. A stub says its name at its first call and returns 0.
(defwin32-stub "EvtArchiveExportedLog")
(defwin32-stub "EvtCancel")
(defwin32-stub "EvtClearLog")
(defwin32-stdcall "EvtClose" :ret :i32 :args ((handle :addr)) :win-ret win-bool :win-args (win-evt_handle))
(defwin32-stdcall "EvtCreateBookmark" :ret :addr :args ((bookmark-xml :addr)) :win-ret win-evt_handle :win-args (win-wchar*))
(defwin32-stdcall "EvtCreateRenderContext" :ret :addr :args ((pathcount :u32) (paths :addr) (flags :u32)) :win-ret win-evt_handle :win-args (win-dword win-wchar** win-dword))
(defwin32-stdcall "EvtExportLog" :ret :i32 :args ((session :addr) (path :addr) (query :addr) (file :addr) (flags :u32)) :win-ret win-bool :win-args (win-evt_handle win-wchar* win-wchar* win-wchar* win-dword))
(defwin32-stub "EvtFormatMessage")
(defwin32-stdcall "EvtGetChannelConfigProperty" :ret :i32 :args ((channel-config :addr) (property-id :i32) (flags :u32) (property-value-buffer-size :u32) (property-value-buffer :addr) (property-value-buffer-used :addr)) :win-ret win-bool :win-args (win-evt_handle win-evt_channel_config_property_id win-dword win-dword win-pevt_variant win-dword*))
(defwin32-stub "EvtGetEventInfo")
(defwin32-stub "EvtGetEventMetadataProperty")
(defwin32-stub "EvtGetExtendedStatus")
(defwin32-stub "EvtGetLogInfo")
(defwin32-stub "EvtGetObjectArrayProperty")
(defwin32-stub "EvtGetObjectArraySize")
(defwin32-stub "EvtGetPublisherMetadataProperty")
(defwin32-stub "EvtGetQueryInfo")
(defwin32-stub "EvtIntAssertConfig")
(defwin32-stub "EvtIntCreateBinXMLFromCustomXML")
(defwin32-stub "EvtIntCreateLocalLogfile")
(defwin32-stub "EvtIntGetClassicLogDisplayName")
(defwin32-stub "EvtIntRenderResourceEventTemplate")
(defwin32-stub "EvtIntReportAuthzEventAndSourceAsync")
(defwin32-stub "EvtIntReportEventAndSourceAsync")
(defwin32-stub "EvtIntRetractConfig")
(defwin32-stub "EvtIntSysprepCleanup")
(defwin32-stub "EvtIntWriteXmlEventToLocalLogfile")
(defwin32-stdcall "EvtNext" :ret :i32 :args ((result-set :addr) (size :u32) (array :addr) (timeout :u32) (flags :u32) (ret-count :addr)) :win-ret win-bool :win-args (win-evt_handle win-dword win-evt_handle* win-dword win-dword win-dword*))
(defwin32-stdcall "EvtNextChannelPath" :ret :i32 :args ((channel-enum :addr) (buffer-len :u32) (buffer :addr) (used :addr)) :win-ret win-bool :win-args (win-evt_handle win-dword win-wchar* win-dword*))
(defwin32-stub "EvtNextEventMetadata")
(defwin32-stub "EvtNextPublisherId")
(defwin32-stdcall "EvtOpenChannelConfig" :ret :addr :args ((session :addr) (channel-path :addr) (flags :u32)) :win-ret win-evt_handle :win-args (win-evt_handle win-lpcwstr win-dword))
(defwin32-stdcall "EvtOpenChannelEnum" :ret :addr :args ((session :addr) (flags :u32)) :win-ret win-evt_handle :win-args (win-evt_handle win-dword))
(defwin32-stub "EvtOpenEventMetadataEnum")
(defwin32-stdcall "EvtOpenLog" :ret :addr :args ((session :addr) (path :addr) (flags :u32)) :win-ret win-evt_handle :win-args (win-evt_handle win-wchar* win-dword))
(defwin32-stub "EvtOpenPublisherEnum")
(defwin32-stub "EvtOpenPublisherMetadata")
(defwin32-stdcall "EvtOpenSession" :ret :addr :args ((login-class :i32) (login :addr) (timeout :u32) (flags :u32)) :win-ret win-evt_handle :win-args (win-evt_login_class win-void* win-dword win-dword))
(defwin32-stdcall "EvtQuery" :ret :addr :args ((session :addr) (path :addr) (query :addr) (flags :u32)) :win-ret win-evt_handle :win-args (win-evt_handle win-wchar* win-wchar* win-dword))
(defwin32-stub "EvtRender")
(defwin32-stdcall "EvtSaveChannelConfig" :ret :i32 :args ((channel :addr) (flags :u32)) :win-ret win-bool :win-args (win-evt_handle win-dword))
(defwin32-stub "EvtSeek")
(defwin32-stdcall "EvtSetChannelConfigProperty" :ret :i32 :args ((channel-config :addr) (property-id :i32) (flags :u32) (property-value :addr)) :win-ret win-bool :win-args (win-evt_handle win-evt_channel_config_property_id win-dword win-pevt_variant))
(defwin32-stub "EvtSetObjectArrayProperty")
(defwin32-stdcall "EvtSubscribe" :ret :addr :args ((session :addr) (signal-event :addr) (channel-path :addr) (query :addr) (bookmark :addr) (context :addr) (callback :addr) (flags :u32)) :win-ret win-evt_handle :win-args (win-evt_handle win-handle win-lpcwstr win-lpcwstr win-evt_handle win-pvoid win-evt_subscribe_callback win-dword))
(defwin32-stub "EvtUpdateBookmark")
