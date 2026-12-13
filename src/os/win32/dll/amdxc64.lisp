;;;; amdxc64.lisp - amdxc64.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/amdxc64/amdxc64.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "amdxc64.dll" :path "C:\\Windows\\System32\\amdxc64.dll")

;;; STUBS (tools/winspec): 5. A stub says its name at its first call and returns 0.
(defwin32-cdecl "AmdExtD3DCreateInterface" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "AmdGetDxcModuleHandle" :ret :addr :args () :win-ret win-hmodule :win-args ())
(defwin32-stub "GetSettingsBlobsAll")
(defwin32-stub "OpenAdapter12")
(defwin32-stub "OpenShimInterface")
