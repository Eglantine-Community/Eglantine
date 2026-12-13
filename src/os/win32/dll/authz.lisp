;;;; authz.lisp - authz.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/authz/authz.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "authz.dll" :path "C:\\Windows\\System32\\authz.dll")

;;; STUBS (tools/winspec): 42. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AuthzAccessCheck" :ret :i32 :args ((flags :u32) (client-context :addr) (request :addr) (audit-event :addr) (security :addr) (optional-security :addr) (optional-security-count :u32) (reply :addr) (access-check-result :addr)) :win-ret win-bool :win-args (win-dword win-authz_client_context_handle win-authz_access_request* win-authz_audit_event_handle win-psecurity_descriptor win-psecurity_descriptor* win-dword win-authz_access_reply* win-authz_access_check_results_handle*))
(defwin32-stub "AuthzAddSidsToContext")
(defwin32-stub "AuthzCachedAccessCheck")
(defwin32-stub "AuthzEnumerateSecurityEventSources")
(defwin32-stub "AuthzEvaluateSacl")
(defwin32-stub "AuthzFreeAuditEvent")
(defwin32-stdcall "AuthzFreeContext" :ret :i32 :args ((client-context :addr)) :win-ret win-bool :win-args (win-authz_client_context_handle))
(defwin32-stub "AuthzFreeHandle")
(defwin32-stdcall "AuthzFreeResourceManager" :ret :i32 :args ((handle :addr)) :win-ret win-bool :win-args (win-authz_resource_manager_handle))
(defwin32-stub "AuthzGetInformationFromContext")
(defwin32-stub "AuthzInitializeContextFromAuthzContext")
(defwin32-stdcall "AuthzInitializeContextFromSid" :ret :i32 :args ((flags :u32) (sid :addr) (resource-manager :addr) (expire-time :addr) (id :u64) (dynamic-group :addr) (client-context :addr)) :win-ret win-bool :win-args (win-dword win-psid win-authz_resource_manager_handle win-large_integer* win-luid win-void* win-authz_client_context_handle*))
(defwin32-stdcall "AuthzInitializeContextFromToken" :ret :i32 :args ((flags :u32) (token-handle :addr) (resource-manager :addr) (expire-time :addr) (id :u64) (dynamic-group :addr) (client-context :addr)) :win-ret win-bool :win-args (win-dword win-handle win-authz_resource_manager_handle win-large_integer* win-luid win-void* win-authz_client_context_handle*))
(defwin32-stub "AuthzInitializeObjectAccessAuditEvent")
(defwin32-stub "AuthzInitializeObjectAccessAuditEvent2")
(defwin32-stdcall "AuthzInitializeResourceManager" :ret :i32 :args ((flags :u32) (access-checker :addr) (compute-dyn-groups :addr) (free-dyn-groups :addr) (managername :addr) (handle :addr)) :win-ret win-bool :win-args (win-dword win-pfn_authz_dynamic_access_check win-pfn_authz_compute_dynamic_groups win-pfn_authz_free_dynamic_groups win-wchar* win-authz_resource_manager_handle*))
(defwin32-stdcall "AuthzInstallSecurityEventSource" :ret :i32 :args ((flags :u32) (registration :addr)) :win-ret win-bool :win-args (win-dword win-authz_source_schema_registration*))
(defwin32-stub "AuthzOpenObjectAudit")
(defwin32-stub "AuthzRegisterSecurityEventSource")
(defwin32-stub "AuthzReportSecurityEvent")
(defwin32-stub "AuthzReportSecurityEventFromParams")
(defwin32-stub "AuthzUninstallSecurityEventSource")
(defwin32-stub "AuthzUnregisterSecurityEventSource")
(defwin32-stub "AuthziAllocateAuditParams")
(defwin32-stub "AuthziCheckContextMembership")
(defwin32-stub "AuthziFreeAuditEventType")
(defwin32-stub "AuthziFreeAuditParams")
(defwin32-stub "AuthziFreeAuditQueue")
(defwin32-stub "AuthziGenerateAdminAlertAuditW")
(defwin32-stub "AuthziInitializeAuditEvent")
(defwin32-stub "AuthziInitializeAuditEventType")
(defwin32-stub "AuthziInitializeAuditParams")
(defwin32-stub "AuthziInitializeAuditParamsFromArray")
(defwin32-stub "AuthziInitializeAuditParamsWithRM")
(defwin32-stub "AuthziInitializeAuditQueue")
(defwin32-stub "AuthziInitializeContextFromSid")
(defwin32-stub "AuthziLogAuditEvent")
(defwin32-stub "AuthziModifyAuditEvent2")
(defwin32-stub "AuthziModifyAuditEvent")
(defwin32-stub "AuthziModifyAuditEventType")
(defwin32-stub "AuthziModifyAuditQueue")
(defwin32-stub "AuthziSourceAudit")
