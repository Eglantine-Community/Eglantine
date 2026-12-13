;;;; hid.lisp - hid.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/hid/hid.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "hid.dll" :path "C:\\Windows\\System32\\hid.dll")

;;; STUBS (tools/winspec): 44. A stub says its name at its first call and returns 0.
(defwin32-stdcall "HidD_FlushQueue" :ret :u8 :args ((file :addr)) :win-ret win-boolean :win-args (win-handle))
(defwin32-stdcall "HidD_FreePreparsedData" :ret :u8 :args ((preparsed-data :addr)) :win-ret win-boolean :win-args (win-phidp_preparsed_data))
(defwin32-stdcall "HidD_GetAttributes" :ret :u8 :args ((file :addr) (attributes :addr)) :win-ret win-boolean :win-args (win-handle win-phidd_attributes))
(defwin32-stub "HidD_GetConfiguration")
(defwin32-stdcall "HidD_GetFeature" :ret :u8 :args ((file :addr) (report-buf :addr) (report-len :u32)) :win-ret win-boolean :win-args (win-handle win-void* win-ulong))
(defwin32-stdcall "HidD_GetHidGuid" :ret :void :args ((guid :addr)) :win-ret win-void :win-args (win-guid*))
(defwin32-stdcall "HidD_GetIndexedString" :ret :u8 :args ((file :addr) (index :u32) (buffer :addr) (length :u32)) :win-ret win-boolean :win-args (win-handle win-ulong win-void* win-ulong))
(defwin32-stdcall "HidD_GetInputReport" :ret :u8 :args ((file :addr) (report-buf :addr) (report-len :u32)) :win-ret win-boolean :win-args (win-handle win-void* win-ulong))
(defwin32-stdcall "HidD_GetManufacturerString" :ret :u8 :args ((file :addr) (buffer :addr) (buffer-len :u32)) :win-ret win-boolean :win-args (win-handle win-void* win-ulong))
(defwin32-stub "HidD_GetMsGenreDescriptor")
(defwin32-stdcall "HidD_GetNumInputBuffers" :ret :u8 :args ((file :addr) (num-buffer :addr)) :win-ret win-boolean :win-args (win-handle win-ulong*))
(defwin32-stdcall "HidD_GetPhysicalDescriptor" :ret :u8 :args ((file :addr) (buffer :addr) (buffer-len :u32)) :win-ret win-boolean :win-args (win-handle win-void* win-ulong))
(defwin32-stdcall "HidD_GetPreparsedData" :ret :u8 :args ((file :addr) (preparsed-data :addr)) :win-ret win-boolean :win-args (win-handle win-phidp_preparsed_data*))
(defwin32-stdcall "HidD_GetProductString" :ret :u8 :args ((file :addr) (buffer :addr) (buffer-len :u32)) :win-ret win-boolean :win-args (win-handle win-void* win-ulong))
(defwin32-stdcall "HidD_GetSerialNumberString" :ret :u8 :args ((file :addr) (buffer :addr) (buffer-len :u32)) :win-ret win-boolean :win-args (win-handle win-void* win-ulong))
(defwin32-stub "HidD_Hello")
(defwin32-stub "HidD_SetConfiguration")
(defwin32-stdcall "HidD_SetFeature" :ret :u8 :args ((file :addr) (report-buf :addr) (report-len :u32)) :win-ret win-boolean :win-args (win-handle win-void* win-ulong))
(defwin32-stdcall "HidD_SetNumInputBuffers" :ret :u8 :args ((file :addr) (num-buffer :u32)) :win-ret win-boolean :win-args (win-handle win-ulong))
(defwin32-stdcall "HidD_SetOutputReport" :ret :u8 :args ((file :addr) (report-buf :addr) (report-len :u32)) :win-ret win-boolean :win-args (win-handle win-void* win-ulong))
(defwin32-stdcall "HidP_GetButtonCaps" :ret :i32 :args ((report-type :i32) (caps :addr) (caps-count :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-hidp_button_caps* win-ushort* win-phidp_preparsed_data))
(defwin32-stdcall "HidP_GetCaps" :ret :i32 :args ((preparsed-data :addr) (caps :addr)) :win-ret win-ntstatus :win-args (win-phidp_preparsed_data win-hidp_caps*))
(defwin32-stdcall "HidP_GetData" :ret :i32 :args ((report-type :i32) (data :addr) (data-len :addr) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-hidp_data* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stub "HidP_GetExtendedAttributes")
(defwin32-stdcall "HidP_GetLinkCollectionNodes" :ret :i32 :args ((nodes :addr) (nodes-len :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_link_collection_node* win-ulong* win-phidp_preparsed_data))
(defwin32-stdcall "HidP_GetScaledUsageValue" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usage :u16) (value :addr) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-long* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_GetSpecificButtonCaps" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usage :u16) (caps :addr) (caps-count :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-hidp_button_caps* win-ushort* win-phidp_preparsed_data))
(defwin32-stdcall "HidP_GetSpecificValueCaps" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usage :u16) (caps :addr) (caps-count :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-hidp_value_caps* win-ushort* win-phidp_preparsed_data))
(defwin32-stdcall "HidP_GetUsageValue" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usage :u16) (value :addr) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_GetUsageValueArray" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usage :u16) (value-buf :addr) (value-len :u16) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-char* win-ushort win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_GetUsages" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usages :addr) (usages-len :addr) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_GetUsagesEx" :ret :i32 :args ((report-type :i32) (collection :u16) (usages :addr) (usages-len :addr) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-ushort win-usage_and_page* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_GetValueCaps" :ret :i32 :args ((report-type :i32) (caps :addr) (caps-count :addr) (preparsed-data :addr)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-hidp_value_caps* win-ushort* win-phidp_preparsed_data))
(defwin32-stdcall "HidP_InitializeReportForID" :ret :i32 :args ((report-type :i32) (report-id :u8) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-uchar win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_MaxDataListLength" :ret :u32 :args ((report-type :i32) (preparsed-data :addr)) :win-ret win-ulong :win-args (win-hidp_report_type win-phidp_preparsed_data))
(defwin32-stdcall "HidP_MaxUsageListLength" :ret :u32 :args ((report-type :i32) (usage-page :u16) (preparsed-data :addr)) :win-ret win-ulong :win-args (win-hidp_report_type win-usage win-phidp_preparsed_data))
(defwin32-stdcall "HidP_SetData" :ret :i32 :args ((report-type :i32) (data :addr) (data-len :addr) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-hidp_data* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_SetScaledUsageValue" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usage :u16) (value :i32) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-long win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_SetUsageValue" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usage :u16) (value :u32) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-ulong win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_SetUsageValueArray" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usage :u16) (value-buf :addr) (value-len :u16) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage win-char* win-ushort win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_SetUsages" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usages :addr) (usage-count :addr) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stdcall "HidP_TranslateUsagesToI8042ScanCodes" :ret :i32 :args ((changed-usage-list :addr) (usage-list-length :u32) (key-action :i32) (modifier-state :addr) (insert-codes-procedure :addr) (insert-codes-context :addr)) :win-ret win-ntstatus :win-args (win-usage* win-ulong win-hidp_keyboard_direction win-hidp_keyboard_modifier_state* win-phidp_insert_scancodes win-void*))
(defwin32-stdcall "HidP_UnsetUsages" :ret :i32 :args ((report-type :i32) (usage-page :u16) (collection :u16) (usages :addr) (usage-count :addr) (preparsed-data :addr) (report-buf :addr) (report-len :u32)) :win-ret win-ntstatus :win-args (win-hidp_report_type win-usage win-ushort win-usage* win-ulong* win-phidp_preparsed_data win-char* win-ulong))
(defwin32-stub "HidP_UsageListDifference")
