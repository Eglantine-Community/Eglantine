;;;; evr.lisp - evr.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/evr/evr.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "evr.dll" :path "C:\\Windows\\System32\\evr.dll")

;;; STUBS (tools/winspec): 28. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "MFConvertColorInfoFromDXVA")
(defwin32-stdcall "MFConvertColorInfoToDXVA" :ret :i32 :args ((dxva-info :addr) (format :addr)) :win-ret win-hresult :win-args (win-dword* win-mfvideoformat*))
(defwin32-stub "MFConvertFromFP16Array")
(defwin32-stub "MFConvertToFP16Array")
(defwin32-stdcall "MFCopyImage" :ret :i32 :args ((dest :addr) (deststride :i32) (src :addr) (srcstride :i32) (width :u32) (lines :u32)) :win-ret win-hresult :win-args (win-byte* win-long win-byte* win-long win-dword win-dword))
(defwin32-stdcall "MFCreateDXSurfaceBuffer" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (long3 :i64) (ptr4 :addr)))
(defwin32-stdcall "MFCreateVideoMediaType" :ret :i32 :args ((format :addr) (media-type :addr)) :win-ret win-hresult :win-args (win-mfvideoformat* win-imfvideomediatype**))
(defwin32-stub "MFCreateVideoMediaTypeFromBitMapInfoHeader")
(defwin32-stdcall "MFCreateVideoMediaTypeFromSubtype" :ret :i32 :args ((subtype :addr) (media-type :addr)) :win-ret win-hresult :win-args (win-guid* win-imfvideomediatype**))
(defwin32-stub "MFCreateVideoMediaTypeFromVideoInfoHeader2")
(defwin32-stdcall "MFCreateVideoMediaTypeFromVideoInfoHeader" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (long3 :i64) (long4 :i64) (long5 :i64) (int64-6 :i64) (ptr7 :addr) (ptr8 :addr)))
(defwin32-stdcall "MFCreateVideoMixer" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "MFCreateVideoMixerAndPresenter" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (ptr4 :addr) (ptr5 :addr) (ptr6 :addr)))
(defwin32-stub "MFCreateVideoOTA")
(defwin32-stub "MFCreateVideoPresenter2")
(defwin32-stdcall "MFCreateVideoPresenter" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "MFCreateVideoSampleAllocator" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "MFCreateVideoSampleFromSurface" :ret :i32 :args ((surface :addr) (sample :addr)) :win-ret win-hresult :win-args (win-iunknown* win-imfsample**))
(defwin32-stdcall "MFGetPlaneSize" :ret :i32 :args ((format :u32) (width :u32) (height :u32) (size :addr)) :win-ret win-hresult :win-args (win-dword win-dword win-dword win-dword*))
(defwin32-stdcall "MFGetStrideForBitmapInfoHeader" :ret :i32 :args ((format :u32) (width :u32) (stride :addr)) :win-ret win-hresult :win-args (win-dword win-dword win-long*))
(defwin32-stub "MFGetUncompressedVideoFormat")
(defwin32-stub "MFInitVideoFormat")
(defwin32-stdcall "MFInitVideoFormat_RGB" :ret :i32 :args ((format :addr) (width :u32) (height :u32) (d3dformat :u32)) :win-ret win-hresult :win-args (win-mfvideoformat* win-dword win-dword win-dword))
(defwin32-stdcall "MFIsFormatYUV" :ret :i32 :args ((format :u32)) :win-ret win-bool :win-args (win-dword))
