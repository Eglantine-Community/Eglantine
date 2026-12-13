;;;; httpapi.lisp - httpapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/httpapi/httpapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "httpapi.dll" :path "C:\\Windows\\System32\\httpapi.dll")

;;; STUBS (tools/winspec): 37. A stub says its name at its first call and returns 0.
(defwin32-stub "HttpAddFragmentToCache")
(defwin32-stdcall "HttpAddUrl" :ret :u32 :args ((queue :addr) (url :addr) (reserved :addr)) :win-ret win-ulong :win-args (win-handle win-wchar* win-void*))
(defwin32-stdcall "HttpAddUrlToUrlGroup" :ret :u32 :args ((id :u64) (url :addr) (context :u64) (reserved :u32)) :win-ret win-ulong :win-args (win-http_url_group_id win-wchar* win-http_url_context win-ulong))
(defwin32-stub "HttpCancelHttpRequest")
(defwin32-stdcall "HttpCloseRequestQueue" :ret :u32 :args ((handle :addr)) :win-ret win-ulong :win-args (win-handle))
(defwin32-stdcall "HttpCloseServerSession" :ret :u32 :args ((id :u64)) :win-ret win-ulong :win-args (win-http_server_session_id))
(defwin32-stdcall "HttpCloseUrlGroup" :ret :u32 :args ((id :u64)) :win-ret win-ulong :win-args (win-http_url_group_id))
(defwin32-stub "HttpControlService")
(defwin32-stdcall "HttpCreateHttpHandle" :ret :u32 :args ((handle :addr) (reserved :u32)) :win-ret win-ulong :win-args (win-handle* win-ulong))
(defwin32-stdcall "HttpCreateRequestQueue" :ret :u32 :args ((version :u64) (name :addr) (sa :addr) (flags :u32) (handle :addr)) :win-ret win-ulong :win-args (win-httpapi_version win-wchar* win-security_attributes* win-ulong win-handle*))
(defwin32-stdcall "HttpCreateServerSession" :ret :u32 :args ((version :u64) (id :addr) (reserved :u32)) :win-ret win-ulong :win-args (win-httpapi_version win-http_server_session_id* win-ulong))
(defwin32-stdcall "HttpCreateUrlGroup" :ret :u32 :args ((session-id :u64) (group-id :addr) (reserved :u32)) :win-ret win-ulong :win-args (win-http_server_session_id win-http_url_group_id* win-ulong))
(defwin32-stdcall "HttpDeleteServiceConfiguration" :ret :u32 :args ((handle :addr) (type :i32) (config :addr) (length :u32) (overlapped :addr)) :win-ret win-ulong :win-args (win-handle win-http_service_config_id win-pvoid win-ulong win-lpoverlapped))
(defwin32-stub "HttpFlushResponseCache")
(defwin32-stub "HttpGetCounters")
(defwin32-stdcall "HttpInitialize" :ret :u32 :args ((version :u64) (flags :u32) (reserved :addr)) :win-ret win-ulong :win-args (win-httpapi_version win-ulong win-void*))
(defwin32-stub "HttpQueryRequestQueueProperty")
(defwin32-stub "HttpQueryServerSessionProperty")
(defwin32-stdcall "HttpQueryServiceConfiguration" :ret :u32 :args ((handle :addr) (type :i32) (query :addr) (query-len :u32) (buffer :addr) (buffer-len :u32) (data-len :addr) (overlapped :addr)) :win-ret win-ulong :win-args (win-handle win-http_service_config_id win-pvoid win-ulong win-pvoid win-ulong win-pulong win-lpoverlapped))
(defwin32-stub "HttpQueryUrlGroupProperty")
(defwin32-stub "HttpReadFragmentFromCache")
(defwin32-stub "HttpReceiveClientCertificate")
(defwin32-stdcall "HttpReceiveHttpRequest" :ret :u32 :args ((queue :addr) (id :u64) (flags :u32) (request :addr) (size :u32) (ret-size :addr) (ovl :addr)) :win-ret win-ulong :win-args (win-handle win-http_request_id win-ulong win-http_request* win-ulong win-ulong* win-overlapped*))
(defwin32-stdcall "HttpReceiveRequestEntityBody" :ret :u32 :args ((queue :addr) (id :u64) (flags :u32) (buffer :addr) (size :u32) (ret-size :addr) (ovl :addr)) :win-ret win-ulong :win-args (win-handle win-http_request_id win-ulong win-void* win-ulong win-ulong* win-overlapped*))
(defwin32-stdcall "HttpRemoveUrl" :ret :u32 :args ((queue :addr) (url :addr)) :win-ret win-ulong :win-args (win-handle win-wchar*))
(defwin32-stdcall "HttpRemoveUrlFromUrlGroup" :ret :u32 :args ((id :u64) (url :addr) (flags :u32)) :win-ret win-ulong :win-args (win-http_url_group_id win-wchar* win-ulong))
(defwin32-stdcall "HttpSendHttpResponse" :ret :u32 :args ((queue :addr) (id :u64) (flags :u32) (response :addr) (cache-policy :addr) (ret-size :addr) (reserved1 :addr) (reserved2 :u32) (ovl :addr) (log-data :addr)) :win-ret win-ulong :win-args (win-handle win-http_request_id win-ulong win-http_response* win-http_cache_policy* win-ulong* win-void* win-ulong win-overlapped* win-http_log_data*))
(defwin32-stdcall "HttpSendResponseEntityBody" :ret :u32 :args ((queue :addr) (id :u64) (flags :u32) (entity-chunk-count :u16) (entity-chunks :addr) (ret-size :addr) (reserved1 :addr) (reserved2 :u32) (ovl :addr) (log-data :addr)) :win-ret win-ulong :win-args (win-handle win-http_request_id win-ulong win-ushort win-phttp_data_chunk win-ulong* win-void* win-ulong win-overlapped* win-http_log_data*))
(defwin32-stdcall "HttpSetRequestQueueProperty" :ret :u32 :args ((queue :addr) (property :i32) (value :addr) (length :u32) (reserved1 :u32) (reserved2 :addr)) :win-ret win-ulong :win-args (win-handle win-http_server_property win-void* win-ulong win-ulong win-void*))
(defwin32-stdcall "HttpSetServerSessionProperty" :ret :u32 :args ((id :u64) (property :i32) (value :addr) (length :u32)) :win-ret win-ulong :win-args (win-http_server_session_id win-http_server_property win-void* win-ulong))
(defwin32-stdcall "HttpSetServiceConfiguration" :ret :u32 :args ((handle :addr) (type :i32) (config :addr) (length :u32) (overlapped :addr)) :win-ret win-ulong :win-args (win-handle win-http_service_config_id win-pvoid win-ulong win-lpoverlapped))
(defwin32-stdcall "HttpSetUrlGroupProperty" :ret :u32 :args ((id :u64) (property :i32) (value :addr) (length :u32)) :win-ret win-ulong :win-args (win-http_url_group_id win-http_server_property win-void* win-ulong))
(defwin32-stub "HttpShutdownRequestQueue")
(defwin32-stdcall "HttpTerminate" :ret :u32 :args ((flags :u32) (reserved :addr)) :win-ret win-ulong :win-args (win-ulong win-pvoid))
(defwin32-stub "HttpWaitForDemandStart")
(defwin32-stub "HttpWaitForDisconnect")
(defwin32-stub "HttpWaitForDisconnectEx")
