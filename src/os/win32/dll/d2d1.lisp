;;;; d2d1.lisp - d2d1.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d2d1/d2d1.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d2d1.dll" :path "C:\\Windows\\System32\\d2d1.dll")

;;; STUBS (tools/winspec): 12. A stub says its name at its first call and returns 0.
(defwin32-stdcall "D2D1CreateFactory" :ret :u64 :args ((long1 :i64) (ptr2 :addr) (ptr3 :addr) (ptr4 :addr)))
(defwin32-stdcall "D2D1MakeRotateMatrix" :ret :u64 :args ((float1 :f32) (float2 :f32) (float3 :f32) (ptr4 :addr)))
(defwin32-stdcall "D2D1MakeSkewMatrix" :ret :u64 :args ((float1 :f32) (float2 :f32) (float3 :f32) (float4 :f32) (ptr5 :addr)))
(defwin32-stdcall "D2D1IsMatrixInvertible" :ret :i32 :args ((matrix :addr)) :win-ret win-bool :win-args (win-d2d1_matrix_3x2_f*))
(defwin32-stdcall "D2D1InvertMatrix" :ret :i32 :args ((matrix :addr)) :win-ret win-bool :win-args (win-d2d1_matrix_3x2_f*))
(defwin32-stdcall "D2D1ConvertColorSpace" :ret :u64 :args ((long1 :i64) (long2 :i64) (ptr3 :addr)))
(defwin32-stdcall "D2D1CreateDevice" :ret :i32 :args ((dxgi-device :addr) (properties :addr) (device :addr)) :win-ret win-hresult :win-args (win-idxgidevice* win-d2d1_creation_properties* win-id2d1device**))
(defwin32-stdcall "D2D1CreateDeviceContext" :ret :i32 :args ((dxgi-surface :addr) (properties :addr) (context :addr)) :win-ret win-hresult :win-args (win-idxgisurface* win-d2d1_creation_properties* win-id2d1devicecontext**))
(defwin32-stdcall "D2D1SinCos" :ret :void :args ((angle :f32) (s :addr) (c :addr)) :win-ret win-void :win-args (win-float win-float* win-float*))
(defwin32-stdcall "D2D1Tan" :ret :f32 :args ((angle :f32)) :win-ret win-float :win-args (win-float))
(defwin32-stdcall "D2D1Vec3Length" :ret :f32 :args ((x :f32) (y :f32) (z :f32)) :win-ret win-float :win-args (win-float win-float win-float))
(defwin32-stdcall "D2D1ComputeMaximumScaleFactor" :ret :f32 :args ((matrix :addr)) :win-ret win-float :win-args (win-d2d1_matrix_3x2_f*))
