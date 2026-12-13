;;;; d3d12.lisp - d3d12.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3d12/d3d12.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3d12.dll" :path "C:\\Windows\\System32\\d3d12.dll")

;;; STUBS (tools/winspec): 11. A stub says its name at its first call and returns 0.
(defwin32-stub "GetBehaviorValue" :ordinal 100)
(defwin32-stdcall "D3D12CreateDevice" :ordinal 101 :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "D3D12GetDebugInterface" :ordinal 102 :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stub "D3D12CoreCreateLayeredDevice")
(defwin32-stub "D3D12CoreGetLayeredDeviceSize")
(defwin32-stub "D3D12CoreRegisterLayers")
(defwin32-stdcall "D3D12CreateRootSignatureDeserializer" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "D3D12CreateVersionedRootSignatureDeserializer" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "D3D12EnableExperimentalFeatures" :ret :i32 :args ((feature-count :u32) (iids :addr) (configurations :addr) (configurations-sizes :addr)) :win-ret win-hresult :win-args (win-uint win-iid* win-void* win-uint*))
(defwin32-stdcall "D3D12SerializeRootSignature" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "D3D12SerializeVersionedRootSignature" :ret :i32 :args ((desc :addr) (blob :addr) (error-blob :addr)) :win-ret win-hresult :win-args (win-d3d12_versioned_root_signature_desc* win-id3dblob** win-id3dblob**))
