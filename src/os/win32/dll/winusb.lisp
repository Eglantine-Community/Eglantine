;;;; winusb.lisp - winusb.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/winusb/winusb.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "winusb.dll" :path "C:\\Windows\\System32\\winusb.dll")

;;; STUBS (tools/winspec): 22. A stub says its name at its first call and returns 0.
(defwin32-stub "WinUsb_AbortPipe")
(defwin32-stub "WinUsb_ControlTransfer")
(defwin32-stub "WinUsb_FlushPipe")
(defwin32-stdcall "WinUsb_Free" :ret :i32 :args ((handle :addr)) :win-ret win-bool :win-args (win-winusb_interface_handle))
(defwin32-stub "WinUsb_GetAssociatedInterface")
(defwin32-stub "WinUsb_GetCurrentAlternateSetting")
(defwin32-stub "WinUsb_GetDescriptor")
(defwin32-stub "WinUsb_GetOverlappedResult")
(defwin32-stub "WinUsb_GetPipePolicy")
(defwin32-stub "WinUsb_GetPowerPolicy")
(defwin32-stub "WinUsb_Initialize")
(defwin32-stub "WinUsb_ParseConfigurationDescriptor")
(defwin32-stub "WinUsb_ParseDescriptors")
(defwin32-stub "WinUsb_QueryDeviceInformation")
(defwin32-stub "WinUsb_QueryInterfaceSettings")
(defwin32-stub "WinUsb_QueryPipe")
(defwin32-stub "WinUsb_ReadPipe")
(defwin32-stub "WinUsb_ResetPipe")
(defwin32-stub "WinUsb_SetCurrentAlternateSetting")
(defwin32-stub "WinUsb_SetPipePolicy")
(defwin32-stub "WinUsb_SetPowerPolicy")
(defwin32-stub "WinUsb_WritePipe")
