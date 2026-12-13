;;;; xinput1_2.lisp - xinput1_2.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/xinput1_2/xinput1_2.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "xinput1_2.dll" :path "C:\\Windows\\System32\\xinput1_2.dll")

;;; STUBS (tools/winspec): 5. A stub says its name at its first call and returns 0.
(defwin32-stdcall "XInputEnable" :ret :void :args ((long1 :i32)) :win-ret win-void :win-args (win-bool))
(defwin32-stdcall "XInputGetCapabilities" :ret :u32 :args ((long1 :u32) (long2 :u32) (ptr3 :addr)) :win-ret win-dword :win-args (win-dword win-dword win-xinput_capabilities*))
(defwin32-stdcall "XInputGetDSoundAudioDeviceGuids" :ret :u32 :args ((long1 :u32) (ptr2 :addr) (ptr3 :addr)) :win-ret win-dword :win-args (win-dword win-guid* win-guid*))
(defwin32-stdcall "XInputSetState" :ret :u32 :args ((long1 :u32) (ptr2 :addr)) :win-ret win-dword :win-args (win-dword win-xinput_vibration*))
(defwin32-stdcall "XInputGetState" :ret :u32 :args ((long1 :u32) (ptr2 :addr)) :win-ret win-dword :win-args (win-dword win-xinput_state*))
