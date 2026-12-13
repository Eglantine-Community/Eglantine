;;;; odbccu32.lisp - odbccu32.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/odbccu32/odbccu32.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "odbccu32.dll" :path "C:\\Windows\\System32\\odbccu32.dll")

;;; STUBS (tools/winspec): 37. A stub says its name at its first call and returns 0.
(defwin32-stdcall "SQLBindCol" :ordinal 4 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (long5 :i64) (ptr6 :addr)) :forward "odbc32.SQLBindCol")
(defwin32-stdcall "SQLCancel" :ordinal 5 :ret :u64 :args ((long1 :i64)) :forward "odbc32.SQLCancel")
(defwin32-stub "ReleaseCLStmtResources" :ordinal 6)
(defwin32-stdcall "SQLExecDirect" :ordinal 11 :ret :u64 :args ((long1 :i64) (str2 :addr) (long3 :i64)) :forward "odbc32.SQLExecDirect")
(defwin32-stdcall "SQLExecute" :ordinal 12 :ret :u64 :args ((long1 :i64)) :forward "odbc32.SQLExecute")
(defwin32-stdcall "SQLFetch" :ordinal 13 :ret :u64 :args ((long1 :i64)) :forward "odbc32.SQLFetch")
(defwin32-stdcall "SQLFreeStmt" :ordinal 16 :ret :u64 :args ((long1 :i64) (long2 :i64)) :forward "odbc32.SQLFreeStmt")
(defwin32-stdcall "SQLPrepare" :ordinal 19 :ret :u64 :args ((long1 :i64) (str2 :addr) (long3 :i64)) :forward "odbc32.SQLPrepare")
(defwin32-stdcall "SQLRowCount" :ordinal 20 :ret :u64 :args ((long1 :i64) (ptr2 :addr)) :forward "odbc32.SQLRowCount")
(defwin32-stdcall "SQLTransact" :ordinal 23 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64)) :forward "odbc32.SQLTransact")
(defwin32-stdcall "SQLCloseCursor" :ordinal 26 :ret :u64 :args ((long1 :i64)) :forward "odbc32.SQLCloseCursor")
(defwin32-stdcall "SQLEndTran" :ordinal 29 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64)) :forward "odbc32.SQLEndTran")
(defwin32-stdcall "SQLFetchScroll" :ordinal 30 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64)) :forward "odbc32.SQLFetchScroll")
(defwin32-stdcall "SQLFreeHandle" :ordinal 31 :ret :u64 :args ((long1 :i64) (long2 :i64)) :forward "odbc32.SQLFreeHandle")
(defwin32-stdcall "SQLGetDescField" :ordinal 33 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (long5 :i64) (ptr6 :addr)) :forward "odbc32.SQLGetDescField")
(defwin32-stdcall "SQLGetDescRec" :ordinal 34 :ret :u64 :args ((long1 :i64) (long2 :i64) (str3 :addr) (long4 :i64) (ptr5 :addr) (ptr6 :addr) (ptr7 :addr) (ptr8 :addr) (ptr9 :addr) (ptr10 :addr) (ptr11 :addr)) :forward "odbc32.SQLGetDescRec")
(defwin32-stdcall "SQLGetStmtAttr" :ordinal 38 :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64) (ptr5 :addr)) :forward "odbc32.SQLGetStmtAttr")
(defwin32-stdcall "SQLSetConnectAttr" :ordinal 39 :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64)) :forward "odbc32.SQLSetConnectAttr")
(defwin32-stdcall "SQLGetData" :ordinal 43 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (long5 :i64) (ptr6 :addr)) :forward "odbc32.SQLGetData")
(defwin32-stdcall "SQLGetInfo" :ordinal 45 :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64) (ptr5 :addr)) :forward "odbc32.SQLGetInfo")
(defwin32-stdcall "SQLGetStmtOption" :ordinal 46 :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr)) :forward "odbc32.SQLGetStmtOption")
(defwin32-stdcall "SQLParamData" :ordinal 48 :ret :u64 :args ((long1 :i64) (ptr2 :addr)) :forward "odbc32.SQLParamData")
(defwin32-stdcall "SQLPutData" :ordinal 49 :ret :u64 :args ((long1 :i64) (ptr2 :addr) (long3 :i64)) :forward "odbc32.SQLPutData")
(defwin32-stdcall "SQLSetConnectOption" :ordinal 50 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64)) :forward "odbc32.SQLSetConnectOption")
(defwin32-stdcall "SQLSetStmtOption" :ordinal 51 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64)) :forward "odbc32.SQLSetStmtOption")
(defwin32-stdcall "SQLExtendedFetch" :ordinal 59 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (ptr5 :addr)) :forward "odbc32.SQLExtendedFetch")
(defwin32-stdcall "SQLMoreResults" :ordinal 61 :ret :u64 :args ((long1 :i64)) :forward "odbc32.SQLMoreResults")
(defwin32-stdcall "SQLNativeSql" :ordinal 62 :ret :u64 :args ((long1 :i64) (str2 :addr) (long3 :i64) (str4 :addr) (long5 :i64) (ptr6 :addr)) :forward "odbc32.SQLNativeSql")
(defwin32-stdcall "SQLNumParams" :ordinal 63 :ret :u64 :args ((long1 :i64) (ptr2 :addr)) :forward "odbc32.SQLNumParams")
(defwin32-stdcall "SQLParamOptions" :ordinal 64 :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr)) :forward "odbc32.SQLParamOptions")
(defwin32-stdcall "SQLSetPos" :ordinal 68 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64)) :forward "odbc32.SQLSetPos")
(defwin32-stdcall "SQLSetScrollOptions" :ordinal 69 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64)) :forward "odbc32.SQLSetScrollOptions")
(defwin32-stdcall "SQLBindParameter" :ordinal 72 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64) (long5 :i64) (long6 :i64) (long7 :i64) (ptr8 :addr) (long9 :i64) (ptr10 :addr)) :forward "odbc32.SQLBindParameter")
(defwin32-stdcall "SQLSetDescField" :ordinal 73 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (ptr4 :addr) (long5 :i64)) :forward "odbc32.SQLSetDescField")
(defwin32-stdcall "SQLSetDescRec" :ordinal 74 :ret :u64 :args ((long1 :i64) (long2 :i64) (long3 :i64) (long4 :i64) (long5 :i64) (long6 :i64) (long7 :i64) (ptr8 :addr) (ptr9 :addr) (ptr10 :addr)) :forward "odbc32.SQLSetDescRec")
(defwin32-stdcall "SQLSetStmtAttr" :ordinal 76 :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr) (long4 :i64)) :forward "odbc32.SQLSetStmtAttr")
(defwin32-stdcall "SQLBulkOperations" :ordinal 78 :ret :u64 :args ((long1 :i64) (long2 :i64)) :forward "odbc32.SQLBulkOperations")
