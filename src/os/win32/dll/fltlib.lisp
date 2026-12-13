;;;; fltlib.lisp - fltlib.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/fltlib/fltlib.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "fltlib.dll" :path "C:\\Windows\\System32\\fltlib.dll")

;;; STUBS (tools/winspec): 29. A stub says its name at its first call and returns 0.
(defwin32-stub "FilterAttach")
(defwin32-stub "FilterAttachAtAltitude")
(defwin32-stub "FilterClose")
(defwin32-stdcall "FilterConnectCommunicationPort" :ret :i32 :args ((lp-port-name :addr) (dw-options :u32) (lp-context :addr) (dw-size-of-context :u32) (lp-security-attributes :addr) (h-port :addr)) :win-ret win-hresult :win-args (win-lpcwstr win-dword win-lpvoid win-dword win-lpsecurity_attributes win-handle*))
(defwin32-stub "FilterCreate")
(defwin32-stub "FilterDetach")
(defwin32-stdcall "FilterFindClose" :ret :i32 :args ((handle :addr)) :win-ret win-hresult :win-args (win-handle))
(defwin32-stdcall "FilterFindFirst" :ret :i32 :args ((class :u32) (buffer :addr) (size :u32) (bytes-returned :addr) (handle :addr)) :win-ret win-hresult :win-args (win-dword win-lpvoid win-dword win-lpdword win-lphandle))
(defwin32-stub "FilterFindNext")
(defwin32-stub "FilterGetDosName")
(defwin32-stub "FilterGetInformation")
(defwin32-stub "FilterGetMessage")
(defwin32-stub "FilterInstanceClose")
(defwin32-stub "FilterInstanceCreate")
(defwin32-stub "FilterInstanceFindClose")
(defwin32-stub "FilterInstanceFindFirst")
(defwin32-stub "FilterInstanceFindNext")
(defwin32-stub "FilterInstanceGetInformation")
(defwin32-stdcall "FilterLoad" :ret :i32 :args ((filtername :addr)) :win-ret win-hresult :win-args (win-lpcwstr))
(defwin32-stub "FilterReplyMessage")
(defwin32-stub "FilterSendMessage")
(defwin32-stdcall "FilterUnload" :ret :i32 :args ((filtername :addr)) :win-ret win-hresult :win-args (win-lpcwstr))
(defwin32-stub "FilterVolumeClose")
(defwin32-stub "FilterVolumeFindClose")
(defwin32-stub "FilterVolumeFindFirst")
(defwin32-stub "FilterVolumeFindNext")
(defwin32-stub "FilterVolumeInstanceFindClose")
(defwin32-stub "FilterVolumeInstanceFindFirst")
(defwin32-stub "FilterVolumeInstanceFindNext")
