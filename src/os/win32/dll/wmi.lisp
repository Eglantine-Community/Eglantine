;;;; wmi.lisp - wmi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wmi/wmi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wmi.dll" :path "C:\\Windows\\System32\\wmi.dll")

;;; STUBS (tools/winspec): 45. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CloseTrace" :ret :u32 :args ((int64-1 :u64)) :win-ret win-ulong :win-args (win-tracehandle) :forward "advapi32.CloseTrace")
(defwin32-stdcall "ControlTraceA" :ret :u32 :args ((int64-1 :u64) (str2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-ulong :win-args (win-tracehandle win-lpcstr win-pevent_trace_properties win-ulong) :forward "advapi32.ControlTraceA")
(defwin32-stdcall "ControlTraceW" :ret :u32 :args ((int64-1 :u64) (wstr2 :addr) (ptr3 :addr) (long4 :u32)) :win-ret win-ulong :win-args (win-tracehandle win-lpcwstr win-pevent_trace_properties win-ulong) :forward "advapi32.ControlTraceW")
(defwin32-stdcall "CreateTraceInstanceId" :ret :u64 :args ((long1 :i64) (ptr2 :addr)) :forward "advapi32.CreateTraceInstanceId")
(defwin32-stdcall "EnableTrace" :ret :u32 :args ((enable :u32) (flag :u32) (level :u32) (guid :addr) (h-session :u64)) :win-ret win-ulong :win-args (win-ulong win-ulong win-ulong win-lpcguid win-tracehandle) :forward "advapi32.EnableTrace")
(defwin32-stdcall "GetTraceEnableFlags" :ret :u32 :args ((int64-1 :u64)) :win-ret win-ulong :win-args (win-tracehandle) :forward "advapi32.GetTraceEnableFlags")
(defwin32-stdcall "GetTraceEnableLevel" :ret :u8 :args ((int64-1 :u64)) :win-ret win-uchar :win-args (win-tracehandle) :forward "advapi32.GetTraceEnableLevel")
(defwin32-stdcall "GetTraceLoggerHandle" :ret :u64 :args ((ptr1 :addr)) :win-ret win-tracehandle :win-args (win-pvoid) :forward "advapi32.GetTraceLoggerHandle")
(defwin32-stdcall "OpenTraceA" :ret :u64 :args ((logfile :addr)) :win-ret win-tracehandle :win-args (win-pevent_trace_logfilea) :forward "advapi32.OpenTraceA")
(defwin32-stdcall "OpenTraceW" :ret :u64 :args ((ptr1 :addr)) :forward "advapi32.OpenTraceW")
(defwin32-stdcall "ProcessTrace" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)) :forward "advapi32.ProcessTrace")
(defwin32-stdcall "QueryAllTracesA" :ret :u32 :args ((ptr1 :addr) (long2 :u32) (ptr3 :addr)) :win-ret win-ulong :win-args (win-pevent_trace_properties* win-ulong win-pulong) :forward "advapi32.QueryAllTracesA")
(defwin32-stdcall "QueryAllTracesW" :ret :u32 :args ((ptr1 :addr) (long2 :u32) (ptr3 :addr)) :win-ret win-ulong :win-args (win-pevent_trace_properties* win-ulong win-pulong) :forward "advapi32.QueryAllTracesW")
(defwin32-stdcall "RegisterTraceGuidsA" :ret :u32 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :u32) (ptr5 :addr) (str6 :addr) (str7 :addr) (ptr8 :addr)) :win-ret win-ulong :win-args (win-wmidprequest win-pvoid win-lpcguid win-ulong win-ptrace_guid_registration win-lpcstr win-lpcstr win-ptracehandle) :forward "advapi32.RegisterTraceGuidsA")
(defwin32-stdcall "RegisterTraceGuidsW" :ret :u32 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :u32) (ptr5 :addr) (wstr6 :addr) (wstr7 :addr) (ptr8 :addr)) :win-ret win-ulong :win-args (win-wmidprequest win-pvoid win-lpcguid win-ulong win-ptrace_guid_registration win-lpcwstr win-lpcwstr win-ptracehandle) :forward "advapi32.RegisterTraceGuidsW")
(defwin32-stdcall "RemoveTraceCallback" :ret :u64 :args ((ptr1 :addr)) :forward "advapi32.RemoveTraceCallback")
(defwin32-stdcall "SetTraceCallback" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)) :forward "advapi32.SetTraceCallback")
(defwin32-stdcall "StartTraceA" :ret :u32 :args ((ptr1 :addr) (str2 :addr) (ptr3 :addr)) :win-ret win-ulong :win-args (win-ptracehandle win-lpcstr win-pevent_trace_properties) :forward "advapi32.StartTraceA")
(defwin32-stdcall "StartTraceW" :ret :u32 :args ((ptr1 :addr) (wstr2 :addr) (ptr3 :addr)) :win-ret win-ulong :win-args (win-ptracehandle win-lpcwstr win-pevent_trace_properties) :forward "advapi32.StartTraceW")
(defwin32-stdcall "TraceEvent" :ret :u32 :args ((int64-1 :u64) (ptr2 :addr)) :win-ret win-ulong :win-args (win-tracehandle win-pevent_trace_header) :forward "advapi32.TraceEvent")
(defwin32-stdcall "TraceEventInstance" :ret :u64 :args ((int64-1 :i64) (ptr2 :addr) (ptr3 :addr) (ptr4 :addr)) :forward "advapi32.TraceEventInstance")
(defwin32-stdcall "UnregisterTraceGuids" :ret :u32 :args ((int64-1 :u64)) :win-ret win-ulong :win-args (win-tracehandle) :forward "advapi32.UnregisterTraceGuids")
(defwin32-stdcall "WmiCloseBlock" :ret :u64 :args () :forward "advapi32.WmiCloseBlock")
(defwin32-stdcall "WmiDevInstToInstanceNameA" :ret :u64 :args () :forward "advapi32.WmiDevInstToInstanceNameA")
(defwin32-stdcall "WmiDevInstToInstanceNameW" :ret :u64 :args () :forward "advapi32.WmiDevInstToInstanceNameW")
(defwin32-stdcall "WmiEnumerateGuids" :ret :u64 :args () :forward "advapi32.WmiEnumerateGuids")
(defwin32-stdcall "WmiExecuteMethodA" :ret :u64 :args () :forward "advapi32.WmiExecuteMethodA")
(defwin32-stdcall "WmiExecuteMethodW" :ret :u64 :args () :forward "advapi32.WmiExecuteMethodW")
(defwin32-stdcall "WmiFileHandleToInstanceNameA" :ret :u64 :args () :forward "advapi32.WmiFileHandleToInstanceNameA")
(defwin32-stdcall "WmiFileHandleToInstanceNameW" :ret :u64 :args () :forward "advapi32.WmiFileHandleToInstanceNameW")
(defwin32-stdcall "WmiFreeBuffer" :ret :u64 :args () :forward "advapi32.WmiFreeBuffer")
(defwin32-stdcall "WmiMofEnumerateResourcesA" :ret :u64 :args () :forward "advapi32.WmiMofEnumerateResourcesA")
(defwin32-stdcall "WmiMofEnumerateResourcesW" :ret :u64 :args () :forward "advapi32.WmiMofEnumerateResourcesW")
(defwin32-stdcall "WmiNotificationRegistrationA" :ret :u64 :args () :forward "advapi32.WmiNotificationRegistrationA")
(defwin32-stdcall "WmiNotificationRegistrationW" :ret :u64 :args () :forward "advapi32.WmiNotificationRegistrationW")
(defwin32-stdcall "WmiOpenBlock" :ret :u64 :args () :forward "advapi32.WmiOpenBlock")
(defwin32-stdcall "WmiQueryAllDataA" :ret :u64 :args () :forward "advapi32.WmiQueryAllDataA")
(defwin32-stdcall "WmiQueryAllDataW" :ret :u64 :args () :forward "advapi32.WmiQueryAllDataW")
(defwin32-stdcall "WmiQueryGuidInformation" :ret :u64 :args () :forward "advapi32.WmiQueryGuidInformation")
(defwin32-stdcall "WmiQuerySingleInstanceA" :ret :u64 :args () :forward "advapi32.WmiQuerySingleInstanceA")
(defwin32-stdcall "WmiQuerySingleInstanceW" :ret :u64 :args () :forward "advapi32.WmiQuerySingleInstanceW")
(defwin32-stdcall "WmiSetSingleInstanceA" :ret :u64 :args () :forward "advapi32.WmiSetSingleInstanceA")
(defwin32-stdcall "WmiSetSingleInstanceW" :ret :u64 :args () :forward "advapi32.WmiSetSingleInstanceW")
(defwin32-stdcall "WmiSetSingleItemA" :ret :u64 :args () :forward "advapi32.WmiSetSingleItemA")
(defwin32-stdcall "WmiSetSingleItemW" :ret :u64 :args () :forward "advapi32.WmiSetSingleItemW")
