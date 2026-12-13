;;;; tdh.lisp - tdh.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/tdh/tdh.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "tdh.dll" :path "C:\\Windows\\System32\\tdh.dll")

;;; STUBS (tools/winspec): 34. A stub says its name at its first call and returns 0.
(defwin32-stub "TdhAggregatePayloadFilters")
(defwin32-stub "TdhApplyPayloadFilter")
(defwin32-stub "TdhCleanupPayloadEventFilterDescriptor")
(defwin32-stub "TdhCloseDecodingHandle")
(defwin32-stub "TdhCreatePayloadFilter")
(defwin32-stub "TdhDeletePayloadFilter")
(defwin32-stub "TdhEnumerateManifestProviderEvents")
(defwin32-stub "TdhEnumerateProviderFieldInformation")
(defwin32-stub "TdhEnumerateProviderFilters")
(defwin32-stdcall "TdhEnumerateProviders" :ret :u32 :args ((buffer :addr) (buffer-size :addr)) :win-ret win-ulong :win-args (win-provider_enumeration_info* win-ulong*))
(defwin32-stub "TdhEnumerateRemoteWBEMProviderFieldInformation")
(defwin32-stub "TdhEnumerateRemoteWBEMProviders")
(defwin32-stub "TdhFormatProperty")
(defwin32-stub "TdhGetAllEventsInformation")
(defwin32-stub "TdhGetDecodingParameter")
(defwin32-stub "TdhGetEventInformation")
(defwin32-stub "TdhGetEventMapInformation")
(defwin32-stub "TdhGetManifestEventInformation")
(defwin32-stub "TdhGetProperty")
(defwin32-stub "TdhGetPropertyOffsetAndSize")
(defwin32-stub "TdhGetPropertySize")
(defwin32-stub "TdhGetWppMessage")
(defwin32-stub "TdhGetWppProperty")
(defwin32-stdcall "TdhLoadManifest" :ret :u32 :args ((manifest :addr)) :win-ret win-ulong :win-args (win-lpwstr))
(defwin32-stdcall "TdhLoadManifestFromBinary" :ret :u32 :args ((binary :addr)) :win-ret win-ulong :win-args (win-lpwstr))
(defwin32-stub "TdhOpenDecodingHandle")
(defwin32-stub "TdhQueryProviderFieldInformation")
(defwin32-stub "TdhQueryRemoteWBEMProviderFieldInformation")
(defwin32-stub "TdhSetDecodingParameter")
(defwin32-stub "TdhUnloadManifest")
(defwin32-stub "TdhValidatePayloadFilter")
(defwin32-stub "TdhpFindMatchClassFromWBEM")
(defwin32-stub "TdhpGetBestTraceEventInfoWBEM")
(defwin32-stub "TdhpGetEventMapInfoWBEM")
