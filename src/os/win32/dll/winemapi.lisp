;;;; winemapi.lisp - winemapi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/winemapi/winemapi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "winemapi.dll" :path "C:\\Windows\\System32\\winemapi.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stdcall "MAPIAddress" :ret :u32 :args ((session :u64) (uiparam :u64) (caption :addr) (editfields :u32) (labels :addr) (n-recips :u32) (lp-recips :addr) (flags :u32) (reserved :u32) (new-recips :addr) (lpp-new-recips :addr)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-lpstr win-ulong win-lpstr win-ulong win-lpmapirecipdesc win-flags win-ulong win-lpulong win-lpmapirecipdesc*))
(defwin32-stdcall "MAPIDeleteMail" :ret :u32 :args ((session :u64) (uiparam :u64) (msg-id :addr) (flags :u32) (reserved :u32)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-lpstr win-flags win-ulong))
(defwin32-stdcall "MAPIDetails" :ret :u32 :args ((session :u64) (uiparam :u64) (recip :addr) (flags :u32) (reserved :u32)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-lpmapirecipdesc win-flags win-ulong))
(defwin32-stdcall "MAPIFindNext" :ret :u32 :args ((session :u64) (uiparam :u64) (msg-type :addr) (seed-msg-id :addr) (flags :u32) (reserved :u32) (msg-id :addr)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-lpstr win-lpstr win-flags win-ulong win-lpstr))
(defwin32-stdcall "MAPILogon" :ret :u32 :args ((uiparam :u64) (profile :addr) (password :addr) (flags :u32) (reserved :u32) (session :addr)) :win-ret win-ulong :win-args (win-ulong_ptr win-lpstr win-lpstr win-flags win-ulong win-lplhandle))
(defwin32-stdcall "MAPILogoff" :ret :u32 :args ((session :u64) (uiparam :u64) (flags :u32) (reserved :u32)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-flags win-ulong))
(defwin32-stdcall "MAPIReadMail" :ret :u32 :args ((session :u64) (uiparam :u64) (msg-id :addr) (flags :u32) (reserved :u32) (msg :addr)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-lpstr win-flags win-ulong win-lpmapimessage))
(defwin32-stdcall "MAPIResolveName" :ret :u32 :args ((session :u64) (uiparam :u64) (name :addr) (flags :u32) (reserved :u32) (recip :addr)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-lpstr win-flags win-ulong win-lpmapirecipdesc*))
(defwin32-stdcall "MAPISaveMail" :ret :u32 :args ((session :u64) (uiparam :u64) (msg :addr) (flags :u32) (reserved :u32) (msg-id :addr)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-lpmapimessage win-flags win-ulong win-lpstr))
(defwin32-stdcall "MAPISendDocuments" :ret :u32 :args ((uiparam :u64) (delim :addr) (paths :addr) (filenames :addr) (reserved :u32)) :win-ret win-ulong :win-args (win-ulong_ptr win-lpstr win-lpstr win-lpstr win-ulong))
(defwin32-stdcall "MAPISendMail" :ret :u32 :args ((session :u64) (uiparam :u64) (message :addr) (flags :u32) (reserved :u32)) :win-ret win-ulong :win-args (win-lhandle win-ulong_ptr win-lpmapimessage win-flags win-ulong))
