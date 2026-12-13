;;;; d3drm.lisp - d3drm.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3drm/d3drm.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3drm.dll" :path "C:\\Windows\\System32\\d3drm.dll")

;;; STUBS (tools/winspec): 23. A stub says its name at its first call and returns 0.
(defwin32-stdcall "D3DRMColorGetAlpha" :ret :f32 :args ((color :u32)) :win-ret win-d3dvalue :win-args (win-d3dcolor))
(defwin32-stdcall "D3DRMColorGetBlue" :ret :f32 :args ((color :u32)) :win-ret win-d3dvalue :win-args (win-d3dcolor))
(defwin32-stdcall "D3DRMColorGetGreen" :ret :f32 :args ((color :u32)) :win-ret win-d3dvalue :win-args (win-d3dcolor))
(defwin32-stdcall "D3DRMColorGetRed" :ret :f32 :args ((color :u32)) :win-ret win-d3dvalue :win-args (win-d3dcolor))
(defwin32-stdcall "D3DRMCreateColorRGB" :ret :u32 :args ((red :f32) (green :f32) (blue :f32)) :win-ret win-d3dcolor :win-args (win-d3dvalue win-d3dvalue win-d3dvalue))
(defwin32-stdcall "D3DRMCreateColorRGBA" :ret :u32 :args ((red :f32) (green :f32) (blue :f32) (alpha :f32)) :win-ret win-d3dcolor :win-args (win-d3dvalue win-d3dvalue win-d3dvalue win-d3dvalue))
(defwin32-stdcall "D3DRMMatrixFromQuaternion" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "D3DRMQuaternionFromRotation" :ret :addr :args ((q :addr) (v :addr) (theta :f32)) :win-ret win-d3drmquaternion* :win-args (win-d3drmquaternion* win-d3dvector* win-d3dvalue))
(defwin32-stdcall "D3DRMQuaternionMultiply" :ret :addr :args ((q :addr) (a :addr) (b :addr)) :win-ret win-d3drmquaternion* :win-args (win-d3drmquaternion* win-d3drmquaternion* win-d3drmquaternion*))
(defwin32-stdcall "D3DRMQuaternionSlerp" :ret :addr :args ((q :addr) (a :addr) (b :addr) (alpha :f32)) :win-ret win-d3drmquaternion* :win-args (win-d3drmquaternion* win-d3drmquaternion* win-d3drmquaternion* win-d3dvalue))
(defwin32-stdcall "D3DRMVectorAdd" :ret :addr :args ((d :addr) (s1 :addr) (s2 :addr)) :win-ret win-d3dvector* :win-args (win-d3dvector* win-d3dvector* win-d3dvector*))
(defwin32-stdcall "D3DRMVectorCrossProduct" :ret :addr :args ((d :addr) (s1 :addr) (s2 :addr)) :win-ret win-d3dvector* :win-args (win-d3dvector* win-d3dvector* win-d3dvector*))
(defwin32-stdcall "D3DRMVectorDotProduct" :ret :f32 :args ((s1 :addr) (s2 :addr)) :win-ret win-d3dvalue :win-args (win-d3dvector* win-d3dvector*))
(defwin32-stdcall "D3DRMVectorModulus" :ret :f32 :args ((v :addr)) :win-ret win-d3dvalue :win-args (win-d3dvector*))
(defwin32-stdcall "D3DRMVectorNormalize" :ret :addr :args ((u :addr)) :win-ret win-d3dvector* :win-args (win-d3dvector*))
(defwin32-stdcall "D3DRMVectorRandom" :ret :addr :args ((d :addr)) :win-ret win-d3dvector* :win-args (win-d3dvector*))
(defwin32-stdcall "D3DRMVectorReflect" :ret :addr :args ((r :addr) (ray :addr) (norm :addr)) :win-ret win-d3dvector* :win-args (win-d3dvector* win-d3dvector* win-d3dvector*))
(defwin32-stdcall "D3DRMVectorRotate" :ret :addr :args ((r :addr) (v :addr) (axis :addr) (theta :f32)) :win-ret win-d3dvector* :win-args (win-d3dvector* win-d3dvector* win-d3dvector* win-d3dvalue))
(defwin32-stdcall "D3DRMVectorScale" :ret :addr :args ((d :addr) (s :addr) (factor :f32)) :win-ret win-d3dvector* :win-args (win-d3dvector* win-d3dvector* win-d3dvalue))
(defwin32-stdcall "D3DRMVectorSubtract" :ret :addr :args ((d :addr) (s1 :addr) (s2 :addr)) :win-ret win-d3dvector* :win-args (win-d3dvector* win-d3dvector* win-d3dvector*))
(defwin32-stdcall "Direct3DRMCreate" :ret :i32 :args ((d3drm :addr)) :win-ret win-hresult :win-args (win-idirect3drm**))
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
