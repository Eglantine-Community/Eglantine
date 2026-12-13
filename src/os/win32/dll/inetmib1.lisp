;;;; inetmib1.lisp - inetmib1.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/inetmib1/inetmib1.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "inetmib1.dll" :path "C:\\Windows\\System32\\inetmib1.dll")

;;; STUBS (tools/winspec): 4. A stub says its name at its first call and returns 0.
(defwin32-stdcall "SnmpExtensionInit" :ret :i32 :args ((dw-uptime-reference :u32) (ph-subagent-trap-event :addr) (p-first-supported-region :addr)) :win-ret win-bool :win-args (win-dword win-handle* win-asnobjectidentifier*))
(defwin32-stub "SnmpExtensionInitEx")
(defwin32-stdcall "SnmpExtensionQuery" :ret :i32 :args ((b-pdu-type :u8) (p-var-bind-list :addr) (p-error-status :addr) (p-error-index :addr)) :win-ret win-bool :win-args (win-byte win-snmpvarbindlist* win-asninteger32* win-asninteger32*))
(defwin32-stub "SnmpExtensionTrap")
