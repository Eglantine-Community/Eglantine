;;;; hidparse.sys.lisp - hidparse.sys, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/hidparse.sys/hidparse.sys.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "hidparse.sys" :path "C:\\Windows\\System32\\drivers\\hidparse.sys")

;;; STUBS (tools/winspec): 32. A stub says its name at its first call and returns 0.
(defwin32-stub "DllInitialize")
(defwin32-stub "DllUnload")
(defwin32-stdcall "HidP_FreeCollectionDescription" :ret :void :args ((device-desc :addr)) :win-ret win-void :win-args (win-hidp_device_desc*))
(defwin32-stdcall "HidP_GetButtonCaps" :ret :i32 :args ((report-type :i32) (button-caps :addr) (button-caps-length :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-phidp_button_caps win-pushort win-phidp_preparsed_data))
(defwin32-stdcall "HidP_GetCaps" :ret :i32 :args ((preparsed-data :addr) (capabilities :addr)) :win-ret win-ntstatus :win-args (win-phidp_preparsed_data win-phidp_caps))
(defwin32-stdcall "HidP_GetCollectionDescription" :ret :i32 :args ((report-desc :addr) (report-desc-len :u32) (pool-type :i32) (device-desc :addr)) :win-ret win-ntstatus :win-args (win-phidp_report_descriptor win-ulong win-pool_type win-hidp_device_desc*))
(defwin32-stdcall "HidP_GetData" :ret :i32 :args ((report-type :i32) (data-list :addr) (data-length :addr) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-hidp_data* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stub "HidP_GetExtendedAttributes")
(defwin32-stdcall "HidP_GetLinkCollectionNodes" :ret :i32 :args ((link-collection-node :addr) (link-collection-node-length :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_link_collection_node* win-ulong* win-phidp_preparsed_data))
(defwin32-stdcall "HidP_GetScaledUsageValue" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage :u16) (usage-value :addr) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-plong win-phidp_preparsed_data win-pchar win-ulong))
(defwin32-stdcall "HidP_GetSpecificButtonCaps" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage :u16) (button-caps :addr) (button-caps-length :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-hidp_button_caps* win-ushort* win-phidp_preparsed_data))
(defwin32-stdcall "HidP_GetSpecificValueCaps" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage :u16) (value-caps :addr) (value-caps-length :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-hidp_value_caps* win-ushort* win-phidp_preparsed_data))
(defwin32-stdcall "HidP_GetUsages" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage-list :addr) (usage-length :addr) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-pusage win-pulong win-phidp_preparsed_data win-pchar win-ulong))
(defwin32-stdcall "HidP_GetUsagesEx" :ret :i32 :args ((report-type :i32) (link-collection :u16) (button-list :addr) (usage-length :addr) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-ushort win-usage_and_page* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_GetUsageValue" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage :u16) (usage-value :addr) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-pulong win-phidp_preparsed_data win-pchar win-ulong))
(defwin32-stdcall "HidP_GetUsageValueArray" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage :u16) (usage-value :addr) (usage-value-byte-length :u16) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-pchar win-ushort win-phidp_preparsed_data win-pchar win-ulong))
(defwin32-stdcall "HidP_GetValueCaps" :ret :i32 :args ((report-type :i32) (value-caps :addr) (value-caps-length :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-phidp_value_caps win-pushort win-phidp_preparsed_data))
(defwin32-stdcall "HidP_InitializeReportForID" :ret :i32 :args ((report-type :i32) (report-id :u8) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-uchar win-phidp_preparsed_data win-pchar win-ulong))
(defwin32-stdcall "HidP_MaxDataListLength" :ret :u32 :args ((report-type :i32) (preparsed-data :addr)) :win-ret win-ulong :win-args (win-hidp_report_type win-phidp_preparsed_data))
(defwin32-stdcall "HidP_MaxUsageListLength" :ret :u32 :args ((report-type :i32) (usage-page :u16) (preparsed-data :addr)) :win-ret win-ulong :win-args (win-hidp_report_type win-usage win-phidp_preparsed_data))
(defwin32-stdcall "HidP_SetData" :ret :i32 :args ((report-type :i32) (data-list :addr) (data-length :addr) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-hidp_data* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stub "HidP_SetScaledUsageValue")
(defwin32-stdcall "HidP_SetUsages" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage-list :addr) (usage-length :addr) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-pusage win-pulong win-phidp_preparsed_data win-pchar win-ulong))
(defwin32-stdcall "HidP_SetUsageValue" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage :u16) (usage-value :u32) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-ulong win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_SetUsageValueArray" :ret :i32 :args ((report-type :i32) (usage-page :u16) (link-collection :u16) (usage :u16) (usage-value :addr) (usage-value-byte-length :u16) (preparsed-data :addr) (report :addr) (report-length :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-pchar win-ushort win-phidp_preparsed_data win-pchar win-ulong))
(defwin32-stub "HidP_SysPowerCaps")
(defwin32-stub "HidP_SysPowerEvent")
(defwin32-stub "HidP_TranslateUsageAndPagesToI8042ScanCodes")
(defwin32-stdcall "HidP_TranslateUsagesToI8042ScanCodes" :ret :i32 :args ((changed-usage-list :addr) (usage-list-length :u32) (key-action :i32) (modifier-state :addr) (insert-codes-procedure :addr) (insert-codes-context :addr)) :win-ret win-ntstatus :win-args (win-usage* win-ulong win-hidp_keyboard_direction win-hidp_keyboard_modifier_state* win-phidp_insert_scancodes win-void*))
(defwin32-stub "HidP_UnsetUsages")
(defwin32-stub "HidP_UsageAndPageListDifference")
(defwin32-stub "HidP_UsageListDifference")
