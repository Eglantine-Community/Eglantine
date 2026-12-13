;;;; dxgi.lisp - dxgi.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dxgi/dxgi.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dxgi.dll" :path "C:\\Windows\\System32\\dxgi.dll")

;;; STUBS (tools/winspec): 6. A stub says its name at its first call and returns 0.
(defwin32-stdcall "CreateDXGIFactory" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "CreateDXGIFactory1" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "CreateDXGIFactory2" :ret :u64 :args ((long1 :i64) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DXGID3D10CreateDevice" :ret :i32 :args ((d3d10core :addr) (factory :addr) (adapter :addr) (flags :u32) (feature-levels :addr) (level-count :u32) (device :addr)) :win-ret win-hresult :win-args (win-hmodule win-idxgifactory* win-idxgiadapter* win-unsigned-int win-d3d_feature_level* win-unsigned-int win-void**))
(defwin32-stdcall "DXGID3D10RegisterLayers" :ret :i32 :args ((layers :addr) (layer-count :u32)) :win-ret win-hresult :win-args (win-struct-dxgi_device_layer* win-uint))
(defwin32-stdcall "DXGIGetDebugInterface1" :ret :u64 :args ((long1 :i64) (ptr2 :addr) (ptr3 :addr)))
