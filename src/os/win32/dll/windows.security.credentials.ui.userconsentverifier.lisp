;;;; windows.security.credentials.ui.userconsentverifier.lisp - windows.security.credentials.ui.userconsentverifier.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/windows.security.credentials.ui.userconsentverifier/windows.security.credentials.ui.userconsentverifier.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "windows.security.credentials.ui.userconsentverifier.dll" :path "C:\\Windows\\System32\\windows.security.credentials.ui.userconsentverifier.dll")

;;; STUBS (tools/winspec): 3. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetActivationFactory" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
