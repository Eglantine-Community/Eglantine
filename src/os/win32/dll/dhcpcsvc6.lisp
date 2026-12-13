;;;; dhcpcsvc6.lisp - dhcpcsvc6.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dhcpcsvc6/dhcpcsvc6.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dhcpcsvc6.dll" :path "C:\\Windows\\System32\\dhcpcsvc6.dll")

;;; STUBS (tools/winspec): 22. A stub says its name at its first call and returns 0.
(defwin32-stub "Dhcpv6AcquireParameters")
(defwin32-stub "Dhcpv6CApiCleanup")
(defwin32-stub "Dhcpv6CApiInitialize")
(defwin32-stub "Dhcpv6CancelOperation")
(defwin32-stub "Dhcpv6EnableDhcp")
(defwin32-stub "Dhcpv6EnableTracing")
(defwin32-stub "Dhcpv6FreeLeaseInfo")
(defwin32-stub "Dhcpv6FreeLeaseInfoArray")
(defwin32-stub "Dhcpv6GetTraceArray")
(defwin32-stub "Dhcpv6GetUserClasses")
(defwin32-stub "Dhcpv6IsEnabled")
(defwin32-stub "Dhcpv6QueryLeaseInfo")
(defwin32-stub "Dhcpv6QueryLeaseInfoArray")
(defwin32-stub "Dhcpv6ReleaseParameters")
(defwin32-stub "Dhcpv6ReleasePrefix")
(defwin32-stub "Dhcpv6ReleasePrefixEx")
(defwin32-stub "Dhcpv6RenewPrefix")
(defwin32-stub "Dhcpv6RenewPrefixEx")
(defwin32-stub "Dhcpv6RequestParams")
(defwin32-stub "Dhcpv6RequestPrefix")
(defwin32-stub "Dhcpv6RequestPrefixEx")
(defwin32-stub "Dhcpv6SetUserClass")
