;;;; d3d11.lisp - d3d11.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3d11/d3d11.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3d11.dll" :path "C:\\Windows\\System32\\d3d11.dll")

;;; STUBS (tools/winspec): 45. A stub says its name at its first call and returns 0.
(defwin32-stdcall "D3D11CoreCreateDevice" :ret :i32 :args ((factory :addr) (adapter :addr) (flags :u32) (feature-levels :addr) (levels :u32) (device :addr)) :win-ret win-hresult :win-args (win-idxgifactory* win-idxgiadapter* win-uint win-d3d_feature_level* win-uint win-id3d11device**))
(defwin32-stub "D3D11CoreCreateLayeredDevice")
(defwin32-stub "D3D11CoreGetLayeredDeviceSize")
(defwin32-stdcall "D3D11CoreRegisterLayers" :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "D3D11CreateDevice" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (long4 :i64) (ptr5 :addr) (long6 :i64) (long7 :i64) (ptr8 :addr) (ptr9 :addr) (ptr10 :addr)))
(defwin32-stdcall "D3D11CreateDeviceAndSwapChain" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (long4 :i64) (ptr5 :addr) (long6 :i64) (long7 :i64) (ptr8 :addr) (ptr9 :addr) (ptr10 :addr) (ptr11 :addr) (ptr12 :addr)))
(defwin32-stdcall "D3D11On12CreateDevice" :ret :i32 :args ((device :addr) (flags :u32) (feature-levels :addr) (feature-level-count :u32) (queues :addr) (queue-count :u32) (node-mask :u32) (d3d11-device :addr) (d3d11-immediate-context :addr) (obtained-feature-level :addr)) :win-ret win-hresult :win-args (win-iunknown* win-uint win-d3d_feature_level* win-uint win-iunknown** win-uint win-uint win-id3d11device** win-id3d11devicecontext** win-d3d_feature_level*))
(defwin32-stdcall "D3DKMTCheckVidPnExclusiveOwnership" :ret :i32 :args ((desc :addr)) :win-ret win-ntstatus :win-args (win-d3dkmt_checkvidpnexclusiveownership*) :forward "gdi32.D3DKMTCheckVidPnExclusiveOwnership")
(defwin32-stdcall "D3DKMTCloseAdapter" :ret :i32 :args ((desc :addr)) :win-ret win-ntstatus :win-args (win-d3dkmt_closeadapter*) :forward "gdi32.D3DKMTCloseAdapter")
(defwin32-stub "D3DKMTCreateAllocation")
(defwin32-stub "D3DKMTCreateContext")
(defwin32-stdcall "D3DKMTCreateDevice" :ret :i32 :args ((desc :addr)) :win-ret win-ntstatus :win-args (win-d3dkmt_createdevice*) :forward "gdi32.D3DKMTCreateDevice")
(defwin32-stub "D3DKMTCreateSynchronizationObject")
(defwin32-stub "D3DKMTDestroyAllocation")
(defwin32-stub "D3DKMTDestroyContext")
(defwin32-stdcall "D3DKMTDestroyDevice" :ret :i32 :args ((desc :addr)) :win-ret win-ntstatus :win-args (win-d3dkmt_destroydevice*) :forward "gdi32.D3DKMTDestroyDevice")
(defwin32-stub "D3DKMTDestroySynchronizationObject")
(defwin32-stub "D3DKMTEscape")
(defwin32-stub "D3DKMTGetContextSchedulingPriority")
(defwin32-stub "D3DKMTGetDeviceState")
(defwin32-stub "D3DKMTGetDisplayModeList")
(defwin32-stub "D3DKMTGetMultisampleMethodList")
(defwin32-stub "D3DKMTGetRuntimeData")
(defwin32-stub "D3DKMTGetSharedPrimaryHandle")
(defwin32-stub "D3DKMTLock")
(defwin32-stdcall "D3DKMTOpenAdapterFromGdiDisplayName" :ret :i32 :args ((desc :addr)) :win-ret win-ntstatus :win-args (win-d3dkmt_openadapterfromgdidisplayname*) :forward "gdi32.D3DKMTOpenAdapterFromGdiDisplayName")
(defwin32-stub "D3DKMTOpenAdapterFromHdc")
(defwin32-stub "D3DKMTOpenResource")
(defwin32-stub "D3DKMTPresent")
(defwin32-stdcall "D3DKMTQueryAdapterInfo" :ret :i32 :args ((desc :addr)) :win-ret win-ntstatus :win-args (win-d3dkmt_queryadapterinfo*) :forward "gdi32.D3DKMTQueryAdapterInfo")
(defwin32-stub "D3DKMTQueryAllocationResidency")
(defwin32-stub "D3DKMTQueryResourceInfo")
(defwin32-stub "D3DKMTRender")
(defwin32-stub "D3DKMTSetAllocationPriority")
(defwin32-stub "D3DKMTSetContextSchedulingPriority")
(defwin32-stub "D3DKMTSetDisplayMode")
(defwin32-stub "D3DKMTSetDisplayPrivateDriverFormat")
(defwin32-stub "D3DKMTSetGammaRamp")
(defwin32-stdcall "D3DKMTSetVidPnSourceOwner" :ret :i32 :args ((desc :addr)) :win-ret win-ntstatus :win-args (win-d3dkmt_setvidpnsourceowner*) :forward "gdi32.D3DKMTSetVidPnSourceOwner")
(defwin32-stub "D3DKMTSignalSynchronizationObject")
(defwin32-stub "D3DKMTUnlock")
(defwin32-stub "D3DKMTWaitForSynchronizationObject")
(defwin32-stub "D3DKMTWaitForVerticalBlankEvent")
(defwin32-stub "OpenAdapter10")
(defwin32-stub "OpenAdapter10_2")
