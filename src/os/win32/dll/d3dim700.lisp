;;;; d3dim700.lisp - d3dim700.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/d3dim700/d3dim700.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "d3dim700.dll" :path "C:\\Windows\\System32\\d3dim700.dll")

;;; STUBS (tools/winspec): 18. A stub says its name at its first call and returns 0.
(defwin32-stub "D3DFree")
(defwin32-stub "D3DMalloc")
(defwin32-stub "D3DRealloc")
(defwin32-stub "Direct3DCreateDevice")
(defwin32-stub "CreateTexture")
(defwin32-stub "D3DBreakVBLock")
(defwin32-stub "D3DTextureUpdate")
(defwin32-stub "DestroyTexture")
(defwin32-stub "Direct3DCreate")
(defwin32-stub "Direct3D_HALCleanUp")
(defwin32-stub "FlushD3DDevices")
(defwin32-stub "GetLOD")
(defwin32-stub "GetPriority")
(defwin32-stub "PaletteAssociateNotify")
(defwin32-stub "PaletteUpdateNotify")
(defwin32-stub "SetLOD")
(defwin32-stub "SetPriority")
(defwin32-stub "SurfaceFlipNotify")
