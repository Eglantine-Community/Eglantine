;;;; dcomp.lisp - dcomp.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/dcomp/dcomp.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "dcomp.dll" :path "C:\\Windows\\System32\\dcomp.dll")

;;; STUBS (tools/winspec): 26. A stub says its name at its first call and returns 0.
(defwin32-stub "#1017" :ordinal 1017 :noname t)
(defwin32-stub "#1019" :ordinal 1019 :noname t)
(defwin32-stub "#1028" :ordinal 1028 :noname t)
(defwin32-stub "#1031" :ordinal 1031 :noname t)
(defwin32-stub "#1033" :ordinal 1033 :noname t)
(defwin32-stub "#1038" :ordinal 1038 :noname t)
(defwin32-stub "#1039" :ordinal 1039 :noname t)
(defwin32-stub "#1040" :ordinal 1040 :noname t)
(defwin32-stub "#1041" :ordinal 1041 :noname t)
(defwin32-stub "#1042" :ordinal 1042 :noname t)
(defwin32-stub "CompileEffectDescription")
(defwin32-stub "CreateEffectDescription")
(defwin32-stub "DCompositionAttachMouseDragToHwnd")
(defwin32-stub "DCompositionAttachMouseWheelToHwnd")
(defwin32-stdcall "DCompositionCreateDevice2" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DCompositionCreateDevice3" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DCompositionCreateDevice" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stub "DCompositionCreateSurfaceHandle")
(defwin32-stub "DeserializeEffectDescription")
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "DllGetActivationFactory")
(defwin32-stub "DllGetClassObject")
(defwin32-stub "DwmEnableMMCSS")
(defwin32-stub "DwmFlush")
(defwin32-stub "DwmpEnableDDASupport")
(defwin32-stub "SerializeEffectDescription")
