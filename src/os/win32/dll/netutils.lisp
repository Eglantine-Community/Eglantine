;;;; netutils.lisp - netutils.dll, a virtual DLL: its exports, the stubs made from Wine's spec (tools/winspec).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Patched by tools/winspec (XSPE_REGEN, cmake/win32.cmake): the header and the stubs after the line
;;;; STUBS are made again from Wine 957ac7cfa dlls/netutils/netutils.spec ([WINESRC]: names, ordinals, argument
;;;; kinds, forwards; facts only), the forms between them are kept. Filling a function: its form moved
;;;; above STUBS with its :ret and :args from the documentation and a body (src/os/win32/README.md).

(in-package :os.win32)

(defwin32-dll "netutils.dll" :path "C:\\Windows\\System32\\netutils.dll")

;;; STUBS (tools/winspec): 22. A stub says its name at its first call and returns 0.
(defwin32-stdcall "NetApiBufferAllocate" :ret :u64 :args ((long1 :i64) (ptr2 :addr)))
(defwin32-stdcall "NetApiBufferFree" :ret :u64 :args ((ptr1 :addr)))
(defwin32-stdcall "NetApiBufferReallocate" :ret :u64 :args ((ptr1 :addr) (long2 :i64) (ptr3 :addr)))
(defwin32-stdcall "NetApiBufferSize" :ret :u64 :args ((ptr1 :addr) (ptr2 :addr)))
(defwin32-stub "NetRemoteComputerSupports")
(defwin32-stdcall "NetapipBufferAllocate" :ret :u64 :args ((long1 :i64) (ptr2 :addr)))
(defwin32-stub "NetpIsComputerNameValid")
(defwin32-stub "NetpIsDomainNameValid")
(defwin32-stub "NetpIsGroupNameValid")
(defwin32-stub "NetpIsRemote")
(defwin32-stub "NetpIsRemoteNameValid")
(defwin32-stub "NetpIsShareNameValid")
(defwin32-stub "NetpIsUncComputerNameValid")
(defwin32-stub "NetpIsUserNameValid")
(defwin32-stub "NetpwListCanonicalize")
(defwin32-stub "NetpwListTraverse")
(defwin32-stub "NetpwNameCanonicalize")
(defwin32-stub "NetpwNameCompare")
(defwin32-stub "NetpwNameValidate")
(defwin32-stub "NetpwPathCanonicalize")
(defwin32-stub "NetpwPathCompare")
(defwin32-stub "NetpwPathType")
