;;;; atlthunk.lisp - atlthunk.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/atlthunk/atlthunk.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "atlthunk.dll" :path "C:\\Windows\\System32\\atlthunk.dll")

;;; STUBS (tools/winspec): 4. A stub says its name at its first call and returns 0.
(defwin32-stdcall "AtlThunk_AllocateData" :ret :addr :args () :win-ret win-atlthunkdata_t* :win-args ())
(defwin32-stdcall "AtlThunk_DataToCode" :ret :addr :args ((thunk :addr)) :win-ret win-wndproc :win-args (win-atlthunkdata_t*))
(defwin32-stdcall "AtlThunk_FreeData" :ret :void :args ((thunk :addr)) :win-ret win-void :win-args (win-atlthunkdata_t*))
(defwin32-stdcall "AtlThunk_InitData" :ret :void :args ((thunk :addr) (proc :addr) (arg :usize)) :win-ret win-void :win-args (win-atlthunkdata_t* win-void* win-size_t))
