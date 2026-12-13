;;;; xinput1_4.lisp - xinput1_4.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/xinput1_4/xinput1_4.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "xinput1_4.dll" :path "C:\\Windows\\System32\\xinput1_4.dll")

;;; STUBS (tools/winspec): 10. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllMain" :ordinal 1 :private t :ret :i32 :args ((hinst :addr) (reason :u32) (reserved :addr)) :win-ret win-bool :win-args (win-hinstance win-dword win-lpvoid))
(defwin32-stdcall "XInputGetState" :ordinal 2 :ret :u32 :args ((long1 :u32) (ptr2 :addr)) :win-ret win-dword :win-args (win-dword win-xinput_state*))
(defwin32-stdcall "XInputSetState" :ordinal 3 :ret :u32 :args ((long1 :u32) (ptr2 :addr)) :win-ret win-dword :win-args (win-dword win-xinput_vibration*))
(defwin32-stdcall "XInputGetCapabilities" :ordinal 4 :ret :u32 :args ((long1 :u32) (long2 :u32) (ptr3 :addr)) :win-ret win-dword :win-args (win-dword win-dword win-xinput_capabilities*))
(defwin32-stdcall "XInputEnable" :ordinal 5 :ret :void :args ((long1 :i32)) :win-ret win-void :win-args (win-bool))
(defwin32-stdcall "XInputGetBatteryInformation" :ordinal 7 :ret :u32 :args ((long1 :u32) (long2 :u8) (ptr3 :addr)) :win-ret win-dword :win-args (win-dword win-byte win-xinput_battery_information*))
(defwin32-stdcall "XInputGetKeystroke" :ordinal 8 :ret :u32 :args ((long1 :u32) (long2 :u32) (ptr3 :addr)) :win-ret win-dword :win-args (win-dword win-dword win-pxinput_keystroke))
(defwin32-stub "XInputGetAudioDeviceIds(long" :ordinal 10)
(defwin32-stdcall "XInputGetStateEx" :ordinal 100 :ret :u32 :args ((long1 :u32) (ptr2 :addr)) :win-ret win-dword :win-args (win-dword win-xinput_state*))
(defwin32-stdcall "XInputGetCapabilitiesEx" :ordinal 108 :ret :u32 :args ((long1 :u32) (long2 :u32) (long3 :u32) (ptr4 :addr)) :win-ret win-dword :win-args (win-dword win-dword win-dword win-xinput_capabilities_ex*))
