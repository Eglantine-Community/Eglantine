;;;; wintab32.lisp - wintab32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/wintab32/wintab32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "wintab32.dll" :path "C:\\Windows\\System32\\wintab32.dll")

;;; STUBS (tools/winspec): 44. A stub says its name at its first call and returns 0.
(defwin32-stdcall "WTInfoA" :ordinal 20 :ret :u32 :args ((w-category :u32) (n-index :u32) (lp-output :addr)) :win-ret win-uint :win-args (win-uint win-uint win-lpvoid))
(defwin32-stdcall "WTOpenA" :ordinal 21 :ret :addr :args ((h-wnd :addr) (lp-log-ctx :addr) (f-enable :i32)) :win-ret win-hctx :win-args (win-hwnd win-lplogcontexta win-bool))
(defwin32-stdcall "WTClose" :ordinal 22 :ret :i32 :args ((h-ctx :addr)) :win-ret win-bool :win-args (win-hctx))
(defwin32-stdcall "WTPacketsGet" :ordinal 23 :ret :i32 :args ((h-ctx :addr) (c-max-pkts :i32) (lp-pkts :addr)) :win-ret win-int :win-args (win-hctx win-int win-lpvoid))
(defwin32-stdcall "WTPacket" :ordinal 24 :ret :i32 :args ((h-ctx :addr) (w-serial :u32) (lp-pkt :addr)) :win-ret win-bool :win-args (win-hctx win-uint win-lpvoid))
(defwin32-stdcall "WTEnable" :ordinal 40 :ret :i32 :args ((h-ctx :addr) (f-enable :i32)) :win-ret win-bool :win-args (win-hctx win-bool))
(defwin32-stdcall "WTOverlap" :ordinal 41 :ret :i32 :args ((h-ctx :addr) (f-to-top :i32)) :win-ret win-bool :win-args (win-hctx win-bool))
(defwin32-stdcall "WTConfig" :ordinal 60 :ret :i32 :args ((h-ctx :addr) (h-wnd :addr)) :win-ret win-bool :win-args (win-hctx win-hwnd))
(defwin32-stdcall "WTGetA" :ordinal 61 :ret :i32 :args ((h-ctx :addr) (lp-log-ctx :addr)) :win-ret win-bool :win-args (win-hctx win-lplogcontexta))
(defwin32-stdcall "WTSetA" :ordinal 62 :ret :i32 :args ((h-ctx :addr) (lp-log-ctx :addr)) :win-ret win-bool :win-args (win-hctx win-lplogcontexta))
(defwin32-stdcall "WTExtGet" :ordinal 63 :ret :i32 :args ((h-ctx :addr) (w-ext :u32) (lp-data :addr)) :win-ret win-bool :win-args (win-hctx win-uint win-lpvoid))
(defwin32-stdcall "WTExtSet" :ordinal 64 :ret :i32 :args ((h-ctx :addr) (w-ext :u32) (lp-data :addr)) :win-ret win-bool :win-args (win-hctx win-uint win-lpvoid))
(defwin32-stdcall "WTSave" :ordinal 65 :ret :i32 :args ((h-ctx :addr) (lp-save-info :addr)) :win-ret win-bool :win-args (win-hctx win-lpvoid))
(defwin32-stdcall "WTRestore" :ordinal 66 :ret :addr :args ((h-wnd :addr) (lp-save-info :addr) (f-enable :i32)) :win-ret win-hctx :win-args (win-hwnd win-lpvoid win-bool))
(defwin32-stdcall "WTPacketsPeek" :ordinal 80 :ret :i32 :args ((h-ctx :addr) (c-max-pkts :i32) (lp-pkts :addr)) :win-ret win-int :win-args (win-hctx win-int win-lpvoid))
(defwin32-stdcall "WTDataGet" :ordinal 81 :ret :i32 :args ((h-ctx :addr) (w-begin :u32) (w-end :u32) (c-max-pkts :i32) (lp-pkts :addr) (lp-npkts :addr)) :win-ret win-int :win-args (win-hctx win-uint win-uint win-int win-lpvoid win-lpint))
(defwin32-stdcall "WTDataPeek" :ordinal 82 :ret :i32 :args ((h-ctx :addr) (w-begin :u32) (w-end :u32) (c-max-pkts :i32) (lp-pkts :addr) (lp-npkts :addr)) :win-ret win-int :win-args (win-hctx win-uint win-uint win-int win-lpvoid win-lpint))
(defwin32-stdcall "WTQueueSizeGet" :ordinal 84 :ret :i32 :args ((h-ctx :addr)) :win-ret win-int :win-args (win-hctx))
(defwin32-stdcall "WTQueueSizeSet" :ordinal 85 :ret :i32 :args ((h-ctx :addr) (n-pkts :i32)) :win-ret win-bool :win-args (win-hctx win-int))
(defwin32-stdcall "WTMgrOpen" :ordinal 100 :ret :addr :args ((h-wnd :addr) (w-msg-base :u32)) :win-ret win-hmgr :win-args (win-hwnd win-uint))
(defwin32-stdcall "WTMgrClose" :ordinal 101 :ret :i32 :args ((h-mgr :addr)) :win-ret win-bool :win-args (win-hmgr))
(defwin32-stdcall "WTMgrContextEnum" :ordinal 120 :ret :i32 :args ((h-mgr :addr) (lp-enum-func :addr) (l-param :i64)) :win-ret win-bool :win-args (win-hmgr win-wtenumproc win-lparam))
(defwin32-stdcall "WTMgrContextOwner" :ordinal 121 :ret :addr :args ((h-mgr :addr) (h-ctx :addr)) :win-ret win-hwnd :win-args (win-hmgr win-hctx))
(defwin32-stdcall "WTMgrDefContext" :ordinal 122 :ret :addr :args ((h-mgr :addr) (f-system :i32)) :win-ret win-hctx :win-args (win-hmgr win-bool))
(defwin32-stdcall "WTMgrDeviceConfig" :ordinal 140 :ret :u32 :args ((h-mgr :addr) (w-device :u32) (h-wnd :addr)) :win-ret win-uint :win-args (win-hmgr win-uint win-hwnd))
(defwin32-stdcall "WTMgrExt" :ordinal 180 :ret :i32 :args ((h-mgr :addr) (w-ext :u32) (lp-data :addr)) :win-ret win-bool :win-args (win-hmgr win-uint win-lpvoid))
(defwin32-stdcall "WTMgrCsrEnable" :ordinal 181 :ret :i32 :args ((h-mgr :addr) (w-cursor :u32) (f-enable :i32)) :win-ret win-bool :win-args (win-hmgr win-uint win-bool))
(defwin32-stdcall "WTMgrCsrButtonMap" :ordinal 182 :ret :i32 :args ((h-mgr :addr) (w-cursor :u32) (lp-log-btns :addr) (lp-sys-btns :addr)) :win-ret win-bool :win-args (win-hmgr win-uint win-lpbyte win-lpbyte))
(defwin32-stdcall "WTMgrCsrPressureBtnMarks" :ordinal 183 :ret :i32 :args ((h-mgr :addr) (w-csr :u32) (dw-nmarks :u32) (dw-tmarks :u32)) :win-ret win-bool :win-args (win-hmgr win-uint win-dword win-dword))
(defwin32-stdcall "WTMgrCsrPressureResponse" :ordinal 184 :ret :i32 :args ((h-mgr :addr) (w-csr :u32) (lp-nresp :addr) (lp-tresp :addr)) :win-ret win-bool :win-args (win-hmgr win-uint win-uint* win-uint*))
(defwin32-stdcall "WTMgrCsrExt" :ordinal 185 :ret :i32 :args ((h-mgr :addr) (w-csr :u32) (w-ext :u32) (lp-data :addr)) :win-ret win-bool :win-args (win-hmgr win-uint win-uint win-lpvoid))
(defwin32-stdcall "WTQueuePacketsEx" :ordinal 200 :ret :i32 :args ((h-ctx :addr) (lp-old :addr) (lp-new :addr)) :win-ret win-bool :win-args (win-hctx win-uint* win-uint*))
(defwin32-stdcall "WTMgrCsrPressureBtnMarksEx" :ordinal 201 :ret :i32 :args ((h-mgr :addr) (w-csr :u32) (lp-nmarks :addr) (lp-tmarks :addr)) :win-ret win-bool :win-args (win-hmgr win-uint win-uint* win-uint*))
(defwin32-stdcall "WTMgrConfigReplaceExA" :ordinal 202 :ret :i32 :args ((h-mgr :addr) (f-install :i32) (lpsz-module :addr) (lpsz-cfg-proc :addr)) :win-ret win-bool :win-args (win-hmgr win-bool win-lpstr win-lpstr))
(defwin32-stdcall "WTMgrPacketHookExA" :ordinal 203 :ret :addr :args ((h-mgr :addr) (n-type :i32) (lpsz-module :addr) (lpsz-hook-proc :addr)) :win-ret win-hwthook :win-args (win-hmgr win-int win-lpstr win-lpstr))
(defwin32-stdcall "WTMgrPacketUnhook" :ordinal 204 :ret :i32 :args ((h-hook :addr)) :win-ret win-bool :win-args (win-hwthook))
(defwin32-stdcall "WTMgrPacketHookNext" :ordinal 205 :ret :i64 :args ((h-hook :addr) (n-code :i32) (w-param :u64) (l-param :i64)) :win-ret win-lresult :win-args (win-hwthook win-int win-wparam win-lparam))
(defwin32-stdcall "WTMgrDefContextEx" :ordinal 206 :ret :addr :args ((h-mgr :addr) (w-device :u32) (f-system :i32)) :win-ret win-hctx :win-args (win-hmgr win-uint win-bool))
(defwin32-stdcall "WTInfoW" :ordinal 1020 :ret :u32 :args ((w-category :u32) (n-index :u32) (lp-output :addr)) :win-ret win-uint :win-args (win-uint win-uint win-lpvoid))
(defwin32-stdcall "WTOpenW" :ordinal 1021 :ret :addr :args ((h-wnd :addr) (lp-log-ctx :addr) (f-enable :i32)) :win-ret win-hctx :win-args (win-hwnd win-lplogcontextw win-bool))
(defwin32-stdcall "WTGetW" :ordinal 1061 :ret :i32 :args ((h-ctx :addr) (lp-log-ctx :addr)) :win-ret win-bool :win-args (win-hctx win-lplogcontextw))
(defwin32-stdcall "WTSetW" :ordinal 1062 :ret :i32 :args ((h-ctx :addr) (lp-log-ctx :addr)) :win-ret win-bool :win-args (win-hctx win-lplogcontextw))
(defwin32-stdcall "WTMgrConfigReplaceExW" :ordinal 1202 :ret :i32 :args ((h-mgr :addr) (f-install :i32) (lpsz-module :addr) (lpsz-cfg-proc :addr)) :win-ret win-bool :win-args (win-hmgr win-bool win-lpwstr win-lpstr))
(defwin32-stdcall "WTMgrPacketHookExW" :ordinal 1203 :ret :addr :args ((h-mgr :addr) (n-type :i32) (lpsz-module :addr) (lpsz-hook-proc :addr)) :win-ret win-hwthook :win-args (win-hmgr win-int win-lpwstr win-lpstr))
