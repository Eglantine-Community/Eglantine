;;;; netcfgx.lisp - netcfgx.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/netcfgx/netcfgx.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "netcfgx.dll" :path "C:\\Windows\\System32\\netcfgx.dll")

;;; STUBS (tools/winspec): 16. A stub says its name at its first call and returns 0.
(defwin32-stdcall "DllCanUnloadNow" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllGetClassObject" :private t :ret :u64 :args ((ptr1 :addr) (ptr2 :addr) (ptr3 :addr)))
(defwin32-stdcall "DllRegisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stdcall "DllUnregisterServer" :private t :ret :i32 :args () :win-ret win-hresult :win-args ())
(defwin32-stub "HrDiAddComponentToINetCfg")
(defwin32-stub "LanaCfgFromCommandArgs")
(defwin32-stub "ModemClassCoInstaller")
(defwin32-stub "NetCfgDiagFromCommandArgs")
(defwin32-stub "NetCfgDiagRepairRegistryBindings")
(defwin32-stub "NetClassInstaller")
(defwin32-stub "NetPropPageProvider")
(defwin32-stub "RasAddBindings")
(defwin32-stub "RasCountBindings")
(defwin32-stub "RasRemoveBindings")
(defwin32-stub "SvchostChangeSvchostGroup")
(defwin32-stub "UpdateLanaConfigUsingAnswerfile")
