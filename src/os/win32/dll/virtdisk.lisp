;;;; virtdisk.lisp - virtdisk.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/virtdisk/virtdisk.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "virtdisk.dll" :path "C:\\Windows\\System32\\virtdisk.dll")

;;; STUBS (tools/winspec): 21. A stub says its name at its first call and returns 0.
(defwin32-stub "AddVirtualDiskParent")
(defwin32-stub "AttachVirtualDisk")
(defwin32-stub "BreakMirrorVirtualDisk")
(defwin32-stub "CompactVirtualDisk")
(defwin32-stub "CreateVirtualDisk")
(defwin32-stub "DeleteVirtualDiskMetadata")
(defwin32-stdcall "DetachVirtualDisk" :ret :u32 :args ((handle :addr) (flags :i32) (specific-flags :u32)) :win-ret win-dword :win-args (win-handle win-detach_virtual_disk_flag win-ulong))
(defwin32-stub "EnumerateVirtualDiskMetadata")
(defwin32-stub "ExpandVirtualDisk")
(defwin32-stub "GetAllAttachedVirtualDiskPhysicalPaths")
(defwin32-stdcall "GetStorageDependencyInformation" :ret :u32 :args ((obj :addr) (flags :i32) (size :u32) (info :addr) (used :addr)) :win-ret win-dword :win-args (win-handle win-get_storage_dependency_flag win-ulong win-storage_dependency_info* win-ulong*))
(defwin32-stub "GetVirtualDiskInformation")
(defwin32-stub "GetVirtualDiskMetadata")
(defwin32-stub "GetVirtualDiskOperationProgress")
(defwin32-stub "GetVirtualDiskPhysicalPath")
(defwin32-stub "MergeVirtualDisk")
(defwin32-stub "MirrorVirtualDisk")
(defwin32-stdcall "OpenVirtualDisk" :ret :u32 :args ((type :addr) (path :addr) (mask :i32) (flags :i32) (param :addr) (handle :addr)) :win-ret win-dword :win-args (win-virtual_storage_type* win-wchar* win-virtual_disk_access_mask win-open_virtual_disk_flag win-open_virtual_disk_parameters* win-handle*))
(defwin32-stub "ResizeVirtualDisk")
(defwin32-stub "SetVirtualDiskInformation")
(defwin32-stub "SetVirtualDiskMetadata")
