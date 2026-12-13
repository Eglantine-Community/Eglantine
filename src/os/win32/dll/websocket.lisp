;;;; websocket.lisp - websocket.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/websocket/websocket.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "websocket.dll" :path "C:\\Windows\\System32\\websocket.dll")

;;; STUBS (tools/winspec): 13. A stub says its name at its first call and returns 0.
(defwin32-stdcall "WebSocketAbortHandle" :ret :void :args ((handle :addr)) :win-ret win-void :win-args (win-web_socket_handle))
(defwin32-stub "WebSocketBeginClientHandshake")
(defwin32-stub "WebSocketBeginServerHandshake")
(defwin32-stub "WebSocketCompleteAction")
(defwin32-stdcall "WebSocketCreateClientHandle" :ret :i32 :args ((properties :addr) (count :u32) (handle :addr)) :win-ret win-hresult :win-args (win-pweb_socket_property win-ulong win-web_socket_handle*))
(defwin32-stub "WebSocketCreateServerHandle")
(defwin32-stdcall "WebSocketDeleteHandle" :ret :void :args ((handle :addr)) :win-ret win-void :win-args (win-web_socket_handle))
(defwin32-stub "WebSocketEndClientHandshake")
(defwin32-stub "WebSocketEndServerHandshake")
(defwin32-stub "WebSocketGetAction")
(defwin32-stub "WebSocketGetGlobalProperty")
(defwin32-stub "WebSocketReceive")
(defwin32-stub "WebSocketSend")
