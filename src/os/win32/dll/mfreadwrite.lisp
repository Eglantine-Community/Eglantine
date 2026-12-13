;;;; mfreadwrite.lisp - mfreadwrite.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/mfreadwrite/mfreadwrite.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "mfreadwrite.dll" :path "C:\\Windows\\System32\\mfreadwrite.dll")

;;; STUBS (tools/winspec): 9. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "MFCreateSinkWriterFromMediaSink" :ret :i32 :args ((sink :addr) (attributes :addr) (writer :addr)) :win-ret win-hresult :win-args (win-imfmediasink* win-imfattributes* win-imfsinkwriter**))
(defwin32-stdcall "MFCreateSinkWriterFromURL" :ret :i32 :args ((url :addr) (bytestream :addr) (attributes :addr) (writer :addr)) :win-ret win-hresult :win-args (win-wchar* win-imfbytestream* win-imfattributes* win-imfsinkwriter**))
(defwin32-stdcall "MFCreateSourceReaderFromByteStream" :ret :i32 :args ((stream :addr) (attributes :addr) (reader :addr)) :win-ret win-hresult :win-args (win-imfbytestream* win-imfattributes* win-imfsourcereader**))
(defwin32-stdcall "MFCreateSourceReaderFromMediaSource" :ret :i32 :args ((source :addr) (attributes :addr) (reader :addr)) :win-ret win-hresult :win-args (win-imfmediasource* win-imfattributes* win-imfsourcereader**))
(defwin32-stdcall "MFCreateSourceReaderFromURL" :ret :i32 :args ((url :addr) (attributes :addr) (reader :addr)) :win-ret win-hresult :win-args (win-wchar* win-imfattributes* win-imfsourcereader**))
