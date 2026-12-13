;;;; odbcbcp.lisp - odbcbcp.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/odbcbcp/odbcbcp.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "odbcbcp.dll" :path "C:\\Windows\\System32\\odbcbcp.dll")

;;; STUBS (tools/winspec): 28. A stub says its name at its first call and returns 0.
(defwin32-stub "bcp_batch")
(defwin32-stub "bcp_bind")
(defwin32-stub "bcp_colfmt")
(defwin32-stub "bcp_collen")
(defwin32-stub "bcp_colptr")
(defwin32-stub "bcp_columns")
(defwin32-stub "bcp_control")
(defwin32-stub "bcp_done")
(defwin32-stub "bcp_exec")
(defwin32-stub "bcp_getcolfmt")
(defwin32-stub "bcp_initA")
(defwin32-stub "bcp_initW")
(defwin32-stub "bcp_moretext")
(defwin32-stub "bcp_readfmtA")
(defwin32-stub "bcp_readfmtW")
(defwin32-stub "bcp_sendrow")
(defwin32-stub "bcp_setcolfmt")
(defwin32-stub "bcp_writefmtA")
(defwin32-stub "bcp_writefmtW")
(defwin32-stub "dbprtypeA")
(defwin32-stub "dbprtypeW")
(defwin32-stub "LibMain")
(defwin32-stub "SQLCloseEnumServers")
(defwin32-stub "SQLGetNextEnumeration")
(defwin32-stub "SQLInitEnumServers")
(defwin32-stub "SQLLinkedCatalogsA")
(defwin32-stub "SQLLinkedCatalogsW")
(defwin32-stub "SQLLinkedServers")
