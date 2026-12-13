;;;; xaudio2_8.lisp - xaudio2_8.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/xaudio2_8/xaudio2_8.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "xaudio2_8.dll" :path "C:\\Windows\\System32\\xaudio2_8.dll")

;;; STUBS (tools/winspec): 7. A stub says its name at its first call and returns 0.
(defwin32-stdcall "XAudio2Create" :ordinal 1 :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64)))
(defwin32-stdcall "CreateAudioReverb" :ordinal 2 :ret :u64 :args ((ptr1 :addr)))
(defwin32-stdcall "CreateAudioVolumeMeter" :ordinal 3 :ret :u64 :args ((ptr1 :addr)))
(defwin32-cdecl "CreateFX" :ordinal 4 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :i64)))
(defwin32-cdecl "X3DAudioCalculate" :ordinal 5 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (long4 :i64) (ptr5 :addr)))
(defwin32-cdecl "X3DAudioInitialize" :ordinal 6 :ret :u64 :args ((long1 :i64) (float2 :f32) (ptr3 :addr)))
(defwin32-stdcall "XAudio2CreateWithVersionInfo" :ordinal 7 :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (long4 :i64)))
