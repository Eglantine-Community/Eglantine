;;;; mswsock.lisp - mswsock.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mswsock/mswsock.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mswsock.dll" :path "C:\\Windows\\System32\\mswsock.dll")

;;; STUBS (tools/winspec): 32. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AcceptEx" :ret :i32 :args ((listener :u64) (acceptor :u64) (dest :addr) (dest-len :u32) (local-addr-len :u32) (rem-addr-len :u32) (received :addr) (overlapped :addr)) :win-ret win-bool :win-args (win-socket win-socket win-pvoid win-dword win-dword win-dword win-lpdword win-lpoverlapped))
(defwin32-stdcall "EnumProtocolsA" :ret :i32 :args ((filter :addr) (protocols :addr) (size :addr)) :win-ret win-int :win-args (win-int* win-wsaprotocol_infoa* win-dword*) :forward "ws2_32.WSAEnumProtocolsA")
(defwin32-stdcall "EnumProtocolsW" :ret :i32 :args ((filter :addr) (protocols :addr) (size :addr)) :win-ret win-int :win-args (win-int* win-wsaprotocol_infow* win-dword*) :forward "ws2_32.WSAEnumProtocolsW")
(defwin32-stdcall "GetAcceptExSockaddrs" :ret :void :args ((data :addr) (data-len :u32) (local-len :u32) (rem-len :u32) (local-addr :addr) (local-addr-len :addr) (rem-addr :addr) (rem-addr-len :addr)) :win-ret win-void :win-args (win-pvoid win-dword win-dword win-dword win-struct-sockaddr** win-lpint win-struct-sockaddr** win-lpint))
(defwin32-stub "GetAddressByNameA")
(defwin32-stub "GetAddressByNameW")
(defwin32-stub "GetNameByTypeA")
(defwin32-stub "GetNameByTypeW")
(defwin32-stub "GetServiceA")
(defwin32-stub "GetServiceW")
(defwin32-stub "GetTypeByNameA")
(defwin32-stub "GetTypeByNameW")
(defwin32-stub "MigrateWinsockConfiguration")
(defwin32-stub "NPLoadNameSpaces")
(defwin32-stub "NSPStartup")
(defwin32-stub "ServiceMain")
(defwin32-stub "SetServiceA")
(defwin32-stub "SetServiceW")
(defwin32-stub "StartWsdpService")
(defwin32-stub "StopWsdpService")
(defwin32-stub "SvchostPushServiceGlobals")
(defwin32-stdcall "TransmitFile" :ret :i32 :args ((s :u64) (file :addr) (total-len :u32) (chunk-len :u32) (overlapped :addr) (buffers :addr) (flags :u32)) :win-ret win-bool :win-args (win-socket win-handle win-dword win-dword win-lpoverlapped win-lptransmit_file_buffers win-dword))
(defwin32-stdcall "WSARecvEx" :ret :i32 :args ((s :u64) (buf :addr) (len :i32) (flags :addr)) :win-ret win-int :win-args (win-socket win-char* win-int win-int*))
(defwin32-stub "WSPStartup")
(defwin32-stub "dn_expand")
(defwin32-stub "getnetbyname")
(defwin32-stub "inet_network")
(defwin32-stub "rcmd")
(defwin32-stub "rexec")
(defwin32-stub "rresvport")
(defwin32-stub "s_perror")
(defwin32-stub "sethostname")
