;;;; icmp.lisp - icmp.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/icmp/icmp.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "icmp.dll" :path "C:\\Windows\\System32\\icmp.dll")

;;; STUBS (tools/winspec): 8. A stub says its name at its first call and returns 0.
(defwin32-stdcall "IcmpCloseHandle" :ret :i32 :args ((handle :addr)) :win-ret win-bool :win-args (win-handle) :forward "iphlpapi.IcmpCloseHandle")
(defwin32-stdcall "IcmpCreateFile" :ret :addr :args () :win-ret win-handle :win-args () :forward "iphlpapi.IcmpCreateFile")
(defwin32-stdcall "IcmpParseReplies" :ret :u32 :args ((reply :addr) (reply-size :u32)) :win-ret win-dword :win-args (win-void* win-dword) :forward "iphlpapi.IcmpParseReplies")
(defwin32-stdcall "IcmpSendEcho2" :ret :u32 :args ((handle :addr) (event :addr) (apc-routine :addr) (apc-ctxt :addr) (dst :u32) (request :addr) (request-size :u16) (opts :addr) (reply :addr) (reply-size :u32) (timeout :u32)) :win-ret win-dword :win-args (win-handle win-handle win-pio_apc_routine win-void* win-ipaddr win-void* win-word win-ip_option_information* win-void* win-dword win-dword) :forward "iphlpapi.IcmpSendEcho2")
(defwin32-stdcall "IcmpSendEcho" :ret :u32 :args ((handle :addr) (dst :u32) (request :addr) (request-size :u16) (opts :addr) (reply :addr) (reply-size :u32) (timeout :u32)) :win-ret win-dword :win-args (win-handle win-ipaddr win-void* win-word win-ip_option_information* win-void* win-dword win-dword) :forward "iphlpapi.IcmpSendEcho")
(defwin32-stdcall "do_echo_rep" :ret :u64 :args () :forward "iphlpapi.do_echo_rep")
(defwin32-stdcall "do_echo_req" :ret :u64 :args () :forward "iphlpapi.do_echo_req")
(defwin32-stdcall "register_icmp" :ret :u64 :args () :forward "iphlpapi.register_icmp")
