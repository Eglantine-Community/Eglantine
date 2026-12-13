;;;; ninput.lisp - ninput.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/ninput/ninput.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "ninput.dll" :path "C:\\Windows\\System32\\ninput.dll")

;;; STUBS (tools/winspec): 24. A stub says its name at its first call and returns 0.
(defwin32-stub "DefaultInputHandler")
(defwin32-stub "AddPointerInteractionContext")
(defwin32-stub "BufferPointerPacketsInteractionContext")
(defwin32-stdcall "CreateInteractionContext" :ret :i32 :args ((handle :addr)) :win-ret win-hresult :win-args (win-hinteractioncontext*))
(defwin32-stdcall "DestroyInteractionContext" :ret :i32 :args ((handle :addr)) :win-ret win-hresult :win-args (win-hinteractioncontext))
(defwin32-stub "GetCrossSlideParameterInteractionContext")
(defwin32-stub "GetInertiaParameterInteractionContext")
(defwin32-stub "GetInteractionConfigurationInteractionContext")
(defwin32-stub "GetMouseWheelParameterInteractionContext")
(defwin32-stdcall "GetPropertyInteractionContext" :ret :i32 :args ((handle :addr) (property :i32) (value :addr)) :win-ret win-hresult :win-args (win-hinteractioncontext win-interaction_context_property win-uint32*))
(defwin32-stub "GetStateInteractionContext")
(defwin32-stub "ProcessBufferedPacketsInteractionContext")
(defwin32-stdcall "ProcessInertiaInteractionContext" :ret :i32 :args ((context :addr)) :win-ret win-hresult :win-args (win-hinteractioncontext))
(defwin32-stub "ProcessPointerFramesInteractionContext")
(defwin32-stdcall "RegisterOutputCallbackInteractionContext" :ret :i32 :args ((handle :addr) (callback :addr) (data :addr)) :win-ret win-hresult :win-args (win-hinteractioncontext win-interaction_context_output_callback win-void*))
(defwin32-stub "RemovePointerInteractionContext")
(defwin32-stub "ResetInteractionContext")
(defwin32-stub "SetCrossSlideParametersInteractionContext")
(defwin32-stub "SetInertiaParameterInteractionContext")
(defwin32-stdcall "SetInteractionConfigurationInteractionContext" :ret :i32 :args ((handle :addr) (count :u32) (configuration :addr)) :win-ret win-hresult :win-args (win-hinteractioncontext win-uint32 win-interaction_context_configuration*))
(defwin32-stub "SetMouseWheelParameterInteractionContext")
(defwin32-stub "SetPivotInteractionContext")
(defwin32-stdcall "SetPropertyInteractionContext" :ret :i32 :args ((handle :addr) (property :i32) (value :u32)) :win-ret win-hresult :win-args (win-hinteractioncontext win-interaction_context_property win-uint32))
(defwin32-stub "StopInteractionContext")
