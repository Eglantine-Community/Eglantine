;;;; wsdapi.lisp - wsdapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wsdapi/wsdapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wsdapi.dll" :path "C:\\Windows\\System32\\wsdapi.dll")

;;; STUBS (tools/winspec): 45. A stub says its name at its first call and returns 0.
(defwin32-stub "WSDAddFirewallCheck")
(defwin32-stub "WSDCancelNetworkChangeNotify")
(defwin32-stub "WSDCopyNameList")
(defwin32-stub "WSDNotifyNetworkChange")
(defwin32-stub "WSDRemoveFirewallCheck")
(defwin32-stub "WSDXMLCompareNames")
(defwin32-stdcall "WSDAllocateLinkedMemory" :ret :addr :args ((p-parent :addr) (cb-size :usize)) :win-ret win-void* :win-args (win-void* win-size_t))
(defwin32-stdcall "WSDAttachLinkedMemory" :ret :void :args ((p-parent :addr) (p-child :addr)) :win-ret win-void :win-args (win-void* win-void*))
(defwin32-stub "WSDCompareEndpoints")
(defwin32-stub "WSDCopyEndpoint")
(defwin32-stub "WSDCreateDeviceHost2")
(defwin32-stub "WSDCreateDeviceHost")
(defwin32-stub "WSDCreateDeviceHostAdvanced")
(defwin32-stub "WSDCreateDeviceProxy2")
(defwin32-stub "WSDCreateDeviceProxy")
(defwin32-stub "WSDCreateDeviceProxyAdvanced")
(defwin32-stub "WSDCreateDiscoveryProvider2")
(defwin32-stdcall "WSDCreateDiscoveryProvider" :ret :i32 :args ((context :addr) (provider :addr)) :win-ret win-hresult :win-args (win-iwsdxmlcontext* win-iwsdiscoveryprovider**))
(defwin32-stub "WSDCreateDiscoveryPublisher2")
(defwin32-stdcall "WSDCreateDiscoveryPublisher" :ret :i32 :args ((p-context :addr) (pp-publisher :addr)) :win-ret win-hresult :win-args (win-iwsdxmlcontext* win-iwsdiscoverypublisher**))
(defwin32-stub "WSDCreateHttpAddress")
(defwin32-stub "WSDCreateHttpMessageParameters")
(defwin32-stub "WSDCreateHttpTransport")
(defwin32-stub "WSDCreateMetadataAgent")
(defwin32-stub "WSDCreateOutboundAttachment")
(defwin32-stdcall "WSDCreateUdpAddress" :ret :i32 :args ((pp-address :addr)) :win-ret win-hresult :win-args (win-iwsdudpaddress**))
(defwin32-stdcall "WSDCreateUdpMessageParameters" :ret :i32 :args ((pp-tx-params :addr)) :win-ret win-hresult :win-args (win-iwsdudpmessageparameters**))
(defwin32-stub "WSDCreateUdpTransport")
(defwin32-stdcall "WSDDetachLinkedMemory" :ret :void :args ((p-void :addr)) :win-ret win-void :win-args (win-void*))
(defwin32-stdcall "WSDFreeLinkedMemory" :ret :void :args ((p-void :addr)) :win-ret win-void :win-args (win-void*))
(defwin32-stub "WSDGenerateFault")
(defwin32-stub "WSDGenerateFaultEx")
(defwin32-stub "WSDGenerateRandomDelay")
(defwin32-stub "WSDGetConfigurationOption")
(defwin32-stub "WSDProcessFault")
(defwin32-stub "WSDSetConfigurationOption")
(defwin32-stub "WSDUriDecode")
(defwin32-stub "WSDUriEncode")
(defwin32-stdcall "WSDXMLAddChild" :ret :i32 :args ((p-parent :addr) (p-child :addr)) :win-ret win-hresult :win-args (win-wsdxml_element* win-wsdxml_element*))
(defwin32-stdcall "WSDXMLAddSibling" :ret :i32 :args ((p-first :addr) (p-second :addr)) :win-ret win-hresult :win-args (win-wsdxml_element* win-wsdxml_element*))
(defwin32-stdcall "WSDXMLBuildAnyForSingleElement" :ret :i32 :args ((p-element-name :addr) (psz-text :addr) (pp-any :addr)) :win-ret win-hresult :win-args (win-wsdxml_name* win-lpcwstr win-wsdxml_element**))
(defwin32-stdcall "WSDXMLCleanupElement" :ret :i32 :args ((p-any :addr)) :win-ret win-hresult :win-args (win-wsdxml_element*))
(defwin32-stdcall "WSDXMLCreateContext" :ret :i32 :args ((pp-context :addr)) :win-ret win-hresult :win-args (win-iwsdxmlcontext**))
(defwin32-stub "WSDXMLGetNameFromBuiltinNamespace")
(defwin32-stdcall "WSDXMLGetValueFromAny" :ret :i32 :args ((psz-namespace :addr) (psz-name :addr) (p-any :addr) (ppsz-value :addr)) :win-ret win-hresult :win-args (win-wchar* win-wchar* win-wsdxml_element* win-lpcwstr*))
