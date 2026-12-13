;;;; dsound.lisp - dsound.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dsound/dsound.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dsound.dll" :path "C:\\Windows\\System32\\dsound.dll")

;;; STUBS (tools/winspec): 14. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DirectSoundCreate" :ordinal 1 :ret :i32 :args ((lpc-guid :addr) (pp-ds :addr) (p-unk-outer :addr)) :win-ret win-hresult :win-args (win-lpcguid win-lpdirectsound* win-iunknown*))
(defwin32-stdcall "DirectSoundEnumerateA" :ordinal 2 :ret :i32 :args ((lp-dsenum-callback :addr) (lp-context :addr)) :win-ret win-hresult :win-args (win-lpdsenumcallbacka win-lpvoid))
(defwin32-stdcall "DirectSoundEnumerateW" :ordinal 3 :ret :i32 :args ((lp-dsenum-callback :addr) (lp-context :addr)) :win-ret win-hresult :win-args (win-lpdsenumcallbackw win-lpvoid))
(defwin32-stdcall "DirectSoundCaptureCreate" :ordinal 6 :ret :i32 :args ((lpc-guid :addr) (pp-dsc :addr) (p-unk-outer :addr)) :win-ret win-hresult :win-args (win-lpcguid win-idirectsoundcapture** win-iunknown*))
(defwin32-stdcall "DirectSoundCaptureEnumerateA" :ordinal 7 :ret :i32 :args ((lp-dsenum-callback :addr) (lp-context :addr)) :win-ret win-hresult :win-args (win-lpdsenumcallbacka win-lpvoid))
(defwin32-stdcall "DirectSoundCaptureEnumerateW" :ordinal 8 :ret :i32 :args ((lp-dsenum-callback :addr) (lp-context :addr)) :win-ret win-hresult :win-args (win-lpdsenumcallbackw win-lpvoid))
(defwin32-stdcall "GetDeviceID" :ordinal 9 :ret :i32 :args ((p-guid-src :addr) (p-guid-dest :addr)) :win-ret win-hresult :win-args (win-lpcguid win-lpguid))
(defwin32-stdcall "DirectSoundFullDuplexCreate" :ordinal 10 :ret :i32 :args ((capture-dev :addr) (render-dev :addr) (cbufdesc :addr) (bufdesc :addr) (hwnd :addr) (level :u32) (dsfd :addr) (dscb8 :addr) (dsb8 :addr) (outer-unk :addr)) :win-ret win-hresult :win-args (win-guid* win-guid* win-dscbufferdesc* win-dsbufferdesc* win-hwnd win-dword win-idirectsoundfullduplex** win-idirectsoundcapturebuffer8** win-idirectsoundbuffer8** win-iunknown*))
(defwin32-stdcall "DirectSoundCreate8" :ordinal 11 :ret :i32 :args ((lpc-guid :addr) (pp-ds :addr) (p-unk-outer :addr)) :win-ret win-hresult :win-args (win-lpcguid win-lpdirectsound8* win-iunknown*))
(defwin32-stdcall "DirectSoundCaptureCreate8" :ordinal 12 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
