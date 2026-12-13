;;;; winegstreamer.lisp - winegstreamer.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/winegstreamer/winegstreamer.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "winegstreamer.dll" :path "C:\\Windows\\System32\\winegstreamer.dll")

;;; STUBS (tools/winspec): 8. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "winegstreamer_create_wm_sync_reader" :ret :i32 :args ((outer :addr) (out :addr)) :win-ret win-hresult :win-args (win-iunknown* win-void**))
(defwin32-stdcall "winegstreamer_create_video_decoder" :ret :i32 :args ((out :addr)) :win-ret win-hresult :win-args (win-imftransform**))
(defwin32-stdcall "winegstreamer_create_wma_decoder" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "winegstreamer_create_color_converter" :ret :i32 :args ((out :addr)) :win-ret win-hresult :win-args (win-imftransform**))
